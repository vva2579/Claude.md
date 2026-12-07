// Usage: node run.mjs <GuiScript.luau> <outDir> [--no-anim]
// Runs the Luau script against the Roblox mock on a virtual clock and renders
// it over the low-poly scene:
//   preview.png           PC 1920x1080, after the open animation settles
//   preview-scrolled.png  same, scroll frames at the bottom
//   preview-phone.png     844x390 landscape @2x
//   preview.gif           animated interaction (open, hover, press, tabs, close)
//   figma.json            layout export for the Figma packer
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs'
import { dirname, resolve, join } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'
import { createRequire } from 'node:module'
import { LuauState } from 'luau-web'
import gifenc from 'gifenc'
const { GIFEncoder, quantize, applyPalette } = gifenc
import pngjs from 'pngjs'
const { PNG } = pngjs
import { sceneSVG, topbarHTML } from './scene.js'

const here = dirname(fileURLToPath(import.meta.url))
const require = createRequire(import.meta.url)
const { chromium } = require(join('/opt/node22/lib/node_modules', 'playwright'))

const args = process.argv.slice(2)
const [scriptPath, outDir] = args.filter((a) => !a.startsWith('--'))
const noAnim = args.includes('--no-anim')
if (!scriptPath || !outDir) { console.error('usage: node run.mjs <script.luau> <outDir>'); process.exit(1) }
mkdirSync(outDir, { recursive: true })
const MOCK_SRC = readFileSync(join(here, 'mock.luau'), 'utf8')
const USER_SRC = readFileSync(scriptPath, 'utf8')

// ---------------------------------------------------------------- simulation
async function createSim(vw, vh) {
  const state = await LuauState.createAsync()
  state.env.set('MOCK_CHUNK', state.loadstring(MOCK_SRC, 'mock', true), true)
  state.env.set('USER_CHUNK', state.loadstring(USER_SRC, 'GuiScript', true), true)
  state.env.set('VW', vw, true)
  state.env.set('VH', vh, true)
  const boot = state.loadstring(`
    MOCK = MOCK_CHUNK(VW, VH)
    setfenv(USER_CHUNK, setmetatable(MOCK.env, { __index = getfenv(0) }))
    MOCK.run(USER_CHUNK)
    return true
  `, 'boot', true)
  await boot()
  const call = async (src) => (await state.loadstring(src, 'call', true)())[0]
  return {
    step: (dt) => call(`MOCK.step(${dt}) return true`),
    full: async () => JSON.parse(await call('return MOCK.finish()')),
    diff: async () => JSON.parse(await call('return MOCK.diff()')),
    buttons: async () => JSON.parse(await call('return MOCK.buttons()')),
    fire: (id, ev) => call(`return MOCK.fire(${id}, ${JSON.stringify(ev)})`),
    advance: async (secs, fps = 30) => { for (let i = 0; i < Math.round(secs * fps); i++) await call(`MOCK.step(${1 / fps}) return true`) },
  }
}

// apply a property diff onto the JS copy of the tree
function indexTree(guis) {
  const map = new Map()
  const walk = (n) => { map.set(n.id, n); n.children.forEach(walk) }
  guis.forEach(walk)
  return map
}

// ---------------------------------------------------------------- page
const fontFaces = () => {
  const fs = (fam, pkg, weights) => weights.map((w) =>
    `@font-face{font-family:'${fam}';font-weight:${w};src:url('${pathToFileURL(join(here, 'node_modules/@fontsource', pkg, 'files', `${pkg}-latin-${w}-normal.woff2`)).href}') format('woff2');}`).join('\n')
  return [
    fs('Montserrat', 'montserrat', [400, 500, 600, 700, 800, 900]),
    fs('Fredoka', 'fredoka', [400, 500, 600, 700]),
    fs('Luckiest Guy', 'luckiest-guy', [400]),
    fs('Bangers', 'bangers', [400]),
    fs('Nunito', 'nunito', [400, 700, 800, 900]),
    fs('Oswald', 'oswald', [400, 500, 600, 700]),
    fs('Denk One', 'denk-one', [400]),
    fs('Titillium Web', 'titillium-web', [400, 600, 700, 900]),
  ].join('\n')
}
const CURSOR = `<svg id="cursor" width="34" height="40" viewBox="0 0 17 20" style="position:absolute;left:-100px;top:-100px;z-index:200000;display:none;filter:drop-shadow(0 2px 2px rgba(0,0,0,.5))"><path d="M1 1 L1 16 L5 12.5 L8 19 L11 17.6 L8 11.5 L13.5 11.5 Z" fill="#fff" stroke="#111" stroke-width="1.3" stroke-linejoin="round"/></svg>`

