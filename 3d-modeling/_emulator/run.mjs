// Usage: node run.mjs <BuildScript.luau> <outDir> [--size 640] [--fps 25]
// Runs a Roblox Tool build script against the mock (Luau/WASM), gives the
// tool to an R6 character, runs the tool's LocalScripts, then plays a
// timeline (equip, idle, swing, swing, idle) on a virtual clock and renders:
//   preview.png  character holding the tool (idle) + hero shot of the tool
//   preview.gif  the timeline, labelled by phase
// An optional anim.json next to the script overrides the timeline:
//   { "events": [{ "t": 0.5, "do": "equip" }, { "t": 3.2, "do": "activate" }], "duration": 6.6 }
import { readFileSync, writeFileSync, mkdirSync, existsSync, rmSync } from 'node:fs'
import { dirname, resolve, join, extname } from 'node:path'
import { fileURLToPath } from 'node:url'
import { createRequire } from 'node:module'
import { createServer } from 'node:http'
import { execFileSync } from 'node:child_process'
import { tmpdir } from 'node:os'
import { LuauState } from 'luau-web'

const here = dirname(fileURLToPath(import.meta.url))
const require = createRequire(import.meta.url)
const { chromium } = require(join('/opt/node22/lib/node_modules', 'playwright'))

const argv = process.argv.slice(2)
const flag = (name, def) => { const i = argv.indexOf(name); return i >= 0 ? argv[i + 1] : def }
const positional = argv.filter((a, i) => !a.startsWith('--') && !(i > 0 && argv[i - 1].startsWith('--')))
const [scriptPath, outDir] = positional
if (!scriptPath || !outDir) { console.error('usage: node run.mjs <script.luau> <outDir>'); process.exit(1) }
const SIZE = Number(flag('--size', 560))
const IMPORT_DIR = flag('--import', null) // folder with layout.json + sword.glb (Blender export)
const layoutFile = IMPORT_DIR && JSON.parse(readFileSync(join(IMPORT_DIR, 'layout.json'), 'utf8'))
const FPS = Number(flag('--fps', 25))
mkdirSync(outDir, { recursive: true })
const MOCK_SRC = readFileSync(join(here, 'mock3d.luau'), 'utf8')
const USER_SRC = readFileSync(scriptPath, 'utf8')
const animPath = join(dirname(resolve(scriptPath)), 'anim.json')
const anim = existsSync(animPath) ? JSON.parse(readFileSync(animPath, 'utf8')) : {}
const EVENTS = anim.events || [
  { t: 0.5, do: 'equip' },
  { t: 3.3, do: 'activate' },
  { t: 3.35, do: 'deactivate' },
  { t: 4.5, do: 'activate' },
  { t: 4.55, do: 'deactivate' },
]
const DURATION = anim.duration || 6.8
const LABELS = anim.labels || [
  { from: 0, to: 0.5, text: 'Unequipped' },
  { from: 0.5, to: 1.5, text: 'Equip' },
  { from: 1.5, to: 3.3, text: 'Idle (held)' },
  { from: 3.3, to: 4.3, text: 'Swing 1' },
  { from: 4.3, to: 4.5, text: 'Idle (held)' },
  { from: 4.5, to: 5.5, text: 'Swing 2 (combo)' },
  { from: 5.5, to: 99, text: 'Idle (held)' },
]

// ---------------------------------------------------------------- simulation
const state = await LuauState.createAsync()
state.env.set('MOCK_CHUNK', state.loadstring(MOCK_SRC, 'mock3d', true), true)
state.env.set('USER_CHUNK', state.loadstring(USER_SRC, 'BuildScript', true), true)
const call = async (src) => (await state.loadstring(src, 'call', true)())[0]
await call('MOCK = MOCK_CHUNK() return true')
if (layoutFile) {
  const list = Object.entries(layoutFile.parts).map(([name, p]) =>
    `{name=${JSON.stringify(name)},size={${p.size.join(',')}},pos={${p.pos.join(',')}}}`)
  await call(`MOCK.importMeshes(${JSON.stringify(layoutFile.model)}, {${list.join(',')}}, {0, 4, 12}) return true`)
}
await call('MOCK.run(USER_CHUNK, nil) return true')
// let deferred work in the build script settle
await call('MOCK.step(1/60) return true')
const errs0 = await call('return MOCK.errors()')
if (errs0) { console.error(errs0); process.exit(1) }
const hasTool = await call('TOOL = MOCK.findTool() return TOOL ~= nil')
if (!hasTool) { console.error('no Tool found after running the build script'); process.exit(1) }
await call('MOCK.makeR6(0, 3, 0, 0) MOCK.toBackpack(TOOL) return true')
const restPose = JSON.parse(await call('return MOCK.toolRestPose(TOOL)'))
// start the tool's scripts, as the engine does once the tool is in the backpack
const nScripts = await call('SCRIPTS = MOCK.toolScripts(TOOL) return #SCRIPTS')
for (let i = 1; i <= nScripts; i++) {
  const src = await call(`return MOCK.sourceOf(SCRIPTS[${i}])`)
  const cls = await call(`return MOCK.classOf(SCRIPTS[${i}])`)
  state.env.set('TOOL_CHUNK', state.loadstring(src, `Tool${cls}${i}`, true), true)
  await call(`MOCK.run(TOOL_CHUNK, SCRIPTS[${i}]) return true`)
}
const frames = []
const dt = 1 / FPS
const pending = [...EVENTS].sort((a, b) => a.t - b.t)
for (let f = 0; f < Math.round(DURATION * FPS); f++) {
  const t = f * dt
  while (pending.length && pending[0].t <= t + 1e-6) {
    const ev = pending.shift()
    const fn = { equip: 'equip', unequip: 'unequip', activate: 'activate', deactivate: 'deactivate' }[ev.do]
    await call(`MOCK.${fn}(TOOL) return true`)
  }
  await call(`MOCK.step(${dt}) return true`)
  const snap = JSON.parse(await call('return MOCK.snapshot()'))
  snap.label = (LABELS.find((l) => t >= l.from && t < l.to) || {}).text || ''
  frames.push(snap)
}
const errs = await call('return MOCK.errors()')
if (errs) { console.error(errs); process.exit(1) }
console.log(`simulated ${frames.length} frames, ${nScripts} tool script(s)`)

