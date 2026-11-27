import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

@main
struct KitchenHubApp: App {
    @StateObject private var appState = AppState()

    init() {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = true
        #elseif os(macOS)
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
        #endif
    }

    var body: some Scene {
        WindowGroup {
            DashboardView()
                .environmentObject(appState)
                .preferredColorScheme(.dark)
                #if os(iOS)
                .statusBar(hidden: true)
                .onAppear {
                    UIApplication.shared.isIdleTimerDisabled = true
                }
                #elseif os(macOS)
                // Exact iPad 2017 (9.7" 4:3 Landscape) proportions for Mac preview!
                .frame(minWidth: 1024, idealWidth: 1024, minHeight: 768, idealHeight: 768)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 1024, height: 768)
        #endif
    }
}
