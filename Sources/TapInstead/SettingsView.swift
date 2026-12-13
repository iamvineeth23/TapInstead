import SwiftUI

struct SettingsView: View {
    @ObservedObject var app: AppDelegate

    @State private var showDragHelp = false

    private var twoFingerRightClick: Bool { app.twoFingerAction == .rightClick }

    private var actionDescription: String {
        switch app.twoFingerAction {
        case .off: return "Two-finger taps do nothing. Scrolling still works."
        case .rightClick: return "Tap with two fingers to open the shortcut menu."
        case .quickLook: return "Tap with two fingers to preview selected files in Finder. Tap again to close."
        }
    }

    private var zoneEnabled: Bool { !twoFingerRightClick || app.keepRightClickZone }

    // The detector stores the left edge, while the slider shows the width on the right.
    private var zoneWidth: Binding<Double> {
        Binding(get: { (Double(1 - app.threshold) * 100).rounded() },
                set: {
                    let threshold = Float(100 - $0.rounded()) / 100
                    if threshold != app.threshold { app.threshold = threshold }
                })
    }

    var body: some View {
        VStack(spacing: 13) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("TapInstead Settings").font(.system(size: 26, weight: .bold))
                    Text("Customize taps and gestures on your Magic Mouse.")
                        .foregroundColor(.secondary)
                }
                Spacer()
                MouseHeader()
            }
            .padding(.horizontal, 10)

            card("Tap to Click", "Tap the mouse surface to click without pressing down.") {
                switchRow("Enable tap to click", $app.isEnabled)
                switchRow("Double-tap to drag", $app.dragEnabled, showInfo: true)
            }

            card("Right Click", "Choose how to right-click on your Magic Mouse.") {
                HStack(spacing: 32) {
                    VStack(alignment: .leading, spacing: 8) {
                        Picker("Right-click gesture", selection: Binding(
                            get: { twoFingerRightClick },
                            set: { app.twoFingerAction = $0 ? .rightClick : .quickLook }
                        )) {
                            Text("Two-finger tap").tag(true)
                            Text("Single tap on the right side").tag(false)
                        }
                        .labelsHidden()
                        .pickerStyle(RadioGroupPickerStyle())
                        ZStack(alignment: .leading) {
                            Toggle("Keep the one-finger right-click zone", isOn: $app.keepRightClickZone)
                                .toggleStyle(CheckboxToggleStyle())
                                .opacity(twoFingerRightClick ? 1 : 0)
                                .disabled(!twoFingerRightClick)
                                .accessibilityHidden(!twoFingerRightClick)
                            if !twoFingerRightClick {
                                Text("The blue area shows where a tap will right-click.")
                                    .font(.callout).foregroundColor(.secondary)
                            }
                        }
                        .padding(.leading, 22)
                        zoneControls
                    }
                    MouseSurface(boundary: zoneEnabled ? CGFloat(app.threshold) : nil)
                        .frame(width: 70, height: 110)
                        .padding(.horizontal, 24)
                }
            }

            card("Two-Finger Tap Action", "Choose what happens when you tap with two fingers.") {
                VStack(spacing: 7) {
                    Picker("Two-finger tap action", selection: $app.twoFingerAction) {
                        Text("Off").tag(TwoFingerAction.off)
                        Text("Right Click").tag(TwoFingerAction.rightClick)
                        Text("Quick Look in Finder").tag(TwoFingerAction.quickLook)
                    }
                    .labelsHidden()
                    .pickerStyle(SegmentedPickerStyle())
                    .frame(maxWidth: .infinity)
                    Text(actionDescription)
                        .font(.callout)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 40)
            }

            Button("Reset to default", action: app.resetSettings)
                .help("Restore all TapInstead settings, including tap to click and double-tap to drag.")
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding([.horizontal, .bottom], 20)
        .padding(.top, 4)
        .frame(width: 700)
        .fixedSize(horizontal: false, vertical: true)
        .accentColor(.blue)
        .preferredColorScheme(.dark)
    }

    private var zoneControls: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Right-click surface area").fontWeight(.medium)
            HStack {
                Slider(value: zoneWidth, in: 5...90) {
                    Text("Right-click surface area")
                }
                .labelsHidden()
                .accessibilityValue(Text("\(Int(zoneWidth.wrappedValue.rounded()))%"))
                Text("\(Int(zoneWidth.wrappedValue.rounded()))%")
                    .frame(width: 50, height: 22)
                    .background(Capsule().fill(Color.white.opacity(0.10)))
                    .overlay(Capsule().stroke(Color.white.opacity(0.18)))
            }
        }
        .padding(.leading, 12)
        .overlay(Rectangle().fill(Color.white.opacity(0.25)).frame(width: 1), alignment: .leading)
        .padding(.leading, 22)
        .disabled(!zoneEnabled)
        .opacity(zoneEnabled ? 1 : 0.45)
    }

    private func switchRow(_ title: String, _ value: Binding<Bool>, showInfo: Bool = false) -> some View {
        HStack {
            Text(title)
            if showInfo {
                Button(action: { showDragHelp.toggle() }) {
                    Image(systemName: "info.circle").foregroundColor(.secondary)
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel("How to double-tap to drag")
                .popover(isPresented: $showDragHelp) {
                    Text("Tap once, then quickly tap again and keep your finger on the mouse. Move the mouse to select text or drag a window. Lift your finger to release.")
                        .frame(width: 245)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding()
                }
            }
            Spacer()
            Toggle(title, isOn: value).labelsHidden().toggleStyle(SwitchToggleStyle(tint: .blue))
        }
    }

    private func card<Content: View>(_ title: String, _ detail: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 17, weight: .bold))
                Text(detail).foregroundColor(.secondary)
            }
            Divider()
            content()
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.25)))
    }
}

