import { registerPlugin } from '@capacitor/core'

// Di browser (hanya untuk pengembangan) pengingat tidak benar-benar dipasang, cukup dicatat.
const web = {
  calls: [],
  async schedule(options) { this.calls.push(['schedule', options]) },
  async skip(options) { this.calls.push(['skip', options]) },
  async takeDone() { return { done: [] } },
  async allow() { return { allowed: true } },
  async pickSound() { return { id: `file:${this.calls.length}.mp3`, name: 'Adzan Makkah' } },
  async removeSound() {}, async play() {}, async stop() {}, async openSettings() {},
  async addListener() { return { remove() {} } },
}
export const Reminder = registerPlugin('Reminder', { web: () => web })
const phone = {
  calls: [],
  async verify() { return { result: globalThis.phoneResult ?? 'ok' } },
  async hide(options) { this.calls.push(['hide', options]) },
  async widget(options) { this.calls.push(['widget', options]) },
}
export const Phone = registerPlugin('Phone', { web: () => phone })
if (import.meta.env?.DEV) globalThis.phoneCalls = phone.calls
if (import.meta.env?.DEV) globalThis.reminderCalls = web.calls
