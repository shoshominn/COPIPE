import SwiftUI
import UIKit

@MainActor
@Observable
final class KeyboardState {
    var hasFullAccess = false
    var needsGlobeKey = true
    /// 未取り込みのコピーがあるときだけ「ペースト」ボタンを出す
    var hasNewClip = false
}

final class KeyboardViewController: UIInputViewController {
    private let state = KeyboardState()
    private var heightConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()

        let actions = KeyboardActions(
            insert: { [weak self] text in self?.textDocumentProxy.insertText(text) },
            deleteBackward: { [weak self] in self?.textDocumentProxy.deleteBackward() },
            controller: { [weak self] in self }
        )
        let host = UIHostingController(rootView: KeyboardView(state: state, actions: actions))
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        host.sizingOptions = []

        addChild(host)
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)

        let height = view.heightAnchor.constraint(equalToConstant: 272)
        height.priority = UILayoutPriority(999)
        height.isActive = true
        heightConstraint = height
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        state.hasFullAccess = hasFullAccess
        state.needsGlobeKey = needsInputModeSwitchKey
        if hasFullAccess {
            // キーボードを開いた時点で新しいコピーがあれば履歴に取り込む(許可ダイアログが出る)
            ClipStore.shared.captureFromPasteboard()
        }
        refreshPasteboardState()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        refreshPasteboardState()
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        refreshPasteboardState()
    }

    /// 開いた後にコピーされた内容などは、ダイアログを出さずに有無だけ確認して「ペースト」ボタンで取り込む
    private func refreshPasteboardState() {
        guard hasFullAccess else { state.hasNewClip = false; return }
        let hasNew = ClipStore.shared.hasNewPasteboardContent()
        if state.hasNewClip != hasNew {
            withAnimation(.snappy) { state.hasNewClip = hasNew }
        }
    }
}

struct KeyboardActions {
    let insert: (String) -> Void
    let deleteBackward: () -> Void
    let controller: () -> UIInputViewController?
}
