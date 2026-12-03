<script>
import { ref } from 'vue';

// One clock for every card, ticking each minute.
const now = ref(Date.now());
let timer = null;
const startClock = () => {
  if (timer) return;
  timer = setInterval(() => {
    now.value = Date.now();
  }, 60 * 1000);
};
</script>

<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';

// How long the contact has been waiting for an answer ("Crítico 37min") and,
// when the agent answered last, that the contact went quiet ("Inatividade").
const props = defineProps({
  chat: { type: Object, required: true },
  lastMessage: { type: Object, default: null },
});

const ATTENTION_MINUTES = 15;
const CRITICAL_MINUTES = 30;
const INACTIVE_MINUTES = 30;
const OUTGOING = 1;

const { t } = useI18n();
startClock();

const minutesSince = seconds =>
  seconds ? Math.max(0, Math.floor((now.value / 1000 - seconds) / 60)) : null;

const isOpen = computed(() => props.chat.status === 'open');

const waitingMinutes = computed(() =>
  isOpen.value ? minutesSince(props.chat.waiting_since) : null
);

const formatDuration = minutes => {
  if (minutes < 60) return `${minutes}min`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `${hours}h${String(minutes % 60).padStart(2, '0')}`;
  return `${Math.floor(hours / 24)}d`;
};

const waitBadge = computed(() => {
  const minutes = waitingMinutes.value;
  if (minutes === null) return null;
  let level = 'OK';
  if (minutes >= CRITICAL_MINUTES) level = 'CRITICAL';
  else if (minutes >= ATTENTION_MINUTES) level = 'ATTENTION';
  return {
    level,
    text: `${t(`CHAT_LIST.WAIT_BADGE.${level}`)} ${formatDuration(minutes)}`,
  };
});

const isInactive = computed(() => {
  const message = props.lastMessage;
  if (!isOpen.value || waitingMinutes.value !== null || !message) return false;
  if (message.message_type !== OUTGOING || message.private) return false;
  return minutesSince(message.created_at) >= INACTIVE_MINUTES;
});

const levelClass = {
  OK: 'text-n-teal-11 border-n-teal-9/40',
  ATTENTION: 'text-n-amber-11 border-n-amber-9/50',
  CRITICAL: 'text-n-ruby-11 border-n-ruby-9/50',
};
</script>

<template>
  <div v-if="waitBadge || isInactive" class="flex items-center gap-1 min-w-0">
    <span
      v-if="waitBadge"
      v-tooltip.top="$t('CHAT_LIST.WAIT_BADGE.TOOLTIP')"
      class="inline-flex items-center gap-1 h-5 px-1.5 rounded-full border text-xs leading-none whitespace-nowrap"
      :class="levelClass[waitBadge.level]"
    >
      <span class="size-2 rounded-full border-2 border-current" />
      {{ waitBadge.text }}
    </span>
    <span
      v-if="isInactive"
      v-tooltip.top="$t('CHAT_LIST.WAIT_BADGE.INACTIVE_TOOLTIP')"
      class="inline-flex items-center gap-1 h-5 px-1.5 rounded-full bg-n-alpha-2 text-xs leading-none text-n-slate-12 whitespace-nowrap"
    >
      <span class="size-1.5 rounded-full bg-n-ruby-9" />
      {{ $t('CHAT_LIST.WAIT_BADGE.INACTIVE') }}
    </span>
  </div>
</template>
