// The drawing of the boar is not under the GPL: see ARTWORK.md.
// The boar of the app, drawn in the browser: the same shapes as in ios/App/Design/Boar.swift, moved by boar-moves.json,
// which tools/site-boar/record.sh writes from the app's own code. tools/site-boar/compare.sh holds the two side by side.

const C = {
  fur: '#F28C42', light: '#FFAE66', shade: '#BF5A24', cream: '#FFDDB3', flame: '#E8481B', ember: '#FF8A1F', glow: '#FFD257', snout: '#E58F78',
  blush: '#E8683A', hoof: '#6B4030', ink: '#33190F', tusk: '#FFFCF5', dust: '#C9B7A3', ice: '#A9DCFF', frost: '#E9F7FF', water: '#4F9FD6',
  deep: '#2F74A8', grass: '#7FA650', leafDark: '#5F8339',
}
const GROUND = 222, MIDDLE = 120, TAU = 2 * Math.PI, RAD = Math.PI / 180
const clamp = (v, a, b) => Math.min(b, Math.max(a, v))
export const ramp = (t, a, b) => { const u = clamp((t - a) / (b - a), 0, 1); return u * u * (3 - 2 * u) }
const clear = (color, alpha) => color + Math.round(255 * clamp(alpha, 0, 1)).toString(16).padStart(2, '0')

// Matrices as the canvas has them: what is added last is done first.
const mul = (m, n) => [m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1], m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3], m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5]]
const move = (m, x, y) => mul(m, [1, 0, 0, 1, x, y])
const scale = (m, x, y) => mul(m, [x, 0, 0, y, 0, 0])
const turned = (m, degrees, x, y) => { const c = Math.cos(degrees * RAD), s = Math.sin(degrees * RAD); return move(mul(move(m, x, y), [c, s, -s, c, 0, 0]), -x, -y) }
const on = (m, x, y) => [m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5]]
const ONE = [1, 0, 0, 1, 0, 0]

const REST = { eyes: 1, mood: 1, blush: 1, flame: 1, fire: 1 }
const FINE = new Set(['edge', 'squash', 'eyes', 'mood', 'mouth', 'blush', 'flame', 'fire', 'glow', 'turn', 'near'])
const PARTS = ['x', 'y', 'edge', 'spin', 'squash', 'sway', 'crouch', 'lean', 'headX', 'headY', 'nod', 'lookX', 'lookY', 'eyes', 'mood', 'mouth', 'blush', 'flame', 'wind', 'fire',
  'earLeft', 'earRight', 'tail', 'glow', 'foot0X', 'foot1X', 'foot2X', 'foot3X', 'foot0Y', 'foot1Y', 'foot2Y', 'foot3Y', 'turn', 'near']
export const rest = () => { const p = {}; for (const k of PARTS) p[k] = REST[k] ?? 0; return p }

// MARK: moves

let loading
export const loadMoves = () => loading ??= fetch(new URL('boar-moves.json', import.meta.url)).then(r => r.json()).then(file => {
  const open = (steps, by) => {
    if (!Array.isArray(steps)) return steps / by
    let sum = 0
    return Float32Array.from(steps, s => (sum += s) / by)
  }
  const stories = {}
  for (const [name, s] of Object.entries(file.stories)) {
    const parts = Object.entries(s.parts).map(([part, steps]) => [part, open(steps, FINE.has(part) ? 1000 : 100)])
    const things = s.things.map(([kind, behind, start, count, x, y, size, turn, opacity, width, bend = 0, flap = 0]) => ({
      kind: file.kinds[kind], behind: behind === 1, start, count, x: open(x, 10), y: open(y, 10), size: open(size, 100), turn: open(turn, 10),
      opacity: open(opacity, 100), width: open(width, 100), bend: open(bend, 1000), flap: open(flap, 100),
    }))
    stories[name] = { length: s.length, last: Math.round(s.length * s.fps), fps: s.fps, parts, things }
  }
  return stories
})