async function openPage(browser, vw, vh, dpr) {
  const html = `<!doctype html><html><head><meta charset="utf-8"><style>${fontFaces()}
    html,body{margin:0;padding:0;overflow:hidden;background:#000}
    #root{position:relative;width:${vw}px;height:${vh}px;overflow:hidden}
    .rbx{box-sizing:border-box}
  </style></head><body><div id="root">${sceneSVG(vw, vh)}<div id="gui" style="position:absolute;inset:0"></div>${topbarHTML()}${CURSOR}</div>
  <script>${readFileSync(join(here, 'renderer.js'), 'utf8')}</script></body></html>`
  const page = await browser.newPage({ viewport: { width: vw, height: vh }, deviceScaleFactor: dpr })
  const tmp = join(outDir, '.render.html')
  writeFileSync(tmp, html)
  await page.goto(pathToFileURL(resolve(tmp)).href)
  await page.evaluate(async () => {
    await document.fonts.ready
    const fams = ['Montserrat', 'Fredoka', 'Luckiest Guy', 'Bangers', 'Nunito', 'Oswald', 'Denk One', 'Titillium Web']
    await Promise.all(fams.flatMap((f) => [400, 700, 900].map((w) => document.fonts.load(`${w} 20px '${f}'`).catch(() => {}))))
  })
  return page
}
const draw = (page, guis, vw, vh, scroll = 0) => page.evaluate(({ guis, vw, vh, scroll }) => {
  window.__scrollFrac = scroll
  window.renderRobloxGui(guis, document.getElementById('gui'), vw, vh)
}, { guis, vw, vh, scroll })

// ---------------------------------------------------------------- stills
const browser = await chromium.launch()
const SETTLE = 1.5 // seconds of virtual time so open animations finish
const stills = [
  { name: 'preview.png', vw: 1920, vh: 1080, dpr: 1 },
  { name: 'preview-scrolled.png', vw: 1920, vh: 1080, dpr: 1, scroll: 1 },
  { name: 'preview-phone.png', vw: 844, vh: 390, dpr: 2 },
]
for (const shot of stills) {
  const sim = await createSim(shot.vw, shot.vh)
  await sim.advance(SETTLE)
  const guis = await sim.full()
  const page = await openPage(browser, shot.vw, shot.vh, shot.dpr)
  await draw(page, guis, shot.vw, shot.vh, shot.scroll || 0)
  await page.screenshot({ path: join(outDir, shot.name) })
  if (shot.name === 'preview.png') {
    writeFileSync(join(outDir, 'tree.json'), JSON.stringify(guis, null, 1))
    writeFileSync(join(outDir, 'figma.json'), JSON.stringify(await page.evaluate(() => window.__fig)))
    console.log(`${shot.name}: ${await page.evaluate(() => document.querySelectorAll('#gui .rbx').length)} gui objects`)
  }
  await page.close()
}

