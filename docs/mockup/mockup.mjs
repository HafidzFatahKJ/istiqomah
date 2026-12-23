import { door, icon, scene, tile } from './pixel.js'
const row = (a, b, cls = '') => `<div class="row"><span>${a}</span><span class="${cls}">${b}</span></div>`
const item = (on, name, streak) => row(`<span class="left"><i class="check ${on ? 'on' : ''}"></i>${name}</span>`, streak, 'soft')
const bar = (n, t) => `<div class="bar"><i style="width:${n / t * 100}%"></i></div>`
const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'].map((d) => `<span class="soft">${d}</span>`).join('')
const step = '<span><button class="btn sq alt">&lt;</button> <button class="btn sq alt">&gt;</button></span>'
const D = ['Subuh', 'Dzuhur', 'Ashar', 'Maghrib', 'Isya']
const today = (done, time) => ({ tab: 0, scene: time, html: `
  <div class="row"><div><h1>Senin, 14 Des</h1><span class="soft">Sekitar 5 Rajab 1448 H</span></div>${step}</div>
  <div><div class="row" style="margin-bottom:8px"><h2>Salat 5 waktu</h2><span class="soft">${done} dari 5</span></div><div class="doors">${D.map((n, i) => `<div><canvas data-door="${n.toLowerCase()}" data-open="${i < done ? 1 : ''}"></canvas>${n}</div>`).join('')}</div></div>
  ${`<span class="left"><i class="check"></i>Sedang udzur</span>`}
  <div class="card"><div class="row"><h2>Ibadah</h2><span class="soft">1 dari 2</span></div><hr>${item(1, "Tilawah Al-Qur'an", '3 hari')}${item(0, 'Dzikir pagi', '4 hari')}</div>
  <div class="card"><div class="row"><h2>Hidup sehat</h2><span class="soft">0 dari 2</span></div><hr>${item(0, 'Minum air putih cukup', '')}${item(0, 'Jalan kaki 30 menit', '2 hari')}</div>
  <div class="card"><div class="row"><span><span class="soft">PnL hari ini</span><br><b class="down">-7,25 USD</b></span><button class="btn alt">Ubah</button></div></div>` })
