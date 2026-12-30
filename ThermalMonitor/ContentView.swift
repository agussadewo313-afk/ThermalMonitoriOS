import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject private var monitor: SystemMonitor
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            MonitorView()
                .tabItem {
                    Label("Monitor", systemImage: "thermometer.medium")
                }

            DiagnostikView()
                .tabItem {
                    Label("Diagnostik", systemImage: "list.bullet.clipboard")
                }

            RiwayatView()
                .tabItem {
                    Label("Riwayat", systemImage: "clock")
                }
        }
        .onAppear {
            monitor.startMonitoring()
        }
        .onChange(of: scenePhase) { newPhase in
            switch newPhase {
            case .active:
                monitor.startMonitoring()
            case .background, .inactive:
                monitor.pauseTimer()
            @unknown default:
                break
            }
        }
    }
}

// MARK: - Tab 1: Monitor
struct MonitorView: View {
    @EnvironmentObject private var monitor: SystemMonitor

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ThermalHeroCard(state: monitor.thermalState, isLowPowerMode: monitor.isLowPowerMode)

                    if monitor.isStorageLow {
                        AlertBanner(
                            icon: "exclamationmark.triangle.fill",
                            tint: .orange,
                            title: "Penyimpanan Hampir Penuh",
                            message: String(
                                format: "Sisa ruang tinggal %.1f%% (%@). Sisakan minimal 10–15%% agar iOS tidak patah-patah saat swipe.",
                                monitor.storageFreePercent,
                                monitor.formattedStorageAvailable
                            )
                        )
                    }

                    HStack(spacing: 12) {
                        BatteryCard()
                        StorageCard()
                    }

                    SystemInfoCard()

                    TransparencyNoteCard()
                }
                .padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Thermal Monitor")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        monitor.refresh(recordIfChanged: true)
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Perbarui data")
                }
            }
        }
    }
}

private struct ThermalHeroCard: View {
    let state: ProcessInfo.ThermalState
    let isLowPowerMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("STATUS PANAS SISTEM")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                    Text(state.titleID)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                    Text("API: ProcessInfo.thermalState = \(state.systemTag)")
                        .font(.caption2.monospaced())
                        .foregroundColor(.secondary)
                }
                Spacer()
                ZStack {
                    Circle()
                        .fill(state.color.opacity(0.18))
                        .frame(width: 58, height: 58)
                    Image(systemName: state.iconName)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(state.color)
                }
            }

            ProgressView(value: state.gaugeValue, total: 1.0)
                .tint(state.color)
                .scaleEffect(x: 1, y: 1.8, anchor: .center)

            Text(state.summaryID)
                .font(.subheadline)
                .foregroundColor(.primary)

            HStack(spacing: 8) {
                Image(systemName: "lightbulb.fill")
                    .foregroundColor(state.color)
                    .font(.caption)
                Text(state.adviceID)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if isLowPowerMode {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.circle.fill")
                        .foregroundColor(.yellow)
                    Text("Low Power Mode aktif (membantu menahan beban CPU)")
                        .font(.caption.weight(.medium))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.yellow.opacity(0.16))
                .cornerRadius(8)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(state.color.opacity(0.35), lineWidth: 1.2)
        )
    }
}

private struct BatteryCard: View {
    @EnvironmentObject private var monitor: SystemMonitor

    private var tint: Color {
        if monitor.isChargingOrFull { return .green }
        guard let pct = monitor.batteryPercent else { return .gray }
        if pct <= 20 { return .red }
        if pct <= 40 { return .orange }
        return .green
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: monitor.batteryIconName)
                    .foregroundColor(tint)
                Text("Baterai")
                    .font(.subheadline.weight(.semibold))
            }

            if let pct = monitor.batteryPercent {
                Text("\(pct)%")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                ProgressView(value: Double(pct), total: 100.0)
                    .tint(tint)
            } else {
                Text("—")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                ProgressView(value: 0, total: 100.0)
                    .tint(.gray)
            }

            Text(monitor.batteryStateText)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(14)
    }
}

private struct StorageCard: View {
    @EnvironmentObject private var monitor: SystemMonitor

