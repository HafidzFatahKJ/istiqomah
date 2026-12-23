// Menyimpan dan membagikan file cadangan di Android, atau mengunduhnya di browser.
import { Capacitor } from '@capacitor/core'
import { Directory, Filesystem } from '@capacitor/filesystem'
import { Share } from '@capacitor/share'

const TYPE = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'

const toBase64 = (blob) => new Promise((resolve, reject) => {
  const reader = new FileReader()
  reader.onload = () => resolve(reader.result.split(',')[1])
  reader.onerror = () => reject(reader.error)
  reader.readAsDataURL(blob)
})

/** Mengembalikan false jika pengguna menutup menu Bagikan. */
export async function shareFile(name, buffer) {
  const blob = new Blob([buffer], { type: TYPE })
  if (!Capacitor.isNativePlatform()) {
    const link = Object.assign(document.createElement('a'), { href: URL.createObjectURL(blob), download: name })
    link.click()
    setTimeout(() => URL.revokeObjectURL(link.href), 10000)
    return true
  }
  // Salinan lama di cache dibuang dulu, karena isinya data pribadi.
  await Filesystem.rmdir({ path: 'cadangan', directory: Directory.Cache, recursive: true }).catch(() => {})
  const { uri } = await Filesystem.writeFile({ path: `cadangan/${name}`, data: await toBase64(blob), directory: Directory.Cache, recursive: true })
  try {
    await Share.share({ title: name, files: [uri], dialogTitle: 'Simpan cadangan ke' })
    return true
  } catch (error) {
    if (/cancel/i.test(error.message)) return false
    throw error
  }
}
