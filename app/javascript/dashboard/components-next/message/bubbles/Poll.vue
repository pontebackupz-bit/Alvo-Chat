<script setup>
import { computed } from 'vue';
import BaseBubble from './Base.vue';
import Icon from 'next/icon/Icon.vue';
import { useMessageContext } from '../provider.js';
import { parsePoll } from './whatsappRich';

// WhatsApp poll as on the phone: question, options and how many can be picked.
const { content, contentAttributes } = useMessageContext();

const poll = computed(() => parsePoll(content.value, contentAttributes.value));
const hintKey = computed(() => {
  if (poll.value.multiple === null) return 'CONVERSATION.POLL.HINT';
  return poll.value.multiple
    ? 'CONVERSATION.POLL.MULTIPLE'
    : 'CONVERSATION.POLL.SINGLE';
});
</script>

<template>
  <BaseBubble class="px-4 py-3" data-bubble-name="poll">
    <div class="flex flex-col gap-2 min-w-64 max-w-sm">
      <p v-if="poll.author" class="mb-0 text-xs font-semibold text-n-slate-11">
        {{ poll.author }}
      </p>
      <div
        class="flex items-center gap-1.5 text-xs font-medium tracking-wide uppercase text-n-slate-11"
      >
        <Icon icon="i-lucide-chart-bar-big" class="size-3.5 shrink-0" />
        {{ $t('CONVERSATION.POLL.LABEL') }}
      </div>
      <p class="mb-0 text-sm font-semibold text-n-slate-12">
        {{ poll.name }}
      </p>
      <p class="flex items-center gap-1 mb-0 text-xs text-n-slate-11">
        <Icon
          :icon="poll.multiple ? 'i-lucide-list-checks' : 'i-lucide-check'"
          class="size-3 shrink-0"
        />
        {{ $t(hintKey) }}
      </p>
      <ul class="flex flex-col gap-1.5 p-0 m-0 list-none">
        <li
          v-for="option in poll.options"
          :key="option"
          class="flex items-center gap-2.5 px-3 py-2 text-sm rounded-lg bg-n-alpha-black1 text-n-slate-12"
        >
          <span
            class="border-2 size-4 shrink-0 border-n-slate-9"
            :class="poll.multiple ? 'rounded' : 'rounded-full'"
          />
          <span class="min-w-0 break-words">{{ option }}</span>
        </li>
      </ul>
    </div>
  </BaseBubble>
</template>
