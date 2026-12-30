import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var monitor: ThermalMonitor

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    statusCard
                    metricsGrid
                    thermalHistory
                    guidanceCard
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Thermal Monitor")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        monitor.refresh()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Refresh status")
                }
            }
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SYSTEM STATUS")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    Text(monitor.thermalState.title)
                        .font(.largeTitle.bold())
                }
                Spacer()
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.15))
                        .frame(width: 76, height: 76)
                    Image(systemName: statusIcon)
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(statusColor)
                }
            }

            Text(monitor.thermalState.detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                ForEach(1...4, id: \.self) { level in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(level <= monitor.thermalState.score ? statusColor : Color(.tertiarySystemFill))
                        .frame(height: 6)
                }
            }
        }
        .padding(20)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 12, y: 5)
    }

    private var metricsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            MetricCard(
                icon: "battery.100",
                iconColor: batteryColor,
                title: "Battery",
                value: monitor.batteryLevel >= 0 ? "\(monitor.batteryLevel)%": "Unknown",
                detail: batteryDetail
            )

            MetricCard(
                icon: "bolt.fill",
                iconColor: .blue,
                title: "Power",
                value: powerTitle,
                detail: powerDetail
            )
        }
    }

    private var thermalHistory: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Thermal History")
                    .font(.headline)
                Spacer()
                Text("Last \(monitor.samples.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if monitor.samples.isEmpty {
                Text("Collecting samples...")
                    .frame(height: 120)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(.secondary)
            } else {
                HistoryChart(samples: monitor.samples)
                    .frame(height: 140)
            }
        }
        .padding(16)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var guidanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Cooling guidance", systemImage: "info.circle.fill")
                .font(.headline)
                .foregroundStyle(.blue)

            Text(monitor.thermalState.score <= 1
                 ? "Keep the device in a ventilated area and avoid covering it while charging."
                 : "Pause gaming, video recording, navigation, or charging until the device cools.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var statusColor: Color {
        switch monitor.thermalState {
        case .nominal: .green
        case .fair: .yellow
        case .serious: .orange
        case .critical: .red
        @unknown default: .gray
        }
    }

    private var statusIcon: String {
        switch monitor.thermalState {
        case .nominal: "checkmark"
        case .fair: "thermometer.medium"
        case .serious: "thermometer.high"
        case .critical: "exclamationmark"
        @unknown default: "questionmark"
        }
    }

    private var batteryColor: Color {
        if monitor.batteryLevel <= 20 { return .red }
        if monitor.batteryLevel <= 40 { return .orange }
        return .green
    }

    private var batteryDetail: String {
        switch monitor.batteryState {
        case .charging: "Charging"
        case .full: "Fully charged"
        case .unplugged: "On battery"
        case .unknown: "State unknown"
        @unknown default: "State unknown"
        }
    }

    private var powerTitle: String {
        switch monitor.batteryState {
        case .charging, .full: "Connected"
        default: "Battery"
        }
    }

    private var powerDetail: String {
        switch monitor.batteryState {
        case .charging: "Power source active"
        case .full: "No charging needed"
        default: "Optimizing usage"
        }
    }
}

private struct MetricCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(iconColor)
                .frame(width: 38, height: 38)
                .background(iconColor.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            Text(title)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.bold())
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
        .padding(16)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct HistoryChart: View {
    let samples: [ThermalSample]

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let step = samples.count > 1 ? width / CGFloat(samples.count - 1) : width

            ZStack(alignment: .bottomLeading) {
                VStack(spacing: 0) {
                    ForEach(0..<4) { _ in
                        Rectangle()
                            .fill(Color(.tertiarySystemFill))
                            .frame(height: 1)
                        Spacer()
                    }
                }

                if samples.count > 1 {
                    Path { path in
                        for (index, sample) in samples.enumerated() {
                            let x = CGFloat(index) * step
                            let y = height - (CGFloat(sample.thermalScore) / 4 * height)
                            if index == 0 {
                                path.move(to: CGPoint(x: x, y: y))
                            } else {
                                path.addLine(to: CGPoint(x: x, y: y))
                            }
                        }
                    }
                    .stroke(
                        LinearGradient(
                            colors: [.green, .yellow, .orange, .red],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
                    )
                }

                ForEach(Array(samples.enumerated()), id: \.element.id) { index, sample in
                    let x = CGFloat(index) * step
                    let y = height - (CGFloat(sample.thermalScore) / 4 * height)
                    Circle()
                        .fill(chartColor(for: sample.thermalScore))
                        .frame(width: 7, height: 7)
                        .position(x: x, y: y)
                }
            }
        }
    }

    private func chartColor(for score: Int) -> Color {
        switch score {
        case 1: .green
        case 2: .yellow
        case 3: .orange
        case 4: .red
        default: .gray
        }
    }
}
