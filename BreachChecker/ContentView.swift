import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            CheckView()
                .tabItem {
                    Label("检查", systemImage: "magnifyingglass")
                }
                .tag(0)
            
            MonitorView()
                .tabItem {
                    Label("监控", systemImage: "eye")
                }
                .tag(1)
            
            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "gear")
                }
                .tag(2)
        }
        .padding()
    }
}
