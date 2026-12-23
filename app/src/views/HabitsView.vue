<script setup>
import { computed, reactive, ref } from 'vue'
import AppSheet from '../components/AppSheet.vue'
import PixelIcon from '../components/PixelIcon.vue'
import { DAYS, IDEAS, active, addIdea, archiveHabit, groups, online, saveHabit, state } from '../lib/store'

const emit = defineEmits(['open'])
const UNITS = ['kali', 'menit', 'halaman', 'gelas', 'langkah']
const sheet = ref()
const editing = ref(false)
const warning = ref('')
const form = reactive({})
const sections = computed(() => groups.value.map((group) => ({ ...group, ideas: group.hidden ? [] : IDEAS.filter((idea) => idea.group === group.id && !active.value.some((habit) => habit.title === idea.title)) })).filter((group) => group.habits.length || group.ideas.length))
const choices = computed(() => state.categories.filter((item) => !item.hidden || item.id === form.group))
const dayText = (days) => (days.length === 7 ? 'Setiap hari' : [...days].sort().map((day) => DAYS[day - 1]).join(', '))
const auto = computed(() => state.settings.autoSalat && Object.keys(online.value.schedule).length > 0)
const detail = (habit) => (habit.group === 'salat' ? (auto.value && 'Pengingat otomatis') || (habit.time ? `Diingatkan ${habit.time}` : 'Tanpa pengingat') : [habit.target > 1 && `${habit.target} ${habit.unit}`.trim(), dayText(habit.days), habit.time].filter(Boolean).join(', '))
const badCount = computed(() => form.counted && !(form.target >= 2 && form.target <= 100000 && form.step >= 1 && form.step <= form.target))

