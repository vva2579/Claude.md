// Roblox GUI renderer: lays out a serialized ScreenGui tree the way the
// Roblox engine does (UDim2, AnchorPoint, UIPadding, UIListLayout,
// UIGridLayout, constraints, UIScale, UICorner, UIStroke, UIGradient,
// TextScaled, ClipsDescendants rules) and emits absolutely positioned DOM.
/* eslint-disable */
(function () {
  const TOPBAR = 58

  const FONT_ENUM = {
    Legacy: ['Arial', 400], Arial: ['Arial', 400], ArialBold: ['Arial', 700],
    SourceSans: ['Arial', 400], SourceSansBold: ['Arial', 700], SourceSansSemibold: ['Arial', 600],
    Gotham: ['Montserrat', 400], GothamMedium: ['Montserrat', 500], GothamSemibold: ['Montserrat', 600],
    GothamBold: ['Montserrat', 700], GothamBlack: ['Montserrat', 900],
    BuilderSans: ['Montserrat', 400], BuilderSansMedium: ['Montserrat', 500], BuilderSansBold: ['Montserrat', 700],
    BuilderSansExtraBold: ['Montserrat', 800],
    FredokaOne: ['Fredoka', 600], LuckiestGuy: ['Luckiest Guy', 400], Bangers: ['Bangers', 400],
    Nunito: ['Nunito', 400], Oswald: ['Oswald', 500], DenkOne: ['Denk One', 400], TitilliumWeb: ['Titillium Web', 400],
    Montserrat: ['Montserrat', 400],
  }
  const FAMILY = {
    GothamSSm: 'Montserrat', BuilderSans: 'Montserrat', Montserrat: 'Montserrat', FredokaOne: 'Fredoka',
    LuckiestGuy: 'Luckiest Guy', Bangers: 'Bangers', Nunito: 'Nunito', Oswald: 'Oswald', DenkOne: 'Denk One',
    TitilliumWeb: 'Titillium Web', SourceSansPro: 'Arial', Arial: 'Arial', LegacyArial: 'Arial',
  }
  const WEIGHT = { Thin: 100, ExtraLight: 200, Light: 300, Regular: 400, Medium: 500, SemiBold: 600, Bold: 700, ExtraBold: 800, Heavy: 900 }

  function fontOf(p) {
    if (p.FontFace) {
      const f = p.FontFace
      let fam = f.Family || ''
      let weight = WEIGHT[(f.Weight || 'FontWeight.Regular').split('.')[1]] || 400
      if (fam.startsWith('enum:')) {
        const e = FONT_ENUM[fam.slice(5)] || ['Arial', 400]
        return { family: e[0], weight: e[1] }
      }
      const m = fam.match(/families\/([A-Za-z]+)\.json/)
      const name = m ? m[1] : 'Arial'
      if (name === 'FredokaOne') weight = Math.max(weight, 600)
      return { family: FAMILY[name] || 'Arial', weight, italic: (f.Style || '').endsWith('Italic') }
    }
    const e = FONT_ENUM[(p.Font || 'Font.Legacy').split('.')[1]] || ['Arial', 400]
    return { family: e[0], weight: e[1] }
  }

  const c3 = (c, a = 1) => `rgba(${Math.round(c.R * 255)},${Math.round(c.G * 255)},${Math.round(c.B * 255)},${+a.toFixed(4)})`
  const en = (v) => (v ? String(v).split('.')[1] : undefined)
  const ud = (u, size) => (u ? u.Scale * size + u.Offset : 0)

  function comps(node) {
    const out = {}
    for (const ch of node.children) {
      if (!ch.class.startsWith('UI')) continue
      if (ch.props.Enabled === false) continue
      if (!out[ch.class]) out[ch.class] = ch.props
    }
    return out
  }
  const isGui = (n) => ['Frame', 'CanvasGroup', 'ScrollingFrame', 'TextLabel', 'TextButton', 'TextBox', 'ImageLabel', 'ImageButton'].includes(n.class)
  const isText = (n) => ['TextLabel', 'TextButton', 'TextBox'].includes(n.class)

  // ---------------------------------------------------------------- text
  const measurer = document.createElement('div')
  measurer.style.cssText = 'position:absolute;left:-99999px;top:0;visibility:hidden;line-height:normal;'
  document.body.appendChild(measurer)

  function setFont(el, p, size) {
    const f = fontOf(p)
    el.style.fontFamily = `'${f.family}', Arial, sans-serif`
    el.style.fontWeight = f.weight
    el.style.fontStyle = f.italic ? 'italic' : 'normal'
    el.style.fontSize = size + 'px'
    el.style.lineHeight = (p.LineHeight || 1) * 1.2
  }
  function richHTML(text) {
    return text
      .replace(/<br\s*\/?>/g, '\n')
      .replace(/<font([^>]*)>/g, (_, attrs) => {
        let css = ''
        const col = attrs.match(/color="([^"]+)"/)
        if (col) {
          let v = col[1]
          const rgb = v.match(/rgb\((\d+),\s*(\d+),\s*(\d+)\)/)
          if (rgb) v = `rgb(${rgb[1]},${rgb[2]},${rgb[3]})`
          css += `color:${v};`
        }
        const sz = attrs.match(/size="(\d+)"/)
        if (sz) css += `font-size:${sz[1]}px;`
        const tr = attrs.match(/transparency="([\d.]+)"/)
        if (tr) css += `opacity:${1 - parseFloat(tr[1])};`
        return `<span style="${css}">`
      })
      .replace(/<\/font>/g, '</span>')
      .replace(/<stroke[^>]*>|<\/stroke>/g, '')
  }
  function fillText(el, p) {
    if (p.RichText) el.innerHTML = richHTML(p.Text)
    else el.textContent = p.Text
  }
  const MEASURE_CACHE = new Map()
  function measure(p, size, wrapWidth) {
    const f = fontOf(p)
    const key = [f.family, f.weight, size, wrapWidth, p.RichText ? 1 : 0, p.LineHeight || 1, p.Text].join('|')
    const hit = MEASURE_CACHE.get(key)
    if (hit) return hit
    const res = measureRaw(p, size, wrapWidth)
    if (MEASURE_CACHE.size > 20000) MEASURE_CACHE.clear()
    MEASURE_CACHE.set(key, res)
    return res
  }
  function measureRaw(p, size, wrapWidth) {
    setFont(measurer, p, size)
    measurer.style.whiteSpace = wrapWidth != null ? 'pre-wrap' : 'pre'
    measurer.style.width = wrapWidth != null ? wrapWidth + 'px' : 'auto'
    measurer.style.wordBreak = 'normal'
    fillText(measurer, p)
    const r = measurer.getBoundingClientRect()
    let maxWord = 0
    if (wrapWidth != null) {
      // a single word wider than the box does not fit
      measurer.style.whiteSpace = 'pre'
      measurer.style.width = 'auto'
      for (const w of String(p.Text).replace(/<[^>]+>/g, '').split(/\s+/)) {
        measurer.textContent = w
        maxWord = Math.max(maxWord, measurer.getBoundingClientRect().width)
      }
    }
    return { w: r.width, h: r.height, maxWord }
  }
  function scaledSize(p, w, h, tsc) {
    let lo = tsc ? Math.max(1, tsc.MinTextSize) : 1
    let hi = Math.min(100, tsc ? tsc.MaxTextSize : 100)
    if (w <= 0 || h <= 0) return lo
    let best = lo
    while (lo <= hi) {
      const mid = Math.floor((lo + hi) / 2)
      const m = measure(p, mid, w)
      if (m.h <= h + 0.5 && m.maxWord <= w + 0.5) { best = mid; lo = mid + 1 } else hi = mid - 1
    }
    return best
  }

  // ---------------------------------------------------------------- gradient
  function gradientCSS(base, baseT, g) {
    const times = new Set([0, 1])
    const ck = g.Color.Keypoints, tk = g.Transparency.Keypoints
    ck.forEach((k) => times.add(k.Time)); tk.forEach((k) => times.add(k.Time))
    const sample = (kps, t, get) => {
      for (let i = 0; i < kps.length - 1; i++) {
        const a = kps[i], b = kps[i + 1]
        if (t >= a.Time && t <= b.Time) {
          const f = b.Time === a.Time ? 0 : (t - a.Time) / (b.Time - a.Time)
          return get(a, b, f)
        }
      }
      return get(kps[kps.length - 1], kps[kps.length - 1], 0)
    }
    const rot = g.Rotation || 0
    const rad = (rot * Math.PI) / 180
    const shift = (g.Offset ? g.Offset.X * Math.cos(rad) + g.Offset.Y * Math.sin(rad) : 0)
    const stops = [...times].sort((a, b) => a - b).map((t) => {
      const c = sample(ck, t, (a, b, f) => ({ R: a.Value.R + (b.Value.R - a.Value.R) * f, G: a.Value.G + (b.Value.G - a.Value.G) * f, B: a.Value.B + (b.Value.B - a.Value.B) * f }))
      const tr = sample(tk, t, (a, b, f) => a.Value + (b.Value - a.Value) * f)
      const col = { R: c.R * base.R, G: c.G * base.G, B: c.B * base.B }
      return `${c3(col, (1 - baseT) * (1 - tr))} ${((t + shift) * 100).toFixed(2)}%`
    })
    return `linear-gradient(${90 + rot}deg, ${stops.join(', ')})`
  }

  // ---------------------------------------------------------------- layout
  function resolveSize(node, pw, ph, c) {
    const p = node.props
    let w = ud(p.Size.Width || { Scale: p.Size.xs, Offset: p.Size.xo }, pw)
    let h = ud(p.Size.Height || { Scale: p.Size.ys, Offset: p.Size.yo }, ph)
    w = p.Size.xs * pw + p.Size.xo
    h = p.Size.ys * ph + p.Size.yo
    const ar = c.UIAspectRatioConstraint
    if (ar) {
      const r = ar.AspectRatio
      if (en(ar.AspectType) === 'ScaleWithParentSize') {
        if (en(ar.DominantAxis) === 'Height') w = h * r
        else h = w / r
      } else {
        if (w / h > r) w = h * r
        else h = w / r
      }
    }
    const sc = c.UISizeConstraint
    if (sc) {
      w = Math.min(Math.max(w, sc.MinSize.X), sc.MaxSize.X)
      h = Math.min(Math.max(h, sc.MinSize.Y), sc.MaxSize.Y)
    }
    return [w, h]
  }

  function sortKids(kids, layout) {
    const byName = en(layout.SortOrder) === 'Name'
    return kids.slice().map((k, i) => ({ k, i })).sort((a, b) => {
      if (byName) return a.k.node.props.Name < b.k.node.props.Name ? -1 : a.k.node.props.Name > b.k.node.props.Name ? 1 : a.i - b.i
      return (a.k.node.props.LayoutOrder - b.k.node.props.LayoutOrder) || (a.i - b.i)
    }).map((x) => x.k)
  }

  const REG = new Map(), COMP = new Map()
  function applyTransform(outer, node) {
    const p = node.props
    const c = comps(node)
    const rot = p.Rotation || 0
    const scale = c.UIScale ? c.UIScale.Scale : 1
    const tf = []
    if (rot) tf.push(`rotate(${rot}deg)`)
    if (scale !== 1) tf.push(`scale(${scale})`)
    outer.style.transform = tf.join(' ')
    outer.style.transformOrigin = scale !== 1 && !rot ? `${p.AnchorPoint.X * 100}% ${p.AnchorPoint.Y * 100}%` : 'center'
  }
  function paintBg(rec) {
    const p = rec.node.props, c = comps(rec.node)
    const bgT = p.BackgroundTransparency ?? 0
    if (bgT >= 1 || !p.BackgroundColor3) { rec.bg.style.background = 'none'; return }
    rec.bg.style.background = c.UIGradient ? gradientCSS(p.BackgroundColor3, bgT, c.UIGradient) : c3(p.BackgroundColor3, 1 - bgT)
  }
  function paintText(rec) {
    const p = rec.node.props, c = comps(rec.node)
    if (!rec.spans || !rec.spans.length) return
    if (rec.textGrad) {
      rec.spans[rec.spans.length - 1].style.backgroundImage = gradientCSS(p.TextColor3, p.TextTransparency, c.UIGradient)
    } else rec.spans[0].style.color = c3(p.TextColor3, 1 - p.TextTransparency)
  }
  // Apply property changes without re-layout. changes: { id: [propNames] }.
  // Returns false when something needs a full render.
  window.patchRobloxGui = function (changes) {
    for (const [idStr, keys] of Object.entries(changes)) {
      const id = +idStr
      let rec = REG.get(id)
      if (!rec) {
        const owner = COMP.get(id)
        if (owner === undefined) continue // not on screen (invisible subtree)
        rec = REG.get(owner)
        if (!rec) continue
        const comp = rec.node.children.find((ch) => ch.id === id)
        if (!comp) return false
        if (comp.class === 'UIScale') { applyTransform(rec.outer, rec.node); continue }
        if (comp.class === 'UIGradient') { if (rec.textGrad) paintText(rec); else paintBg(rec); continue }
        return false
      }
      const p = rec.node.props
      for (const k of keys) {
        if (k === 'BackgroundColor3' || k === 'BackgroundTransparency') { if (!rec.textGrad || k === 'BackgroundColor3') paintBg(rec) }
        else if (k === 'Rotation') applyTransform(rec.outer, rec.node)
        else if (k === 'Position' || k === 'AnchorPoint') {
          if (rec.layout) return false
          rec.outer.style.left = p.Position.xs * rec.cw + p.Position.xo - p.AnchorPoint.X * rec.w + 'px'
          rec.outer.style.top = p.Position.ys * rec.ch + p.Position.yo - p.AnchorPoint.Y * rec.h + 'px'
          if (k === 'AnchorPoint') applyTransform(rec.outer, rec.node)
        } else if (k === 'Text') {
          if (p.TextScaled || (en(p.AutomaticSize) || 'None') !== 'None' || p.RichText) return false
          for (const sp of rec.spans || []) sp.textContent = p.Text
        } else if (k === 'TextColor3' || k === 'TextTransparency') paintText(rec)
        else if (k === 'CanvasPosition') {
          if (!rec.inner) return false
          const y = Math.min(rec.maxScroll, Math.max(0, (p.CanvasPosition && p.CanvasPosition.Y) || 0))
          rec.inner.style.top = rec.padTop - y + 'px'
          if (rec.sb && rec.maxScroll > 0) rec.sb.style.top = (rec.h - rec.sbH) * (y / rec.maxScroll) + 'px'
        } else if (k === 'GroupTransparency') rec.outer.style.opacity = 1 - (p.GroupTransparency || 0)
        else if (k === 'ZIndex') rec.outer.style.zIndex = p.ZIndex
        else return false
      }
    }
    return true
  }

  function render(node, pw, ph, rotatedAncestor) {
    const p = node.props
    const c = comps(node)
    let [w, h] = resolveSize(node, pw, ph, c)
    const auto = en(p.AutomaticSize) || 'None'

    const outer = document.createElement('div')
    outer.className = 'rbx ' + node.class
    outer.dataset.name = p.Name
    outer.dataset.id = node.id
    outer.style.position = 'absolute'
    outer.style.isolation = 'isolate'
    outer.style.zIndex = p.ZIndex
    const rot = p.Rotation || 0
    const rotated = rotatedAncestor || rot !== 0

    const pad = c.UIPadding
    const padOf = (cw, chh) => pad ? {
      l: ud(pad.PaddingLeft, cw), r: ud(pad.PaddingRight, cw), t: ud(pad.PaddingTop, chh), b: ud(pad.PaddingBottom, chh),
    } : { l: 0, r: 0, t: 0, b: 0 }

    // text natural size for AutomaticSize
    let textSize = p.TextSize
    if (isText(node) && auto !== 'None' && !p.TextScaled) {
      const pd = padOf(w, h)
      const wrapW = p.TextWrapped && (auto === 'Y') ? Math.max(1, w - pd.l - pd.r) : null
      const m = measure(p, p.TextSize, wrapW)
      if (auto === 'X' || auto === 'XY') w = Math.max(w, m.w + pd.l + pd.r)
      if (auto === 'Y' || auto === 'XY') h = Math.max(h, m.h + pd.t + pd.b)
    }

    // children
    const guiKids = node.children.filter((k) => isGui(k) && k.props.Visible !== false)
    let pd = padOf(w, h)
    let cw = Math.max(0, w - pd.l - pd.r), chh = Math.max(0, h - pd.t - pd.b)
    let canvasW = cw, canvasH = chh
    if (node.class === 'ScrollingFrame') {
      canvasW = ud({ Scale: p.CanvasSize.xs, Offset: p.CanvasSize.xo }, w)
      canvasH = ud({ Scale: p.CanvasSize.ys, Offset: p.CanvasSize.yo }, h)
      if (canvasW < w) canvasW = cw
    }
    let rendered = guiKids.map((k) => render(k, canvasW, canvasH, rotated))

    const list = c.UIListLayout, grid = c.UIGridLayout
    let contentW = 0, contentH = 0
    if (list) {
      const horiz = en(list.FillDirection) === 'Horizontal'
      const ordered = sortKids(rendered, list)
      const gap = ud(list.Padding, horiz ? canvasW : canvasH)
      const total = ordered.reduce((s, k) => s + (horiz ? k.w : k.h), 0) + gap * Math.max(0, ordered.length - 1)
      const cross = ordered.reduce((m, k) => Math.max(m, horiz ? k.h : k.w), 0)
      contentW = horiz ? total : cross; contentH = horiz ? cross : total
      const ha = en(list.HorizontalAlignment), va = en(list.VerticalAlignment)
      let cursor = 0
      if (horiz) cursor = ha === 'Center' ? (canvasW - total) / 2 : ha === 'Right' ? canvasW - total : 0
      else cursor = va === 'Center' ? (canvasH - total) / 2 : va === 'Bottom' ? canvasH - total : 0
      for (const k of ordered) {
        if (horiz) {
          k.x = cursor
          k.y = va === 'Center' ? (canvasH - k.h) / 2 : va === 'Bottom' ? canvasH - k.h : 0
          cursor += k.w + gap
        } else {
          k.y = cursor
          k.x = ha === 'Center' ? (canvasW - k.w) / 2 : ha === 'Right' ? canvasW - k.w : 0
          cursor += k.h + gap
        }
      }
    } else if (grid) {
      const cellW = ud({ Scale: grid.CellSize.xs, Offset: grid.CellSize.xo }, canvasW)
      const cellH = ud({ Scale: grid.CellSize.ys, Offset: grid.CellSize.yo }, canvasH)
      const gx = ud({ Scale: grid.CellPadding.xs, Offset: grid.CellPadding.xo }, canvasW)
      const gy = ud({ Scale: grid.CellPadding.ys, Offset: grid.CellPadding.yo }, canvasH)
      const ordered = sortKids(rendered, grid)
      let perRow = Math.max(1, Math.floor((canvasW + gx) / (cellW + gx)))
      if (grid.FillDirectionMaxCells > 0) perRow = Math.min(perRow, grid.FillDirectionMaxCells)
      const rows = Math.ceil(ordered.length / perRow)
      const usedW = Math.min(ordered.length, perRow) * (cellW + gx) - gx
      const usedH = rows * (cellH + gy) - gy
      contentW = usedW; contentH = usedH
      const ha = en(grid.HorizontalAlignment), va = en(grid.VerticalAlignment)
      const ox = ha === 'Center' ? (canvasW - usedW) / 2 : ha === 'Right' ? canvasW - usedW : 0
      const oy = va === 'Center' ? (canvasH - usedH) / 2 : va === 'Bottom' ? canvasH - usedH : 0
      ordered.forEach((k, i) => {
        // grid forces the cell size on children
        k.w = cellW; k.h = cellH
        k.el.style.width = cellW + 'px'; k.el.style.height = cellH + 'px'
        k.x = ox + (i % perRow) * (cellW + gx)
        k.y = oy + Math.floor(i / perRow) * (cellH + gy)
      })
    } else {
      for (const k of rendered) {
        const pp = k.node.props
        const ap = pp.AnchorPoint
        k.x = pp.Position.xs * canvasW + pp.Position.xo - ap.X * k.w
        k.y = pp.Position.ys * canvasH + pp.Position.yo - ap.Y * k.h
        contentW = Math.max(contentW, k.x + k.w)
        contentH = Math.max(contentH, k.y + k.h)
      }
    }

    if (!isText(node) && auto !== 'None') {
      if (auto === 'X' || auto === 'XY') w = Math.max(w, contentW + pd.l + pd.r)
      if (auto === 'Y' || auto === 'XY') h = Math.max(h, contentH + pd.t + pd.b)
    }
    if (node.class === 'ScrollingFrame' && en(p.AutomaticCanvasSize) && en(p.AutomaticCanvasSize) !== 'None') {
      canvasH = Math.max(canvasH, contentH)
    }

    // ---- background layer
    const bg = document.createElement('div')
    bg.style.cssText = 'position:absolute;left:0;top:0;right:0;bottom:0;z-index:-100000;'
    let radius = 0
    if (c.UICorner) {
      radius = Math.min(ud(c.UICorner.CornerRadius, Math.min(w, h)), Math.min(w, h) / 2)
      bg.style.borderRadius = radius + 'px'
    }
    const bgT = p.BackgroundTransparency ?? 0
    const grad = c.UIGradient
    if (bgT < 1 && p.BackgroundColor3) {
      if (grad && !(isText(node) && bgT >= 1)) bg.style.background = gradientCSS(p.BackgroundColor3, bgT, grad)
      else bg.style.background = c3(p.BackgroundColor3, 1 - bgT)
      if (!c.UICorner && p.BorderSizePixel > 0) bg.style.outline = `${p.BorderSizePixel}px solid ${c3(p.BorderColor3, 1 - bgT)}`
    }
    if (node.class === 'CanvasGroup') {
      outer.style.opacity = 1 - (p.GroupTransparency || 0)
    }
    const stroke = c.UIStroke
    const strokeOnBorder = stroke && (en(stroke.ApplyStrokeMode) === 'Border' || !isText(node))
    if (strokeOnBorder && stroke.Thickness > 0) {
      bg.style.boxShadow = `0 0 0 ${stroke.Thickness}px ${c3(stroke.Color, 1 - stroke.Transparency)}`
    }
    outer.appendChild(bg)

    // ---- text layer
    let textRec = null
    if (isText(node)) {
      const t = document.createElement('div')
      const tp = padOf(w, h)
      t.style.cssText = `position:absolute;left:${tp.l}px;top:${tp.t}px;width:${Math.max(0, w - tp.l - tp.r)}px;height:${Math.max(0, h - tp.t - tp.b)}px;display:flex;z-index:-99999;`
      const xa = en(p.TextXAlignment), ya = en(p.TextYAlignment)
      t.style.justifyContent = xa === 'Left' ? 'flex-start' : xa === 'Right' ? 'flex-end' : 'center'
      t.style.alignItems = ya === 'Top' ? 'flex-start' : ya === 'Bottom' ? 'flex-end' : 'center'
      t.style.textAlign = xa === 'Left' ? 'left' : xa === 'Right' ? 'right' : 'center'
      const tw = Math.max(0, w - tp.l - tp.r), th = Math.max(0, h - tp.t - tp.b)
      if (p.TextScaled) textSize = scaledSize(p, tw, th, c.UITextSizeConstraint)
      else if (c.UITextSizeConstraint) textSize = Math.min(Math.max(textSize, c.UITextSizeConstraint.MinTextSize), c.UITextSizeConstraint.MaxTextSize)
      const span = document.createElement('span')
      setFont(span, p, textSize)
      span.style.whiteSpace = p.TextWrapped || p.TextScaled ? 'pre-wrap' : 'pre'
      if (p.TextWrapped || p.TextScaled) span.style.maxWidth = tw + 'px'
      span.style.color = c3(p.TextColor3, 1 - p.TextTransparency)
      fillText(span, p)
      if (stroke && !strokeOnBorder && stroke.Thickness > 0) {
        span.style.webkitTextStroke = `${stroke.Thickness * 2}px ${c3(stroke.Color, (1 - stroke.Transparency) * (1 - p.TextTransparency))}`
        span.style.paintOrder = 'stroke fill'
        span.style.strokeLinejoin = 'round'
      } else if (p.TextStrokeTransparency < 1) {
        const sc = c3(p.TextStrokeColor3, (1 - p.TextStrokeTransparency) * (1 - p.TextTransparency))
        span.style.textShadow = [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, -1], [1, -1], [-1, 1]].map(([x, y]) => `${x}px ${y}px 0 ${sc}`).join(',')
      }
      if (grad && bgT >= 1) {
        // gradient fill drawn on top of the outlined text (Roblox strokes outside the fill)
        const fill = span.cloneNode(true)
        fill.style.webkitTextStroke = ''
        fill.style.textShadow = ''
        fill.style.background = gradientCSS(p.TextColor3, p.TextTransparency, grad)
        fill.style.webkitBackgroundClip = 'text'
        fill.style.backgroundClip = 'text'
        fill.style.color = 'transparent'
        span.style.color = 'transparent'
        const stack = document.createElement('div')
        stack.style.cssText = 'display:grid'
        span.style.gridArea = '1/1'; fill.style.gridArea = '1/1'
        stack.appendChild(span); stack.appendChild(fill)
        t.appendChild(stack)
      } else t.appendChild(span)
      outer.appendChild(t)
      const f = fontOf(p)
      textRec = {
        s: p.Text, fam: f.family, wt: f.weight, size: textSize, color: [p.TextColor3, 1 - p.TextTransparency],
        ax: xa || 'Center', ay: ya || 'Center', x: tp.l, y: tp.t, w: tw, h: th, wrap: !!(p.TextWrapped || p.TextScaled),
        st: stroke && !strokeOnBorder && stroke.Thickness > 0 ? [stroke.Thickness, stroke.Color, 1 - stroke.Transparency] : null,
      }
    }

    // ---- children layer
    const kidsBox = document.createElement('div')
    kidsBox.style.cssText = `position:absolute;left:${pd.l}px;top:${pd.t}px;width:${cw}px;height:${chh}px;`
    let clipBox = kidsBox
    let maxScroll = 0, scrollY = 0, innerEl = null, sbEl = null, sbH = 0
    const clips = (p.ClipsDescendants && !rotated) || node.class === 'CanvasGroup' || node.class === 'ScrollingFrame'
    if (clips) {
      clipBox = document.createElement('div')
      clipBox.style.cssText = 'position:absolute;left:0;top:0;right:0;bottom:0;overflow:hidden;'
      if (node.class === 'CanvasGroup' && radius) clipBox.style.borderRadius = radius + 'px'
      kidsBox.style.left = '0px'; kidsBox.style.top = '0px'
      kidsBox.style.width = w + 'px'; kidsBox.style.height = h + 'px'
      const inner = document.createElement('div')
      maxScroll = Math.max(0, canvasH - chh)
      scrollY = node.class !== 'ScrollingFrame' ? 0 : window.__scrollFrac ? maxScroll * window.__scrollFrac : Math.min(maxScroll, Math.max(0, (p.CanvasPosition && p.CanvasPosition.Y) || 0))
      inner.style.cssText = `position:absolute;left:${pd.l}px;top:${pd.t - scrollY}px;width:${canvasW}px;height:${canvasH}px;`
      innerEl = inner
      clipBox.appendChild(inner)
      outer.appendChild(clipBox)
      for (const k of rendered) inner.appendChild(k.el)
    } else {
      outer.appendChild(kidsBox)
      for (const k of rendered) kidsBox.appendChild(k.el)
    }
    for (const k of rendered) { k.el.style.left = k.x + 'px'; k.el.style.top = k.y + 'px' }
    if (node.class === 'ScrollingFrame' && p.ScrollBarThickness > 0 && canvasH > h + 1) {
      const sb = document.createElement('div')
      const th = Math.max(20, (h / canvasH) * h)
      const sbTop = maxScroll > 0 ? (h - th) * (scrollY / maxScroll) : 0
      sb.style.cssText = `position:absolute;right:0;top:${sbTop}px;width:${p.ScrollBarThickness}px;height:${th}px;background:${c3(p.ScrollBarImageColor3, 1 - p.ScrollBarImageTransparency)};border-radius:${p.ScrollBarThickness / 2}px;`
      outer.appendChild(sb)
      sbEl = sb; sbH = th
    }

    outer.style.width = w + 'px'
    outer.style.height = h + 'px'
    applyTransform(outer, node)
    // registry for in-place patching of animated properties
    const rec = { outer, bg, node, w, h, padTop: pd.t, chh, maxScroll, inner: innerEl, sb: sbEl, sbH, layout: false, cw: 0, ch: 0 }
    if (isText(node)) {
      const tl = outer.querySelector(':scope > div[style*="z-index: -99999"]')
      rec.spans = tl ? [...tl.querySelectorAll('span')] : []
      rec.textGrad = !!(grad && bgT >= 1)
    }
    REG.set(node.id, rec)
    for (const ch of node.children) if (ch.class.startsWith('UI')) COMP.set(ch.id, node.id)
    for (const k of rendered) {
      const kr = REG.get(k.node.id)
      if (kr) { kr.layout = !!(list || grid); kr.cw = canvasW; kr.ch = canvasH }
    }
    // ---- export record for design tools (Figma)
    const fig = { n: p.Name, c: node.class, w, h, rot, attrs: node.attrs || {}, kids: [] }
    if (bgT < 1 && p.BackgroundColor3) fig.fill = [p.BackgroundColor3, 1 - bgT]
    if (radius) fig.r = radius
    if (strokeOnBorder && stroke.Thickness > 0) fig.st = [stroke.Thickness, stroke.Color, 1 - stroke.Transparency]
    fig.clip = !!(clips && !(rotated && node.class !== 'CanvasGroup' && node.class !== 'ScrollingFrame'))
    if (textRec) fig.text = textRec
    if (node.class === 'CanvasGroup') fig.op = 1 - (p.GroupTransparency || 0)
    const zOrdered = rendered.map((k, i) => ({ k, i })).sort((a, b) => (a.k.node.props.ZIndex - b.k.node.props.ZIndex) || (a.i - b.i))
    for (const { k } of zOrdered) {
      k.fig.x = k.x + pd.l; k.fig.y = k.y + pd.t; k.fig.w = k.w; k.fig.h = k.h
      fig.kids.push(k.fig)
    }
    return { el: outer, w: w, h: h, node, fig }
  }

  window.clearRobloxMeasureCache = () => MEASURE_CACHE.clear()
  window.renderRobloxGui = function (guis, root, vw, vh) {
    root.innerHTML = ''
    REG.clear(); COMP.clear()
    window.__fig = []
    guis = guis.filter((g) => g.props.Enabled !== false).sort((a, b) => (a.props.DisplayOrder || 0) - (b.props.DisplayOrder || 0))
    for (const g of guis) {
      const top = g.props.IgnoreGuiInset ? 0 : TOPBAR
      const layer = document.createElement('div')
      layer.className = 'screengui'
      layer.dataset.name = g.props.Name
      layer.style.cssText = `position:absolute;left:0;top:${top}px;width:${vw}px;height:${vh - top}px;`
      const fake = { class: 'Frame', props: { Size: { xs: 1, xo: 0, ys: 1, yo: 0 } }, children: g.children }
      for (const k of g.children.filter((k) => isGui(k) && k.props.Visible !== false)) {
        const r = render(k, vw, vh - top, false)
        const ap = k.props.AnchorPoint
        r.el.style.left = k.props.Position.xs * vw + k.props.Position.xo - ap.X * r.w + 'px'
        r.el.style.top = k.props.Position.ys * (vh - top) + k.props.Position.yo - ap.Y * r.h + 'px'
        layer.appendChild(r.el)
        r.fig.x = 0; r.fig.y = 0
        window.__fig.push({ gui: g.props.Name, root: r.fig })
      }
      root.appendChild(layer)
    }
  }
})()
