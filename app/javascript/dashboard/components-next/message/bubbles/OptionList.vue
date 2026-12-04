<script setup>
import { computed, ref } from 'vue';
import BaseBubble from './Base.vue';
import Icon from 'next/icon/Icon.vue';
import FormattedContent from './Text/FormattedContent.vue';
import { useMessageContext } from '../provider.js';
import { parseList } from './whatsappRich';

// WhatsApp option list: the text, and the button that opens the options
// (the contact picks one of them on the phone).
const { content, contentAttributes } = useMessageContext();

const list = computed(() => parseList(content.value, contentAttributes.value));
const rows = computed(() =>
  list.value.sections.flatMap(section =>
    (section.rows || []).map(row => ({ ...row, section: section.title }))
  )
);
const expanded = ref(false);
</script>

<template>
  <BaseBubble class="px-4 py-3" data-bubble-name="list">
    <div class="flex flex-col gap-2 min-w-64 max-w-sm">
      <p v-if="list.author" class="mb-0 text-xs font-semibold text-n-slate-11">
        {{ list.author }}
      </p>
      <div
        class="flex items-center gap-1.5 text-xs font-medium tracking-wide uppercase text-n-slate-11"
      >
        <Icon icon="i-lucide-list" class="size-3.5 shrink-0" />
        {{ $t('CONVERSATION.OPTION_LIST.LABEL') }}
      </div>
      <FormattedContent v-if="list.text" :content="list.text" />
      <button
        type="button"
        class="flex items-center justify-center gap-1.5 h-9 mt-1 text-sm font-medium border-t border-n-weak text-n-blue-11 hover:bg-n-alpha-1 rounded-b-lg disabled:cursor-default"
        :disabled="!rows.length"
        @click="expanded = !expanded"
      >
        <Icon icon="i-lucide-list-collapse" class="size-4 shrink-0" />
        {{ list.button || $t('CONVERSATION.OPTION_LIST.SEE_OPTIONS') }}
        <Icon
          v-if="rows.length"
          :icon="expanded ? 'i-lucide-chevron-up' : 'i-lucide-chevron-down'"
          class="size-4 shrink-0"
        />
      </button>
      <ul
        v-if="expanded && rows.length"
        class="flex flex-col p-0 m-0 list-none divide-y divide-n-weak rounded-lg bg-n-alpha-black1"
      >
        <li
          v-for="(row, index) in rows"
          :key="`${row.title}-${index}`"
          class="flex items-start gap-2.5 px-3 py-2"
        >
          <span
            class="mt-0.5 border-2 rounded-full size-4 shrink-0 border-n-slate-9"
          />
          <span class="flex flex-col min-w-0">
            <span
              v-if="
                row.section &&
                (index === 0 || rows[index - 1].section !== row.section)
              "
              class="text-[0.6875rem] font-semibold uppercase text-n-slate-10"
            >
              {{ row.section }}
            </span>
            <span class="text-sm text-n-slate-12 break-words">
              {{ row.title }}
            </span>
            <span v-if="row.description" class="text-xs text-n-slate-11">
              {{ row.description }}
            </span>
          </span>
        </li>
      </ul>
    </div>
  </BaseBubble>
</template>