/** Between two pictures. What goes further than a move does in so short a time was a cut, and stays one. */
function between(column, at, cut) {
  if (typeof column === 'number') return column
  const i = Math.floor(at), a = column[Math.min(i, column.length - 1)], b = column[Math.min(i + 1, column.length - 1)]
  return Math.abs(b - a) > cut ? a : a + (b - a) * (at - i)
}

/** How he stands and what flies about at this time of a story. After it he breathes. */
export function moment(story, time) {
  const pose = rest(), at = clamp(time * story.fps, 0, story.last), things = []
  for (const [part, column] of story.parts) pose[part] += between(column, at, part === 'spin' ? 120 : part === 'edge' ? 0.6 : 1e9)
  if (time < story.length) {
    for (const t of story.things) {
      const i = at - t.start
      if (i < 0 || i >= t.count) continue
      const now = { kind: t.kind, behind: t.behind }
      for (const k of ['x', 'y', 'size', 'turn', 'opacity', 'width', 'bend', 'flap']) now[k] = between(t[k], Math.min(i, t.count - 1), k === 'turn' ? 180 : 1e9)
      things.push(now)
    }
  } else {
    // What is still there at the end stays: the Earth beside him.
    for (const t of story.things) if (t.kind === 'earth' && t.start + t.count > story.last) {
      const now = { kind: t.kind, behind: t.behind }
      for (const k of ['x', 'y', 'size', 'turn', 'opacity', 'width', 'bend', 'flap']) now[k] = between(t[k], t.count - 1, 1e9)
      now.bend += (time - story.length) * 0.06
      things.push(now)
    }
  }
  breathe(pose, time - story.length)
  return { pose, things }
}

/** Standing is not standing still. */
export function breathe(pose, since) {
  const much = ramp(since, -0.4, 0.5)
  if (much <= 0) return
  const lid = (every, first) => { const t = (since - first) % every; return since > first && t < 0.16 ? Math.sin(Math.PI * t / 0.16) : 0 }
  const twitch = (every, first) => { const t = (since - first) % every; return since > first && t < 0.3 ? Math.sin(TAU * t / 0.15) * (1 - t / 0.3) : 0 }
  pose.squash += 0.011 * Math.sin(TAU * since / 3.4) * much
  pose.headY += 1.3 * Math.sin(TAU * since / 3.4 - 0.7) * much
  pose.tail += 7 * Math.sin(TAU * since / 1.7) * much
  pose.earRight += 13 * twitch(5.3, 2.1) * much
  pose.earLeft += 11 * twitch(7.1, 4.4) * much
  pose.eyes *= 1 - Math.max(lid(3.7, 1.3), lid(8.9, 1.62)) * much
}

// MARK: shapes

