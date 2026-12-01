import SwiftUI

struct ContentView: View {
    @Environment(ClipStore.self) private var store
    @State private var query = ""
    @State private var toast: String?
    @State private var toastTask: Task<Void, Never>?
    @State private var detailItem: ClipItem?
    @State private var showsHelp = false
    @State private var confirmsClear = false
    @State private var copyFeedback = 0

    private func filtered(_ list: [ClipItem]) -> [ClipItem] {
        guard !query.isEmpty else { return list }
        return list.filter { $0.text.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Copipe")
                .toolbar { toolbar }
                .searchable(text: $query, prompt: "履歴を検索")
                .background(Color(.systemGroupedBackground))
                .sheet(item: $detailItem) { item in
                    DetailView(item: item) { copy(item) }
                }
                .sheet(isPresented: $showsHelp) { HelpView() }
                .confirmationDialog("ピン留め以外の履歴をすべて削除しますか？",
                                    isPresented: $confirmsClear, titleVisibility: .visible) {
                    Button("すべて削除", role: .destructive) { store.clearUnpinned() }
                }
        }
        .overlay(alignment: .bottom) {
            if let toast {
                ToastView(message: toast)
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sensoryFeedback(.success, trigger: copyFeedback)
    }

    @ViewBuilder
    private var content: some View {
        if store.items.isEmpty {
            EmptyStateView { showsHelp = true }
        } else {
            let pinned = filtered(store.pinned)
            let recent = filtered(store.recent)

            if pinned.isEmpty && recent.isEmpty {
                ContentUnavailableView.search(text: query)
            } else {
                List {
                    if query.isEmpty {
                        CapacityHeader(count: store.items.count, limit: ClipStore.limit)
                            .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                    if !pinned.isEmpty {
                        section("ピン留め", items: pinned)
                    }
                    if !recent.isEmpty {
                        section(pinned.isEmpty ? nil : "履歴", items: recent)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .refreshable { store.captureFromPasteboard() }
            }
        }
    }

    @ViewBuilder
    private func section(_ title: String?, items: [ClipItem]) -> some View {
        Section {
            ForEach(items) { item in
                ClipRow(item: item)
                    .contentShape(Rectangle())
                    .onTapGesture { copy(item) }
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) { store.delete(item) } label: {
                            Label("削除", systemImage: "trash")
                        }
                    }
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button { store.togglePin(item) } label: {
                            Label(item.isPinned ? "解除" : "ピン",
                                  systemImage: item.isPinned ? "pin.slash" : "pin")
                        }
                        .tint(.orange)
                    }
                    .contextMenu { menu(for: item) } preview: {
                        ClipPreview(item: item)
                    }
            }
        } header: {
            if let title {
                Text(title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(nil)
            }
        }
        .listSectionSeparator(.hidden)
    }

    @ViewBuilder
    private func menu(for item: ClipItem) -> some View {
        Button { copy(item) } label: { Label("コピー", systemImage: "doc.on.doc") }
        Button { detailItem = item } label: { Label("全文を表示", systemImage: "text.viewfinder") }
        ShareLink(item: item.text) { Label("共有", systemImage: "square.and.arrow.up") }
        if let url = item.url {
            Link(destination: url) { Label("Safariで開く", systemImage: "safari") }
        }
        Button { store.togglePin(item) } label: {
            Label(item.isPinned ? "ピン留めを解除" : "ピン留め",
                  systemImage: item.isPinned ? "pin.slash" : "pin")
        }
        Divider()
        Button(role: .destructive) { store.delete(item) } label: { Label("削除", systemImage: "trash") }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Button { showsHelp = true } label: { Label("使い方", systemImage: "questionmark.circle") }
                Section("キーボード") {
                    Toggle(isOn: Binding(get: { store.autoCaptureInKeyboard },
                                         set: { store.autoCaptureInKeyboard = $0 })) {
                        Label("開いたら自動で取り込む", systemImage: "wand.and.sparkles")
                    }
                }
                Button(role: .destructive) { confirmsClear = true } label: {
                    Label("履歴をすべて削除", systemImage: "trash")
                }
                .disabled(store.recent.isEmpty)
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            // PasteButton はユーザー操作なので許可ダイアログなしで読み取れる
            PasteButton(payloadType: String.self) { strings in
                guard let text = strings.first else { return }
                Task { @MainActor in
                    if store.add(text) { showToast("履歴に追加しました") }
                }
            }
            .labelStyle(.iconOnly)
            .buttonBorderShape(.capsule)
            .tint(.accentColor)
        }
    }

    private func copy(_ item: ClipItem) {
        store.copy(item)
        copyFeedback += 1
        showToast("コピーしました")
    }

    private func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.spring(duration: 0.35)) { toast = message }
        toastTask = Task {
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) { toast = nil }
        }
    }
}

private struct CapacityHeader: View {
    let count: Int
    let limit: Int

    var body: some View {
        HStack(spacing: 10) {
            Gauge(value: Double(min(count, limit)), in: 0...Double(limit)) {}
                .gaugeStyle(.accessoryLinearCapacity)
                .tint(.accentColor)
                .frame(maxWidth: 120)
            Text("\(count) / \(limit)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            Spacer()
            Text("タップでコピー")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }
}

#Preview {
    ContentView().environment(ClipStore.shared)
}
