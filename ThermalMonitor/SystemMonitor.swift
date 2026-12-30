import Foundation
import SwiftUI
import UIKit
import UserNotifications

struct ThermalLogEntry: Identifiable, Codable, Equatable {
    let id: UUID
    let timestamp: Date
    let stateRaw: Int
    let batteryPercent: Int
    let isCharging: Bool
    let isLowPowerMode: Bool

    var thermalState: ProcessInfo.ThermalState {
        ProcessInfo.ThermalState(rawValue: stateRaw) ?? .nominal
    }
}

extension ProcessInfo.ThermalState {
    var titleID: String {
        switch self {
        case .nominal:
            return "Normal"
        case .fair:
            return "Hangat"
        case .serious:
            return "Panas"
        case .critical:
            return "Sangat Panas"
        @unknown default:
            return "Tidak Diketahui"
        }
    }

    var systemTag: String {
        switch self {
        case .nominal: return "Nominal"
        case .fair: return "Fair"
        case .serious: return "Serious"
        case .critical: return "Critical"
        @unknown default: return "Unknown"
        }
    }

    var summaryID: String {
        switch self {
        case .nominal:
            return "Suhu perangkat aman. Performa CPU dan layar berjalan optimal."
        case .fair:
            return "Perangkat sedikit hangat akibat beban aplikasi. Masih aman, hindari penggunaan sambil mengisi daya."
        case .serious:
            return "Beban panas tinggi. iOS mulai menurunkan kecerahan layar dan membatasi kecepatan prosesor."
        case .critical:
            return "Suhu kritis! Hentikan aplikasi berat/kamera segera, lepas casing, dan istirahatkan iPhone."
        @unknown default:
            return "Status suhu tidak dapat dibaca saat ini."
        }
    }

    var adviceID: String {
        switch self {
        case .nominal:
            return "Tidak perlu tindakan khusus."
        case .fair:
            return "Tutup aplikasi berat yang tidak dipakai dan turunkan kecerahan layar sedikit."
        case .serious:
            return "Cabut charger, lepas casing tebal, aktifkan Low Power Mode, dan letakkan di tempat sejuk."
        case .critical:
            return "Matikan atau istirahatkan iPhone 5–10 menit di suhu ruang. Jangan taruh di kulkas/es batu!"
        @unknown default:
            return "Pantau kondisi bodi perangkat secara manual."
        }
    }

    var severity: Int {
        switch self {
        case .nominal: return 0
        case .fair: return 1
        case .serious: return 2
        case .critical: return 3
        @unknown default: return 0
        }
    }

    var gaugeValue: Double {
        switch self {
        case .nominal: return 0.2
        case .fair: return 0.5
        case .serious: return 0.8
        case .critical: return 1.0
        @unknown default: return 0.0
        }
    }

    var color: Color {
        switch self {
        case .nominal: return .green
        case .fair: return .yellow
        case .serious: return .orange
        case .critical: return .red
        @unknown default: return .gray
        }
    }

    var iconName: String {
        switch self {
        case .nominal: return "thermometer.low"
        case .fair: return "thermometer.medium"
        case .serious: return "thermometer.high"
        case .critical: return "flame.fill"
        @unknown default: return "thermometer"
        }
    }
}

@MainActor
final class SystemMonitor: ObservableObject {
    @Published var thermalState: ProcessInfo.ThermalState = ProcessInfo.processInfo.thermalState
    @Published var isLowPowerMode: Bool = ProcessInfo.processInfo.isLowPowerModeEnabled
    @Published var batteryLevel: Float = -1
    @Published var batteryState: UIDevice.BatteryState = .unknown
    @Published var storageTotalBytes: Int64 = 0
    @Published var storageAvailableBytes: Int64 = 0
    @Published var uptimeSeconds: TimeInterval = 0
    @Published var lastUpdated: Date = Date()
    @Published var history: [ThermalLogEntry] = []
    @Published var notificationsEnabled: Bool = false
    @Published var notificationStatusText: String = "Belum diaktifkan"