function tongue(p, x, y, length, width, lean, bend) {
  const w = width / 2, c = Math.cos(lean * RAD), s = Math.sin(lean * RAD), at = (a, b) => [x + a * c - b * s, y + a * s + b * c]
  p.moveTo(...at(-w, 0))
  p.bezierCurveTo(...at(-w * 1.25, -length * 0.45), ...at(bend - w * 0.25, -length * 0.7), ...at(bend, -length))
  p.bezierCurveTo(...at(bend + w * 0.5, -length * 0.7), ...at(w * 1.25, -length * 0.45), ...at(w, 0))
  p.quadraticCurveTo(...at(0, w * 0.8), ...at(-w, 0))
  p.closePath()
}
function lock(p, x, y, length, width, lean) {
  const c = Math.cos(lean * RAD), s = Math.sin(lean * RAD), at = (a, b) => [x + a * c - b * s, y + a * s + b * c]
  p.moveTo(x, y)
  p.quadraticCurveTo(...at(-width * 1.3, -length * 0.5), ...at(0, -length))
  p.quadraticCurveTo(...at(width * 0.7, -length * 0.45), x, y)
  p.closePath()
}
/** By its corner, as the app has it. */
const oval = (p, x, y, w, h) => { p.moveTo(x + w, y + h / 2); p.ellipse(x + w / 2, y + h / 2, w / 2, h / 2, 0, 0, TAU) }
const shape = build => { const p = new Path2D(); build(p); return p }
const star = (points, outer, inner) => shape(p => {
  for (let i = 0; i < points * 2; i++) { const r = i % 2 ? inner : outer, a = i * Math.PI / points - Math.PI / 2; p.lineTo(r * Math.cos(a), r * Math.sin(a)) }
  p.closePath()
})
const SPARK = star(4, 9, 3), STAR = star(5, 20, 9)
const DUST = shape(p => { for (const [x, y, r] of [[-7, 1, 8], [4, -3, 10], [11, 3, 6]]) oval(p, x - r, y - r, 2 * r, 2 * r) })
const DROP = shape(p => tongue(p, 0, 3, 12, 8, 0, 0))
const EMBER = [[20, 13, 3, C.flame], [13, 8, 2, C.ember], [7, 5, 1, C.glow]].map(([l, w, b, color]) => [shape(p => tongue(p, 0, 6, l, w, 0, b)), color])
const MUZZLE = shape(p => {
  oval(p, 114, 116, 74, 49)
  for (const [dx, length, lean] of [[-21, 21, 194], [-11, 27, 187], [0, 30, 180], [11, 27, 173], [21, 21, 166]]) tongue(p, 151 + dx, 149, length, 23, lean, 0)
})
/** The head in one colour, with the whiskers. */
const COAT = shape(p => {
  oval(p, 84, 64, 114, 98)
  for (const [dx, y, length, lean] of [[41, 113, 26, 106], [39, 125, 30, 119], [32, 137, 32, 134], [23, 145, 30, 150]]) {
    tongue(p, 141 - dx, y, length, 28, -lean, -5)
    if (dx > 23) tongue(p, 141 + dx, y, length, 28, lean, 5)
  }
})
const BROW = shape(p => oval(p, 84, 63.2, 114, 98)), TRUNK = shape(p => oval(p, 43, 121, 110, 79))

// MARK: the Earth. Longitude and latitude, by hand and by eye.

const LANDS = [
  [-6, 35, 10, 37, 20, 32, 32, 31, 36, 22, 43, 11, 51, 11, 41, -2, 40, -15, 33, -26, 26, -34, 18, -34, 12, -17, 13, -5, 9, 4, -5, 5, -14, 10, -17, 16, -13, 27],
  [-9, 38, -9, 43, -1, 44, 4, 52, 10, 58, 6, 62, 16, 69, 28, 71, 45, 67, 70, 73, 100, 78, 130, 72, 160, 70, 178, 66, 163, 59, 157, 51, 142, 54, 130, 42, 121, 39, 122, 30, 110, 20, 106, 10, 100, 14, 92, 22,
    80, 15, 77, 8, 72, 20, 62, 25, 56, 25, 58, 20, 44, 13, 35, 28, 36, 36, 27, 37, 22, 38, 15, 40, 12, 44, 3, 42, -2, 37],
  [-166, 62, -155, 71, -125, 70, -95, 72, -80, 68, -93, 60, -82, 54, -78, 60, -62, 58, -56, 51, -66, 44, -75, 38, -81, 30, -84, 30, -97, 27, -95, 18, -87, 21, -83, 10, -95, 15, -106, 22, -115, 31, -124, 40,
    -125, 49, -140, 60, -155, 58],
  [-78, 8, -70, 12, -52, 5, -35, -6, -39, -17, -48, -27, -57, -37, -66, -46, -69, -54, -75, -50, -72, -30, -71, -18, -81, -5],
  [114, -23, 122, -17, 131, -12, 137, -15, 142, -11, 147, -20, 153, -28, 148, -38, 139, -36, 130, -32, 116, -35],
  [-45, 60, -54, 68, -60, 76, -35, 83, -20, 78, -24, 70, -38, 65],
  [44, -17, 50, -15, 47, -25, 44, -23],
  Array.from({ length: 18 }, (_, i) => { const a = -180 + 20 * i; return [a, -72 + 4 * Math.sin(a / 20)] }).flat(),
]
const CLOUDS = [[-150, 22, 34], [-60, -12, 40], [20, 48, 30], [75, -30, 44], [140, 12, 30], [-20, 12, 24], [170, -44, 36]], R = 76

