// Membuat gambar layar pembuka (pintu tertutup) dan ikon aplikasi (pintu terbuka ke langit malam): node tool/pembuka.mjs
import fs from 'node:fs'
import { doorRects } from '../../app/src/lib/pixel.js'

const blue = { '#0f6b78': '#17609e', '#4fb9b5': '#7fb8e8', '#8a4a26': '#2f62a8', '#63301a': '#1f4684' } // hijau toska dan cokelat 4.2 menjadi biru, sama dengan lib/ui/pixel.dart
for (const [name, sky, step] of [['launch_door', 'maghrib', 0], ['ic_launcher_foreground', 'isya', 4]]) {
  // Titik yang sewarna menjadi satu path, supaya tidak ada garis halus di antaranya.
  const dots = new Map()
  for (const { x, y, w, h, color } of doorRects(sky, step)) for (let i = 0; i < w * h; i++) dots.set(`${x + i % w},${y + Math.floor(i / w)}`, blue[color] ?? color)
  const shapes = { '#1c2350': 'M1,0h18v30h-18zM0,1h20v29h-20z' } // garis tepi menjadi alas
  for (const [dot, color] of dots) if (color !== '#1c2350') shapes[color] = `${shapes[color] ?? ''}M${dot}h1v1h-1z`
  const paths = Object.entries(shapes).map(([color, path]) => `        <path android:fillColor="${color}" android:pathData="${path}" />`)
  fs.writeFileSync(`android/app/src/main/res/drawable/${name}.xml`, `<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="60" android:viewportHeight="60">
    <group android:translateX="20" android:translateY="15">
${paths.join('\n')}
    </group>
</vector>
`)
}
