<script setup>
import { computed, nextTick, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { debounce } from '@chatwoot/utils';
import { useAlert } from 'dashboard/composables';
import { useMapGetter } from 'dashboard/composables/store';
import crmAPI from 'dashboard/api/crm';
import SearchAPI from 'dashboard/api/search';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import Icon from 'next/icon/Icon.vue';

// "Encaminhar": picks up to MAX conversations (the loaded ones or a search
// by name, phone or protocol) and sends them a copy of the message.
const props = defineProps({
  conversationId: { type: [Number, String], required: true },
  messageId: { type: Number, required: true },
  preview: { type: String, default: '' },
});

const MAX = 10;

const { t } = useI18n();
const accountId = useMapGetter('getCurrentAccountId');
const loadedConversations = useMapGetter('getAllConversations');
const inboxes = useMapGetter('inboxes/getInboxes');

const dialogRef = ref(null);
const searchInput = ref(null);
const query = ref('');
const results = ref(null);
const searching = ref(false);
const sending = ref(false);
const selected = ref([]);

const inboxName = id => inboxes.value.find(inbox => inbox.id === id)?.name;

const fromStore = computed(() =>
  loadedConversations.value
    .filter(chat => chat.id !== Number(props.conversationId))
    .slice(0, 40)
    .map(chat => ({
      id: chat.id,
      name: chat.meta?.sender?.name || '',
      phone: chat.meta?.sender?.phone_number || '',
      thumbnail: chat.meta?.sender?.thumbnail || '',
      inbox: inboxName(chat.inbox_id),
    }))
);

const options = computed(() => results.value ?? fromStore.value);
const isSelected = id => selected.value.some(item => item.id === id);

const toggle = option => {
  if (isSelected(option.id)) {
    selected.value = selected.value.filter(item => item.id !== option.id);
  } else if (selected.value.length < MAX) {
    selected.value = [...selected.value, option];
  } else {
    useAlert(t('CONVERSATION.FORWARD.LIMIT', { count: MAX }));
  }
};

const search = debounce(async term => {
  if (term.trim().length < 2) {
    results.value = null;
    return;
  }
  searching.value = true;
  try {
    const { data } = await SearchAPI.conversations({ q: term.trim() });
    results.value = (data.payload?.conversations || [])
      .filter(chat => chat.id !== Number(props.conversationId))
      .map(chat => ({
        id: chat.id,
        name: chat.contact?.name || '',
        phone: chat.contact?.phone_number || '',
        thumbnail: chat.contact?.thumbnail || '',
        inbox: chat.inbox?.name,
      }));
  } catch (error) {
    results.value = [];
  } finally {
    searching.value = false;
  }
}, 300);

watch(query, search);

const open = async () => {
  query.value = '';
  results.value = null;
  selected.value = [];
  dialogRef.value?.open();
  await nextTick();
  searchInput.value?.focus();
};

const forward = async () => {
  if (!selected.value.length) return;
  sending.value = true;
  try {
    await crmAPI.forwardMessage(
      accountId.value,
      props.conversationId,
      props.messageId,
      selected.value.map(item => item.id)
    );
    useAlert(
      t('CONVERSATION.FORWARD.SUCCESS', { count: selected.value.length })
    );
    dialogRef.value?.close();
  } catch (error) {
    useAlert(error.response?.data?.error || t('CONVERSATION.FORWARD.ERROR'));
  } finally {
    sending.value = false;
  }
};

defineExpose({ open });
</script>

<template>
  <Dialog
    ref="dialogRef"
    :title="$t('CONVERSATION.FORWARD.TITLE')"
    :confirm-button-label="
      $t('CONVERSATION.FORWARD.SEND', { count: selected.length })
    "
    :disable-confirm-button="!selected.length"
    :is-loading="sending"
    @confirm="forward"
  >
    <div class="flex flex-col gap-3">
      <p
        v-if="preview"
        class="px-3 py-2 mb-0 text-sm rounded-lg bg-n-alpha-2 text-n-slate-11 line-clamp-2"
      >
        <Icon icon="i-lucide-forward" class="inline-block mr-1 size-3.5" />
        {{ preview }}
      </p>
      <div
        class="flex items-center gap-2 px-3 rounded-lg h-9 bg-n-alpha-black2 outline outline-1 outline-n-weak focus-within:outline-n-brand"
      >
        <Icon icon="i-lucide-search" class="size-4 shrink-0 text-n-slate-10" />
        <input
          ref="searchInput"
          v-model="query"
          type="search"
          class="flex-1 !mb-0 !h-8 !p-0 text-sm bg-transparent !border-0 !outline-none !shadow-none"
          :placeholder="$t('CONVERSATION.FORWARD.SEARCH')"
        />
      </div>
      <div v-if="selected.length" class="flex flex-wrap gap-1.5">
        <button
          v-for="item in selected"
          :key="item.id"
          type="button"
          class="flex items-center gap-1 py-0.5 pl-2 pr-1 text-xs rounded-full bg-n-blue-3 text-n-blue-11"
          @click="toggle(item)"
        >
          {{ item.name || item.phone }}
          <Icon icon="i-lucide-x" class="size-3 shrink-0" />
        </button>
      </div>
      <ul
        class="flex flex-col p-0 m-0 overflow-y-auto list-none max-h-80 divide-y divide-n-weak"
      >
        <li v-if="searching" class="py-6 text-sm text-center text-n-slate-11">
          {{ $t('CONVERSATION.FORWARD.SEARCHING') }}
        </li>
        <li
          v-else-if="!options.length"
          class="py-6 text-sm text-center text-n-slate-11"
        >
          {{ $t('CONVERSATION.FORWARD.EMPTY') }}
        </li>
        <li v-for="option in searching ? [] : options" :key="option.id">
          <button
            type="button"
            class="flex items-center w-full gap-3 px-2 py-2 text-left rounded-lg hover:bg-n-alpha-2"
            @click="toggle(option)"
          >
            <Avatar
              :name="option.name || option.phone || '#'"
              :src="option.thumbnail"
              :size="32"
              rounded-full
            />
            <span class="flex flex-col flex-1 min-w-0">
              <span class="text-sm truncate text-n-slate-12">
                {{ option.name || option.phone }}
              </span>
              <span class="text-xs truncate text-n-slate-11">
                #{{ option.id }}
                <template v-if="option.phone">· {{ option.phone }}</template>
                <template v-if="option.inbox">· {{ option.inbox }}</template>
              </span>
            </span>
            <span
              class="flex items-center justify-center rounded-full size-5 shrink-0 border"
              :class="
                isSelected(option.id)
                  ? 'bg-n-brand border-n-brand text-white'
                  : 'border-n-strong'
              "
            >
              <Icon
                v-if="isSelected(option.id)"
                icon="i-lucide-check"
                class="size-3.5 shrink-0"
              />
            </span>
          </button>
        </li>
      </ul>
    </div>
  </Dialog>
</template>
