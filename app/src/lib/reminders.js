// Menyusun daftar pengingat untuk Android. Tanpa Vue, supaya mudah dites.
import { dayKey, isDue, isPlanned } from './logic.js'
import { debtState } from './finance.js'
import { cityName, upcomingSalat } from './online.js'

export const SOUNDS = [['adzan', 'Adzan'], ['lonceng', 'Lonceng'], ['hp', 'Suara bawaan HP'], ['senyap', 'Tanpa suara']]
const DEBT = 'utang'
const AGENDA = 'agenda' // semua agenda memakai satu pilihan suara

/** Suara untuk satu habit, atau 'agenda'. Bawaannya adzan untuk salat dan lonceng untuk yang lain. */
export function soundOf({ byId, files }, id, group) {
  const chosen = byId[id] ?? (group === 'salat' ? 'adzan' : 'lonceng')
  const [sound, soundName] = [...SOUNDS, ...files.map((file) => [file.id, file.name])].find(([key]) => key === chosen) ?? SOUNDS[1]
  return { sound, soundName }
}

export function buildReminders({ habits, agenda, settings, debts = [], tx = {} }, online, now) {
  const active = habits.filter((habit) => !habit.archived)
  const sound = (habit) => soundOf(settings.sounds, habit.id, habit.group)
  const salat = settings.autoSalat ? upcomingSalat(online.schedule, now, 60) : []
  const items = salat.flatMap(({ id, at }) => {
    const habit = active.find((entry) => entry.id === id)
    const time = `${String(at.getHours()).padStart(2, '0')}.${String(at.getMinutes()).padStart(2, '0')}`
    return habit ? [{ id, at: at.getTime(), title: `Waktu salat ${habit.title}`, body: `Pukul ${time}, ${cityName(online.city)}`, action: 'Sudah salat', ...sound(habit) }] : []
  })
  for (const habit of active) {
    // Jam salat yang diisi manual dipakai lagi jika jadwal otomatis kosong.
    if (!habit.time || (salat.length && habit.group === 'salat')) continue
    const [hour, minute] = habit.time.split(':').map(Number)
    const prayer = habit.group === 'salat'
    items.push({ id: habit.id, days: habit.days.map(String), hour, minute, title: prayer ? `Waktu salat ${habit.title}` : habit.title, body: prayer ? `Pukul ${habit.time.replace(':', '.')}` : 'Saatnya dikerjakan.', action: prayer ? 'Sudah salat' : 'Sudah dikerjakan', ...sound(habit) })
  }
  for (const item of agenda) {
    const at = item.time ? new Date(`${item.date}T${item.time}`).getTime() : 0
    if (at > now.getTime()) items.push({ id: `agenda-${item.id}`, at, title: item.title, body: `Agenda pukul ${item.time.replace(':', '.')}`, action: 'Selesai', ...soundOf(settings.sounds, AGENDA) })
  }
  const open = debts.filter((debt) => debtState(debt, tx).left > 0)
  for (const debt of open) {
    const at = debt.due ? new Date(`${debt.due}T09:00`).getTime() : 0
    if (at > now.getTime()) items.push({ id: `utang-${debt.id}`, at, title: debt.kind === 'owe' ? `Jatuh tempo utang ke ${debt.person}` : `Jatuh tempo piutang dari ${debt.person}`, body: 'Buka Keuangan untuk mencatat pembayarannya.', action: 'Sudah dibaca', ...soundOf(settings.sounds, DEBT) })
  }
  return { items, keep: [...active.map((habit) => habit.id), ...agenda.map((item) => `agenda-${item.id}`), ...open.map((debt) => `utang-${debt.id}`)], sticky: settings.sticky }
}

/** Habit yang hari ini tidak perlu diingatkan lagi: sudah selesai, atau sedang berhalangan. */
export function settledToday({ habits, log, excused }, now) {
  const day = dayKey(now)
  const ids = habits.filter((habit) => log[day]?.includes(habit.id) || (isPlanned(habit, now) && !isDue(habit, now, excused))).map((habit) => habit.id)
  return { day, ids }
}

/** Menandai selesai dari tombol di notifikasi. Agenda tidak punya centang, jadi dilewati. */
export function applyDone({ habits, log }, done) {
  for (const { id, day } of done) if (habits.some((habit) => habit.id === id) && !log[day]?.includes(id)) log[day] = [...(log[day] ?? []), id]
}
