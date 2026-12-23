import { addDays, dayKey, isDue } from './logic.js'
import { upcomingSalat } from './online.js'

const NAMES = { subuh: 'Subuh', dzuhur: 'Dzuhur', ashar: 'Ashar', maghrib: 'Maghrib', isya: 'Isya' }
/** Isi widget untuk 14 hari, supaya tetap benar walau aplikasi tidak dibuka. Keuangan tidak pernah ditampilkan. */
export function widgetData({ habits, log, excused }, schedule, now) {
  return {
    salat: upcomingSalat(schedule, now, 14).map(({ id, at }) => [at.getTime(), `${NAMES[id]} ${String(at.getHours()).padStart(2, '0')}:${String(at.getMinutes()).padStart(2, '0')}`]),
    days: Object.fromEntries(Array.from({ length: 14 }, (_, index) => {
      const date = addDays(now, index)
      const key = dayKey(date)
      const due = habits.filter((habit) => isDue(habit, date, excused))
      return [key, [due.filter(({ id }) => log[key]?.includes(id)).length, due.length]]
    })),
  }
}
