import { createApp } from 'vue'
import './style.css'
import App from './App.vue'
import { art } from './lib/pixel'

document.documentElement.style.setProperty('--tile', `url(${art('tile')})`)

// Android memperbesar semua huruf sesuai pengaturan HP. Ukur hasilnya pada contoh 20px.
const probe = document.createElement('div')
probe.style.cssText = 'position:absolute;visibility:hidden;font-size:20px;line-height:1em'
probe.textContent = 'A'
document.body.append(probe)
const zoom = probe.offsetHeight / 20
document.documentElement.classList.toggle('big-text', zoom > 1.3)
// --cap mengecilkan huruf di tempat yang lebarnya tetap, misalnya menu dan kotak kalender.
document.documentElement.style.setProperty('--cap', Math.min(1, 1.15 / zoom))
probe.remove()

createApp(App).mount('#app')
