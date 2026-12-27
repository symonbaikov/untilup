// What moves on the first page. Everything comes from this folder, and nothing is counted or sent.
import { loadMoves, moment, rest, breathe, draw, ramp } from './boar.js'

const $ = (q, from = document) => from.querySelector(q), $$ = (q, from = document) => [...from.querySelectorAll(q)]
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), mix = (a, b, u) => a + (b - a) * u
const root = document.documentElement
const isSeen = new Map(), watch = new IntersectionObserver(all => { for (const e of all) isSeen.set(e.target, e.isIntersecting) })

// MARK: the boar. One of him on a screen.

const pointer = { x: null, y: null }
addEventListener('pointermove', e => { pointer.x = e.clientX; pointer.y = e.clientY }, { passive: true })
addEventListener('pointerdown', e => { pointer.x = e.clientX; pointer.y = e.clientY }, { passive: true })

class Actor {
  constructor(canvas, stories, { side, below = 6 }) {
    Object.assign(this, { canvas, stories, below, name: null, since: 0, from: null, look: [0, 0], fall: null, dived: null })
    this.sideOf = side
    watch.observe(canvas)
  }
  /** `inPlace`: without the way in, for one who is here already. */
  play(name, now, { inPlace = false, then } = {}) {
    const story = this.stories[name]
    let skip = 0
    if (inPlace) for (let t = 0; t < story.length; t += 1 / 30) { const p = moment(story, t).pose; if (Math.abs(p.edge) < 0.01 && Math.abs(p.x) < 4) { skip = t; break } }
    Object.assign(this, { name, since: now - skip, from: inPlace ? this.now : null, changed: now, then, fall: null })
  }
  /** Up from behind the edge he stands on, `aside` of his place, and down on it. */
  leap(now, aside, then) { Object.assign(this, { fall: now, dived: null, hasLanded: false, aside, name: null, since: now, then }) }
  /** Behind the edge again. */
  dive(now) { Object.assign(this, { fall: null, name: null, dived: now }) }
  get isBusy() { return this.dived !== null || this.fall !== null || (this.name !== null && !this.isDone) }
  tick(now) {
    if (!isSeen.get(this.canvas)) return
    const side = this.sideOf(this.canvas)
    let pose, things = []
    if (this.dived !== null) {
      const t = now - this.dived, y = 520 * t - 1840 * t * t
      this.canvas.classList.toggle('behind', y < 0)
      if (y < -250) { this.canvas.width = 0; return }
      pose = rest(); pose.y = y; pose.squash = -0.12; pose.flame = 1.3; pose.mouth = 0.5
    } else if (this.fall !== null) {
      // Up from below, over the edge, and flat for a moment.
      const t = now - this.fall, down = 0.74, u = t / down
      pose = rest()
      if (t < 0) return
      this.canvas.classList.toggle('behind', u < 0.45)
      if (u < 1) {
        pose.y = -250 + 1700 * t - 1840.8 * t * t; pose.x = this.aside * (1 - ramp(u, 0, 1)); pose.squash = u < 0.5 ? -0.2 * (1 - u * 2) : -0.08 * (u * 2 - 1)
        pose.flame = 1.35; pose.mouth = 0.7; pose.nod = -8 * (1 - u); for (const i of [0, 1, 2, 3]) pose[`foot${i}X`] = (i % 2 ? 10 : -10) * Math.sin(Math.PI * u)
      } else {
        const s = t - down
        pose.squash = 0.34 * Math.exp(-7 * s) * Math.cos(17 * s); pose.crouch = 14 * Math.exp(-9 * s); pose.flame = 1 + 0.5 * Math.exp(-5 * s) * Math.sin(14 * s)
        if (s < 0.5) things = [-1, 1].flatMap(w => [0, 1, 2].map(i => ({ kind: 'dust', x: 110 + w * (46 + (70 + 34 * i) * (1 - (1 - s * 2) ** 2)), y: 214 - 26 * i * s, size: 0.7 + 0.8 * s, turn: 40 * s * w, width: 1, opacity: 0.8 * (1 - 2 * s) })))
        breathe(pose, s - 0.6)
        if (!this.hasLanded) { this.hasLanded = true; this.then?.() }
      }
    } else if (this.name) {
      const story = this.stories[this.name], t = now - this.since, m = moment(story, t)
      pose = m.pose; things = m.things
      this.isDone = t > story.length
      if (this.isDone && this.then) { const f = this.then; this.then = null; f() }
      const u = (now - this.changed) / 0.2
      if (this.from && u < 1) for (const k in pose) pose[k] = mix(this.from[k], pose[k], ramp(u, 0, 1))
    } else { pose = rest(); breathe(pose, now - this.since) }
    if (this.name !== 'globe' || this.isDone) this.follow(pose, side)
    this.now = { ...pose }
    draw(this.canvas, { pose, things, time: now, side, below: this.below })
  }
  /** His eyes go with the pointer. */
  follow(pose, side) {
    let to = [0, 0]
    if (pointer.x !== null) {
      const box = this.canvas.getBoundingClientRect(), dx = pointer.x - (box.left + box.width / 2), dy = pointer.y - (box.bottom - this.below - side * 0.5), far = Math.hypot(dx, dy) + 90
      to = [8 * dx / far, 7 * dy / far]
    }
    const much = this.isBusy ? 0.3 : 1
    for (const i of [0, 1]) this.look[i] += (to[i] * much - this.look[i]) * 0.12
    pose.lookX += this.look[0]; pose.lookY += this.look[1]; pose.nod += this.look[1] * 0.7
  }
}

