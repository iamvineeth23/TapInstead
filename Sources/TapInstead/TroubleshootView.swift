import SwiftUI

struct TroubleshootingReport {
    let trusted: Bool
    let enabled: Bool
    let connected: Bool?
    let dragTapValid: Bool

    var checks: [(name: String, status: String, passed: Bool?)] {
        let device = trusted ? connected : nil
        let drag = device == nil ? nil : dragTapValid
        return [
            ("Accessibility permission", trusted ? "Granted" : "Not granted", trusted),
            ("External multitouch device", device.map { $0 ? "Connected" : "Not detected" } ?? "Not checked", device),
            ("TapInstead", enabled ? "Enabled" : "Disabled", enabled),
            ("Drag event tap", drag.map { $0 ? "Available" : "Unavailable" } ?? "Not checked", drag)
        ]
    }

    var guidance: String {
        if !trusted { return "Allow TapInstead in Accessibility, then run the checks again." }
        if connected == nil { return "Waiting for input monitoring to start. Run the checks again in a moment." }
        if !enabled { return "Choose Enable TapInstead in the menu bar to turn gestures on." }
        if connected == false { return "Connect your Magic Mouse in Bluetooth settings, then run the checks again." }
        if !dragTapValid { return "Dragging is unavailable. Quit and reopen TapInstead to retry." }
        return "All checks passed."
    }
}

struct TroubleshootView: View {
    let report: TroubleshootingReport
    let rerun: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(report.checks, id: \.name) { check in
                HStack {
                    Text(check.name)
                    Spacer()
                    Text(check.status)
                    Image(systemName: check.passed == nil ? "minus.circle" :
                            (check.passed == true ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"))
                        .foregroundColor(check.passed == nil ? .secondary : (check.passed == true ? .green : .orange))
                        .accessibilityHidden(true)
                }
            }
            Divider()
            Text(report.guidance).fixedSize(horizontal: false, vertical: true)
            HStack {
                if !report.trusted {
                    Button("Open System Settings") {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                    }
                }
                Spacer()
                Button("Check again", action: rerun).keyboardShortcut(.defaultAction)
                Button("Close", action: close).keyboardShortcut(.cancelAction)
            }
        }
        .padding(22)
        .frame(width: 440)
    }
}