    private var tint: Color {
        if monitor.storageFreePercent < 10 { return .red }
        if monitor.storageFreePercent < 15 { return .orange }
        return .blue
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "internaldrive")
                    .foregroundColor(tint)
                Text("Storage")
                    .font(.subheadline.weight(.semibold))
            }

            Text(monitor.formattedStorageAvailable)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            ProgressView(value: monitor.storageUsedRatio, total: 1.0)
                .tint(tint)

            Text(String(format: "Kosong %.1f%% dari %@", monitor.storageFreePercent, monitor.formattedStorageTotal))
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(14)
    }
}

private struct SystemInfoCard: View {
    @EnvironmentObject private var monitor: SystemMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Info Perangkat")
                .font(.subheadline.weight(.semibold))

            InfoRow(icon: "clock", label: "Uptime Sejak Restart", value: monitor.formattedUptime)
            Divider()
            InfoRow(icon: "cpu", label: "Inti Prosesor", value: "\(monitor.cpuCores) core")
            Divider()
            InfoRow(icon: "memorychip", label: "RAM Fisik", value: monitor.formattedRAM)
            Divider()
            InfoRow(icon: "iphone", label: "Sistem", value: "\(monitor.deviceModel) • iOS \(monitor.iosVersion)")
            Divider()
            InfoRow(
                icon: "arrow.triangle.2.circlepath",
                label: "Pembaruan Terakhir",
                value: monitor.lastUpdated.formatted(date: .omitted, time: .standard)
            )
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(14)
    }
}

private struct InfoRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .frame(width: 20)
                .foregroundColor(.accentColor)
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
        }
    }
}

private struct AlertBanner: View {
    let icon: String
    let tint: Color
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(tint)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(message)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.12))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(tint.opacity(0.3), lineWidth: 1)
        )
    }
}

private struct TransparencyNoteCard: View {
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle")
                .foregroundColor(.secondary)
            Text("Catatan iOS Sandbox: Aplikasi pihak ketiga tidak diizinkan membaca suhu sensor °C secara pasti, menutup paksa aplikasi lain, atau membersihkan RAM global. Semua angka di sini diambil langsung dari API resmi Apple dan otomatis dijeda saat aplikasi berada di latar belakang agar tidak menambah panas.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

// MARK: - Tab 2: Diagnostik & Checklist
struct CheckItem: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    var done: Bool = false
}

struct DiagnostikView: View {
    @State private var coolingSteps: [CheckItem] = [
        CheckItem(title: "Cabut charger & hentikan game/kamera", detail: "Pengisian cepat sambil beban berat adalah pemicu panas tercepat."),
        CheckItem(title: "Lepas casing tebal", detail: "Membantu panas bodi keluar ke udara sekitar."),
        CheckItem(title: "Aktifkan Low Power Mode", detail: "Settings → Battery → Low Power Mode untuk menahan beban CPU sementara."),
        CheckItem(title: "Diamkan di tempat teduh 5–10 menit", detail: "Jangan masukkan ke kulkas atau ditempel es batu (risiko embun air/kondensasi).")
    ]

    @State private var idleSteps: [CheckItem] = [
        CheckItem(title: "Cek aplikasi pemakan baterai latar belakang", detail: "Settings → Battery → lihat grafik 'Battery Activity' & aplikasi dengan jam 'Background' tinggi."),
        CheckItem(title: "Matikan Background App Refresh", detail: "Settings → General → Background App Refresh → Off atau khusus Wi-Fi."),
        CheckItem(title: "Batasi Location Services", detail: "Ubah aplikasi yang tidak penting dari 'Always' ke 'While Using the App'."),
        CheckItem(title: "Cek sinkronisasi iCloud & kualitas sinyal", detail: "Sinyal seluler 1 bar memaksa modem bekerja ekstra panas; gunakan Wi-Fi jika stabil."),
        CheckItem(title: "Force Restart jika tetap macet", detail: "Vol Atas → Vol Bawah → tahan Power hingga logo Apple muncul.")
    ]

    @State private var storageSteps: [CheckItem] = [
        CheckItem(title: "Sisakan minimal 10–15% ruang kosong", detail: "iOS butuh ruang lega untuk file cache & swap agar tidak patah-patah saat swipe."),
        CheckItem(title: "Aktifkan Offload Unused Apps", detail: "Settings → General → iPhone Storage → aktifkan Offload Unused Apps (data tetap aman)."),
        CheckItem(title: "Hapus video 4K/duplikat & bersihkan cache chat", detail: "Cek WhatsApp/Telegram → Storage and Data → Manage Storage."),
        CheckItem(title: "Periksa Battery Health (< 80%)", detail: "Settings → Battery → Battery Health & Charging. Baterai aus lebih sering memicu panas & throttling.")
    ]