// ---------------------------------------------------------------- render
const MIME = { '.js': 'text/javascript', '.mjs': 'text/javascript', '.html': 'text/html', '.json': 'application/json' }
const server = createServer((req, res) => {
  const url = decodeURIComponent(req.url.split('?')[0])
  if (url === '/') {
    res.writeHead(200, { 'content-type': 'text/html' })
    res.end(PAGE)
    return
  }
  if (url === '/asset/sword.glb' && IMPORT_DIR) {
    res.writeHead(200, { 'content-type': 'model/gltf-binary' })
    res.end(readFileSync(join(IMPORT_DIR, 'sword.glb')))
    return
  }
  const file = join(here, url)
  if (!file.startsWith(here) || !existsSync(file)) { res.writeHead(404); res.end(); return }
  res.writeHead(200, { 'content-type': MIME[extname(file)] || 'application/octet-stream' })
  res.end(readFileSync(file))
})
await new Promise((r) => server.listen(0, r))
const port = server.address().port
const PAGE = `<!doctype html><html><head><meta charset="utf-8">
<script type="importmap">{"imports":{"three":"/node_modules/three/build/three.module.js","three/addons/":"/node_modules/three/examples/jsm/"}}</script>
<style>body{margin:0;background:#111}</style></head><body>
<script type="module">
import { View, THREE } from '/renderer.js'
import { loadMeshes } from '/renderer.js'
window.ready = (async () => {
  await loadMeshes(${IMPORT_DIR ? "'/asset/sword.glb'" : 'null'})
  window.View = View; window.THREE = THREE
})()
</script></body></html>`

const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] })
const page = await browser.newPage()
page.on('console', (m) => { if (m.type() === 'error') console.error('[page]', m.text()) })
page.on('pageerror', (e) => console.error('[page]', e.message))
await page.goto(`http://localhost:${port}/`)
await page.waitForFunction(() => window.View)

const CAM = anim.camera || { pos: [6.2, 5.3, -8.6], target: [0.4, 4.0, -0.9], fov: 40 }

// GIF frames
const tmp = join(tmpdir(), `rbx3d-${process.pid}`)
rmSync(tmp, { recursive: true, force: true })
mkdirSync(tmp, { recursive: true })
await page.evaluate(({ size, cam, fps }) => {
  const c = document.createElement('canvas')
  c.width = size; c.height = size
  window.view = new window.View(c, { width: size, height: size })
  window.view.look(cam.pos, cam.target, cam.fov)
  window.out = document.createElement('canvas')
  window.out.width = size; window.out.height = size
  window.dt = 1 / fps
  window.renderFrame = (frame) => {
    window.view.setFrame(frame, window.dt)
    window.view.render()
    const g = window.out.getContext('2d')
    g.drawImage(window.view.renderer.domElement, 0, 0)
    if (frame.label) {
      g.font = 'bold 22px sans-serif'
      const w = g.measureText(frame.label).width + 24
      g.fillStyle = 'rgba(15,18,25,0.72)'
      g.beginPath(); g.roundRect(14, 14, w, 38, 10); g.fill()
      g.fillStyle = '#ffffff'
      g.fillText(frame.label, 26, 41)
    }
    return window.out.toDataURL('image/png')
  }
}, { size: SIZE, cam: CAM, fps: FPS })
for (let i = 0; i < frames.length; i++) {
  const url = await page.evaluate((f) => window.renderFrame(f), frames[i])
  writeFileSync(join(tmp, `f${String(i).padStart(4, '0')}.png`), Buffer.from(url.split(',')[1], 'base64'))
}
execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-framerate', String(FPS), '-i', join(tmp, 'f%04d.png'),
  '-vf', 'split[a][b];[a]palettegen=max_colors=160:stats_mode=diff[p];[b][p]paletteuse=dither=sierra2_4a:diff_mode=rectangle',
  '-loop', '0', join(outDir, 'preview.gif')])

