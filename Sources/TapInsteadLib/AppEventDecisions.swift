import ApplicationServices
import Carbon.HIToolbox

enum QuickLookDecision {
    static func key(frontmostBundleID: String?, panelFocused: () -> Bool, editingText: () -> Bool) -> CGKeyCode? {
        guard frontmostBundleID == "com.apple.finder" else { return nil }
        if panelFocused() { return CGKeyCode(kVK_Escape) }
        return editingText() ? nil : CGKeyCode(kVK_Space)
    }

    static func blocksPreview(focusStatus: AXError, role: String?) -> Bool {
        if focusStatus == .noValue { return false }
        guard focusStatus == .success, let role = role else { return true }
        return [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(role)
    }
}

enum DragEventDecision {
    case passThrough, release, transform

    init(type: CGEventType, buttonDown: Bool, synthetic: Bool) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            self = .release
        } else if !buttonDown || synthetic {
            self = .passThrough
        } else {
            self = type == .mouseMoved ? .transform : .release
        }
    }

    static func transformMovement(_ event: CGEvent) {
        event.type = .leftMouseDragged
        event.setIntegerValueField(.mouseEventButtonNumber, value: Int64(CGMouseButton.left.rawValue))
        event.setIntegerValueField(.mouseEventClickState, value: 1)
        event.setDoubleValueField(.mouseEventPressure, value: 1)
    }
}
