// Usage: node run.mjs <GuiScript.luau> <outDir> [--hover]
// Runs the Luau script against the Roblox mock, renders the resulting
// ScreenGuis over the low-poly scene at PC (1920x1080) and phone (844x390,
// landscape) sizes, and writes preview.png, preview-phone.png and layout.json.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { dirname, resolve, join } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'
import { createRequire } from 'node:module'
import { LuauState } from 'luau-web'
import { sceneSVG, topbarHTML } from './scene.js'

const here = dirname(fileURLToPath(import.meta.url))
const require = createRequire(import.meta.url)
const { chromium } = require(join('/opt/node22/lib/node_modules', 'playwright'))

const [scriptPath, outDir] = process.argv.slice(2)
if (!scriptPath || !outDir) { console.error('usage: node run.mjs <script.luau> <outDir>'); process.exit(1) }
mkdirSync(outDir, { recursive: true })
const MOCK_SRC = readFileSync(join(here, 'mock.luau'), 'utf8')
const USER_SRC = readFileSync(scriptPath, 'utf8')

async function runLuau(vw, vh) {
  const state = await LuauState.createAsync()
  state.env.set('MOCK_CHUNK', state.loadstring(MOCK_SRC, 'mock', true), true)
  state.env.set('USER_CHUNK', state.loadstring(USER_SRC, 'GuiScript', true), true)
  state.env.set('VW', vw, true)
  state.env.set('VH', vh, true)
  const driver = state.loadstring(`
    local mock = MOCK_CHUNK(VW, VH)
    local fn = USER_CHUNK
    setfenv(fn, setmetatable(mock.env, { __index = getfenv(0) }))
    local ok, runErr = pcall(fn)
    if not ok then error("runtime: " .. tostring(runErr)) end
    return mock.finish()
  `, 'driver', true)
  const [json] = await driver()
  return JSON.parse(json)
}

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

const browser = await chromium.launch()
const shots = [
  { name: 'preview.png', vw: 1920, vh: 1080, dpr: 1 },
  { name: 'preview-scrolled.png', vw: 1920, vh: 1080, dpr: 1, scroll: 1 },
  { name: 'preview-phone.png', vw: 844, vh: 390, dpr: 2 },
]
for (const shot of shots) {
  const guis = await runLuau(shot.vw, shot.vh)
  if (shot.name === 'preview.png') writeFileSync(join(outDir, 'tree.json'), JSON.stringify(guis, null, 1))
  const html = `<!doctype html><html><head><meta charset="utf-8"><style>${fontFaces()}
    html,body{margin:0;padding:0;overflow:hidden;background:#000}
    #root{position:relative;width:${shot.vw}px;height:${shot.vh}px;overflow:hidden}
    .rbx{box-sizing:border-box}
  </style></head><body><div id="root">${sceneSVG(shot.vw, shot.vh)}<div id="gui" style="position:absolute;inset:0"></div>${topbarHTML()}</div>
  <script>${readFileSync(join(here, 'renderer.js'), 'utf8')}</script></body></html>`
  const page = await browser.newPage({ viewport: { width: shot.vw, height: shot.vh }, deviceScaleFactor: shot.dpr })
  const tmp = join(outDir, '.render.html')
  writeFileSync(tmp, html)
  await page.goto(pathToFileURL(resolve(tmp)).href)
  await page.evaluate(() => document.fonts.ready)
  await page.evaluate(async () => {
    const fams = ['Montserrat', 'Fredoka', 'Luckiest Guy', 'Bangers', 'Nunito', 'Oswald', 'Denk One', 'Titillium Web']
    await Promise.all(fams.flatMap((f) => [400, 700, 900].map((w) => document.fonts.load(`${w} 20px '${f}'`).catch(() => {}))))
  })
  await page.evaluate((f) => { window.__scrollFrac = f }, shot.scroll || 0)
  await page.evaluate(({ guis, vw, vh }) => window.renderRobloxGui(guis, document.getElementById('gui'), vw, vh), { guis, vw: shot.vw, vh: shot.vh })
  await page.screenshot({ path: join(outDir, shot.name) })
  if (shot.name === 'preview.png') {
    // flattened layout for importing into Figma
    const layout = await page.evaluate(() => {
      const out = []
      const rootR = document.getElementById('root').getBoundingClientRect()
      document.querySelectorAll('#gui .rbx').forEach((el) => {
        const cs = getComputedStyle(el)
        out.push({ name: el.dataset.name, cls: el.className.replace('rbx ', ''), transform: cs.transform })
      })
      return out.length
    })
    console.log(`${shot.name}: ${layout} gui objects`)
    const fig = await page.evaluate(() => window.__fig)
    writeFileSync(join(outDir, 'figma.json'), JSON.stringify(fig))
  }
  await page.close()
}
await browser.close()
