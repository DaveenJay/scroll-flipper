import CoreGraphics
// Builds events in memory; nothing is posted to the system.
func make(_ y: Int32, continuous: Bool) -> CGEvent {
    let e = CGEvent(scrollWheelEvent2Source: nil, units: continuous ? .pixel : .line, wheelCount: 2, wheel1: y, wheel2: 2, wheel3: 0)!
    e.setIntegerValueField(.scrollWheelEventIsContinuous, value: continuous ? 1 : 0)
    return e
}
func values(_ e: CGEvent) -> [Double] {
    [.scrollWheelEventDeltaAxis1, .scrollWheelEventPointDeltaAxis1, .scrollWheelEventFixedPtDeltaAxis1,
     .scrollWheelEventDeltaAxis2, .scrollWheelEventPointDeltaAxis2, .scrollWheelEventFixedPtDeltaAxis2].map { e.getDoubleValueField($0) }
}
for y: Int32 in [3, -3, 1, -1] {
    let wheel = make(y, continuous: false), w = values(wheel)
    precondition(w[0] != 0 && reverseIfMouseWheel(wheel))
    precondition(values(wheel) == [-w[0], -w[1], -w[2], w[3], w[4], w[5]], "wheel \(w) -> \(values(wheel))")
    let pad = make(y * 10, continuous: true), p = values(pad)
    precondition(p[1] != 0 && !reverseIfMouseWheel(pad) && values(pad) == p)
    print("wheel \(w) -> \(values(wheel)); trackpad unchanged \(p)")
}
print("PASS")
