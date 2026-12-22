.pragma library
// The cut: a straight edge that leans like "/", the same in the power menu,
// wallpaper picker, window switcher and dashboard. The bar's islands stay curved.
var lean = 0.32

// SVG path through [[x, y, radius], …] with softened corners
function path(pts) {
    let d = ""
    const n = pts.length
    for (let i = 0; i < n; i++) {
        const p = pts[i], a = pts[(i + n - 1) % n], b = pts[(i + 1) % n]
        const toA = Math.hypot(a[0] - p[0], a[1] - p[1]) || 1
        const toB = Math.hypot(b[0] - p[0], b[1] - p[1]) || 1
        const r = Math.min(p[2] || 0, toA / 2, toB / 2)
        const x1 = p[0] + (a[0] - p[0]) * r / toA, y1 = p[1] + (a[1] - p[1]) * r / toA
        const x2 = p[0] + (b[0] - p[0]) * r / toB, y2 = p[1] + (b[1] - p[1]) * r / toB
        d += (i ? "L" : "M") + x1.toFixed(2) + " " + y1.toFixed(2)
        if (r > 0) d += "Q" + p[0].toFixed(2) + " " + p[1].toFixed(2) + " " + x2.toFixed(2) + " " + y2.toFixed(2)
    }
    return d + "Z"
}

// a leaning slab, w × h, its box being the full extent of the shape
function slab(w, h, r, l) {
    const s = (l === undefined ? lean : l) * h
    if (s < 0) return path([[0, 0, r], [w + s, 0, r], [w, h, r], [-s, h, r]])
    return path([[s, 0, r], [w, 0, r], [w - s, h, r], [0, h, r]])
}
