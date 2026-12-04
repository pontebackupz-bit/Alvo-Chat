<script setup>
// "Atalhos": the canned responses panel opened by typing "/" in the reply
// box, like EZ.Chat's — all shortcuts or only the agent's favourites, a star
// to favourite one and a pencil to edit it. The text typed after "/" filters
// the list; arrows and Enter pick one, Esc closes.
import {
  computed,
  defineAsyncComponent,
  nextTick,
  onMounted,
  ref,
  watch,
} from 'vue';
import { useStore } from 'vuex';
import { useMapGetter } from 'dashboard/composables/store';
import { useUISettings } from 'dashboard/composables/useUISettings';
import { useKeyboardNavigableList } from 'dashboard/composables/useKeyboardNavigableList';
import { useKeyboardEvents } from 'dashboard/composables/useKeyboardEvents';
import { useMessageFormatter } from 'shared/composables/useMessageFormatter';
import Icon from 'dashboard/components-next/icon/Icon.vue';
const props = defineProps({
  searchKey: { type: String, default: '' },
});

const emit = defineEmits(['replace', 'close']);

// Loaded on demand: EditCanned uses the reply editor, which renders this panel.
const EditCanned = defineAsyncComponent(
  () => import('dashboard/routes/dashboard/settings/canned/EditCanned.vue')
);

const FAVORITES_KEY = 'favorite_canned_responses';
const KEY_HINTS = [
  { key: '↑↓', label: 'CANNED_PANEL.NAVIGATE' },
  { key: '↵', label: 'CANNED_PANEL.SELECT' },
  { key: 'Esc', label: 'CANNED_PANEL.CLOSE' },
];

const store = useStore();
const { getPlainText } = useMessageFormatter();
const { uiSettings, updateUISettings } = useUISettings();
const accountId = useMapGetter('getCurrentAccountId');
const cannedMessages = useMapGetter('getCannedResponses');

const tab = ref('all');
const selectedIndex = ref(0);
const listRef = ref(null);
const editing = ref(null);

const favoriteIds = computed(
  () => uiSettings.value?.[FAVORITES_KEY]?.[accountId.value] || []
);
const isFavorite = id => favoriteIds.value.includes(id);

const toggleFavorite = id => {
  const ids = isFavorite(id)
    ? favoriteIds.value.filter(favorite => favorite !== id)
    : [...favoriteIds.value, id];
  updateUISettings({
    [FAVORITES_KEY]: {
      ...(uiSettings.value?.[FAVORITES_KEY] || {}),
      [accountId.value]: ids,
    },
  });
};

const allItems = computed(() => cannedMessages.value || []);
// Favourites first in "all" too, so the most used ones are at hand.
const items = computed(() => {
  const list =
    tab.value === 'favorites'
      ? allItems.value.filter(item => isFavorite(item.id))
      : allItems.value;
  return [...list].sort((a, b) => isFavorite(b.id) - isFavorite(a.id));
});

const fetchCannedResponses = () => {
  store.dispatch('getCannedResponse', { searchKey: props.searchKey });
};

watch(() => props.searchKey, fetchCannedResponses);
onMounted(fetchCannedResponses);

watch(items, newItems => {
  if (newItems.length < selectedIndex.value + 1) selectedIndex.value = 0;
});

const adjustScroll = () => {
  nextTick(() => {
    listRef.value
      ?.querySelector(`#canned-item-${selectedIndex.value}`)
      ?.scrollIntoView({ block: 'nearest' });
  });
};
watch(selectedIndex, adjustScroll);

const select = (index = selectedIndex.value) => {
  const item = items.value[index];
  if (item) emit('replace', item.content);
};

useKeyboardNavigableList({
  items,
  onSelect: () => select(),
  adjustScroll,
  selectedIndex,
});

useKeyboardEvents({
  Escape: {
    action: e => {
      e.preventDefault();
      emit('close');
    },
    allowOnFocusedInput: true,
  },
});

const closeEdit = () => {
  editing.value = null;
  fetchCannedResponses();
};
</script>