// ---------------------------------------------------------------- animation
if (!noAnim) {
  const FPS = 15
  const VW = 1920, VH = 1080
  const sim = await createSim(VW, VH)
  const buttons = await sim.buttons()
  // pick interaction targets by name (override with anim.json next to the script)
  const ovPath = join(dirname(scriptPath), 'anim.json')
  const ov = existsSync(ovPath) ? JSON.parse(readFileSync(ovPath, 'utf8')) : {}
  const find = (re, not) => buttons.filter((b) => re.test(b.path) && !(not && not.test(b.path)))
  const buy = ov.buy ? find(new RegExp(ov.buy))[0] : find(/buy|price/i)[0]
  const own = (re) => buttons.filter((b) => re.test(b.path.split('/').pop()))
  const tabs = ov.tabs ? ov.tabs.map((t) => find(new RegExp(t))[0]).filter(Boolean)
    : own(/tab/i).length >= 2 ? own(/tab/i) : find(/tab/i, /close|buy|active/i)
  const close = ov.close ? find(new RegExp(ov.close))[0] : find(/close/i)[0]
  // timeline: [time, action, target]
  const T = []
  let t = 1.1
  const click = (b) => {
    if (!b) return
    T.push([t, 'move', b]); t += 0.35
    T.push([t, 'MouseEnter', b]); t += 0.35
    T.push([t, 'MouseButton1Down', b]); t += 0.15
    T.push([t, 'MouseButton1Up', b]); T.push([t, 'MouseButton1Click', b]); T.push([t, 'Activated', b]); t += 0.45
  }
  click(buy)
  if (buy) { T.push([t, 'MouseLeave', buy]); t += 0.1 }
  for (const tab of tabs.slice(1, 3)) { click(tab); T.push([t, 'MouseLeave', tab]); t += 0.6 }
  if (tabs[0]) { click(tabs[0]); T.push([t, 'MouseLeave', tabs[0]]); t += 0.5 }
  click(close)
  const END = t + 1.0
  console.log(`anim targets: buy=${buy?.path} tabs=${tabs.map((x) => x.path.split('/').pop()).join(',')} close=${close?.path}`)

  const page = await openPage(browser, VW, VH, 0.4)
  let guis = await sim.full()
  let index = indexTree(guis)
  const gif = GIFEncoder()
  let cursor = null
  let cursorFrom = null, moveStart = 0, cursorTarget = null
  const frames = Math.round(END * FPS)
  let ti = 0
  for (let f = 0; f <= frames; f++) {
    const now = f / FPS
    while (ti < T.length && T[ti][0] <= now + 1e-9) {
      const [, action, b] = T[ti++]
      if (action === 'move') { cursorTarget = b.id; cursorFrom = cursor; moveStart = now }
      else await sim.fire(b.id, action)
    }
    if (f > 0) {
      await sim.step(1 / FPS)
      const d = await sim.diff()
      if (d.full) { guis = d.full; index = indexTree(guis) } else {
        for (const [id, props] of Object.entries(d.d)) {
          const n = index.get(+id)
          if (n) Object.assign(n.props, props)
        }
      }
    }
    await draw(page, guis, VW, VH)
    // cursor glides toward the target element's centre
    if (cursorTarget !== null) {
      const c = await page.evaluate((id) => {
        const el = document.querySelector(`[data-id="${id}"]`)
        if (!el) return null
        const r = el.getBoundingClientRect()
        return { x: r.left + r.width / 2, y: r.top + r.height / 2 }
      }, cursorTarget)
      if (c) {
        const from = cursorFrom || { x: VW * 0.62, y: VH * 0.78 }
        const k = Math.min(1, (now - moveStart) / 0.3)
        const e = 1 - Math.pow(1 - k, 3)
        cursor = { x: from.x + (c.x - from.x) * e, y: from.y + (c.y - from.y) * e }
      }
    }
    await page.evaluate((c) => {
      const el = document.getElementById('cursor')
      if (!c) { el.style.display = 'none'; return }
      el.style.display = 'block'; el.style.left = c.x - 3 + 'px'; el.style.top = c.y - 3 + 'px'
    }, cursor)
    const png = PNG.sync.read(await page.screenshot())
    const palette = quantize(png.data, 256)
    gif.writeFrame(applyPalette(png.data, palette), png.width, png.height, { palette, delay: 1000 / FPS })
  }
  gif.finish()
  writeFileSync(join(outDir, 'preview.gif'), gif.bytes())
  console.log(`preview.gif: ${frames + 1} frames`)
  await page.close()
}
await browser.close()
