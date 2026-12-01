import SwiftUI
import UIKit

/// 履歴の保存先。アプリ本体とキーボード拡張は App Group の共有コンテナを通じて同じ履歴を使う。
@MainActor
@Observable
final class ClipStore {
    static let shared = ClipStore()
    static let limit = 30
    static let appGroupID = "group.com.shoshominn.copipe"

    private(set) var items: [ClipItem] = []

    private let fileURL: URL
    private let defaults: UserDefaults
    private let changeCountKey = "lastPasteboardChangeCount"
    private var lastLoadedModification: Date?

    private init() {
        let fm = FileManager.default
        let legacyDir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let legacyURL = legacyDir.appendingPathComponent("clips.json")

        if let groupDir = fm.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID) {
            fileURL = groupDir.appendingPathComponent("clips.json")
            defaults = UserDefaults(suiteName: Self.appGroupID) ?? .standard
            // 旧バージョン(App Group 導入前)の履歴を引き継ぐ
            if !fm.fileExists(atPath: fileURL.path), fm.fileExists(atPath: legacyURL.path) {
                try? fm.copyItem(at: legacyURL, to: fileURL)
            }
        } else {
            // App Group が使えない環境(署名未設定・キーボードのフルアクセス未許可など)でも単体で動くように
            try? fm.createDirectory(at: legacyDir, withIntermediateDirectories: true)
            fileURL = legacyURL
            defaults = .standard
        }
        reload()
    }

    var pinned: [ClipItem] { items.filter(\.isPinned) }
    var recent: [ClipItem] { items.filter { !$0.isPinned } }

    // MARK: - Capture

    /// クリップボードが前回から変化していれば履歴に追加する。
    func captureFromPasteboard() {
        reload()
        let pasteboard = UIPasteboard.general
        guard pasteboard.changeCount != defaults.integer(forKey: changeCountKey) else { return }
        defaults.set(pasteboard.changeCount, forKey: changeCountKey)

        // hasStrings / hasURLs は許可ダイアログを出さずに判定できる
        guard pasteboard.hasStrings || pasteboard.hasURLs else { return }
        if let string = pasteboard.string {
            add(string)
        } else if let url = pasteboard.url {
            add(url.absoluteString)
        }
    }

    @discardableResult
    func add(_ raw: String) -> Bool {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return false }
        reload()

        withAnimation(.snappy) {
            if let index = items.firstIndex(where: { $0.text == text }) {
                // 同じ内容は重複させず、先頭へ移動
                var existing = items.remove(at: index)
                existing.createdAt = .now
                items.insert(existing, at: 0)
            } else {
                items.insert(ClipItem(text: text), at: 0)
            }
            prune()
        }
        save()
        return true
    }

    // MARK: - Actions

    /// アプリ本体:クリップボードへ戻す
    func copy(_ item: ClipItem) {
        UIPasteboard.general.string = item.text
        // 自分でコピーした内容を次回再取り込みしないよう記録
        defaults.set(UIPasteboard.general.changeCount, forKey: changeCountKey)
        markUsed(item)
    }

    /// 使った項目を先頭へ移動する(キーボードからの入力時にも使う)
    func markUsed(_ item: ClipItem) {
        reload()
        withAnimation(.snappy) {
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                var moved = items.remove(at: index)
                moved.createdAt = .now
                items.insert(moved, at: 0)
            }
        }
        save()
    }

    func togglePin(_ item: ClipItem) {
        reload()
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        withAnimation(.snappy) {
            items[index].isPinned.toggle()
            prune()
        }
        save()
    }

    func delete(_ item: ClipItem) {
        reload()
        withAnimation(.snappy) {
            items.removeAll { $0.id == item.id }
        }
        save()
    }

    func clearUnpinned() {
        reload()
        withAnimation(.snappy) {
            items.removeAll { !$0.isPinned }
        }
        save()
    }

    // MARK: - Persistence

    /// もう一方のプロセス(アプリ/キーボード)が書き込んでいれば読み直す
    func reload() {
        let modified = modificationDate()
        guard modified == nil || modified != lastLoadedModification else { return }
        lastLoadedModification = modified
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([ClipItem].self, from: data) else { return }
        items = decoded
    }

    /// 上限30件。超えたらピン留めされていない古いものから削除。
    private func prune() {
        while items.count > Self.limit,
              let index = items.lastIndex(where: { !$0.isPinned }) {
            items.remove(at: index)
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        lastLoadedModification = modificationDate()
    }

    private func modificationDate() -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: fileURL.path))?[.modificationDate] as? Date
    }
}