function land(points, turns) {
  const p = new Path2D(), n = points.length / 2
  let seen = false
  for (let k = 0; k < n; k++) {
    const a = [points[2 * k], points[2 * k + 1]], j = (k + 1) % n, b = [points[2 * j], points[2 * j + 1]], far = (b[0] - a[0] + 540) % 360 - 180
    for (let i = 0; i < 5; i++) {
      const u = i / 5, lon = (a[0] + far * u + 360 * turns) * RAD, lat = (a[1] + (b[1] - a[1]) * u) * RAD
      let x = Math.cos(lat) * Math.sin(lon), y = -Math.sin(lat)
      if (Math.cos(lat) * Math.cos(lon) > 0) seen = true
      else { const long = Math.max(0.001, Math.hypot(x, y)); x *= 1.03 / long; y *= 1.03 / long }
      p.lineTo(x * R, y * R)
    }
  }
  p.closePath()
  return seen ? p : null
}

function earth(c, turns, dawn) {
  const glow = (x0, y0, r0, r1, stops) => { const g = c.createRadialGradient(x0, y0, r0, x0, y0, r1); for (const [at, color] of stops) g.addColorStop(at, color); return g }
  const disc = (r, fill) => { c.fillStyle = fill; c.beginPath(); c.arc(0, 0, r, 0, TAU); c.fill() }
  if (dawn > 0.01) {
    c.save(); c.globalAlpha *= dawn
    disc(3 * R, glow(R * 0.3, -R * 0.3, R * 0.8, R * 2.7, [[0, C.tusk], [1 / 3, clear(C.glow, 0.75)], [2 / 3, clear(C.ember, 0.28)], [1, clear(C.ember, 0)]]))
    c.restore()
  }
  disc(R * 1.16, glow(0, 0, R * 0.97, R * 1.16, [[0, clear(C.ice, 0.75)], [1, clear(C.ice, 0)]]))
  disc(R, glow(R * 0.35, -R * 0.4, R * 0.2, R * 1.7, [[0, C.water], [1, C.deep]]))
  c.save()
  c.beginPath(); c.arc(0, 0, R, 0, TAU); c.clip()
  c.save(); c.rotate(20 * RAD); c.lineJoin = 'round'; c.lineWidth = 2.4; c.strokeStyle = C.leafDark
  LANDS.forEach((points, i) => {
    const isIce = i === 5 || i === 7, p = land(points, turns)
    if (!p) return
    c.fillStyle = isIce ? C.frost : C.grass; c.fill(p)
    if (!isIce) c.stroke(p)
  })
  c.fillStyle = clear(C.tusk, 0.85)
  for (const [lon, lat, wide] of CLOUDS) {
    const a = (lon + 360 * turns * 1.12) * RAD, up = lat * RAD, depth = Math.cos(up) * Math.cos(a)
    if (depth <= 0.05) continue
    const x = R * Math.cos(up) * Math.sin(a), y = -R * Math.sin(up), half = wide / 2 * Math.max(0.2, depth)
    c.beginPath(); c.roundRect(x - half, y - 4, 2 * half, 8, Math.min(4, half)); c.fill()
    c.beginPath(); c.roundRect(x - half * 0.4, y - 10, 1.2 * half, 9, Math.min(4, half * 0.6)); c.fill()
  }
  c.restore()
  disc(R, glow(R * 0.4, -R * 0.45, 0, R * 1.6, [[0, clear(C.ink, 0)], [0.55, clear(C.ink, 0)], [1, clear(C.ink, 0.5)]]))
  if (dawn > 0.01) {
    const g = c.createLinearGradient(R * 0.7, -R * 0.7, -R * 0.4, R * 0.4); g.addColorStop(0, clear(C.tusk, dawn)); g.addColorStop(1, clear(C.glow, 0))
    c.strokeStyle = g; c.lineWidth = 9; c.beginPath(); c.arc(0, 0, R, 0, TAU); c.stroke()
  }
  c.restore()
}

