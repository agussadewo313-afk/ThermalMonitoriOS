# ThermalMonitoriOS

A SwiftUI dashboard for monitoring iOS thermal-state changes and battery health indicators.

## Features

- Live process thermal-state monitoring
- Battery level and charging-state indicators
- Rolling thermal and battery history
- Temperature guidance and cooling recommendations
- Responsive, accessible SwiftUI interface

Apple does not provide a public API for raw hardware temperature on iOS. The app therefore reports the system `ProcessInfo.ThermalState`, which is the supported way to detect thermal-pressure conditions.

## Requirements

- iOS 16 or later
- Xcode 15 or later

Open `ThermalMonitoriOS.xcodeproj` in Xcode and run the `ThermalMonitoriOS` scheme.
