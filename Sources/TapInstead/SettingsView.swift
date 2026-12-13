import SwiftUI

struct SettingsView: View {
    @ObservedObject var app: AppDelegate

    private var thresholds: [Float] {
        // Preserve custom thresholds set via defaults write.
        Set(Preferences.rightClickThresholdChoices + [app.threshold]).sorted()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Toggle("Enable TapInstead", isOn: $app.isEnabled)
                .font(.headline)
            Divider()
            Picker("Two-finger tap", selection: $app.twoFingerRightClick) {
                Text("Quick Look in Finder").tag(false)
                Text("Right-click").tag(true)
            }
            if app.twoFingerRightClick {
                Toggle("Keep the one-finger right-click zone", isOn: $app.keepRightClickZone)
            } else {
                Text("Tap with two fingers to preview a selected file.")
                    .foregroundColor(.secondary)
            }
            Picker("Right-click zone starts at", selection: $app.threshold) {
                ForEach(thresholds, id: \.self) { value in
                    Text("\(Int((value * 100).rounded()))% from the left").tag(value)
                }
            }
            .disabled(app.twoFingerRightClick && !app.keepRightClickZone)
            Divider()
            VStack(alignment: .leading, spacing: 5) {
                Toggle("Double-tap to drag", isOn: $app.dragEnabled)
                Text("Tap once, then touch again and move the mouse to select text or drag a window. Lift to release.")
                    .foregroundColor(.secondary)
                    .font(.callout)
                    .padding(.leading, 20)
            }
        }
        .toggleStyle(CheckboxToggleStyle())
        .padding(22)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}
