<script setup>
import { defineAsyncComponent, ref } from 'vue';
import Icon from 'next/icon/Icon.vue';

// Shown beside a message on hover: the arrow opens the message menu and the
// smiley the quick reactions (WhatsApp numbers connected by WPPConnect).
const props = defineProps({
  canReact: { type: Boolean, default: false },
  alignRight: { type: Boolean, default: false },
});

const emit = defineEmits(['openMenu', 'react', 'openChange']);

const EmojiIconPicker = defineAsyncComponent(
  () =>
    import('dashboard/components-next/emoji-icon-picker/EmojiIconPicker.vue')
);

const QUICK_REACTIONS = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

const showReactions = ref(false);
const showPicker = ref(false);

const setOpen = value => {
  showReactions.value = value;
  if (!value) showPicker.value = false;
  emit('openChange', value);
};

const react = emoji => {
  setOpen(false);
  emit('react', emoji);
};
</script>

<template>
  <div
    v-on-clickaway="() => showReactions && setOpen(false)"
    class="relative self-end flex items-center gap-0.5 mb-1 px-1 h-7 rounded-full border border-n-weak bg-n-solid-2 shadow-sm"
  >
    <button
      v-tooltip.top="$t('CONVERSATION.MESSAGE_ACTIONS.MENU')"
      type="button"
      class="flex items-center justify-center p-0 size-5 rounded-full text-n-slate-11 hover:text-n-slate-12 hover:bg-n-alpha-2"
      @click.stop="emit('openMenu', $event)"
    >
      <Icon icon="i-lucide-chevron-down" class="size-4 shrink-0" />
    </button>
    <button
      v-if="props.canReact"
      v-tooltip.top="$t('CONVERSATION.MESSAGE_ACTIONS.REACT')"
      type="button"
      class="flex items-center justify-center p-0 size-5 rounded-full text-n-slate-11 hover:text-n-slate-12 hover:bg-n-alpha-2"
      @click.stop="setOpen(!showReactions)"
    >
      <Icon icon="i-lucide-smile-plus" class="size-4 shrink-0" />
    </button>
    <div
      v-if="showReactions"
      class="absolute bottom-full mb-2 z-20 flex items-center gap-1 p-1.5 rounded-full border border-n-weak bg-n-solid-2 shadow-lg"
      :class="props.alignRight ? 'right-0' : 'left-0'"
      @click.stop
    >
      <button
        v-for="emoji in QUICK_REACTIONS"
        :key="emoji"
        type="button"
        class="flex items-center justify-center size-9 text-xl rounded-full hover:bg-n-alpha-2 transition-transform hover:scale-110"
        @click="react(emoji)"
      >
        {{ emoji }}
      </button>
      <button
        v-tooltip.top="$t('CONVERSATION.MESSAGE_ACTIONS.MORE_EMOJIS')"
        type="button"
        class="flex items-center justify-center size-9 rounded-full border border-n-weak text-n-slate-11 hover:bg-n-alpha-2"
        @click="showPicker = !showPicker"
      >
        <Icon icon="i-lucide-plus" class="size-4" />
      </button>
      <EmojiIconPicker
        v-if="showPicker"
        mode="emoji"
        class="!absolute bottom-full mb-2 z-30"
        :class="props.alignRight ? 'right-0' : 'left-0'"
        @select="react($event.value)"
      />
    </div>
  </div>
</template>
