import { computed, ref } from 'vue'
import { state } from './store'

/** Nilai media query yang ikut berubah saat pengaturan HP berubah. */
function media(query) {
  const list = matchMedia(query)
  const value = ref(list.matches)
  list.addEventListener('change', () => (value.value = list.matches))
  return value
}
const dark = media('(prefers-color-scheme: dark)')
const still = media('(prefers-reduced-motion: reduce)')
// RAM yang dilaporkan HP dibulatkan (1, 2, 4, 8). HP 3 GB ke bawah umumnya terbaca 2.
const small = (navigator.deviceMemory ?? 4) <= 2

export const theme = computed(() => (state.settings.theme === 'auto' ? (dark.value ? 'dark' : 'light') : state.settings.theme))
/** full, light, atau off. Pengaturan HP untuk mengurangi gerak selalu diikuti kecuali pengguna memilih Lengkap. */
export const motion = computed(() => {
  if (state.settings.motion === 'full') return 'full'
  return still.value ? 'off' : small || state.settings.motion === 'light' ? 'light' : 'full'
})
