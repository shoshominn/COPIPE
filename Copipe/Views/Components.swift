import SwiftUI

struct ToastView: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "checkmark.circle.fill")
            .font(.subheadline.weight(.semibold))
            .symbolRenderingMode(.hierarchical)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(.regularMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(.primary.opacity(0.06)))
            .shadow(color: .black.opacity(0.12), radius: 16, y: 6)
    }
}

struct EmptyStateView: View {
    let onHelp: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("まだ履歴がありません", systemImage: "doc.on.clipboard")
        } description: {
            Text("何かをコピーしてからCopipeを開くと、\n自動で履歴に保存されます。")
        } actions: {
            Button("使い方を見る", action: onHelp)
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
        }
    }
}

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HelpRow(symbol: "arrow.down.doc", title: "開くだけで保存",
                            text: "コピーしたあとCopipeを開くと、最新の内容が自動で履歴に入ります。最大30件まで保存され、古いものから消えていきます。")
                    HelpRow(symbol: "hand.tap", title: "タップでコピー",
                            text: "履歴をタップするとクリップボードに戻ります。長押しで全文表示・共有・ピン留めができます。")
                    HelpRow(symbol: "pin", title: "ピン留め",
                            text: "右にスワイプでピン留め。ピン留めした項目は自動削除されません。")
                }

                Section("キーボードから入力する") {
                    HelpRow(symbol: "keyboard", title: "Copipeキーボードを追加",
                            text: "設定 → 一般 → キーボード → キーボード → 新しいキーボードを追加 → Copipe。追加したら「Copipe」をタップして「フルアクセスを許可」をオンにします(履歴の共有に必要です。入力内容が外部に送信されることはありません)。")
                    HelpRow(symbol: "globe", title: "🌐で切り替え",
                            text: "入力中に🌐キーでCopipeに切り替え、履歴をタップするとその場に入力されます。新しいコピーがあるとキーボード上部に「ペースト」ボタンが出るので、押すと履歴に追加されます。")
                    HelpRow(symbol: "wand.and.sparkles", title: "自動で取り込む(実験的)",
                            text: "右上の … →「開いたら自動で取り込む」をオンにすると、キーボードを開いたときに新しいコピーを自動で履歴に追加します。iOSの設定によっては「ペーストを許可」が表示されます。気になる場合はオフにしてください。")
                }

                Section("毎回の確認ダイアログを消す") {
                    HelpRow(symbol: "gearshape", title: "ペーストを許可",
                            text: "設定アプリ → アプリ → Copipe → 「ほかのAppからペースト」を「許可」にすると、起動時の確認が出なくなります。")
                    Button("設定を開く") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                Section("アプリを開かずに保存する") {
                    HelpRow(symbol: "square.stack.3d.up", title: "ショートカットと連携",
                            text: "ショートカットAppで「クリップボードを取得」→「Copipeに追加」を並べると、ワンタップで保存できます。設定 → アクセシビリティ → タッチ → 背面タップ に割り当てると、iPhoneの背面を叩くだけで保存できます。")
                }
            }
            .navigationTitle("使い方")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
        }
    }
}

private struct HelpRow: View {
    let symbol: String
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            KindBadgeSymbol(symbol: symbol)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct KindBadgeSymbol: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Color.accentColor)
            .frame(width: 32, height: 32)
            .background(Color.accentColor.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}
