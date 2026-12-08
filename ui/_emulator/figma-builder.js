// Runs inside Figma (use_figma). Rebuilds a packed store design as editable layers.
const FONT_CACHE = {}
async function font(fam, wt) {
  const key = fam + wt
  if (FONT_CACHE[key]) return FONT_CACHE[key]
  const all = (FONT_CACHE.__list ||= await figma.listAvailableFontsAsync())
  const styles = all.filter((f) => f.fontName.family === fam).map((f) => f.fontName.style)
  const want = { 400: ['Regular'], 500: ['Medium', 'Regular'], 600: ['SemiBold', 'Semi Bold', 'Bold'], 700: ['Bold', 'SemiBold'], 800: ['ExtraBold', 'Extra Bold', 'Bold'], 900: ['Black', 'Bold'] }[wt] || ['Regular']
  let fn = null
  for (const w of want) if (styles.includes(w)) { fn = { family: fam, style: w }; break }
  if (!fn && styles.length) fn = { family: fam, style: styles.includes('Regular') ? 'Regular' : styles[0] }
  if (!fn) fn = { family: 'Inter', style: 'Bold' }
  await figma.loadFontAsync(fn)
  FONT_CACHE[key] = fn
  return fn
}
function paint(c) {
  if (!c) return []
  const [h, a] = c.split(':')
  const v = (i) => parseInt(h.slice(i, i + 2), 16) / 255
  return [{ type: 'SOLID', color: { r: v(0), g: v(2), b: v(4) }, opacity: a === undefined ? 1 : +a }]
}
function place(n, x, y, w, h, rot) {
  if (!rot) { n.x = x; n.y = y; return }
  const a = (rot * Math.PI) / 180, cs = Math.cos(a), sn = Math.sin(a)
  const cx = x + w / 2, cy = y + h / 2
  n.relativeTransform = [[cs, -sn, cx - (cs * w / 2 - sn * h / 2)], [sn, cs, cy - (sn * w / 2 + cs * h / 2)]]
}
function stroke(n, st) {
  if (!st) return
  n.strokes = paint(st[1]); n.strokeWeight = st[0]; n.strokeAlign = 'OUTSIDE'
}
let COUNT = 0
const MAP = {}
let IDS = {}
async function build(d, parent) {
  COUNT++
  if (!d) return
  const t = d[0]
  if (t === 'F' || t === 'R') {
    const n = t === 'F' ? figma.createFrame() : figma.createRectangle()
    parent.appendChild(n)
    n.name = d[1] || (t === 'F' ? 'Group' : 'Rect')
    n.resize(Math.max(d[4], 0.01), Math.max(d[5], 0.01))
    n.fills = paint(d[7])
    if (d[8]) n.cornerRadius = d[8]
    stroke(n, d[9])
    place(n, d[2], d[3], d[4], d[5], d[6])
    if (t === 'F') {
      const cf = String(d[10]).split(':')
      n.clipsContent = cf[0] === '1'
      if (cf[1]) n.opacity = +cf[1]
      for (const k of d[11]) await build(k, n)
      if (d[12] !== undefined) MAP[d[12]] = n.id
    }
    return n
  }
  if (t === 'O') {
    const [, x, y, w, h, c] = d
    return build(['V', 'Shape', x, y, `${c} 0 ${w - c} 0 ${w} ${c} ${w} ${h - c} ${w - c} ${h} ${c} ${h} 0 ${h - c} 0 ${c}`, d[6]], parent)
  }
  if (t === 'V') {
    const n = figma.createVector()
    parent.appendChild(n)
    n.name = d[1] || 'Shape'
    const nums = d[4].split(' ')
    let path = ''
    for (let i = 0; i < nums.length; i += 2) path += (i ? ' L ' : 'M ') + nums[i] + ' ' + nums[i + 1]
    n.vectorPaths = [{ windingRule: 'NONZERO', data: path + ' Z' }]
    n.fills = paint(d[5]); n.strokes = []
    n.x = d[2]; n.y = d[3]
    return n
  }
  if (t === 'T') {
    const [, name, x, y, w, h, rot, text, fam, wt, size, color, ax, ay, st, wrap] = d
    const n = figma.createText()
    parent.appendChild(n)
    n.fontName = await font(fam, wt)
    n.name = name
    n.characters = text
    n.fontSize = size
    n.fills = paint(color)
    n.textAlignHorizontal = ax === 'L' ? 'LEFT' : ax === 'R' ? 'RIGHT' : 'CENTER'
    n.textAlignVertical = 'CENTER'
    stroke(n, st)
    if (wrap) {
      n.textAutoResize = 'HEIGHT'; n.resize(Math.max(w, 1), n.height)
      place(n, x, y + (h - n.height) / 2, w, n.height, rot)
    } else {
      n.textAutoResize = 'WIDTH_AND_HEIGHT'
      const nx = ax === 'L' ? x : ax === 'R' ? x + w - n.width : x + (w - n.width) / 2
      place(n, nx, y + (h - n.height) / 2, n.width, n.height, rot)
    }
    return n
  }
  if (t === 'L') return lowpoly(parent, d[1], d[2], d[3])
  if (t === 'Y') return rays(parent, d[1], d[2], d[3])
}
function shade(c, t) {
  const to = t >= 0 ? 1 : 0, k = Math.abs(t)
  return { r: c.r + (to - c.r) * k, g: c.g + (to - c.g) * k, b: c.b + (to - c.b) * k }
}
function lowpoly(parent, x, y, params) {
  const [w, h, R, G, B, seed, cell, grad, jitter] = params.split(',').map(Number)
  const base = { r: R, g: G, b: B }
  let s = seed
  const rand = () => (s = (s * 16807) % 2147483647) / 2147483647
  const field = figma.createFrame()
  parent.appendChild(field)
  field.name = 'LowPoly'; field.fills = []; field.clipsContent = false
  field.resize(w, h); field.x = x; field.y = y
  const cols = Math.ceil(w / cell), rows = Math.ceil(h / cell), cw = w / cols, ch = h / rows
  for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) {
    const t = grad * (0.5 - (r + 0.5) / rows)
    const a = shade(base, t + (rand() - 0.5) * jitter)
    const b = shade(base, t + 0.04 + (rand() - 0.5) * jitter)
    const rect = figma.createRectangle()
    field.appendChild(rect)
    rect.name = 'Cell'; rect.resize(cw + 1, ch + 1); rect.x = c * cw; rect.y = r * ch
    rect.fills = [{ type: 'SOLID', color: a }]
    const v = figma.createVector()
    field.appendChild(v)
    v.name = 'Facet'
    const W = cw + 1, H = ch + 1
    v.vectorPaths = [{ windingRule: 'NONZERO', data: (r + c) % 2 === 0 ? `M 0 0 L ${W} 0 L 0 ${H} Z` : `M 0 0 L ${W} 0 L ${W} ${H} Z` }]
    v.fills = [{ type: 'SOLID', color: b }]; v.strokes = []
    v.x = c * cw; v.y = r * ch
    COUNT += 2
  }
  return field
}
function rays(parent, x, y, params) {
  const [cx, cy, count, len, width, R, G, B, tr] = params.split(',').map(Number)
  const g = figma.createFrame()
  parent.appendChild(g)
  g.name = 'Rays'; g.fills = []; g.clipsContent = false; g.resize(1, 1); g.x = x; g.y = y
  for (let i = 0; i < count; i++) {
    const r = figma.createRectangle()
    g.appendChild(r)
    r.name = 'Ray'; r.resize(width, len * 2)
    r.fills = [{ type: 'SOLID', color: { r: R, g: G, b: B }, opacity: 1 - tr }]
    place(r, cx - width / 2, cy - len, width, len * 2, (i * 180) / count)
    COUNT++
  }
  return g
}
async function buildRoot(D, pageName) {
  let page = figma.currentPage
  if (pageName) {
    page = figma.root.children.find((pg) => pg.name === pageName) || (() => { const pg = figma.createPage(); pg.name = pageName; return pg })()
    await figma.setCurrentPageAsync(page)
  }
  let maxX = 0
  for (const c of page.children) maxX = Math.max(maxX, c.x + c.width)
  const root = await build(D, page)
  root.x = page.children.length > 1 ? maxX + 200 : 0
  root.y = 0
  return { rootId: root.id, map: MAP, count: COUNT }
}
async function fillParts(P, ids) {
  IDS = ids
  const done = []
  for (const p of P) {
    const target = await figma.getNodeByIdAsync(IDS[p.id] || MAP[p.id])
    if (!target || target.type !== 'FRAME') { done.push({ id: p.id, missing: true }); continue }
    for (const k of p.kids) await build(k, target)
    done.push({ id: p.id, ok: true })
  }
  return { done, count: COUNT, map: MAP }
}
