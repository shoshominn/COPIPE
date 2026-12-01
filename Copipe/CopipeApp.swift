import SwiftUI

@main
struct CopipeApp: App {
    @State private var store = ClipStore.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
        .onChange(of: scenePhase) { _, phase in
            // iOSはバックグラウンドでのクリップボード監視を許可していないため、
            // アプリが前面に来た瞬間に最新のコピー内容を取り込む。
            if phase == .active {
                store.captureFromPasteboard()
            }
        }
    }
}
