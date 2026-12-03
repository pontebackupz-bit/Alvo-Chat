<script setup>
import { computed, onMounted } from 'vue';
import Icon from 'next/icon/Icon.vue';
import MessageMeta from '../MessageMeta.vue';
import { useLoadWithRetry } from 'dashboard/composables/loadWithRetry';
import { useMessageContext } from '../provider.js';

// WhatsApp stickers: small, without a bubble behind them, like on the phone.
const { attachments } = useMessageContext();
const attachment = computed(() => attachments.value[0]);
const { isLoaded, hasError, loadWithRetry } = useLoadWithRetry();

onMounted(() => {
  if (attachment.value?.dataUrl) loadWithRetry(attachment.value.dataUrl);
});
</script>

<template>
  <div class="flex flex-col gap-1" data-bubble-name="sticker">
    <div
      v-if="hasError"
      class="flex items-center gap-1 px-3 py-2 rounded-lg bg-n-alpha-2 text-n-slate-11"
    >
      <Icon icon="i-lucide-sticker" class="size-4" />
      {{ $t('CONVERSATION.MESSAGE_ACTIONS.STICKER') }}
    </div>
    <img
      v-else-if="isLoaded"
      :src="attachment.dataUrl"
      :alt="$t('CONVERSATION.MESSAGE_ACTIONS.STICKER')"
      class="skip-context-menu size-32 object-contain drop-shadow-sm"
      loading="lazy"
    />
    <div v-else class="size-32 rounded-lg bg-n-alpha-1 animate-pulse" />
    <MessageMeta class="text-n-slate-11 px-1" />
  </div>
</template>
