import SwiftUI
import UIKit

struct KeyboardView: View {
    let state: KeyboardState
    let actions: KeyboardActions
    @State private var store = ClipStore.shared
    @State private var flashedID: UUID?

    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                if !state.hasFullAccess {
                    FullAccessNotice()
                } else if store.items.isEmpty {
                    emptyState
                } else {
                    grid
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            bottomBar
        }
        .tint(.brand)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "doc.on.clipboard.fill")
                .foregroundStyle(Color.brand)
            Text("Copipe")
                .fontWeight(.semibold)
            Spacer()
            if state.hasNewClip {
                // システムの PasteButton はタップ時に許可ダイアログなしで読み取れる
                PasteButton(payloadType: String.self) { strings in
                    guard let text = strings.first else { return }
                    Task { @MainActor in
                        store.addFromPasteboard(text)
                        withAnimation(.snappy) { state.hasNewClip = false }
                    }
                }
                .labelStyle(.titleAndIcon)
                .buttonBorderShape(.capsule)
                .controlSize(.mini)
                .tint(.brand)
                .transition(.scale.combined(with: .opacity))
            } else if state.hasFullAccess {
                Text("\(store.items.count) / \(ClipStore.limit)")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption)
        .padding(.horizontal, 14)
        .frame(height: 34)
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(store.pinned + store.recent) { item in
                    ClipKey(item: item, flashed: flashedID == item.id) {
                        insert(item)
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "doc.on.clipboard")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("コピーした内容がここに並びます")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 6) {
            if state.needsGlobeKey {
                GlobeKey(controller: actions.controller)
                    .frame(width: 46)
            }
            Button { actions.insert(" ") } label: {
                Text("空白").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .buttonStyle(KeyButtonStyle(kind: .letter))

            RepeatKey(action: actions.deleteBackward) {
                Image(systemName: "delete.left")
            }
            .frame(width: 56)

            Button { actions.insert("\n") } label: {
                Image(systemName: "return").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .buttonStyle(KeyButtonStyle(kind: .function))
            .frame(width: 72)
        }
        .font(.system(size: 17))
        .frame(height: 42)
        .padding(.horizontal, 4)
        .padding(.top, 6)
        .padding(.bottom, 4)
    }

    private func insert(_ item: ClipItem) {
        actions.insert(item.text)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.easeOut(duration: 0.12)) { flashedID = item.id }
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.easeOut(duration: 0.25)) {
                if flashedID == item.id { flashedID = nil }
            }
        }
    }
}

// MARK: - Clip card

private struct ClipKey: View {
    let item: ClipItem
    let flashed: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: flashed ? "checkmark" : item.kind.symbol)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.brand)
                        .contentTransition(.symbolEffect(.replace))
                    if item.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(.orange)
                    }
                    Spacer(minLength: 0)
                }
                Text(item.text)
                    .font(.footnote)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(height: 62)
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.brand.opacity(flashed ? 0.9 : 0), lineWidth: 1.5)
            }
        }
        .buttonStyle(KeyButtonStyle(kind: .letter))
        .accessibilityLabel(item.text)
        .accessibilityHint("入力します")
    }
}

// MARK: - Keys

struct KeyButtonStyle: ButtonStyle {
    enum Kind { case letter, function }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.primary)
            .background(
                (configuration.isPressed ? KeyColors.pressed(kind) : KeyColors.normal(kind)),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .shadow(color: KeyColors.shadow, radius: 0, y: 1)
    }
}

enum KeyColors {
    static func normal(_ kind: KeyButtonStyle.Kind) -> Color {
        switch kind {
        case .letter: dynamic(light: UIColor.white, dark: UIColor(white: 1, alpha: 0.30))
        case .function: dynamic(light: UIColor(red: 0.67, green: 0.69, blue: 0.73, alpha: 1),
                                dark: UIColor(white: 1, alpha: 0.15))
        }
    }

    static func pressed(_ kind: KeyButtonStyle.Kind) -> Color {
        switch kind {
        case .letter: dynamic(light: UIColor(red: 0.67, green: 0.69, blue: 0.73, alpha: 1),
                              dark: UIColor(white: 1, alpha: 0.15))
        case .function: dynamic(light: UIColor.white, dark: UIColor(white: 1, alpha: 0.30))
        }
    }

    static let shadow = dynamic(light: UIColor(white: 0, alpha: 0.28), dark: UIColor(white: 0, alpha: 0.5))

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

/// 押しっぱなしで連続入力するキー(削除キー用)
private struct RepeatKey<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    @State private var isPressed = false
    @State private var repeatTask: Task<Void, Never>?

    var body: some View {
        label()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(.primary)
            .background(isPressed ? KeyColors.pressed(.function) : KeyColors.normal(.function),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .shadow(color: KeyColors.shadow, radius: 0, y: 1)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !isPressed else { return }
                        isPressed = true
                        action()
                        repeatTask = Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(450))
                            while !Task.isCancelled {
                                action()
                                try? await Task.sleep(for: .milliseconds(70))
                            }
                        }
                    }
                    .onEnded { _ in
                        isPressed = false
                        repeatTask?.cancel()
                        repeatTask = nil
                    }
            )
            .accessibilityLabel("削除")
            .accessibilityAddTraits(.isButton)
    }
}

/// 🌐 キー。長押しでキーボード一覧を出すため UIKit の仕組みをそのまま使う。
private struct GlobeKey: UIViewRepresentable {
    let controller: () -> UIInputViewController?

    func makeUIView(context: Context) -> UIButton {
        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: "globe",
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 17))
        config.baseForegroundColor = .label
        config.background.backgroundColor = UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.15)
            : UIColor(red: 0.67, green: 0.69, blue: 0.73, alpha: 1) }
        config.background.cornerRadius = 10
        let button = UIButton(configuration: config)
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.28
        button.layer.shadowRadius = 0
        button.layer.shadowOffset = CGSize(width: 0, height: 1)
        button.accessibilityLabel = "次のキーボード"
        if let vc = controller() {
            button.addTarget(vc, action: #selector(UIInputViewController.handleInputModeList(from:with:)),
                             for: .allTouchEvents)
        }
        return button
    }

    func updateUIView(_ uiView: UIButton, context: Context) {}
}

// MARK: - Full access

private struct FullAccessNotice: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "lock.open")
                .font(.title3)
                .foregroundStyle(Color.brand)
            Text("「フルアクセスを許可」をオンにすると\nコピー履歴が表示されます")
                .font(.footnote.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("設定 → 一般 → キーボード → キーボード → Copipe")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text("入力内容が外部に送信されることはありません")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
    }
}
