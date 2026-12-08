// Writes ready-to-run use_figma scripts for a packed result:
//   call-0.js builds the root frame (placed at X); returns { rootId, map }
//   call-N.js fills placeholders; replace the literal __IDS__ with the JSON map
//   returned by earlier calls before running it.
import { readFileSync, writeFileSync, readdirSync } from 'node:fs'
import { join } from 'node:path'
const [dir, name, x, fill, pageName] = process.argv.slice(2)
const BUILDER_ID = process.env.BUILDER_ID || '2:3'
const fdir = join(dir, '.figma')
const prefix = `const store = await figma.getNodeByIdAsync('${BUILDER_ID}')\nif (!store || store.type !== 'TEXT') return { error: 'builder text node missing' }\nconst api = new Function('figma', store.characters + ';return{buildRoot,fillParts}')(figma)\n`
const D = readFileSync(join(fdir, 'part-0.json'), 'utf8')
writeFileSync(join(fdir, 'call-0.js'), prefix + `const D = ${D}\nD[1] = ${JSON.stringify(name)}\n${fill ? `D[7] = ${JSON.stringify(fill)}\n` : ''}const r = await api.buildRoot(D, ${JSON.stringify(pageName || '')})\nconst root = await figma.getNodeByIdAsync(r.rootId)\nroot.x = ${Number(x)}; root.y = 0\nreturn r\n`)
const parts = readdirSync(fdir).filter((f) => /^part-[1-9]\d*\.json$/.test(f)).sort()
parts.forEach((f, i) => {
  const P = readFileSync(join(fdir, f), 'utf8')
  writeFileSync(join(fdir, `call-${i + 1}.js`), prefix + `const P = ${P}\nreturn await api.fillParts(P.reverse(), __IDS__)\n`)
})
console.log(name, 'calls:', parts.length + 1)
