// He comes close, licks the glass, and leaves. Seldom, and only after a poke. The boar himself is not under the GPL: see ARTWORK.md.
import { ramp } from './boar.js'

const face = new Image(); face.src = new URL('pictures/close.webp', import.meta.url)
export const ready = face.decode()

const mix = (a, b, u) => a + (b - a) * u, part = (t, a, b) => Math.min(1, Math.max(0, (t - a) / (b - a)))
const back = u => 1 + 2.4 * (u - 1) ** 3 + 1.4 * (u - 1) ** 2
const bow = (a, b, c, u) => (1 - u) * (1 - u) * a + 2 * u * (1 - u) * b + u * u * c

// In units of the head: the skull is 114 wide, its middle is 0, 0.
const MOUTH = [8, 47]
const tip = s => [bow(40, 142, 122, s), bow(104, 66, -84, s)]

// When: he comes, looks, puts out his tongue, licks, takes it back, looks once more, goes. The wet stays longer than he does.
const COME = [0, 0.42], OUT = [0.85, 1.05], LICK = [1.05, 1.95], BACK = [1.98, 2.16], GO = [2.85, 3.2], DRY = [3.3, 4.7]
export const gone = GO[1]

function tongue(c, to, width) {
  const [mx, my] = MOUTH, [x, y] = to, n = 26, left = [], right = [], middle = []
  // Out over the lip, and round to where the tip is.
  const a = [mx + 8, my + 34], b = [mix(mx, x, 0.72) + 10, mix(my, y, 0.45) + 26]
  const at = u => { const v = 1 - u; return [0, 1].map(i => v * v * v * MOUTH[i] + 3 * v * v * u * a[i] + 3 * v * u * u * b[i] + u * u * u * to[i]) }
  for (let i = 0; i <= n; i++) {
    const u = i / n, p = at(u), q = at(Math.min(1, u + 0.01)), o = at(Math.max(0, u - 0.01)), l = Math.hypot(q[0] - o[0], q[1] - o[1]) || 1
    const w = mix(11, width, ramp(u, 0, 0.9)), dx = -(q[1] - o[1]) / l * w, dy = (q[0] - o[0]) / l * w
    left.push([p[0] + dx, p[1] + dy]); right.unshift([p[0] - dx, p[1] - dy]); middle.push(p)
  }
  const shape = new Path2D(), [lx, ly] = left[n], px = lx - x, py = ly - y
  left.forEach(([a, b], i) => i ? shape.lineTo(a, b) : shape.moveTo(a, b))
  // Round at the tip, on from where the left side ends.
  for (let i = 1; i < 14; i++) { const v = i / 14 * Math.PI; shape.lineTo(x + px * Math.cos(v) + py * Math.sin(v) * 0.9, y + py * Math.cos(v) - px * Math.sin(v) * 0.9) }
  for (const [a, b] of right) shape.lineTo(a, b)
  shape.closePath()
  const g = c.createLinearGradient(mx, my, x, y)
  g.addColorStop(0, '#a83426'); g.addColorStop(0.3, '#e2604c'); g.addColorStop(1, '#ff9583')
  c.save(); c.shadowColor = 'rgb(60 10 20 / .45)'; c.shadowBlur = 18; c.shadowOffsetY = 10; c.fillStyle = g; c.fill(shape); c.restore()
  c.save(); c.clip(shape); c.lineCap = c.lineJoin = 'round'
  // Dark at the edge, a groove in the middle, wet on one side.
  c.strokeStyle = 'rgb(170 45 40 / .5)'; c.lineWidth = 6; c.filter = 'none'; c.stroke(shape)
  const line = (points, color, w) => { c.beginPath(); points.forEach(([a, b], i) => i ? c.lineTo(a, b) : c.moveTo(a, b)); c.strokeStyle = color; c.lineWidth = w; c.stroke() }
  line(middle.slice(3, -2), 'rgb(165 45 42 / .55)', 3.2)
  const shine = middle.map(([a, b], i) => [mix(a, left[i][0], 0.55), mix(b, left[i][1], 0.55)])
  line(shine.slice(12, -4), 'rgb(255 255 255 / .5)', 4); line(shine.slice(-3, -1), 'rgb(255 255 255 / .55)', 4)
  c.restore()
  c.strokeStyle = '#6d1d18'; c.lineWidth = 1.6; c.stroke(shape)
}

/** What is wet: a path as wide as the tongue, uneven at the edge, and drops that run down from it. */
function wet(trail, run) {
  const left = [], right = []
  trail.forEach(({ x, y, w }, i) => {
    const p = trail[Math.max(0, i - 1)], q = trail[Math.min(trail.length - 1, i + 1)], l = Math.hypot(q.x - p.x, q.y - p.y) || 1, end = Math.min(1, 0.55 + i / 5, 0.55 + (trail.length - 1 - i) / 5)
    const dx = -(q.y - p.y) / l * w * end, dy = (q.x - p.x) / l * w * end
    left.push(`${(x + dx * (1 + 0.08 * Math.sin(i * 1.7))).toFixed(1)} ${(y + dy * (1 + 0.08 * Math.sin(i * 1.7))).toFixed(1)}`)
    right.unshift(`${(x - dx * (1 + 0.1 * Math.sin(i * 1.3 + 2))).toFixed(1)} ${(y - dy * (1 + 0.1 * Math.sin(i * 1.3 + 2))).toFixed(1)}`)
  })
  let d = `M${left.concat(right).join('L')}Z`
  // Down from the right-hand side, where there is nothing in the way.
  for (const [at, far, wide] of [[0.22, 0.9, 0.1], [0.45, 1.9, 0.12], [0.62, 1.2, 0.08], [0.86, 2.6, 0.13]]) {
    const o = trail[Math.floor(at * (trail.length - 1))], r = o.w * wide, x = o.x + o.w * 0.72, h = o.w * (0.3 + far * run), n = r * 0.55
    if (run > 0) d += `M${x - r * 2} ${o.y}Q${x - n} ${o.y + r} ${x - n} ${o.y + r * 3}L${x - n} ${o.y + h}A${r} ${r} 0 1 0 ${x + n} ${o.y + h}L${x + n} ${o.y}Z`
  }
  return d
}

