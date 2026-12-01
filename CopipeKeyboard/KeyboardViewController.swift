import SwiftUI
import UIKit

@MainActor
@Observable
final class KeyboardState {
    var hasFullAccess = false
    var needsGlobeKey = true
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
        guard hasFullAccess else { return }
        // キーボードを開いた時点で新しいコピーがあれば履歴に取り込む
        ClipStore.shared.captureFromPasteboard()
    }
}

struct KeyboardActions {
    let insert: (String) -> Void
    let deleteBackward: () -> Void
    let controller: () -> UIInputViewController?
}
