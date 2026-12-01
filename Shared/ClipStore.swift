import SwiftUI
import UIKit

/// 履歴の保存先。アプリ本体とキーボード拡張は共有キーチェーン(keychain-access-groups の先頭グループ)を
/// 通じて同じ履歴を使う。App Group はクラウド署名(APIキー)で扱えないため使わない。
@MainActor
@Observable
final class ClipStore {
    static let shared = ClipStore()
    static let limit = 30
    /// 1件あたりの最大文字数(キーチェーンに収まるサイズに抑える)
    static let maxLength = 20_000

    private(set) var items: [ClipItem] = []
    private var lastChangeCount = 0

    /// キーボードを開いたときに自動で取り込むか(実験的。iOSの設定次第で許可ダイアログが出る)
    var autoCaptureInKeyboard = false {
        didSet {
            guard autoCaptureInKeyboard != oldValue, !isReloading else { return }
            save()
        }
    }
    private var isReloading = false

    private let storage = SharedStorage()
    private var lastLoadedData: Data?

    private init() {
        reload()
    }

    var pinned: [ClipItem] { items.filter(\.isPinned) }
    var recent: [ClipItem] { items.filter { !$0.isPinned } }

    // MARK: - Capture

    /// クリップボードが前回から変化していれば履歴に追加する。
    func captureFromPasteboard() {
        reload()
        let pasteboard = UIPasteboard.general
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount
        save()

        // hasStrings / hasURLs は許可ダイアログを出さずに判定できる
        guard pasteboard.hasStrings || pasteboard.hasURLs else { return }
        if let string = pasteboard.string {
            add(string)
        } else if let url = pasteboard.url {
            add(url.absoluteString)
        }
    }

    /// 未取り込みのコピーがあるか(許可ダイアログを出さずに判定できる)
    func hasNewPasteboardContent() -> Bool {
        reload()
        let pasteboard = UIPasteboard.general
        return pasteboard.changeCount != lastChangeCount && (pasteboard.hasStrings || pasteboard.hasURLs)
    }

    /// PasteButton など、ユーザー操作で受け取ったクリップボードの内容を追加する
    @discardableResult
    func addFromPasteboard(_ raw: String) -> Bool {
        reload()
        lastChangeCount = UIPasteboard.general.changeCount
        return add(raw)
    }

    @discardableResult
    func add(_ raw: String) -> Bool {
        let text = String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxLength))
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
        lastChangeCount = UIPasteboard.general.changeCount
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
        guard let data = storage.read(), data != lastLoadedData else { return }
        lastLoadedData = data
        guard let payload = try? JSONDecoder().decode(Payload.self, from: data) else { return }
        isReloading = true
        items = payload.items
        lastChangeCount = payload.lastChangeCount
        autoCaptureInKeyboard = payload.autoCaptureInKeyboard ?? false
        isReloading = false
    }

    /// 上限30件。超えたらピン留めされていない古いものから削除。
    private func prune() {
        while items.count > Self.limit,
              let index = items.lastIndex(where: { !$0.isPinned }) {
            items.remove(at: index)
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(Payload(items: items, lastChangeCount: lastChangeCount, autoCaptureInKeyboard: autoCaptureInKeyboard)) else { return }
        storage.write(data)
        lastLoadedData = data
    }

    private struct Payload: Codable {
        var items: [ClipItem]
        var lastChangeCount: Int
        var autoCaptureInKeyboard: Bool?
    }
}
