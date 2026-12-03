<script setup>
// Quick actions in the conversation header, like EZ.Chat's side bar:
// transfer to a sector (team) or agent, search the conversation, see its
// files and print it.
import { computed, nextTick, ref, watch } from 'vue';
import { useStore } from 'vuex';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { emitter } from 'shared/helpers/mitt';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import Button from 'dashboard/components-next/button/Button.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';

const props = defineProps({
  chat: { type: Object, required: true },
  inbox: { type: Object, default: () => ({}) },
});

const store = useStore();
const { t, locale } = useI18n();

const open = ref(null); // 'transfer' | 'search' | 'files'
const toggle = name => {
  open.value = open.value === name ? null : name;
};
const close = () => {
  open.value = null;
};

const comparable = text =>
  String(text || '')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase();

const formatDate = seconds =>
  new Intl.DateTimeFormat(locale.value.replace('_', '-'), {
    dateStyle: 'short',
    timeStyle: 'short',
  }).format(new Date(seconds * 1000));

// --- Transfer ---------------------------------------------------------
const transferQuery = ref('');
const teams = computed(() => store.getters['teams/getTeams'] || []);
const agents = computed(
  () =>
    store.getters['inboxAssignableAgents/getAssignableAgents'](
      props.chat.inbox_id
    ) || []
);
const matches = list =>
  list.filter(item =>
    comparable(item.name).includes(comparable(transferQuery.value))
  );
const filteredTeams = computed(() => matches(teams.value));
const filteredAgents = computed(() => matches(agents.value));

const transferInput = ref(null);
const searchInput = ref(null);

watch(open, async value => {
  await nextTick();
  (value === 'transfer' ? transferInput : searchInput).value?.focus();
  if (value === 'transfer') {
    transferQuery.value = '';
    store.dispatch('inboxAssignableAgents/fetch', [props.chat.inbox_id]);
  }
  if (value === 'files') {
    store.dispatch('fetchAllAttachments', props.chat.id);
  }
});

const transferToTeam = async team => {
  close();
  await store.dispatch('assignTeam', {
    conversationId: props.chat.id,
    teamId: team.id,
  });
  useAlert(t('CONVERSATION.QUICK_ACTIONS.TRANSFERRED', { name: team.name }));
};

const transferToAgent = async agent => {
  close();
  await store.dispatch('assignAgent', {
    conversationId: props.chat.id,
    agentId: agent.id,
  });
  useAlert(t('CONVERSATION.QUICK_ACTIONS.TRANSFERRED', { name: agent.name }));
};

// --- Search -----------------------------------------------------------
const searchQuery = ref('');
const messages = computed(() =>
  (props.chat.messages || []).filter(
    message => message.content && [0, 1].includes(message.message_type)
  )
);
const searchResults = computed(() => {
  const query = comparable(searchQuery.value.trim());
  if (query.length < 2) return [];
  return messages.value
    .filter(message => comparable(message.content).includes(query))
    .reverse()
    .slice(0, 50);
});
const allLoaded = computed(() => !!props.chat.allMessagesLoaded);
const isLoadingOlder = ref(false);

const loadOlder = async () => {
  const first = props.chat.messages?.[0];
  if (!first) return;
  isLoadingOlder.value = true;
  try {
    await store.dispatch('fetchPreviousMessages', {
      conversationId: props.chat.id,
      before: first.id,
    });
  } finally {
    isLoadingOlder.value = false;
  }
};

const goToMessage = message => {
  close();
  emitter.emit(BUS_EVENTS.SCROLL_TO_MESSAGE, { messageId: message.id });
  setTimeout(() => {
    const element = document.getElementById(`message${message.id}`);
    element?.classList.add('bg-n-alpha-2');
    setTimeout(() => element?.classList.remove('bg-n-alpha-2'), 2000);
  }, 400);
};

const excerpt = content => {
  const text = String(content).replace(/\s+/g, ' ');
  const index = comparable(text).indexOf(comparable(searchQuery.value.trim()));
  const start = Math.max(0, index - 30);
  return `${start > 0 ? '…' : ''}${text.slice(start, start + 120)}`;
};

// --- Files ------------------------------------------------------------
const attachments = computed(() =>
  [...(store.getters.getSelectedChatAttachments || [])].reverse()
);
const fileName = file =>
  decodeURIComponent((file.data_url || '').split('/').pop().split('?')[0]) ||
  file.file_type;

