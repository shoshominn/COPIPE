import AppIntents

/// ショートカットAppから「クリップボードを取得」→「Copipeに追加」で使うアクション。
struct AddClipIntent: AppIntent {
    static var title: LocalizedStringResource = "Copipeに追加"
    static var description = IntentDescription("テキストをCopipeの履歴に保存します。")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "テキスト")
    var text: String

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$text) をCopipeに追加")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let added = ClipStore.shared.add(text)
        return .result(dialog: added ? "保存しました" : "保存する内容がありません")
    }
}

struct CopipeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddClipIntent(),
            phrases: ["\(.applicationName)に追加", "\(.applicationName)に保存"],
            shortTitle: "Copipeに追加",
            systemImageName: "doc.on.clipboard"
        )
    }
}
