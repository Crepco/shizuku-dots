.pragma library

// The inner edge of the frame as one SVG path. `box` is the opening the desktop
// shows through; every open panel is a bay that pushes the edge inwards:
//   bays.top / right / bottom / left = [{ a, b, d }]   from a to b along the edge, d deep
// Corners are rounded on both sides, so a panel flows out of the frame instead of
// sitting on it. A bay that reaches a corner takes the corner with it.
function hole(box, bays, R) {
    const w = box.x1 - box.x0, h = box.y1 - box.y0
    const sides = [
        { len: w, at: (s, d) => [box.x0 + s, box.y0 + d], list: norm(bays.top,    v => v - box.x0, false, w) },
        { len: h, at: (s, d) => [box.x1 - d, box.y0 + s], list: norm(bays.right,  v => v - box.y0, false, h) },
        { len: w, at: (s, d) => [box.x1 - s, box.y1 - d], list: norm(bays.bottom, v => box.x1 - v, true, w) },
        { len: h, at: (s, d) => [box.x0 + d, box.y1 - s], list: norm(bays.left,   v => box.y1 - v, true, h) }
    ]
    const pts = []
    sides.forEach((e, i) => {
        const before = sides[(i + 3) % 4], last = before.list[before.list.length - 1]
        const taken = last && last.s1 >= before.len       // the previous side's bay already turned this corner
        if (!taken) pts.push(e.at(0, e.list[0] && e.list[0].s0 <= 0 ? e.list[0].d : 0))
        for (const b of e.list) {
            if (b.s0 > 0) pts.push(e.at(b.s0, 0), e.at(b.s0, b.d))
            pts.push(e.at(Math.min(b.s1, e.len), b.d))
            if (b.s1 < e.len) pts.push(e.at(b.s1, 0))
        }
    })
    return round(pts, R)
}

function norm(list, map, flip, len) {
    return (list || []).filter(b => b.d > 0.6 && b.b - b.a > 1).map(b => {
        let s0 = map(flip ? b.b : b.a), s1 = map(flip ? b.a : b.b)
        if (s0 < 1) s0 = 0
        if (s1 > len - 1) s1 = len
        return { s0: s0, s1: s1, d: b.d }
    }).sort((p, q) => p.s0 - q.s0)
}

function round(p, R) {
    const n = p.length, f = v => v.toFixed(2)
    let out = ""
    for (let i = 0; i < n; i++) {
        const a = p[(i + n - 1) % n], v = p[i], b = p[(i + 1) % n]
        const la = Math.abs(v[0] - a[0]) + Math.abs(v[1] - a[1]), lb = Math.abs(b[0] - v[0]) + Math.abs(b[1] - v[1])
        const r = Math.max(0, Math.min(R, la / 2, lb / 2))
        if (la < 0.01 || lb < 0.01) { out += (i ? "L" : "M") + f(v[0]) + " " + f(v[1]); continue }
        const ux = (v[0] - a[0]) / la, uy = (v[1] - a[1]) / la, wx = (b[0] - v[0]) / lb, wy = (b[1] - v[1]) / lb
        out += (i ? "L" : "M") + f(v[0] - ux * r) + " " + f(v[1] - uy * r)
             + "A" + f(r) + " " + f(r) + " 0 0 " + (ux * wy - uy * wx > 0 ? 1 : 0) + " " + f(v[0] + wx * r) + " " + f(v[1] + wy * r)
    }
    return out + "Z"
}
