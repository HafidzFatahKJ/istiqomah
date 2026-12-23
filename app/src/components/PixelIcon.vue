<script setup>
import { iconPath } from '../lib/pixel'
defineProps({ name: String })
</script>

<template><svg viewBox="0 0 10 10" width="30" height="30" shape-rendering="crispEdges" fill="currentColor" aria-hidden="true"><path :d="iconPath(name)" /></svg></template>