// MARK: parts of the page

/** How far the page has gone through this one: 0 when its top is at the top of the window, 1 when its end is at the bottom. */
const through = element => { const box = element.getBoundingClientRect(); return clamp(-box.top / Math.max(1, box.height - innerHeight)) }

const LIMBS = [[0, 1], [0, 2], [2, 4], [1, 3], [3, 5], [0, 6], [1, 7], [6, 7], [6, 8], [8, 10], [7, 9], [9, 11]]
// The poses of the app's own demo, Demo.swift, in the units of its screen. 0 is up and 1 down.
const at = (dx, y) => [197.5 + 843 * dx, 258 + 853 * (y - 0.4)].map(v => v.toFixed(1))
const pairs = half => half.flatMap(([x, y]) => [at(-x, y), at(x, y)])
const squat = u => { const d = 0.17 * u; return pairs([[0.07, 0.4 + d], [0.1, 0.49 + d], [0.05, 0.52 + d], [0.045, 0.58 + d], [0.05 + 0.05 * u, 0.7 + d * 0.4], [0.05, 0.83]]) }
const pushup = u => { const d = 0.15 * u; return pairs([[0.09, 0.5 + d], [0.1 + 0.05 * u, 0.61 + d * 0.4], [0.1, 0.72], [0.06, 0.54 + d * 0.5]]) }
/** The figure of the app. In a push-up the legs are behind it. */
const figure = p => LIMBS.filter(([, b]) => b < p.length).map(([a, b]) => `<path d="M${p[a]}L${p[b]}"/>`).join('') + p.map(([x, y]) => `<circle cx="${x}" cy="${y}" r="4.6"/>`).join('')

// The upper and the lower colour of the sky over the day. White words stand on the upper one.
const SKY = [[0, 0x1f4f94, 0xd98a6a], [0.16, 0x0f559f, 0x5aa6dc], [0.42, 0x0b5fae, 0x3fa3dd], [0.56, 0x3c3a86, 0xe07a4a], [0.68, 0x2a1f5e, 0x9a3f6e], [0.8, 0x0b0f33, 0x3a1f78], [1, 0x070a24, 0x1e1a5e]]
const shade = (part, which) => {
  const i = Math.max(1, SKY.findIndex(s => s[0] >= part)), [a, b] = [SKY[i - 1], SKY[i]], u = (part - a[0]) / (b[0] - a[0])
  return `rgb(${[16, 8, 0].map(s => Math.round(mix(a[which] >> s & 255, b[which] >> s & 255, u))).join(' ')})`
}

/** Comes up when it is reached. What is on the screen already stays as it is. */
function rises() {
  const come = new IntersectionObserver(all => { for (const e of all) if (e.isIntersecting) { e.target.classList.add('in'); come.unobserve(e.target) } }, { rootMargin: '0px 0px -8% 0px' })
  for (const group of $$('main .grid:not(.steps), main .phones:not(.still)')) [...group.children].forEach((e, i) => {
    if (e.getBoundingClientRect().top < innerHeight) return
    e.style.setProperty('--n', i % 3); e.classList.add('rise'); come.observe(e)
  })
}

