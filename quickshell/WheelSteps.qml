import QtQuick

// Turns wheel events into whole steps. A mouse notch is 120 units at once; a
// touchpad sends dozens of tiny events per swipe, so those are added up and
// only count once they reach `unit`. Sideways scrolling counts as nothing.
//   WheelSteps { id: notch }                 one step per notch
//   WheelSteps { id: fine; unit: 24 }        five per notch (volume, 1% each)
//   onWheel: e => { const n = notch.take(e); if (n) … }
QtObject {
    property int unit: 120
    property real _acc: 0

    function take(e) {
        const dy = e.angleDelta.y
        if (dy === 0) return 0
        if (dy * _acc < 0) _acc = 0          // turned around: start over
        _acc += dy
        const n = Math.trunc(_acc / unit)
        _acc -= n * unit
        return n
    }
}
