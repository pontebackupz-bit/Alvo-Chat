<script setup>
// Presence of an agent: colored dot with the status name (never color alone).
defineProps({
  status: { type: String, default: 'offline' },
  showLabel: { type: Boolean, default: false },
});

const DOT = {
  online: 'bg-n-teal-9',
  busy: 'bg-n-amber-9',
  offline: 'bg-n-slate-8',
};
</script>

<template>
  <span
    v-tooltip.top="
      showLabel ? null : $t(`CRM.ANALYTICS.PRESENCE.${status.toUpperCase()}`)
    "
    class="inline-flex items-center gap-1.5 text-xs text-n-slate-11 shrink-0"
  >
    <span class="rounded-full size-2.5" :class="DOT[status] || DOT.offline" />
    <span :class="showLabel ? '' : 'sr-only'">
      {{ $t(`CRM.ANALYTICS.PRESENCE.${status.toUpperCase()}`) }}
    </span>
  </span>
</template>
