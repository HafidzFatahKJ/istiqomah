// Membuat ikon aplikasi dari gambar pintu: node scripts/ikon.mjs
import fs from 'node:fs'
import { doorRects } from '../src/lib/pixel.js'

const rects = doorRects('maghrib', 4)
const path = ({ x, y, w, h }) => `M${x},${y}h${w}v${h}h${-w}z`
fs.writeFileSync('public/icon.svg', `<svg xmlns="http://www.w3.org/2000/svg" viewBox="-10 -5 40 40" shape-rendering="crispEdges"><path fill="#0f6b78" d="M-10,-5h40v40h-40z"/>${rects.map((r) => `<path fill="${r.color}" d="${path(r)}"/>`).join('')}</svg>\n`)
fs.writeFileSync('android/app/src/main/res/drawable-v24/ic_launcher_foreground.xml', `<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="60" android:viewportHeight="60">
    <group android:translateX="20" android:translateY="15">
${rects.map((r) => `        <path android:fillColor="${r.color}" android:pathData="${path(r)}" />`).join('\n')}
    </group>
</vector>
`)
