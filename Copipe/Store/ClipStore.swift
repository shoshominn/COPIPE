import SwiftUI
import UIKit

@MainActor
@Observable
final class ClipStore {
    static let shared = ClipStore()
    static let limit = 30

    private(set) var items: [ClipItem] = []

    private let fileURL: URL
    private let changeCountKey = "lastPasteboardChangeCount"

    private init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("clips.json")
        load()
    }

    var pinned: [ClipItem] { items.filter(\.isPinned) }
    var recent: [ClipItem] { items.filter { !$0.isPinned } }

    // MARK: - Capture

    /// クリップボードが前回から変化していれば履歴に追加する。
    func captureFromPasteboard() {
        let pasteboard = UIPasteboard.general
        let defaults = UserDefaults.standard
        guard pasteboard.changeCount != defaults.integer(forKey: changeCountKey) else { return }
        defaults.set(pasteboard.changeCount, forKey: changeCountKey)

        // hasStrings は許可ダイアログを出さずに判定できる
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

    func copy(_ item: ClipItem) {
        UIPasteboard.general.string = item.text
        // 自分でコピーした内容を次回起動時に再取り込みしないよう記録
        UserDefaults.standard.set(UIPasteboard.general.changeCount, forKey: changeCountKey)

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
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        withAnimation(.snappy) {
            items[index].isPinned.toggle()
            prune()
        }
        save()
    }

    func delete(_ item: ClipItem) {
        withAnimation(.snappy) {
            items.removeAll { $0.id == item.id }
        }
        save()
    }

    func clearUnpinned() {
        withAnimation(.snappy) {
            items.removeAll { !$0.isPinned }
        }
        save()
    }

    // MARK: - Persistence

    /// 上限30件。超えたらピン留めされていない古いものから削除。
    private func prune() {
        while items.count > Self.limit,
              let index = items.lastIndex(where: { !$0.isPinned }) {
            items.remove(at: index)
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([ClipItem].self, from: data) else { return }
        items = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
