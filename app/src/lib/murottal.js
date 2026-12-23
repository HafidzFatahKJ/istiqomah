import { ref } from 'vue'
import { nextVerse } from './quran'

export const QARI = [['Misyari-Rasyid-Al-Afasi', 'Misyari Rasyid Al-Afasi'], ['Abdurrahman-as-Sudais', 'Abdurrahman As-Sudais'], ['Abdullah-Al-Juhany', 'Abdullah Al-Juhany'], ['Abdul-Muhsin-Al-Qasim', 'Abdul Muhsin Al-Qasim'], ['Ibrahim-Al-Dossari', 'Ibrahim Al-Dossari'], ['Yasser-Al-Dosari', 'Yasser Al-Dosari']]
const pad = (value) => String(value).padStart(3, '0')
const url = (qari, [surah, ayat]) => `https://cdn.equran.id/audio-partial/${qari}/${pad(surah)}${pad(ayat)}.mp3`

export const playing = ref(null) // { surah, ayat }
export const paused = ref(false)
export const audioError = ref('')
let audio
let ahead // ayat berikutnya disiapkan lebih dulu supaya sambungannya halus
let voice

export function play(qari, surah, ayat) {
  stop()
  voice = qari
  start([surah, ayat])
}
function start(verse) {
  const src = url(voice, verse)
  audio = ahead?.src === src ? ahead : new Audio(src)
  const current = audio
  const fail = () => {
    if (audio !== current) return
    stop()
    audioError.value = 'Murottal tidak bisa diputar. Periksa internet, lalu coba lagi.'
  }
  const next = nextVerse(...verse)
  audio.onended = () => (next ? start(next) : stop())
  audio.onerror = fail
  audio.onpause = () => audio === current && !current.ended && (paused.value = true)
  audio.onplay = () => audio === current && (paused.value = false)
  playing.value = { surah: verse[0], ayat: verse[1] }
  audioError.value = ''
  paused.value = false
  audio.play().catch((error) => error.name !== 'AbortError' && fail())
  ahead = null
  if (next) {
    ahead = new Audio()
    ahead.preload = 'auto'
    ahead.src = url(voice, next)
  }
}
export const togglePause = () => (audio?.paused ? audio.play().catch(() => {}) : audio?.pause())
export function stop() {
  const old = audio
  audio = null
  ahead = null
  old?.pause()
  playing.value = null
  paused.value = false
  audioError.value = ''
}