    private let historyKey = "thermal_history_v1"
    private let notifPrefKey = "thermal_notif_enabled_v1"
    private var timer: Timer?
    private var observers: [NSObjectProtocol] = []
    private var lastNotificationSent: Date?

    let cpuCores: Int = ProcessInfo.processInfo.processorCount
    let totalRAMBytes: UInt64 = ProcessInfo.processInfo.physicalMemory
    let iosVersion: String = UIDevice.current.systemVersion
    let deviceModel: String = UIDevice.current.model

    var batteryPercent: Int? {
        guard batteryLevel >= 0 else { return nil }
        return Int((batteryLevel * 100).rounded())
    }

    var isChargingOrFull: Bool {
        batteryState == .charging || batteryState == .full
    }

    var batteryStateText: String {
        switch batteryState {
        case .unplugged: return "Tidak Mengisi"
        case .charging: return "Sedang Mengisi"
        case .full: return "Penuh"
        case .unknown: return "Tidak Diketahui"
        @unknown default: return "Tidak Diketahui"
        }
    }

    var batteryIconName: String {
        if isChargingOrFull {
            return "battery.100.bolt"
        }
        guard let pct = batteryPercent else { return "battery.50" }
        switch pct {
        case 85...100: return "battery.100"
        case 60..<85: return "battery.75"
        case 35..<60: return "battery.50"
        case 15..<35: return "battery.25"
        default: return "battery.0"
        }
    }

    var storageUsedBytes: Int64 {
        max(0, storageTotalBytes - storageAvailableBytes)
    }

