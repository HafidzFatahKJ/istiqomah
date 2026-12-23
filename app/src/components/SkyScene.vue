<script setup>
import { computed } from 'vue'
import { art } from '../lib/pixel'

const props = defineProps({ sky: String, lively: Boolean })
const scene = computed(() => ({ backgroundImage: `url(${art('scene', props.sky)})` }))
const night = computed(() => props.sky === 'isya' || props.sky === 'subuh')
const STARS = [[12, 22], [30, 52], [55, 14], [71, 40], [88, 24]] // kiri (%), atas (px)
</script>

<template>
  <div class="scene" :style="scene">
    <template v-if="lively">
      <template v-if="night"><i v-for="([left, top], index) in STARS" :key="index" class="star" :style="{ left: `${left}%`, top: `${top}px`, animationDelay: `${index * -0.7}s` }"></i></template>
      <template v-else><img class="cloud" :src="art('cloud')" width="64" height="20" alt="" /><img class="cloud low" :src="art('cloud')" width="64" height="20" alt="" /></template>
    </template>
  </div>
</template>

<style scoped>
.scene { position: relative; height: 124px; overflow: hidden; background: center / 600px 124px repeat-x; image-rendering: pixelated; }
.cloud { position: absolute; top: 8px; left: -64px; animation: drift 60s linear infinite; }
.low { top: 34px; animation-duration: 90s; animation-delay: -50s; }
.star { position: absolute; width: 4px; height: 4px; background: #fff3cf; animation: twinkle 3s steps(2) infinite; }
@keyframes drift { to { transform: translateX(calc(100vw + 64px)); } }
@keyframes twinkle { 50% { opacity: 0.1; } }
</style>
