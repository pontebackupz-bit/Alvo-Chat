<script setup>
import { computed } from 'vue';
import { percent } from './format';

// A headline number with its label, an optional hint and the change against
// the previous period (up is not always good, so it is shown neutral).
const props = defineProps({
  label: { type: String, required: true },
  value: { type: [String, Number], default: '—' },
  hint: { type: String, default: '' },
  icon: { type: String, default: '' },
  help: { type: String, default: '' },
  change: { type: Number, default: null },
  tone: {
    type: String,
    default: 'default',
    validator: value => ['default', 'alert', 'warning'].includes(value),
  },
});

const toneClass = computed(
  () =>
    ({
      default: 'border-l-n-teal-9',
      alert: 'border-l-n-ruby-9',
      warning: 'border-l-n-amber-9',
    })[props.tone]
);
</script>

<template>
  <article
    class="flex flex-col gap-1 p-4 border border-l-4 rounded-xl border-n-weak bg-n-solid-1"
    :class="toneClass"
  >
    <div
      class="flex items-center justify-between gap-2 text-xs font-medium tracking-wide uppercase text-n-slate-11"
    >
      <span v-tooltip.top="help || null" class="truncate">{{ label }}</span>
      <span v-if="icon" :class="icon" class="size-4 shrink-0" />
    </div>
    <p class="mb-0 text-2xl font-semibold tabular-nums text-n-slate-12">
      {{ value }}
    </p>
    <p v-if="hint" class="mb-0 text-xs text-n-slate-11">{{ hint }}</p>
    <p
      v-if="change !== null"
      class="inline-flex items-center self-start gap-1 px-1.5 py-0.5 mb-0 text-xs rounded-md bg-n-alpha-2 text-n-slate-11"
    >
      <span
        :class="change >= 0 ? 'i-lucide-trending-up' : 'i-lucide-trending-down'"
        class="size-3.5"
      />
      {{ change > 0 ? '+' : '' }}{{ percent(change) }}
      {{ $t('CRM.ANALYTICS.VS_PREVIOUS') }}
    </p>
  </article>
</template>
