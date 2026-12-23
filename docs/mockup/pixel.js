// Semua gambar dibuat dari kode, pixel demi pixel. Tidak ada gambar makhluk hidup.
export const SKY = {
  subuh: ['#2b2f6b', '#5a4a8c', '#b06a8f', '#f0a58a'], dzuhur: ['#2f86c9', '#58a9dc', '#8ccbe8', '#c4e6ee'],
  ashar: ['#4b93b8', '#9cbf9f', '#efc865', '#f6dc92'], maghrib: ['#4a2a66', '#a33d5c', '#e2683c', '#f7b04a'], isya: ['#0b0f33', '#141b50', '#202a6b', '#34408a'],
}
const C = { ink: '#1c2350', stone: '#e8c98c', stoneDark: '#c79b57', teal: '#0f6b78', aqua: '#4fb9b5', gold: '#f2bd45', wood: '#8a4a26', woodDark: '#63301a', cream: '#fff3cf' }

function surface(width, height, draw) {
  const canvas = document.createElement('canvas')
  canvas.width = width
  canvas.height = height
  const context = canvas.getContext('2d')
  draw((x, y, color, w = 1, h = 1) => { context.fillStyle = color; context.fillRect(x, y, w, h) })
  return canvas
}
function disc(put, cx, cy, r, color, cut) {
  for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++)
    if (x * x + y * y <= r * r + r * 0.6 && !(cut && (x - cut) ** 2 + (y + 1) ** 2 <= r * r)) put(cx + x, cy + y, color)
}

// Setengah lebar lubang pintu dari puncak ke bawah: lengkung tapal kuda yang meruncing.
const ARCH = [1, 2, 3, 4, 5, 6, 7, 7, 7, 6]

/** Pintu salat 20 x 30. Tertutup = belum, terbuka ke langit pada waktunya = selesai. */
export const door = (id, open) => surface(20, 30, (put) => {
  put(1, 0, C.ink, 18, 30); put(0, 1, C.ink, 20, 29)
  put(1, 1, C.stone, 18, 28)
  for (let x = 1; x < 19; x++) { put(x, 1, (x >> 1) % 2 ? C.teal : C.aqua); put(x, 2, (x >> 1) % 2 ? C.aqua : C.teal) }
  for (const x of [3, 16]) { put(x - 1, 5, C.teal, 3, 1); put(x, 4, C.teal, 1, 3); put(x, 5, C.gold) }
  for (let y = 11; y < 28; y += 4) { put(1, y, C.stoneDark, 3, 1); put(16, y, C.stoneDark, 3, 1) }
  for (let y = 4; y < 29; y++) {
    const half = ARCH[y - 4] ?? 6
    put(10 - half - 1, y, C.ink, half * 2 + 2, 1)
    for (let x = 10 - half; x < 10 + half; x++) {
      if (open) put(x, y, SKY[id][Math.min(3, Math.floor((y - 4) / 5))])
      else put(x, y, x === 9 || x === 10 ? C.woodDark : y % 6 === 2 ? C.woodDark : C.wood)
    }
  }
  if (!open) {
    for (const y of [12, 18, 24]) for (const x of [6, 13]) put(x, y - 1, C.gold)
    put(8, 19, C.gold, 1, 2); put(11, 19, C.gold, 1, 2)
    return
  }
  if (id === 'isya') disc(put, 12, 13, 2, C.cream, 1)
  else if (id === 'subuh') { disc(put, 7, 12, 1, C.cream); put(13, 10, C.cream) }
  else disc(put, id === 'dzuhur' ? 10 : 12, { dzuhur: 12, ashar: 15, maghrib: 20 }[id], 2, id === 'maghrib' ? '#ffe08a' : '#fff0a8')
  put(4, 24, C.stoneDark, 12, 5); put(6, 23, C.stoneDark, 7, 1); put(4, 26, C.stone, 12, 3)
})