private struct MouseSurface: View {
    let boundary: CGFloat?

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let shell = RoundedRectangle(cornerRadius: size.width * 0.44, style: .continuous)
            ZStack {
                LinearGradient(gradient: Gradient(colors: [
                    Color(white: 0.79), .white, Color(red: 0.84, green: 0.87, blue: 0.94),
                    Color(white: 0.78), .white
                ]), startPoint: .topLeading, endPoint: .bottomTrailing)
                if let boundary = boundary {
                    let x = size.width * boundary
                    Color.blue.opacity(0.42).offset(x: x)
                    Path { path in
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                }
                shell.strokeBorder(Color.white.opacity(0.85), lineWidth: 1.5)
            }
            .clipShape(shell)
            .shadow(color: .black.opacity(0.65), radius: 5, y: 4)
        }
        .accessibilityHidden(true)
    }
}

private struct MouseHeader: View {
    private var shell: Path {
        Path { path in
            path.move(to: CGPoint(x: 14, y: 48))
            path.addCurve(to: CGPoint(x: 134, y: 13), control1: CGPoint(x: 32, y: 12),
                          control2: CGPoint(x: 98, y: -14))
            path.addCurve(to: CGPoint(x: 129, y: 21), control1: CGPoint(x: 139, y: 17),
                          control2: CGPoint(x: 135, y: 20))
            path.addCurve(to: CGPoint(x: 49, y: 64), control1: CGPoint(x: 94, y: 30),
                          control2: CGPoint(x: 78, y: 62))
            path.addCurve(to: CGPoint(x: 14, y: 48), control1: CGPoint(x: 32, y: 65),
                          control2: CGPoint(x: 8, y: 61))
        }
    }

    var body: some View {
        ZStack {
            shell.fill(Color(white: 0.55)).offset(y: 3)
                .shadow(color: .black, radius: 5, y: 4)
            shell.fill(LinearGradient(gradient: Gradient(colors: [
                Color(white: 0.78), .white, Color(red: 0.84, green: 0.87, blue: 0.94), .white
            ]), startPoint: UnitPoint(x: 0.38, y: 0), endPoint: UnitPoint(x: 0.61, y: 0.91)))
            shell.stroke(Color.white.opacity(0.8), lineWidth: 1)
            ForEach(0..<3) { index in
                Capsule().fill(Color.blue).frame(width: 4, height: 14)
                    .offset(y: -24)
                    .rotationEffect(.degrees(Double(index) * 31 - 74))
                    .offset(x: -37, y: 1)
            }
        }
        .frame(width: 140, height: 66)
        .accessibilityHidden(true)
    }
}