function open(habit = {}) {
  const counted = habit.target > 1
  Object.assign(form, { id: habit.id, title: habit.title ?? '', group: habit.group ?? 'ibadah', days: [...(habit.days ?? [1, 2, 3, 4, 5, 6, 7])], time: habit.time ?? '', counted, target: counted ? habit.target : 8, unit: counted ? habit.unit : 'kali', step: counted ? habit.step ?? 1 : 1 })
  editing.value = true
}
async function finish(task) {
  sheet.value.close()
  const allowed = await task.catch(() => false)
  warning.value = allowed ? '' : 'Habit tersimpan, tetapi pengingat belum aktif. Izinkan notifikasi untuk Istiqomah di pengaturan Android.'
}
function save() {
  if (!form.days.length || badCount.value) return
  const { counted, target, unit, step, ...habit } = form
  finish(saveHabit({ ...habit, title: form.title.trim(), days: [...form.days].sort(), ...(form.group !== 'salat' && (counted ? { target, unit: unit.trim(), step } : { target: 1, unit: '', step: 1 })) }))
}
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Lainnya" @click="emit('open', 'more')">&lsaquo;</button><h1>Habit</h1><button class="btn add" @click="open()">Tambah</button></div>
    <p v-if="warning" class="card" role="alert">{{ warning }}</p>
    <section v-for="group in sections" :key="group.id" class="card" :style="{ '--tone': `var(--tone-${group.tone})` }">
      <div class="name"><span class="badge"><PixelIcon :name="group.icon" /></span><h2>{{ group.name }}</h2></div>
      <p v-if="group.id === 'salat'" class="soft">{{ auto ? 'Jam pengingat mengikuti jadwal salat kotamu.' : 'Ketuk untuk mengisi jam pengingat, atau pilih kota supaya jamnya terisi sendiri.' }}</p>
      <ul v-if="group.habits.length" class="rows"><li v-for="habit in group.habits" :key="habit.id"><button class="item" @click="open(habit)"><span class="label"><span class="strong">{{ habit.title }}</span><span class="sub">{{ detail(habit) }}</span></span><span class="soft" aria-hidden="true">&rsaquo;</span></button></li></ul>
      <button v-if="group.id === 'salat' && !auto" class="btn alt wide" @click="emit('open', 'settings')">Atur jadwal salat</button>
      <details v-if="group.ideas.length" :open="!group.habits.length"><summary>Ide habit ({{ group.ideas.length }})</summary><div class="chips"><button v-for="idea in group.ideas" :key="idea.title" class="chip" :aria-label="`Tambah ${idea.title}`" @click="addIdea(idea)">+ {{ idea.title }}</button></div></details>
    </section>
    <button class="btn alt wide" @click="emit('open', 'categories')">Atur kategori</button>
    <button class="btn alt wide" @click="emit('open', 'sounds')">Atur suara pengingat</button>

    <AppSheet v-if="editing" ref="sheet" :title="form.group === 'salat' ? `Salat ${form.title}` : form.id ? 'Ubah habit' : 'Habit baru'" @close="editing = false">
      <form @submit.prevent="save">
        <template v-if="form.group !== 'salat'">
          <label class="field"><span>Nama</span><input v-model="form.title" required pattern=".*\S.*" maxlength="60" autocomplete="off" /></label>
          <fieldset class="field">
            <legend>Kategori</legend>
            <div class="chips"><label v-for="item in choices" :key="item.id" class="chip" :class="{ on: form.group === item.id }" :style="{ '--tone': `var(--tone-${item.tone})` }"><input v-model="form.group" class="hidden-input" type="radio" name="kategori" :value="item.id" /><PixelIcon :name="item.icon" />{{ item.name }}</label></div>
          </fieldset>
          <fieldset class="field">
            <legend>Cara selesai</legend>
            <div class="segment"><label :class="{ on: !form.counted }"><input v-model="form.counted" class="hidden-input" type="radio" name="cara" :value="false" />Sekali centang</label><label :class="{ on: form.counted }"><input v-model="form.counted" class="hidden-input" type="radio" name="cara" :value="true" />Dengan jumlah</label></div>
          </fieldset>
          <template v-if="form.counted">
            <div class="pair">
              <label class="field"><span>Target per hari</span><input v-model.number="form.target" type="number" inputmode="numeric" required min="2" max="100000" /></label>
              <label class="field"><span>Satuan</span><input v-model="form.unit" list="satuan" maxlength="12" autocomplete="off" /><datalist id="satuan"><option v-for="unit in UNITS" :key="unit" :value="unit" /></datalist></label>
              <label class="field"><span>Sekali ketuk +</span><input v-model.number="form.step" type="number" inputmode="numeric" required min="1" :max="form.target" /></label>
            </div>
            <p v-if="badCount" class="down small" role="alert">Target minimal 2, dan tambahannya tidak boleh lebih besar dari target.</p>
          </template>
          <fieldset class="field">
            <legend>Hari</legend>
            <div class="days"><label v-for="(name, index) in DAYS" :key="name" :class="{ on: form.days.includes(index + 1) }"><input v-model="form.days" class="hidden-input" type="checkbox" :value="index + 1" />{{ name }}</label></div>
            <span v-if="!form.days.length" class="down small" role="alert">Pilih minimal satu hari.</span>
            <span v-else-if="form.id" class="soft small">Perubahan hari juga berlaku untuk rekap bulan lalu.</span>
          </fieldset>
        </template>
        <label class="field"><span>Jam pengingat <span class="small soft">(boleh kosong)</span></span><input v-model="form.time" type="time" /></label>
        <div class="actions">
          <button class="btn" :disabled="!form.days.length || badCount">Simpan</button>
          <button v-if="form.id && form.group !== 'salat'" type="button" class="btn alt bad" @click="finish(archiveHabit(form.id))">Hapus</button>
        </div>
      </form>
    </AppSheet>
  </div>
</template>

<style scoped>
.add { margin-left: auto; }
.name { display: flex; align-items: center; gap: 12px; }
summary { padding: 8px 0; color: var(--accent); font-weight: 650; cursor: pointer; }
details .chips { padding-top: 8px; }
.days { display: grid; grid-template-columns: repeat(7, minmax(0, 1fr)); gap: 4px; }
.days label { display: grid; place-items: center; min-height: 48px; border: 1px solid var(--line); border-radius: 12px; background: var(--bg); font-size: calc(13px * var(--cap)); font-weight: 650; }
.days .on { border-color: var(--accent); background: var(--accent); color: var(--on-accent); }
</style>
