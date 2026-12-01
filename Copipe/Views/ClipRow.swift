import SwiftUI

struct ClipRow: View {
    let item: ClipItem

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            KindBadge(kind: item.kind)

            VStack(alignment: .leading, spacing: 6) {
                Text(item.text)
                    .font(item.kind == .link ? .subheadline : .body)
                    .foregroundStyle(item.kind == .link ? Color.accentColor : .primary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 6) {
                    if item.isPinned {
                        Image(systemName: "pin.fill")
                            .foregroundStyle(.orange)
                    }
                    Text(item.createdAt, format: .relative(presentation: .named))
                    Text("·")
                    Text("\(item.text.count)文字")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("ダブルタップでコピー")
    }
}

struct KindBadge: View {
    let kind: ClipItem.Kind

    var body: some View {
        Image(systemName: kind.symbol)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Color.accentColor)
            .frame(width: 32, height: 32)
            .background(Color.accentColor.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

struct ClipPreview: View {
    let item: ClipItem

    var body: some View {
        ScrollView {
            Text(item.text)
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
        }
        .frame(idealWidth: 340, maxHeight: 420)
    }
}