// --- Print ------------------------------------------------------------
const escapeHtml = text =>
  String(text ?? '').replace(
    /[&<>"']/g,
    char =>
      ({
        '&': '&amp;',
        '<': '&lt;',
        '>': '&gt;',
        '"': '&quot;',
        "'": '&#39;',
      })[char]
  );

const senderName = message => {
  if (message.message_type === 0)
    return (
      props.chat.meta?.sender?.name || t('CONVERSATION.QUICK_ACTIONS.CONTACT')
    );
  return (
    message.sender?.available_name ||
    message.sender?.name ||
    props.inbox.name ||
    ''
  );
};

const printConversation = () => {
  const rows = (props.chat.messages || [])
    .filter(
      message => [0, 1].includes(message.message_type) && !message.private
    )
    .map(message => {
      const files = (message.attachments || [])
        .map(file => `<div class="file">📎 ${escapeHtml(fileName(file))}</div>`)
        .join('');
      return `<div class="msg ${message.message_type === 1 ? 'out' : 'in'}">
        <div class="meta"><b>${escapeHtml(senderName(message))}</b> · ${escapeHtml(formatDate(message.created_at))}</div>
        <div class="text">${escapeHtml(message.content || '')}</div>${files}
      </div>`;
    })
    .join('');
  const title = `${escapeHtml(props.chat.meta?.sender?.name || '')} · #${props.chat.id}`;
  const page = window.open('', '_blank', 'width=900,height=700');
  if (!page) {
    useAlert(t('CONVERSATION.QUICK_ACTIONS.PRINT_BLOCKED'));
    return;
  }
  page.document
    .write(`<!doctype html><html><head><meta charset="utf-8"><title>${title}</title>
    <style>
      body{font:14px/1.5 system-ui,sans-serif;color:#111;margin:24px}
      h1{font-size:18px;margin:0 0 4px} .sub{color:#666;margin-bottom:16px}
      .msg{border-left:3px solid #ccc;padding:6px 10px;margin:8px 0;break-inside:avoid}
      .msg.out{border-color:#16a34a;background:#f0fdf4} .meta{color:#555;font-size:12px}
      .text{white-space:pre-wrap} .file{color:#555;font-size:12px}
    </style></head><body>
    <h1>${title}</h1><div class="sub">${escapeHtml(props.inbox.name || '')}</div>${rows}
    </body></html>`);
  page.document.close();
  page.focus();
  page.print();
};
</script>

<template>
  <div v-on-clickaway="close" class="relative flex items-center gap-1">
    <Button
      v-tooltip.bottom="$t('CONVERSATION.QUICK_ACTIONS.TRANSFER')"
      icon="i-lucide-shuffle"
      size="sm"
      variant="ghost"
      color="slate"
      @click="toggle('transfer')"
    />
    <Button
      v-tooltip.bottom="$t('CONVERSATION.QUICK_ACTIONS.SEARCH')"
      icon="i-lucide-search"
      size="sm"
      variant="ghost"
      color="slate"
      @click="toggle('search')"
    />
    <Button
      v-tooltip.bottom="$t('CONVERSATION.QUICK_ACTIONS.FILES')"
      icon="i-lucide-folder"
      size="sm"
      variant="ghost"
      color="slate"
      @click="toggle('files')"
    />
    <Button
      v-tooltip.bottom="$t('CONVERSATION.QUICK_ACTIONS.PRINT')"
      icon="i-lucide-printer"
      size="sm"
      variant="ghost"
      color="slate"
      @click="printConversation"
    />

    <div
      v-if="open"
      class="absolute top-full mt-2 ltr:right-0 rtl:left-0 z-50 w-80 max-h-[28rem] flex flex-col rounded-xl border border-n-weak bg-n-alpha-3 backdrop-blur-[100px] shadow-xl overflow-hidden"
    >
      <!-- Transfer -->
      <template v-if="open === 'transfer'">
        <div class="p-2 border-b border-n-weak">
          <input
            ref="transferInput"
            v-model="transferQuery"
            type="search"
            class="!mb-0 !h-8 !text-sm"
            :placeholder="$t('CONVERSATION.QUICK_ACTIONS.TRANSFER_SEARCH')"
          />
        </div>
        <div class="overflow-y-auto p-1">
          <p
            class="px-2 pt-2 pb-1 text-xs font-medium uppercase text-n-slate-11"
          >
            {{ $t('CONVERSATION.QUICK_ACTIONS.SECTORS') }}
          </p>
          <button
            v-for="team in filteredTeams"
            :key="`team-${team.id}`"
            type="button"
            class="flex items-center gap-2 w-full px-2 py-1.5 rounded-md text-sm text-left text-n-slate-12 hover:bg-n-alpha-2"
            :class="{ 'text-n-brand': chat.meta?.team?.id === team.id }"
            @click="transferToTeam(team)"
          >
            <Icon icon="i-lucide-users" class="size-4 shrink-0" />
            <span class="truncate">{{ team.name }}</span>
          </button>
          <p
            v-if="!filteredTeams.length"
            class="px-2 py-1 text-sm text-n-slate-11"
          >
            {{ $t('CONVERSATION.QUICK_ACTIONS.NOTHING_FOUND') }}
          </p>
          <p
            class="px-2 pt-3 pb-1 text-xs font-medium uppercase text-n-slate-11"
          >
            {{ $t('CONVERSATION.QUICK_ACTIONS.AGENTS') }}
          </p>
          <button
            v-for="agent in filteredAgents"
            :key="`agent-${agent.id}`"
            type="button"
            class="flex items-center gap-2 w-full px-2 py-1.5 rounded-md text-sm text-left text-n-slate-12 hover:bg-n-alpha-2"
            :class="{ 'text-n-brand': chat.meta?.assignee?.id === agent.id }"
            @click="transferToAgent(agent)"
          >
            <span
              class="size-2 rounded-full shrink-0"
              :class="
                agent.availability_status === 'online'
                  ? 'bg-n-teal-9'
                  : 'bg-n-slate-8'
              "
            />
            <span class="truncate">{{ agent.name }}</span>
          </button>
        </div>
      </template>

      <!-- Search -->
      <template v-else-if="open === 'search'">
        <div class="p-2 border-b border-n-weak">
          <input
            ref="searchInput"
            v-model="searchQuery"
            type="search"
            class="!mb-0 !h-8 !text-sm"
            :placeholder="$t('CONVERSATION.QUICK_ACTIONS.SEARCH_PLACEHOLDER')"
          />
        </div>
        <div class="overflow-y-auto p-1">
          <button
            v-for="message in searchResults"
            :key="message.id"
            type="button"
            class="flex flex-col w-full px-2 py-1.5 rounded-md text-left hover:bg-n-alpha-2"
            @click="goToMessage(message)"
          >
            <span class="text-xs text-n-slate-11">
              {{ senderName(message) }} · {{ formatDate(message.created_at) }}
            </span>
            <span class="text-sm text-n-slate-12 line-clamp-2">
              {{ excerpt(message.content) }}
            </span>
          </button>
          <p
            v-if="searchQuery.trim().length >= 2 && !searchResults.length"
            class="px-2 py-2 text-sm text-n-slate-11"
          >
            {{ $t('CONVERSATION.QUICK_ACTIONS.NOTHING_FOUND') }}
          </p>
          <button
            v-if="!allLoaded"
            type="button"
            class="w-full px-2 py-2 text-xs text-n-brand hover:underline disabled:opacity-50"
            :disabled="isLoadingOlder"
            @click="loadOlder"
          >
            {{ $t('CONVERSATION.QUICK_ACTIONS.LOAD_OLDER') }}
          </button>
        </div>
      </template>

      <!-- Files -->
      <template v-else-if="open === 'files'">
        <p class="px-3 pt-3 pb-1 text-sm font-medium text-n-slate-12">
          {{ $t('CONVERSATION.QUICK_ACTIONS.FILES') }}
        </p>
        <div class="overflow-y-auto p-2 grid grid-cols-3 gap-2">
          <a
            v-for="file in attachments"
            :key="file.id"
            :href="file.data_url"
            target="_blank"
            rel="noopener noreferrer"
            class="flex flex-col items-center gap-1 p-1 rounded-lg hover:bg-n-alpha-2 min-w-0"
            :title="fileName(file)"
          >
            <img
              v-if="file.file_type === 'image'"
              :src="file.thumb_url || file.data_url"
              class="size-20 object-cover rounded-md"
              loading="lazy"
            />
            <span
              v-else
              class="flex items-center justify-center size-20 rounded-md bg-n-alpha-2"
            >
              <Icon
                :icon="
                  file.file_type === 'audio'
                    ? 'i-lucide-music'
                    : file.file_type === 'video'
                      ? 'i-lucide-video'
                      : 'i-lucide-file-text'
                "
                class="size-6 text-n-slate-11"
              />
            </span>
            <span class="w-full text-xxs text-n-slate-11 truncate text-center">
              {{ fileName(file) }}
            </span>
          </a>
          <p
            v-if="!attachments.length"
            class="col-span-3 px-1 py-2 text-sm text-n-slate-11"
          >
            {{ $t('CONVERSATION.QUICK_ACTIONS.NO_FILES') }}
          </p>
        </div>
      </template>
    </div>
  </div>
</template>