const SHEET = flag('--sheet', null) // contact sheet of every 3rd frame, for checking motion
if (SHEET) execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-framerate', String(FPS), '-i', join(tmp, 'f%04d.png'),
  '-vf', `select='not(mod(n\\,3))',scale=240:-1,tile=8x${Math.ceil(frames.length / 3 / 8)}`, '-frames:v', '1', SHEET])

// ---------------------------------------------------------------- preview.png
// Left: character holding the tool (idle frame). Right: hero shot of the tool.
const idleT = anim.stillAt ?? 2.6
const still = frames[Math.min(frames.length - 1, Math.round(idleT * FPS))]
const toolName = await call('return TOOL.Name')
const pngUrl = await page.evaluate(async ({ still, rest, title, cam }) => {
  const W = 1600, H = 900
  const THREE = window.THREE
  // character view: replay a few frames so particles are populated
  const cv = document.createElement('canvas')
  cv.width = 800; cv.height = 900
  const v1 = new window.View(cv, { width: 800, height: 900 })
  v1.look(cam.pos, cam.target, cam.fov * 1.06)
  for (let i = 0; i < 40; i++) v1.setFrame(still, 1 / 25)
  v1.render()
  // hero view: tool parts in Handle space, displayed diagonally
  const hv = document.createElement('canvas')
  hv.width = 800; hv.height = 900
  const v2 = new window.View(hv, { width: 800, height: 900, background: 'hero', shadows: false })
  const display = new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(0.12, 0.5, -0.62, 'ZYX'))
  const toolParts = still.parts.filter((p) => rest[p.name] && p.model !== 'Player1' && p.model !== 'Workspace')
  const box = new THREE.Box3()
  const heroParts = toolParts.map((p) => {
    const c = rest[p.name]
    const m = new THREE.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1)
    const w = display.clone().multiply(m)
    const e = w.elements
    for (const sx of [-0.5, 0.5]) for (const sy of [-0.5, 0.5]) for (const sz of [-0.5, 0.5]) {
      box.expandByPoint(new THREE.Vector3(sx * p.size[0], sy * p.size[1], sz * p.size[2]).applyMatrix4(w))
    }
    return { ...p, cf: [e[12], e[13], e[14], e[0], e[4], e[8], e[1], e[5], e[9], e[2], e[6], e[10]] }
  })
  // length along the handle's Y axis, in studs
  let ymin = Infinity, ymax = -Infinity
  for (const p of toolParts) {
    const c = rest[p.name]
    for (const sx of [-0.5, 0.5]) for (const sy of [-0.5, 0.5]) for (const sz of [-0.5, 0.5]) {
      const y = c[1] + c[6] * sx * p.size[0] + c[7] * sy * p.size[1] + c[8] * sz * p.size[2]
      ymin = Math.min(ymin, y); ymax = Math.max(ymax, y)
    }
  }
  const center = box.getCenter(new THREE.Vector3())
  const size = box.getSize(new THREE.Vector3())
  const dist = Math.max(size.y / (2 * Math.tan(THREE.MathUtils.degToRad(15))), size.x / (2 * Math.tan(THREE.MathUtils.degToRad(15)) * (800 / 900))) * 1.12
  v2.look([center.x, center.y, center.z - dist], [center.x, center.y, center.z], 30)
  v2.sun.position.set(-4, 10, -12)
  v2.setFrame({ t: 0, parts: heroParts, lights: [], emitters: [], trails: [], emits: [] }, 0)
  v2.render()
  const out = document.createElement('canvas')
  out.width = W; out.height = H
  const g = out.getContext('2d')
  g.drawImage(cv, 0, 0)
  g.drawImage(hv, 800, 0)
  g.fillStyle = 'rgba(15,18,25,0.72)'
  g.font = 'bold 30px sans-serif'
  const tw = g.measureText(title).width
  g.beginPath(); g.roundRect(20, 20, tw + 32, 50, 12); g.fill()
  g.fillStyle = '#fff'; g.fillText(title, 36, 56)
  const len = `Length ${(ymax - ymin).toFixed(2)} studs  |  R6 character 5 studs`
  g.font = '20px sans-serif'
  const lw = g.measureText(len).width
  g.fillStyle = 'rgba(255,255,255,0.10)'
  g.beginPath(); g.roundRect(820, 20, lw + 28, 40, 10); g.fill()
  g.fillStyle = '#e8ecf4'; g.fillText(len, 834, 47)
  return { url: out.toDataURL('image/png'), length: ymax - ymin }
}, { still, rest: restPose, title: toolName, cam: CAM })
writeFileSync(join(outDir, 'preview.png'), Buffer.from(pngUrl.url.split(',')[1], 'base64'))
console.log(`tool "${toolName}" length ${pngUrl.length.toFixed(2)} studs -> ${outDir}`)
await browser.close()
server.close()
rmSync(tmp, { recursive: true, force: true })
