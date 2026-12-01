import SwiftUI

struct KindBadge: View {
    let kind: ClipItem.Kind

    var body: some View {
        Image(systemName: kind.symbol)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Color.brand)
            .frame(width: 32, height: 32)
            .background(Color.brand.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}
