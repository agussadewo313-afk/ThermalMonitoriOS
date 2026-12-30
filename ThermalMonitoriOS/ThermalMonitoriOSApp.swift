import SwiftUI

@main
struct ThermalMonitoriOSApp: App {
    @StateObject private var monitor = ThermalMonitor()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(monitor)
        }
    }
}