/** Runs once over the whole window, takes no clicks, and cleans up after itself. */
export function lick() {
  const box = document.createElement('div'), glass = document.createElement('div'), canvas = document.createElement('canvas'), c = canvas.getContext('2d')
  box.className = 'lick'; glass.className = 'glass'; box.setAttribute('aria-hidden', 'true'); box.append(glass, canvas); document.body.append(box)
  const w = innerWidth, h = innerHeight, dpr = Math.min(2, devicePixelRatio || 1), k = Math.min(w * 0.84, h * 0.86, 760) / 230, start = performance.now(), trail = []
  canvas.width = w * dpr; canvas.height = h * dpr
  let mark = LICK[0]
  const pose = t => {
    const come = back(part(t, ...COME)), go = part(t, ...GO) ** 2, there = come - go, s = ramp(t, ...LICK)
    // In the lower left corner, leaning in.
    const angle = mix(-0.9, 0.2, there) - 0.16 * s * (1 - ramp(t, BACK[0], BACK[1] + 0.2)), near = 1 + 0.05 * ramp(t, OUT[0], LICK[0]) - 0.05 * ramp(t, ...BACK)
    const x = mix(-150 * k, 74 * k, there), y = h + mix(150 * k, -80 * k, there) - 10 * k * s * (1 - ramp(t, ...BACK))
    const cos = Math.cos(angle) * k * near, sin = Math.sin(angle) * k * near
    const place = ([a, b]) => ({ x: x + cos * a - sin * b, y: y + sin * a + cos * b })
    const out = ramp(t, ...OUT) * (1 - ramp(t, ...BACK)), to = tip(s), end = [mix(MOUTH[0], to[0], out), mix(MOUTH[1] + 4, to[1], out)], wide = mix(8, 25, out)
    return { x, y, cos, sin, place, end, out, wide }
  }
  const frame = () => {
    const t = (performance.now() - start) / 1000
    if (t > DRY[1]) return box.remove()
    c.setTransform(dpr, 0, 0, dpr, 0, 0); c.clearRect(0, 0, w, h)
    const { x, y, cos, sin, end, out, wide } = pose(t)
    // By the clock and not by the frame, or a slow computer leaves corners in it.
    for (; mark < Math.min(t, LICK[1]); mark += 0.01) { const p = pose(mark), at = p.place(p.end), o = trail.at(-1); if (!o || Math.hypot(at.x - o.x, at.y - o.y) > 5) trail.push({ ...at, w: p.wide * k * 0.96 }) }
    const dry = 1 - part(t, ...DRY)
    if (trail.length > 2) {
      const d = wet(trail, ramp(t, LICK[1] - 0.2, DRY[1] - 0.5)), shape = new Path2D(d)
      glass.style.clipPath = `path('${d}')`; glass.style.opacity = dry; glass.style.visibility = 'visible'
      // One edge around all of it: what is drawn inside is taken out again.
      c.save(); c.globalAlpha = dry; c.lineCap = c.lineJoin = 'round'
      c.strokeStyle = 'rgb(255 255 255 / .5)'; c.lineWidth = 3; c.stroke(shape)
      c.globalAlpha = 1; c.globalCompositeOperation = 'destination-out'; c.fill(shape); c.globalCompositeOperation = 'source-over'
      c.globalAlpha = dry; c.fillStyle = 'rgb(255 255 255 / .13)'; c.fill(shape); c.clip(shape)
      const bright = (side, from, to, width, alpha) => { c.beginPath(); trail.slice(Math.floor(from * trail.length), Math.ceil(to * trail.length)).forEach((p, i) => c.lineTo(p.x + side * p.w + 2 * Math.sin(i * 0.9), p.y)); c.strokeStyle = `rgb(255 255 255 / ${alpha})`; c.lineWidth = width; c.stroke() }
      bright(-0.62, 0.12, 0.6, 6, 0.4); bright(-0.62, 0.68, 0.76, 6, 0.4); bright(0.35, 0.3, 0.9, 14, 0.09); bright(-0.1, 0.05, 0.7, 20, 0.07)
      c.fillStyle = 'rgb(255 255 255 / .6)'; for (const [at, side, r] of [[0.3, 0.5, 3], [0.36, 0.42, 1.8], [0.75, 0.1, 2.6], [0.9, -0.3, 2]]) { const o = trail[Math.floor(at * (trail.length - 1))]; c.beginPath(); c.arc(o.x + o.w * side, o.y, r, 0, 7); c.fill() }
      c.restore()
    }
    if (t < GO[1]) {
      const look = t < OUT[0] - 0.08 || t > BACK[1] ? 0 : t < LICK[0] + 0.1 ? 1 : 2, iw = face.naturalWidth / 3
      c.save(); c.transform(cos, sin, -sin, cos, x, y); c.drawImage(face, look * iw, 0, iw, face.naturalHeight, -115, -125, 230, 210)
      if (out > 0.02) tongue(c, end, wide)
      c.restore()
    }
    requestAnimationFrame(frame)
  }
  requestAnimationFrame(frame)
}
