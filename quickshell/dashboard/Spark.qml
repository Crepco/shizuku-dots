import QtQuick
import "../" as Theme

// Smooth filled history line; new samples come in from the right.
Canvas {
    id: root
    property var values: []
    property int span: 60              // samples across the whole width
    property real peak: 100            // value at the upper edge
    property color line: Theme.Shizuku.peach
    property real thickness: 2
    property real fillAlpha: 0.38
    onValuesChanged: requestPaint()
    onLineChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d"), w = width, h = height
        ctx.reset()
        const n = values.length
        if (n < 2 || w <= 0 || h <= 0) return
        const step = w / (span - 1), off = span - n, pad = thickness + 1
        const X = i => (i + off) * step
        const Y = i => h - Math.min(1, Math.max(0, values[i] / peak)) * (h - pad) - 1
        const trace = () => {
            ctx.moveTo(X(0), Y(0))
            for (let i = 1; i < n; i++) {
                const mx = (X(i - 1) + X(i)) / 2
                ctx.bezierCurveTo(mx, Y(i - 1), mx, Y(i), X(i), Y(i))
            }
        }
        ctx.beginPath(); trace()
        ctx.lineTo(X(n - 1), h); ctx.lineTo(X(0), h); ctx.closePath()
        const g = ctx.createLinearGradient(0, 0, 0, h)
        g.addColorStop(0, Theme.Shizuku.alpha(line, fillAlpha))
        g.addColorStop(1, Theme.Shizuku.alpha(line, 0.02))
        ctx.fillStyle = g; ctx.fill()
        ctx.beginPath(); trace()
        ctx.strokeStyle = line; ctx.lineWidth = thickness; ctx.lineJoin = "round"; ctx.stroke()
    }
}