    var body: some View {
        NavigationStack {
            List {
                Section("Langkah Pendinginan Cepat") {
                    ForEach($coolingSteps) { $item in
                        ChecklistRow(item: $item)
                    }
                }

                Section("Diagnosa Panas Saat Tidak Dipakai") {
                    ForEach($idleSteps) { $item in
                        ChecklistRow(item: $item)
                    }
                }

                Section("Checklist Baterai & Storage Penuh") {
                    ForEach($storageSteps) { $item in
                        ChecklistRow(item: $item)
                    }
                }

                Section {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Buka Pengaturan Aplikasi Ini", systemImage: "gear")
                    }
                }
            }
            .navigationTitle("Diagnostik")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Reset Cek") {
                        resetAll()
                    }
                }
            }
        }
    }

    private func resetAll() {
        for i in coolingSteps.indices { coolingSteps[i].done = false }
        for i in idleSteps.indices { idleSteps[i].done = false }
        for i in storageSteps.indices { storageSteps[i].done = false }
    }
}

private struct ChecklistRow: View {
    @Binding var item: CheckItem

    var body: some View {
        Button {
            item.done.toggle()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(item.done ? .green : .secondary)
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(item.done ? .secondary : .primary)
                        .strikethrough(item.done)
                    Text(item.detail)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Tab 3: Riwayat & Notifikasi
struct RiwayatView: View {
    @EnvironmentObject private var monitor: SystemMonitor
    @State private var confirmClear = false

    var body: some View {
        NavigationStack {
            List {
                Section("Notifikasi Peringatan Panas") {
                    Toggle(
                        "Peringatkan saat Panas / Sangat Panas",
                        isOn: Binding(
                            get: { monitor.notificationsEnabled },
                            set: { monitor.setNotificationsEnabled($0) }
                        )
                    )

                    HStack {
                        Text("Status Izin")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(monitor.notificationStatusText)
                            .font(.subheadline)
                    }

                    Button {
                        monitor.sendTestNotification()
                    } label: {
                        Label("Kirim Uji Notifikasi (2 detik)", systemImage: "bell.badge.fill")
                    }
                    .disabled(!monitor.notificationsEnabled)
                }

                Section {
                    if monitor.history.isEmpty {
                        Text("Belum ada catatan perubahan suhu.")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(monitor.history) { entry in
                            HStack(spacing: 12) {
                                Image(systemName: entry.thermalState.iconName)
                                    .foregroundColor(entry.thermalState.color)
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(entry.thermalState.titleID) (\(entry.thermalState.systemTag))")
                                        .font(.subheadline.weight(.medium))
                                    Text(entry.timestamp.formatted(date: .abbreviated, time: .standard))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(entry.batteryPercent >= 0 ? "\(entry.batteryPercent)%" : "—")
                                        .font(.caption.weight(.semibold))
                                    if entry.isCharging {
                                        Text("Mengisi")
                                            .font(.caption2)
                                            .foregroundColor(.green)
                                    } else if entry.isLowPowerMode {
                                        Text("LPM")
                                            .font(.caption2)
                                            .foregroundColor(.yellow)
                                    }
                                }
                            }
                        }
                    }
                } header: {
                    Text("Catatan Perubahan Suhu (maks. 50)")
                } footer: {
                    Text("Riwayat dicatat setiap kali aplikasi aktif atau menerima notifikasi perubahan suhu sistem dari iOS.")
                }
            }
            .navigationTitle("Riwayat")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(role: .destructive) {
                        confirmClear = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .accessibilityLabel("Bersihkan riwayat")
                }
            }
            .confirmationDialog(
                "Hapus semua riwayat suhu?",
                isPresented: $confirmClear,
                titleVisibility: .visible
            ) {
                Button("Hapus Riwayat", role: .destructive) {
                    monitor.clearHistory()
                }
                Button("Batal", role: .cancel) {}
            }
        }
    }
}