/** Pemandangan 180 x 62: masjid, menara, kurma, dan bukit pasir. */
export const scene = (id) => surface(180, 62, (put) => {
  const night = id === 'isya' || id === 'subuh'
  SKY[id].forEach((color, i) => put(0, i * 12, color, 180, i === 3 ? 26 : 12))
  for (let i = 1; i < 4; i++) for (let x = i % 2; x < 180; x += 2) put(x, i * 12 - 1, SKY[id][i])
  if (night) { for (let i = 0; i < 26; i++) put((i * 53 + 11) % 180, (i * 17 + 3) % 30, C.cream); disc(put, 34, 14, 6, C.cream, 3) } else disc(put, 34, id === 'maghrib' ? 32 : 14, 6, '#fff0a8')
  const far = night ? '#232a63' : '#d9a866', near = night ? '#1a2050' : '#c48a4a', wall = night ? '#3a4384' : '#f4dca6', shade = night ? '#2c3470' : '#d9b473', roof = night ? '#1f7f86' : C.teal
  for (let x = 0; x < 180; x++) { const h = Math.round(9 + 5 * Math.sin(x / 19) + 3 * Math.sin(x / 8 + 2)); put(x, 54 - h, far, 1, h + 8) }
  const tower = (x, top) => {
    put(x, top, wall, 7, 56 - top); put(x + 5, top, shade, 2, 56 - top); put(x - 1, top + 9, shade, 9, 2)
    put(x, top - 2, roof, 7, 2); put(x + 1, top - 4, roof, 5, 2); put(x + 2, top - 6, roof, 3, 2); put(x + 3, top - 10, C.gold, 1, 4); put(x + 3, top + 4, C.ink, 1, 3)
  }
  tower(88, 20); tower(152, 20)
  put(98, 38, wall, 52, 18); put(140, 38, shade, 10, 18)
  for (let y = 0; y < 14; y++) { const half = [2, 5, 7, 9, 10, 11, 12, 13, 13, 14, 14, 14, 13, 12][y]; put(124 - half, 24 + y, roof, half * 2, 1); put(124 - half + 2, 24 + y, night ? '#35a3a3' : C.aqua, 2, 1) }
  put(123, 17, C.gold, 2, 7); put(121, 15, C.gold, 2, 3); put(122, 18, C.gold, 4, 1); put(126, 15, C.gold, 1, 3)
  for (let x = 98; x < 150; x += 4) put(x, 36, wall, 2, 2)
  for (const x of [104, 113, 122, 131, 140]) { put(x + 1, 44, C.ink, 3, 1); put(x, 45, night ? C.gold : C.ink, 5, 11) }
  const palm = (x, y) => {
    put(x, y, night ? '#4a3a52' : '#8a5a30', 2, 56 - y)
    for (const [dx, dy, w] of [[-7, 2, 3], [-6, 0, 5], [-3, -2, 8], [4, 0, 5], [6, 2, 3], [-8, 4, 2], [8, 4, 2]]) put(x + dx, y + dy, night ? '#1f6658' : '#2f8050', w, 2)
  }
  palm(70, 36); palm(60, 42); palm(168, 40)
  for (let x = 0; x < 180; x++) { const h = Math.round(5 + 3 * Math.sin(x / 25 + 1)); put(x, 60 - h, near, 1, h + 2) }
})

/** Ubin 16 x 16 dengan bintang segi delapan. */
export const tile = () => surface(16, 16, (put) => {
  put(0, 0, C.teal, 16, 16)
  put(4, 4, C.cream, 8, 8)
  for (let i = 0; i < 3; i++) { put(8 - i - 1, 1 + i, C.cream, i * 2 + 2, 1); put(8 - i - 1, 14 - i, C.cream, i * 2 + 2, 1); put(1 + i, 8 - i - 1, C.cream, 1, i * 2 + 2); put(14 - i, 8 - i - 1, C.cream, 1, i * 2 + 2) }
  put(6, 6, C.gold, 4, 4); put(7, 5, C.gold, 2, 6); put(5, 7, C.gold, 6, 2); put(7, 7, C.teal, 2, 2)
  for (const x of [0, 15]) for (const y of [0, 15]) put(x, y, C.gold)
})

const ICONS = {
  pintu: ['....##....', '...####...', '..##..##..', '.##....##.', '.#......#.', '.#......#.', '.#......#.', '.#......#.', '.#......#.', '##########'],
  kalender: ['.#......#.', '##########', '##########', '#........#', '#.##.##..#', '#........#', '#.##.##..#', '#........#', '##########', '..........'],
  dinar: ['...####...', '..#....#..', '.#..##..#.', '#..####..#', '#.######.#', '#.######.#', '#..####..#', '.#..##..#.', '..#....#..', '...####...'],
  lentera: ['....##....', '...#..#...', '...####...', '..######..', '.#......#.', '.#..##..#.', '.#.####.#.', '.#..##..#.', '..######..', '...####...'],
}
export const icon = (name, color) => surface(10, 10, (put) => ICONS[name].forEach((row, y) => [...row].forEach((c, x) => c === '#' && put(x, y, color))))