function thing(c, t) {
  if (t.opacity <= 0.01 || t.size <= 0.01) return
  c.save()
  c.globalAlpha *= clamp(t.opacity, 0, 1)
  c.translate(t.x, t.y)
  if (t.kind !== 'crater') c.rotate(t.turn * RAD)
  c.scale(t.size * t.width, t.size)
  switch (t.kind) {
    case 'dust': c.fillStyle = C.dust; c.fill(DUST); break
    case 'spark': c.fillStyle = C.glow; c.fill(SPARK); break
    case 'ember': for (const [p, color] of EMBER) { c.fillStyle = color; c.fill(p) } break
    case 'drop': c.fillStyle = C.ice; c.fill(DROP); break
    case 'star': c.fillStyle = c.strokeStyle = C.glow; c.fill(STAR); c.lineWidth = 5; c.lineJoin = 'round'; c.stroke(STAR); break
    case 'bubble':
      c.beginPath(); c.arc(0, 0, 14, 0, TAU); c.fillStyle = clear(C.ice, 0.75); c.fill(); c.strokeStyle = C.frost; c.lineWidth = 1.6; c.stroke()
      c.beginPath(); c.ellipse(-4.5, -6.5, 3.5, 2.5, 0, 0, TAU); c.fillStyle = C.frost; c.fill(); break
    case 'shock': c.beginPath(); c.ellipse(0, 0, 60, 9, 0, 0, TAU); c.strokeStyle = C.glow; c.lineWidth = 5; c.stroke(); break
    case 'dirt': c.beginPath(); c.roundRect(-5, -4, 10, 8, 3); c.fillStyle = C.hoof; c.fill(); break
    case 'crater':
      c.beginPath(); c.ellipse(0, 0, 112, 15, 0, 0, TAU); c.fillStyle = C.hoof; c.fill()
      c.beginPath(); c.ellipse(0, 1.5, 96, 11.5, 0, 0, TAU); c.fillStyle = C.ink; c.fill(); break
    case 'earth': earth(c, t.bend, t.flap)
  }
  c.restore()
}

// MARK: the boar

const under = document.createElement('canvas')

