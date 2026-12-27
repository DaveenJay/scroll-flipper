import CoreGraphics

/// Flips the vertical direction of a scroll event if it came from a mouse wheel.
/// Wheels report discrete clicks; trackpads (and Magic Mouse) report continuous
/// scrolling, and those events are left untouched.
@discardableResult
func reverseIfMouseWheel(_ event: CGEvent) -> Bool {
    guard event.type == .scrollWheel,
          event.getIntegerValueField(.scrollWheelEventIsContinuous) == 0 else { return false }

    // Read everything first: setting the line delta makes macOS recompute the others.
    let lines = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
    let points = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)
    let fixed = event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
    event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: -lines)
    event.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: -points)
    event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: -fixed)
    return true
}
