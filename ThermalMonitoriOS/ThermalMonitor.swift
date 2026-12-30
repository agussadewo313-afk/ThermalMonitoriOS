import Foundation
import UIKit
import Combine

struct ThermalSample: Identifiable {
    let id = UUID()
    let date: Date
    let thermalScore: Int
    let batteryLevel: Int
}

@MainActor
final class ThermalMonitor: ObservableObject {
    @Published private(set) var thermalState: ProcessInfo.ThermalState
    @Published private(set) var batteryLevel: Int
    @Published private(set) var batteryState: UIDevice.BatteryState
    @Published private(set) var samples: [ThermalSample] = []

    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    init() {
        thermalState = ProcessInfo.processInfo.thermalState
        batteryLevel = Int(UIDevice.current.batteryLevel * 100)
        batteryState = UIDevice.current.batteryState
        UIDevice.current.isBatteryMonitoringEnabled = true
        batteryLevel = Int(UIDevice.current.batteryLevel * 100)
        batteryState = UIDevice.current.batteryState
        refresh()
        start()
        observeThermalState()
        observeBatteryState()
    }

    deinit {
        timer?.invalidate()
    }

    func refresh() {
        thermalState = ProcessInfo.processInfo.thermalState
        batteryLevel = Int(UIDevice.current.batteryLevel * 100)
        batteryState = UIDevice.current.batteryState

        let clampedBattery = batteryLevel >= 0 ? batteryLevel : 0
        samples.append(
            ThermalSample(
                date: .now,
                thermalScore: thermalState.score,
                batteryLevel: clampedBattery
            )
        )
        if samples.count > 30 {
            samples.removeFirst(samples.count - 30)
        }
    }

    private func start() {
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refresh()
            }
        }
    }

    private func observeThermalState() {
        NotificationCenter.default.publisher(for: ProcessInfo.thermalStateDidChangeNotification)
            .sink { [weak self] _ in
                self?.refresh()
            }
            .store(in: &cancellables)
    }

    private func observeBatteryState() {
        NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)
            .sink { [weak self] _ in
                self?.refresh()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)
            .sink { [weak self] _ in
                self?.refresh()
            }
            .store(in: &cancellables)
    }
}

extension ProcessInfo.ThermalState {
    var title: String {
        switch self {
        case .nominal: "Normal"
        case .fair: "Warm"
        case .serious: "Hot"
        case .critical: "Critical"
        @unknown default: "Unknown"
        }
    }

    var detail: String {
        switch self {
        case .nominal:
            "Temperature pressure is within normal limits."
        case .fair:
            "The device is warming. Reduce demanding activity if possible."
        case .serious:
            "Thermal pressure is high. Close intensive apps and let the device cool."
        case .critical:
            "Stop demanding activity and allow the device to cool down."
        @unknown default:
            "The system thermal state is unavailable."
        }
    }

    var score: Int {
        switch self {
        case .nominal: 1
        case .fair: 2
        case .serious: 3
        case .critical: 4
        @unknown default: 0
        }
    }

    var colorName: String {
        switch self {
        case .nominal: "green"
        case .fair: "yellow"
        case .serious: "orange"
        case .critical: "red"
        @unknown default: "gray"
        }
    }
}