/** `c` is already in his units: 240 wide and tall, the ground at 222. `time` is for the flicker of the flames. */
function boar(c, pose, time, reach) {
  const x = pose.x + pose.edge * reach, base = c.getTransform(), start = [base.a, base.b, base.c, base.d, base.e, base.f]
  const set = (ctx, m) => ctx.setTransform(...mul(start, m))
  const size = 1 + pose.near, mx = 112 + x
  const depth = move(scale(move(ONE, mx, GROUND + 46 * pose.near), size, size), -mx, -GROUND)
  let root = turned(move(depth, x, -pose.y), pose.spin, 112, 140)
  root = move(scale(move(root, 112, 0), 1 - 2 * pose.turn, 1), -112, 0)
  root = move(scale(move(root, 104, GROUND), 1 + pose.squash * 0.75, 1 - pose.squash), -104, -GROUND)
  const trunk = turned(move(ONE, pose.sway, pose.crouch), pose.lean, 98, 172)
  const head = turned(move(trunk, pose.headX, pose.headY), pose.nod, 126, 140)

  const fill = (ctx, p, color) => { ctx.fillStyle = color; ctx.fill(p) }
  const lick = (ctx, color, ...a) => { ctx.beginPath(); tongue(ctx, ...a); ctx.fillStyle = color; ctx.fill() }
  const dot = (ctx, color, a, b, w, h) => { ctx.beginPath(); ctx.ellipse(a + w / 2, b + h / 2, Math.abs(w / 2), Math.abs(h / 2), 0, 0, TAU); ctx.fillStyle = color; ctx.fill() }
  const fire = (ctx, root, seed, tongues) => {
    for (const [part, color] of [[1, C.flame], [0.74, C.ember], [0.46, C.glow]]) tongues.forEach(([a, b, length, width, lean, bend], i) => {
      const n = (i + seed) * 1.9, late = (1 - part) * 0.9
      const licks = 1 + pose.fire * (0.075 * Math.sin(time * 8.3 + n - late) + 0.045 * Math.sin(time * 13.7 + n * 2.3 - late))
      const sways = pose.fire * (3.2 * Math.sin(time * 5.9 + n * 1.4 - late) + 1.5 * Math.sin(time * 11.1 + n - late))
      const blown = pose.wind * (lean < -45 && pose.wind < 0 ? 0.45 : 0.8)
      lick(ctx, color, a, b, length * pose.flame * part * licks + root, width * (0.25 + 0.75 * part) * (0.7 + 0.3 * Math.min(1, pose.flame)), lean + sways + blown, (bend + sways * 0.9 - pose.wind * 0.25) * part)
    })
  }
  const locks = (ctx, at) => { for (const [a, b, lean] of at) { ctx.beginPath(); lock(ctx, a, b, 17, 6, lean); ctx.fillStyle = C.light; ctx.fill() } }

  // Shadow and light.
  const high = Math.max(0, pose.y), shadow = 108 * (1 - Math.min(0.55, high / 260)) * (1 + pose.squash * 0.5)
  set(c, depth)
  dot(c, `rgb(0 0 0 / ${0.22 * (1 - Math.min(0.8, high / 200))})`, 100 + x - shadow / 2 - 6, GROUND - 5, shadow + 12, 10)
  if (pose.glow > 0.01) {
    c.translate(116 + x, 112 - pose.y); c.scale(1.4, 1)
    const g = c.createRadialGradient(0, 0, 30, 0, 0, 122), k = pose.glow
    g.addColorStop(0, clear(C.glow, 0.85 * k)); g.addColorStop(0.5, clear(C.glow, 0.3 * k)); g.addColorStop(1, clear(C.glow, 0))
    c.beginPath(); c.arc(0, 0, 122, 0, TAU); c.fillStyle = g; c.fill()
  }

  const back = mul(root, trunk)
  set(c, turned(back, pose.tail, 46, 156)); fire(c, 12, 0, [[54, 161, 40, 24, -74, 16]])
  set(c, back); fire(c, 14, 1, [[60, 146, 36, 28, -58, 12], [72, 135, 46, 32, -50, 14], [91, 127, 48, 34, -46, 15]])

  // Legs and body on a sheet of their own: the head throws its shadow on them only.
  if (under.width !== c.canvas.width || under.height !== c.canvas.height) { under.width = c.canvas.width; under.height = c.canvas.height }
  const l = under.getContext('2d')
  l.setTransform(1, 0, 0, 1, 0, 0); l.globalCompositeOperation = 'source-over'; l.clearRect(0, 0, under.width, under.height)
  const leg = (i, a, far) => {
    const ground = GROUND - (far ? 5 : 0), sx = pose[`foot${i}X`], sy = -pose[`foot${i}Y`], hip = on(trunk, a, 176), gx = hip[0] - a, gy = hip[1] - 176
    const bend = (px, py) => { const u = clamp((py - 172) / (ground - 182), 0, 1), k = u * u * (3 - 2 * u); return [px + gx * (1 - k) + sx * k, py + gy * (1 - k) + sy * k] }
    set(l, turned(move(root, sx, sy), -sy * sx * 0.07 - sy * 0.5, a, ground - 12))
    l.beginPath(); l.moveTo(a - 10, ground - 14); l.lineTo(a + 10, ground - 14); l.quadraticCurveTo(a + 14, ground - 5, a + 12, ground); l.lineTo(a + 2.5, ground); l.lineTo(a + 1, ground - 7)
    l.lineTo(a - 0.5, ground); l.lineTo(a - 12, ground); l.quadraticCurveTo(a - 14, ground - 5, a - 10, ground - 14); l.fillStyle = C.hoof; l.fill()
    set(l, root)
    l.beginPath(); l.moveTo(...bend(a - 18, 180))
    l.bezierCurveTo(...bend(a - 20, 158), ...bend(a + 20, 158), ...bend(a + 18, 180))
    l.bezierCurveTo(...bend(a + 13, 190), ...bend(a + 9, ground - 18), ...bend(a + 14, ground - 7))
    for (const [px, py, qx, qy] of [[9, 7, 7, 11], [5, 6, 1, 5], [-4, 6, -5, 11], [-8, 6, -14, 7]]) l.quadraticCurveTo(...bend(a + px, ground - py), ...bend(a + qx, ground - qy))
    l.bezierCurveTo(...bend(a - 9, ground - 18), ...bend(a - 13, 190), ...bend(a - 18, 180)); l.fillStyle = far ? C.shade : C.fur; l.fill()
  }
  leg(0, 84, true); leg(1, 140, true)
  set(l, back)
  for (const [a, b, length, lean] of [[77, 141, 33, -50], [66, 150, 29, -64], [59, 160, 25, -78], [56, 171, 24, -92]]) lick(l, C.fur, a, b, length, 27, lean, -5)
  fill(l, TRUNK, C.fur)
  l.save(); l.clip(TRUNK); dot(l, C.cream, 58, 183, 62, 34); l.restore()
  for (const [a, length] of [[78, 15], [90, 18], [102, 15]]) lick(l, C.cream, a, 192, length, 19, 180, 2)
  locks(l, [[70, 143, -114], [59, 153, -120]])
  leg(2, 60, false); leg(3, 118, false)
  l.globalCompositeOperation = 'source-atop'
  set(l, mul(move(root, -4, 8), head)); fill(l, COAT, clear(C.shade, 0.5))
  c.setTransform(1, 0, 0, 1, 0, 0); c.drawImage(under, 0, 0)

  // The head.
  const top = mul(root, head)
  set(c, top)
  fire(c, 20, 4, [[109, 91, 38, 32, -54, 14], [122, 83, 49, 37, -40, 17], [140, 79, 52, 40, -22, 17], [157, 81, 37, 32, -4, 12]])
  for (const [a, b, lean, side] of [[107, 91, -60 - pose.earLeft, -1], [175, 89, 57 + pose.earRight, 1]]) { lick(c, C.fur, a, b, 57, 38, lean, 7 * side); lick(c, C.shade, a, b, 45, 23, lean, 5 * side) }
  fill(c, COAT, C.fur)
  locks(c, [[104, 138, -134], [113, 152, -148]])
  const lx = pose.lookX, ly = pose.lookY, red = pose.blush
  for (const a of [104, 190.5]) { const w = 15 * (0.8 + 0.2 * red), h = 9.5 * (0.8 + 0.2 * red); dot(c, C.blush, a - w / 2 + lx * 0.6, 128.75 - h / 2 + ly * 0.6, w, h) }
  set(c, move(top, lx * 0.8, ly * 0.7)); fill(c, MUZZLE, C.cream)
  set(c, top); c.save(); c.clip(BROW)
  for (const [part, color] of [[1, C.flame], [0.72, C.ember], [0.42, C.glow]]) {
    const sways = pose.fire * 2.5 * Math.sin(time * 5.1 - (1 - part)) + pose.wind * 0.3, long = 0.75 + 0.25 * Math.min(1.4, pose.flame)
    lick(c, color, 132, 58, 36 * part * long, 22 * part, 196 - sways, 9 * part); lick(c, color, 152, 58, 31 * part * long, 20 * part, 168 - sways, 8 * part)
  }
  c.restore()
  for (const [a, b] of [[117 + lx, 108 + ly], [179 + lx, 106 + ly]]) {
    const open = pose.eyes
    if (open <= 0.25) {
      const bend = pose.mood * 7 * (1 - Math.max(0, open) / 0.25), y = b + 3 + bend * 0.45
      c.beginPath(); c.moveTo(a - 10, y); c.quadraticCurveTo(a, b + 3 - bend * 1.5, a + 10, y); c.strokeStyle = C.ink; c.lineWidth = 4.5; c.lineCap = 'round'; c.stroke()
      continue
    }
    const h = 27 * open, wide = 21 + 2 * (1 - open), low = 3 * (1 - open)
    dot(c, C.ink, a - wide / 2, b - h / 2 + low, wide, h)
    if (open > 0.45) { dot(c, C.tusk, a - 1, b - h * 0.36 + low, 8.5, 8.5 * open); dot(c, C.tusk, a - 6, b + h * 0.14 + low, 4.5, 4.5 * open) }
  }
  const face = move(top, lx * 1.05, ly * 0.9), open = pose.mouth
  set(c, face); c.strokeStyle = C.ink; c.lineCap = c.lineJoin = 'round'
  if (open > 0.02) {
    const gap = shape(p => { p.moveTo(132, 152); p.quadraticCurveTo(151, 166 - 5 * open, 170, 152); p.bezierCurveTo(167, 162 + 15 * open, 135, 162 + 15 * open, 132, 152) })
    fill(c, gap, C.ink); c.save(); c.clip(gap); dot(c, C.blush, 139, 163 + 3 * open, 24, 18); c.restore(); c.lineWidth = 2.6; c.stroke(gap)
  }
  c.beginPath(); c.moveTo(132, 152); c.quadraticCurveTo(151, 166 - 5 * open, 170, 152); c.lineWidth = 3.2; c.stroke()
  for (const [a, lean] of [[131, -24], [171, 24]]) { c.beginPath(); tongue(c, a, 154, 15, 9, lean, lean > 0 ? -3 : 3); c.fillStyle = C.tusk; c.fill(); c.strokeStyle = C.shade; c.lineWidth = 1.4; c.stroke() }
  set(c, move(face, lx * 0.35, ly * 0.3))
  dot(c, C.snout, 129, 115, 44, 31); dot(c, clear(C.tusk, 0.35), 137, 118, 20, 6)
  for (const a of [143, 159]) dot(c, C.ink, a - 3, 126, 6, 10)
  c.setTransform(...start)
}

/** One picture. `side` is how tall he is, `under` the room below his feet, both in points of the page. */
export function draw(canvas, { pose, things = [], time = 0, side, below = 0, reach = 400 }) {
  const dpr = Math.min(2, window.devicePixelRatio || 1), w = canvas.clientWidth, h = canvas.clientHeight
  if (canvas.width !== Math.round(w * dpr) || canvas.height !== Math.round(h * dpr)) { canvas.width = Math.round(w * dpr); canvas.height = Math.round(h * dpr) }
  const c = canvas.getContext('2d'), k = side / 240
  c.setTransform(dpr, 0, 0, dpr, 0, 0); c.clearRect(0, 0, w, h)
  c.translate(w / 2, h - below - 12 * k); c.scale(k, k); c.translate(-MIDDLE, -GROUND)
  for (const t of things) if (t.behind) thing(c, t)
  boar(c, pose, time, reach)
  for (const t of things) if (!t.behind) thing(c, t)
}