const pct = [67, 78, 67, 100, 'uz', 67, 67, 100, 78, 67, 67, 100, 67, 33]
const pnl = { 1: -8, 2: 20, 3: -16, 4: 6, 7: 20, 8: -16, 9: 6, 10: 13, 11: -8, 14: -7 }
const cal = (fn) => `<div class="cal">${days}<span></span>${Array.from({ length: 31 }, (_, i) => fn(i + 1)).join('')}</div>`
const S = {
  hariini: today(3, 'ashar'),
  rekap: { tab: 1, html: `<div class="row"><h1>Desember 2026</h1>${step}</div>${cal((d) => { const p = pct[d - 1]; const now = d === 14 ? 'now' : ''; return p === undefined ? `<div class="off">${d}</div>` : p === 100 ? `<div class="full"><span>${d}</span></div>` : p === 'uz' ? `<div class="uz">${d}<b>udzur</b></div>` : `<div class="${p > 70 ? 'hi' : p > 40 ? 'mid' : ''} ${now}">${d}<b>${p}%</b></div>` })}
    <span class="soft">Lupa dicentang? Ketuk tanggalnya.</span>
    <div class="card"><h2>Salat 5 waktu</h2><hr>${[['Subuh', 10, 14], ['Dzuhur', 11, 14], ['Ashar', 12, 13]].map(([n, a, b]) => row(n, `${a}/${b}`) + bar(a, b)).join('')}</div>` },
  pnl: { tab: 2, html: `<div class="row"><h1>PnL Desember</h1>${step}</div><div class="card"><span class="soft">Total bulan ini</span><b class="big up">+9,75 USD</b><span>5 hari untung, 5 hari rugi</span></div><button class="btn">Catat hari ini</button>
    ${cal((d) => `<div class="${d > 14 ? 'off' : ''} ${d === 14 ? 'now' : ''} ${pnl[d] > 0 ? 'pos' : pnl[d] < 0 ? 'neg' : ''}">${d}${pnl[d] ? `<b>${pnl[d] > 0 ? '+' : ''}${pnl[d]}</b>` : ''}</div>`)}` },
  form: { tab: 2, html: `<h1>PnL Senin, 14 Desember</h1><div class="card"><div class="two"><button class="btn alt">Untung</button><button class="btn" style="background:var(--down)">Rugi</button></div><span>Total (USD)</span><div class="input">7,25</div><b class="down">= -7,25 USD</b><span>Catatan (opsional)</span><div class="input"></div><div class="two"><button class="btn">Simpan</button><button class="btn alt">Batal</button></div></div>
    <div class="card"><h2>File belum bisa dipulihkan</h2><hr><span>Sheet PnL baris 7: tanggal tidak terbaca. Data di HP tidak berubah.</span><button class="btn alt">Pilih file lain</button></div>` },
  habit: { tab: 3, html: `<div class="row"><h1>Habit</h1><button class="btn">+ Tambah</button></div><div class="card"><h2>Salat 5 waktu</h2><hr>${row('Subuh', '04:15', 'soft')}${row('Dzuhur', 'tanpa pengingat', 'soft')}${row('Ashar', 'tanpa pengingat', 'soft')}</div><div class="card"><h2>Ibadah</h2><hr>${row("Tilawah Al-Qur'an", '05:00', 'soft')}${row('Puasa Senin-Kamis', 'Sen, Kam', 'soft')}</div><div><button class="btn alt">+ Sedekah</button> <button class="btn alt">+ Salat Dhuha</button></div><div class="card">${row('<b>Cadangan</b><br><span class="soft">Terakhir: 14 Des 2026</span>', '&gt;')}<hr>${row('<b>Tampilan</b>', 'Ikut HP &gt;')}</div>` },
  cadangan: { tab: 3, html: `<h1>Cadangan</h1><div class="card"><h2>Buat cadangan</h2><hr><span>9 habit, 74 centang, 1 udzur, 5 catatan PnL</span><button class="btn">Buat file Excel</button><span class="soft">File tidak dienkripsi dan memuat catatan PnL-mu.</span></div>
    <div class="card"><h2>Isi file yang dipilih</h2><hr>${row('Dibuat', '14 Des 2026')}${row('Rentang', '1-13 Des 2026')}${row('Habit', '9')}${row('Centang', '74')}${row('PnL', '5 (USD)')}<hr><span class="left"><i class="check on"></i><span>Gabungkan<br><span class="soft">Data di HP tetap ada</span></span></span><span class="left"><i class="check"></i><span>Ganti semua<br><span class="soft">Data di HP dihapus</span></span></span><div class="two"><button class="btn">Pulihkan</button><button class="btn alt">Batal</button></div></div>` },
  malam: { ...today(5, 'isya'), dark: true },
}
document.documentElement.style.setProperty('--tile', `url(${tile().toDataURL()})`)
const replace = (old, canvas, w, h) => { canvas.style.cssText = `width:${w}px;height:${h}px`; old.replaceWith(canvas) }
for (const name of (location.hash.slice(1) || Object.keys(S).join()).split(',')) {
  const s = S[name]
  const phone = document.createElement('div')
  phone.className = `phone ${s.dark ? 'malam' : ''}`
  phone.innerHTML = `${s.scene ? '<i class="scene"></i>' : ''}<div class="strip"></div><div class="body">${s.html}</div><div class="strip"></div><nav>${[['pintu', 'Hari ini'], ['kalender', 'Rekap'], ['dinar', 'PnL'], ['lentera', 'Habit']].map(([k, t], i) => `<div class="${i === s.tab ? 'on' : ''}"><i data-icon="${k}"></i>${t}</div>`).join('')}</nav>`
  document.body.append(phone)
  phone.querySelectorAll('.scene').forEach((e) => replace(e, scene(s.scene), 360, 124))
  phone.querySelectorAll('[data-door]').forEach((e) => replace(e, door(e.dataset.door, e.dataset.open), 60, 90))
  phone.querySelectorAll('[data-icon]').forEach((e) => replace(e, icon(e.dataset.icon, getComputedStyle(e.parentNode).color), 30, 30))
}