<template>
  <div
    class="absolute left-0 bottom-full z-20 w-full mb-1 flex flex-col rounded-xl border border-n-weak bg-n-solid-2 shadow-xl overflow-hidden"
    @mousedown.prevent
  >
    <div class="flex items-center gap-2 px-3 py-2 border-b border-n-weak">
      <Icon icon="i-lucide-zap" class="size-4 text-n-brand" />
      <span class="text-sm font-semibold uppercase text-n-slate-12">
        {{ $t('CANNED_PANEL.TITLE') }}
      </span>
      <span class="text-xs text-n-slate-11">
        {{ items.length }}/{{ allItems.length }}
      </span>
      <span
        v-if="searchKey"
        class="ml-2 px-1.5 rounded bg-n-alpha-2 text-xs text-n-slate-11 truncate"
      >
        /{{ searchKey }}
      </span>
      <button
        type="button"
        class="ltr:ml-auto rtl:mr-auto flex items-center justify-center size-6 rounded-md text-n-slate-11 hover:bg-n-alpha-2 hover:text-n-slate-12"
        :title="$t('CANNED_PANEL.CLOSE')"
        @click="emit('close')"
      >
        <Icon icon="i-lucide-x" class="size-4" />
      </button>
    </div>

    <div class="flex gap-1 p-2 border-b border-n-weak">
      <button
        v-for="option in ['all', 'favorites']"
        :key="option"
        type="button"
        class="flex items-center gap-1.5 px-3 py-1 rounded-md text-sm"
        :class="
          tab === option
            ? 'bg-n-alpha-2 text-n-brand font-medium'
            : 'text-n-slate-11 hover:text-n-slate-12'
        "
        @click="tab = option"
      >
        <Icon
          v-if="option === 'favorites'"
          icon="i-lucide-star"
          class="size-3.5"
        />
        {{ $t(`CANNED_PANEL.TABS.${option.toUpperCase()}`) }}
      </button>
    </div>

    <ul ref="listRef" class="max-h-56 overflow-y-auto p-1 mb-0 list-none">
      <li
        v-for="(item, index) in items"
        :id="`canned-item-${index}`"
        :key="item.id"
        class="group flex items-start gap-2 px-2 py-2 rounded-lg cursor-pointer"
        :class="{ 'bg-n-alpha-2': index === selectedIndex }"
        @mouseover="selectedIndex = index"
        @click="select(index)"
      >
        <Icon
          icon="i-lucide-align-left"
          class="size-4 mt-0.5 shrink-0 text-n-slate-11"
        />
        <div class="flex-1 min-w-0">
          <p class="mb-0 text-sm font-semibold text-n-slate-12 truncate">
            {{ item.short_code }}
          </p>
          <p class="mb-0 text-sm text-n-slate-11 line-clamp-2">
            {{ getPlainText(item.content) }}
          </p>
        </div>
        <button
          type="button"
          class="flex items-center justify-center size-7 rounded-md hover:bg-n-alpha-3"
          :class="isFavorite(item.id) ? 'text-n-amber-9' : 'text-n-slate-11'"
          :title="
            isFavorite(item.id)
              ? $t('CANNED_PANEL.UNFAVORITE')
              : $t('CANNED_PANEL.FAVORITE')
          "
          @click.stop="toggleFavorite(item.id)"
        >
          <Icon
            :icon="isFavorite(item.id) ? 'i-ph-star-fill' : 'i-lucide-star'"
            class="size-4"
          />
        </button>
        <button
          type="button"
          class="flex items-center justify-center size-7 rounded-md text-n-slate-11 hover:bg-n-alpha-3 hover:text-n-slate-12"
          :title="$t('CANNED_PANEL.EDIT')"
          @click.stop="editing = item"
        >
          <Icon icon="i-lucide-pencil" class="size-4" />
        </button>
      </li>
      <li v-if="!items.length" class="px-3 py-4 text-sm text-n-slate-11">
        {{
          tab === 'favorites'
            ? $t('CANNED_PANEL.NO_FAVORITES')
            : $t('CANNED_PANEL.EMPTY')
        }}
      </li>
    </ul>

    <div
      class="flex items-center gap-4 px-3 py-2 border-t border-n-weak text-xs text-n-slate-11"
    >
      <span
        v-for="hint in KEY_HINTS"
        :key="hint.label"
        class="flex items-center gap-1"
      >
        <kbd class="px-1 rounded border border-n-weak">{{ hint.key }}</kbd>
        {{ $t(hint.label) }}
      </span>
    </div>

    <Teleport to="body">
      <woot-modal
        :show="!!editing"
        :on-close="closeEdit"
        @update:show="value => !value && closeEdit()"
      >
        <EditCanned
          v-if="editing"
          :id="editing.id"
          :edshort-code="editing.short_code"
          :edcontent="editing.content"
          :on-close="closeEdit"
        />
      </woot-modal>
    </Teleport>
  </div>
</template>
