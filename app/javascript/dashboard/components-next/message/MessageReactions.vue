<script setup>
import { computed } from 'vue';

// Emoji reactions below a WhatsApp message, grouped by emoji, like on the
// phone. Clicking the agents' own reaction takes it back.
const props = defineProps({
  reactions: { type: Array, default: () => [] },
});

const emit = defineEmits(['toggle']);

const groups = computed(() => {
  const byEmoji = new Map();
  props.reactions.forEach(reaction => {
    if (!reaction?.emoji) return;
    const group = byEmoji.get(reaction.emoji) || {
      emoji: reaction.emoji,
      names: [],
      mine: false,
    };
    group.names.push(reaction.name || '');
    group.mine = group.mine || reaction.key === 'me';
    byEmoji.set(reaction.emoji, group);
  });
  return [...byEmoji.values()];
});
</script>

<template>
  <div v-if="groups.length" class="flex flex-wrap gap-1 -mt-2 z-[1] px-2">
    <button
      v-for="group in groups"
      :key="group.emoji"
      v-tooltip.top="group.names.filter(Boolean).join(', ')"
      type="button"
      class="flex items-center gap-0.5 h-6 px-1.5 rounded-full text-sm leading-none border shadow-sm bg-n-solid-2 border-n-weak"
      :class="{ '!border-n-brand/60 !bg-n-brand/10': group.mine }"
      @click="group.mine && emit('toggle', group.emoji)"
    >
      <span>{{ group.emoji }}</span>
      <span v-if="group.names.length > 1" class="text-xs text-n-slate-11">
        {{ group.names.length }}
      </span>
    </button>
  </div>
</template>
