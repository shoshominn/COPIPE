import SwiftUI
import UIKit

extension Color {
    /// アプリとキーボードで共通のブランドカラー(拡張はアセットのAccentColorを持たないためコードで定義)
    static let brand = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.510, green: 0.560, blue: 1.000, alpha: 1)
            : UIColor(red: 0.345, green: 0.400, blue: 0.965, alpha: 1)
    })
}