async function start() {
  const stories = await loadMoves(), clock = () => performance.now() / 1000

  // The first one hides behind the phone and looks where the pointer is. A poke, and he is on it.
  const perch = $('.perch'), hero = new Actor($('#hero'), stories, { side: () => 168, below: 0 })
  const hit = () => { perch.classList.add('hit'); setTimeout(() => perch.classList.remove('hit'), 130) }
  const tricks = ['clap', 'headspin', 'tailchase', 'poof', 'squat', 'hiccup', 'roll', 'tiny']
  let trick = 0
  const peek = $('.peek'), ways = [[-0.35, 0.65], [-0.7, 0.05], [-0.4, -0.6], [0.4, -0.6], [0.7, 0.05], [0.45, 0.65], [0, 0.1]]
  let hides = true, pokes = 0, glass = null, look = 0, blinks = clock() + 2
  watch.observe(perch)
  function peeks(now) {
    if (!hides) return hero.tick(now)
    let next = 0
    if (now > blinks) { next = 7; if (now > blinks + 0.13) blinks = now + 1.8 + 3 * Math.random() } else if (pointer.x !== null) {
      const box = peek.getBoundingClientRect(), dx = pointer.x - (box.left + box.width / 2), dy = pointer.y - (box.top + box.height * 0.6), far = Math.hypot(dx, dy) + 40
      const away = ways.map(([x, y]) => Math.hypot(x - 0.8 * dx / far, y - 0.8 * dy / far))
      next = away.indexOf(Math.min(...away))
    }
    if (next !== look) { look = next; peek.style.backgroundPosition = `${look % 4 / 3 * 100}% ${Math.floor(look / 4) * 100}%` }
  }
  $('.poke').addEventListener('click', () => {
    $('.perch .hint').classList.add('known')
    if (hides) {
      hides = false; perch.classList.remove('hiding'); glass = import('./lick.js').then(g => g.ready.then(() => g)).catch(() => null)
      // From where his head was.
      return hero.leap(clock() + 0.15, perch.clientWidth * 0.14 / (168 / 240), hit)
    }
    if (hero.dived !== null || (hero.fall !== null && !hero.hasLanded)) return
    // Seldom he licks the glass. Not at once, but nobody who goes on waits for ever.
    pokes++
    if (pokes > 2 && (pokes > 8 || Math.random() < 0.16)) {
      pokes = -6
      return glass.then(g => {
        if (!g) return
        hero.dive(clock())
        setTimeout(() => { g.lick(); setTimeout(() => hero.leap(clock(), 0, hit), g.gone * 1000 + 150) }, 450)
      })
    }
    hero.play(tricks[trick++ % tricks.length], clock(), { inPlace: true })
  })

  // One break.
  const story = $('.story'), items = $$('.steps li'), screens = [...$('#screens').children], ringing = $('.ringing'), glad = new Actor($('#glad'), stories, { side: c => c.clientWidth * 0.36, below: 0 })
  const long = $('.steps .long'), sets = [1, 2].map(i => ['name', 'count', 'bar'].map(id => $(`#${id}${i}`))), counting = $('#counting'), move = $('#move'), body = $('#figure')
  let step = -1
  // The alarm of the app, only when somebody asks for it.
  const hear = $('.hear'), sound = new Audio()
  const quiet = () => { sound.pause(); hear.setAttribute('aria-pressed', 'false'); hear.textContent = 'Hear the pigs' }
  hear.addEventListener('click', () => {
    if (!sound.paused) return quiet()
    if (!sound.src) { sound.src = 'alarm.m4a'; sound.loop = true; sound.volume = 0.7 }
    sound.currentTime = 0
    sound.play().then(() => { hear.setAttribute('aria-pressed', 'true'); hear.textContent = 'Enough' }, quiet)
  })
  document.addEventListener('visibilitychange', () => { if (document.hidden) quiet() })

  function oneBreak(now) {
    // On a phone the words are cards over the lower half, beside it they stand in the middle.
    const narrow = innerWidth < 768, line = innerHeight * (narrow ? 0.85 : 0.5)
    let next = 0
    items.forEach((e, i) => { if ((narrow ? e.firstElementChild : e).getBoundingClientRect().top < line) next = i })
    if (next !== step) {
      step = next
      items.forEach((e, i) => e.classList.toggle('now', i === step))
      screens.forEach((e, i) => e.classList.toggle('on', i === step))
      ringing.classList.toggle('now', step === 2)
      if (step !== 2) quiet()
      if (step === 4) glad.play('clap', now + 0.2)
    }
    if (step === 3) {
      // Ten squats, a moment to get down on the floor, ten push-ups.
      const box = long.getBoundingClientRect(), all = clamp((innerHeight * (narrow ? 0.3 : 0.5) - box.top) / (box.height - innerHeight * (narrow ? 0.6 : 0.25))) * 21.4
      const down = all > 10.5, u = down ? Math.max(0, all - 11) : all, deep = u >= 10 ? 0 : (1 - Math.cos(2 * Math.PI * u)) / 2
      body.innerHTML = figure((down ? pushup : squat)(deep))
      // Up out of the way of the card on a phone.
      body.setAttribute('transform', `translate(0 ${narrow ? -78 : 0})`)
      body.style.opacity = clamp(Math.abs(all - 10.5) / 0.4)
      sets.forEach(([name, count, bar], i) => {
        const reps = i === +down ? Math.min(10, Math.floor(u + 0.25)) : down ? 10 : 0, now = i === +down
        name.setAttribute('y', 58.5 * i + (now ? 15.3 : 25.5)); name.style.fontWeight = now ? 600 : 500
        count.textContent = `${reps} of 10`; bar.setAttribute('width', 33.7 * reps)
      })
      counting.setAttribute('y', down ? 93.5 : 35); move.textContent = down ? 'push-ups' : 'squats'
    }
    glad.tick(now)
  }

  // A day.
  const night = $('.night'), day = $('.day'), strip = $('.widgets'), sun = $('.sun'), moon = $('.moon'), stars = $('.stars'), told = $('p', day)
  let cut = ''
  function oneDay() {
    const u = through(night), w = innerWidth, h = innerHeight
    night.style.setProperty('--top', shade(u, 1)); night.style.setProperty('--low', shade(u, 2))
    const left = strip.parentElement.getBoundingClientRect().left + 24, over = strip.scrollWidth - (w - 2 * left)
    strip.style.transform = `translateX(${-u * Math.max(0, over)}px)`
    // High up only beside the words: white on a sun cannot be read.
    const words = told.getBoundingClientRect(), under = words.bottom - day.getBoundingClientRect().top
    const arc = (e, a, r) => {
      const x = mix(-0.1, 1.1, a) * w, y = h * (0.98 - 0.66 * Math.sin(Math.PI * clamp(a)))
      e.style.transform = `translate(${x}px, ${mix(Math.max(y, under + r), y, ramp(x - r, words.right, words.right + 160))}px)`
      e.style.opacity = a > -0.05 && a < 1.05 ? 1 : 0
    }
    arc(sun, u / 0.66, 130); arc(moon, (u - 0.6) / 0.56, 64)
    stars.style.opacity = ramp(u, 0.6, 0.82)
    // No stars among the letters.
    const [l, t, e, b] = [words.left - 8, under - words.height - 80, words.right + 8, under + 8].map(v => `${Math.round(v)}px`)
    const hole = `polygon(evenodd, 0 0, 100% 0, 100% 100%, 0 100%, 0 0, ${l} ${t}, ${e} ${t}, ${e} ${b}, ${l} ${b}, ${l} ${t})`
    if (hole !== cut) stars.style.clipPath = cut = hole
  }

  // The Earth, and the medal that comes out of the light.
  const lift = $('.lift'), carry = new Actor($('#earth'), stories, { side: c => Math.min(190, c.clientHeight * 0.36, c.clientWidth * 0.44), below: 34 }), medal = $('.medal'), again = $('.again')
  let lifted = null, angle = 0, speed = 0, drag = null, asked = false
  const face = a => { const i = ((Math.round(a / 10) % 36) + 36) % 36; medal.style.backgroundPosition = `${i % 6 * 20}% ${Math.floor(i / 6) * 20}%` }
  const lifts = now => { lifted = now; angle = 0; speed = 0; carry.play('globe', now) }
  new IntersectionObserver(([e]) => { if (e.isIntersecting && lifted === null) lifts(clock()) }, { threshold: 0.6 }).observe(lift)
  again.addEventListener('click', () => lifts(clock()))
  medal.addEventListener('pointerdown', e => { drag = { x: e.clientX, angle, moved: 0, last: e.clientX, at: clock() }; medal.setPointerCapture(e.pointerId) })
  medal.addEventListener('pointermove', e => {
    if (!drag) return
    asked = true
    drag.moved = Math.max(drag.moved, Math.abs(e.clientX - drag.x))
    const t = clock(); speed = clamp((e.clientX - drag.last) / Math.max(0.008, t - drag.at), -1400, 1400); drag.last = e.clientX; drag.at = t
    angle = drag.angle + (e.clientX - drag.x) * 1.1
  })
  let wasDrag = false
  const letGo = () => { wasDrag = drag?.moved > 6; drag = null }
  medal.addEventListener('pointerup', letGo); medal.addEventListener('pointercancel', letGo)
  medal.addEventListener('click', () => { asked = true; if (!wasDrag) speed = 620; wasDrag = false })
  let before = clock()
  function oneMedal(now) {
    const dt = Math.min(0.05, now - before); before = now
    carry.tick(now)
    if (lifted === null || !isSeen.get(carry.canvas)) return
    const t = now - lifted, u = clamp((t - 2.8) / 0.46), side = carry.sideOf(carry.canvas), box = lift.getBoundingClientRect()
    // Out of the light behind the Earth, up over him.
    const y0 = box.height - 34 - side * 1.6 - medal.offsetTop - medal.offsetHeight / 2, e = 1 - (1 - u) ** 3
    medal.style.opacity = clamp(u * 4)
    medal.style.transform = `translateY(${mix(y0, 0, e) + 12 * Math.sin(Math.PI * clamp((t - 3.26) / 0.5)) * Math.exp(-2 * Math.max(0, t - 3.26))}px) scale(${mix(0.2, 1, e)})`
    if (!drag) {
      if (t < 4.4) angle = 720 * (1 - (1 - clamp((t - 2.8) / 1.6)) ** 3)
      else {
        angle += speed * dt; speed *= Math.exp(-1.3 * dt)
        // It comes to rest with its face or its back to us.
        if (Math.abs(speed) < 90) { const to = Math.round(angle / 180) * 180; angle += (to - angle) * Math.min(1, 4 * dt) }
      }
    }
    face(angle)
    $('.hint', lift).classList.toggle('on', t > 4.6 && !asked)
  }

  // The film. One button starts it; out of sight it is quiet.
  for (const film of $$('.film')) {
    let video = $('video', film)
    // A new one each time: Safari leaves its own play sign on a film that has lost its controls.
    const cover = () => {
      const next = video.cloneNode(true)
      next.removeAttribute('controls')
      next.addEventListener('play', () => { film.classList.add('on'); next.controls = true })
      next.addEventListener('ended', () => { if (document.fullscreenElement !== next && !next.webkitDisplayingFullscreen) cover() })
      video.replaceWith(next)
      video = next
      film.classList.remove('on')
    }
    cover()
    $('.play', film).addEventListener('click', () => { video.play(); video.focus() })
    new IntersectionObserver(([e]) => { if (!e.isIntersecting && document.pictureInPictureElement !== video) video.pause() }).observe(film)
  }

  // The end: two rounds of push-ups for the way here.
  const last = new Actor($('#last'), stories, { side: c => Math.min(170, c.clientHeight * 0.72) }), far = $('#far')
  let way = 0, at = scrollY, came = false
  new IntersectionObserver(([e]) => { if (e.isIntersecting && !came) { came = true; last.play('pushup', clock()) } }, { threshold: 0.7 }).observe(last.canvas)
  last.canvas.addEventListener('click', () => { if (!last.isBusy) last.play(tricks[trick++ % tricks.length], clock(), { inPlace: true }) })
  // A phone has about 160 points of a page to an inch, a computer about 110.
  const inch = matchMedia('(pointer: coarse)').matches ? 160 : 110
  addEventListener('scroll', () => { way += Math.abs(scrollY - at); at = scrollY }, { passive: true })
  function theEnd(now) {
    last.tick(now)
    if (!isSeen.get(last.canvas)) return
    const metres = way / inch * 0.0254
    far.textContent = metres < 1 ? '' : `You scrolled about ${Math.round(metres)} metre${Math.round(metres) === 1 ? '' : 's'} (${Math.round(metres * 3.281)} feet) to get here. The alarm would like your legs to do that.`
  }

  rises()
  for (const e of [story, night, $('.sky')]) watch.observe(e)
  const frame = () => {
    const now = clock()
    if (isSeen.get(perch)) peeks(now)
    if (isSeen.get($('.sky'))) root.style.setProperty('--s', Math.round(scrollY / 2))
    if (isSeen.get(story)) oneBreak(now)
    if (isSeen.get(night)) oneDay()
    oneMedal(now); theEnd(now)
    requestAnimationFrame(frame)
  }
  requestAnimationFrame(frame)
}

if (root.classList.contains('live')) start().catch(() => root.classList.remove('live'))
