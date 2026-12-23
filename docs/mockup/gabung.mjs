// Menggabungkan semuanya menjadi satu file HTML yang bisa dibuka langsung.
import fs from 'node:fs'
const at = (p) => new URL(p, import.meta.url)
const font = fs.readFileSync(at('../../app/node_modules/@fontsource/jersey-15/files/jersey-15-latin-400-normal.woff2')).toString('base64')
const js = fs.readFileSync(at('pixel.js'), 'utf8').replace(/^export /gm, '') + fs.readFileSync(at('mockup.mjs'), 'utf8').replace(/^import.*\n/, '')
fs.writeFileSync(at('index.html'), `<!doctype html><html lang="id"><meta charset="utf-8"><title>Contoh layar Istiqomah</title><style>@font-face{font-family:'Jersey 15';src:url(data:font/woff2;base64,${font})}${fs.readFileSync(at('mockup.css'), 'utf8')}</style><body><script>${js}</script></body></html>`)