    var storageUsedRatio: Double {
        guard storageTotalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(storageUsedBytes) / Double(storageTotalBytes)))
    }

    var storageFreePercent: Double {
        guard storageTotalBytes > 0 else { return 0 }
        return max(0.0, min(100.0, (Double(storageAvailableBytes) / Double(storageTotalBytes)) * 100.0))
    }

    var isStorageLow: Bool {
        storageTotalBytes > 0 && storageFreePercent < 15.0
    }

    var formattedStorageUsed: String {
        ByteCountFormatter.string(fromByteCount: storageUsedBytes, countStyle: .decimal)
    }

    var formattedStorageAvailable: String {
        ByteCountFormatter.string(fromByteCount: storageAvailableBytes, countStyle: .decimal)
    }

    var formattedStorageTotal: String {
        ByteCountFormatter.string(fromByteCount: storageTotalBytes, countStyle: .decimal)
    }

    var formattedRAM: String {
        ByteCountFormatter.string(fromByteCount: Int64(totalRAMBytes), countStyle: .memory)
    }

    var formattedUptime: String {
        let totalMinutes = Int(uptimeSeconds) / 60
        let days = totalMinutes / (60 * 24)
        let hours = (totalMinutes % (60 * 24)) / 60
        let minutes = totalMinutes % 60
        if days > 0 {
            return "\(days)h \(hours)j \(minutes)m"
        } else if hours > 0 {
            return "\(hours)j \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }

    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        notificationsEnabled = UserDefaults.standard.bool(forKey: notifPrefKey)
        loadHistory()
        refresh(recordIfChanged: false)
        if history.isEmpty {
            appendLog(state: thermalState)
        }
        checkNotificationStatus()
    }

    func startMonitoring() {
        registerObserversIfNeeded()
        startTimerIfNeeded()
        refresh(recordIfChanged: true)
        checkNotificationStatus()
    }

    func pauseTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func startTimerIfNeeded() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refresh(recordIfChanged: true)
            }
        }
    }

    private func registerObserversIfNeeded() {
        guard observers.isEmpty else { return }
        let center = NotificationCenter.default

        let names: [Notification.Name] = [
            ProcessInfo.thermalStateDidChangeNotification,
            NSNotification.Name.NSProcessInfoPowerStateDidChange,
            UIDevice.batteryLevelDidChangeNotification,
            UIDevice.batteryStateDidChangeNotification
        ]

        for name in names {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refresh(recordIfChanged: true)
                }
            }
            observers.append(token)
        }
    }

    func refresh(recordIfChanged: Bool = true) {
        let newThermal = ProcessInfo.processInfo.thermalState
        let thermalChanged = (newThermal != thermalState)

        thermalState = newThermal
        isLowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        batteryLevel = UIDevice.current.batteryLevel
        batteryState = UIDevice.current.batteryState
        uptimeSeconds = ProcessInfo.processInfo.systemUptime
        readStorage()
        lastUpdated = Date()

        if recordIfChanged && thermalChanged {
            appendLog(state: newThermal)
            if newThermal == .serious || newThermal == .critical {
                maybeSendThermalNotification(for: newThermal)
            }
        }
    }

    private func readStorage() {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        do {
            let values = try url.resourceValues(forKeys: [
                .volumeTotalCapacityKey,
                .volumeAvailableCapacityForImportantUsageKey,
                .volumeAvailableCapacityKey
            ])
            if let total = values.volumeTotalCapacity {
                storageTotalBytes = Int64(total)
            }
            if let important = values.volumeAvailableCapacityForImportantUsage {
                storageAvailableBytes = important
            } else if let basic = values.volumeAvailableCapacity {
                storageAvailableBytes = Int64(basic)
            }
        } catch {
            // Biarkan nilai sebelumnya jika gagal membaca kapasitas volume
        }
    }

    private func appendLog(state: ProcessInfo.ThermalState) {
        let entry = ThermalLogEntry(
            id: UUID(),
            timestamp: Date(),
            stateRaw: state.rawValue,
            batteryPercent: batteryPercent ?? -1,
            isCharging: isChargingOrFull,
            isLowPowerMode: isLowPowerMode
        )
        history.insert(entry, at: 0)
        if history.count > 50 {
            history = Array(history.prefix(50))
        }
        saveHistory()
    }

    func clearHistory() {
        history.removeAll()
        appendLog(state: thermalState)
    }

    private func saveHistory() {
        if let encoded = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(encoded, forKey: historyKey)
        }
    }

    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: historyKey),
              let decoded = try? JSONDecoder().decode([ThermalLogEntry].self, from: data) else {
            return
        }
        history = decoded
    }

    func checkNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                switch settings.authorizationStatus {
                case .authorized, .provisional, .ephemeral:
                    self.notificationStatusText = self.notificationsEnabled ? "Aktif" : "Diizinkan (nonaktif)"
                case .denied:
                    self.notificationsEnabled = false
                    UserDefaults.standard.set(false, forKey: self.notifPrefKey)
                    self.notificationStatusText = "Ditolak di Pengaturan iOS"
                case .notDetermined:
                    self.notificationStatusText = "Belum diizinkan"
                @unknown default:
                    self.notificationStatusText = "Tidak diketahui"
                }
            }
        }
    }

    func setNotificationsEnabled(_ enabled: Bool) {
        if !enabled {
            notificationsEnabled = false
            UserDefaults.standard.set(false, forKey: notifPrefKey)
            checkNotificationStatus()
            return
        }

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                self.notificationsEnabled = granted
                UserDefaults.standard.set(granted, forKey: self.notifPrefKey)
                self.checkNotificationStatus()
            }
        }
    }

    private func maybeSendThermalNotification(for state: ProcessInfo.ThermalState) {
        guard notificationsEnabled else { return }
        if let last = lastNotificationSent, Date().timeIntervalSince(last) < 300 {
            return
        }
        lastNotificationSent = Date()

        let content = UNMutableNotificationContent()
        content.title = "Peringatan Suhu iPhone: \(state.titleID)"
        content.body = state.adviceID
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: "thermal-alert-\(UUID().uuidString)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Uji Notifikasi Thermal Monitor"
        content.body = "Status saat ini: \(thermalState.titleID) (\(thermalState.systemTag)). Notifikasi peringatan berfungsi."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        let request = UNNotificationRequest(identifier: "thermal-test", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
