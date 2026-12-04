<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import crmAPI from 'dashboard/api/crm';
import CrmPageHeader from '../CrmPageHeader.vue';
import OverviewSection from './OverviewSection.vue';
import ConsumptionSection from './ConsumptionSection.vue';
import AgentsSection from './AgentsSection.vue';
import TransfersSection from './TransfersSection.vue';
import LiveSection from './LiveSection.vue';
import CsatSection from './CsatSection.vue';
import { titleCase, toIsoDate } from './format';

// Análise (administrators): the whole operation in tabs. Period tabs share
// the period/channel/sector filters; Monitoramento and Status dos
// atendentes show the moment and refresh by themselves.
const { t } = useI18n();
const route = useRoute();
const router = useRouter();
const store = useStore();

const TABS = [
  {
    key: 'overview',
    section: 'overview',
    icon: 'i-lucide-layout-dashboard',
    component: OverviewSection,
  },
  {
    key: 'consumption',
    section: 'consumption',
    icon: 'i-lucide-chart-column',
    component: ConsumptionSection,
  },
  {
    key: 'agents',
    section: 'agents',
    icon: 'i-lucide-users',
    component: AgentsSection,
  },
  {
    key: 'transfers',
    section: 'transfers',
    icon: 'i-lucide-shuffle',
    component: TransfersSection,
  },
  {
    key: 'csat',
    section: 'csat',
    icon: 'i-lucide-star',
    component: CsatSection,
  },
  {
    key: 'monitor',
    section: 'live',
    icon: 'i-lucide-monitor',
    component: LiveSection,
    live: true,
  },
  {
    key: 'presence',
    section: 'live',
    icon: 'i-lucide-calendar-check',
    component: LiveSection,
    live: true,
  },
];
const PERIODS = [
  { key: 'TODAY', days: 1 },
  { key: 'LAST_7', days: 7 },
  { key: 'LAST_30', days: 30 },
  { key: 'LAST_60', days: 60 },
  { key: 'LAST_90', days: 90 },
];
const REFRESH = [0, 30, 60, 300];

const accountId = computed(() => route.params.accountId);
const inboxes = useMapGetter('inboxes/getInboxes');
const teams = useMapGetter('teams/getTeams');

const tab = ref(
  TABS.some(item => item.key === route.query.tab) ? route.query.tab : 'overview'
);
const current = computed(() => TABS.find(item => item.key === tab.value));
const days = ref(1);
const since = ref(toIsoDate(new Date()));
const until = ref(toIsoDate(new Date()));
const inboxId = ref('');
const teamId = ref('');
const refreshEvery = ref(60);
const data = ref(null);
const loading = ref(false);
const updatedAt = ref(null);
let timer = null;

const choosePeriod = value => {
  days.value = value;
  const end = new Date();
  const start = new Date();
  start.setDate(end.getDate() - (value - 1));
  since.value = toIsoDate(start);
  until.value = toIsoDate(end);
};

let requestId = 0;
const fetchData = async ({ quiet = false } = {}) => {
  requestId += 1;
  const id = requestId;
  if (!quiet) loading.value = true;
  try {
    const { data: result } = await crmAPI.getAnalytics(
      accountId.value,
      current.value.section,
      {
        since: since.value,
        until: until.value,
        time_zone: Intl.DateTimeFormat().resolvedOptions().timeZone,
        inbox_id: inboxId.value || undefined,
        team_id: teamId.value || undefined,
      }
    );
    if (id !== requestId) return;
    data.value = { section: current.value.section, ...result };
    updatedAt.value = new Date();
  } catch (error) {
    if (id === requestId) useAlert(t('CRM.ANALYTICS.FETCH_ERROR'));
  } finally {
    if (id === requestId) loading.value = false;
  }
};

const ready = computed(() => data.value?.section === current.value.section);

const schedule = () => {
  clearInterval(timer);
  if (current.value.live && refreshEvery.value) {
    timer = setInterval(
      () => fetchData({ quiet: true }),
      refreshEvery.value * 1000
    );
  }
};

watch(tab, value => {
  router.replace({ query: { ...route.query, tab: value } });
  if (data.value?.section !== current.value.section) fetchData();
  schedule();
});
watch([since, until, inboxId, teamId], () => fetchData());
watch(refreshEvery, schedule);

onMounted(() => {
  store.dispatch('teams/get');
  fetchData();
  schedule();
});
onBeforeUnmount(() => clearInterval(timer));

const updatedLabel = computed(() =>
  updatedAt.value
    ? updatedAt.value.toLocaleTimeString('pt-BR', {
        hour: '2-digit',
        minute: '2-digit',
        second: '2-digit',
      })
    : ''
);
const historyRoute = computed(() => ({
  name: 'crm_history',
  params: { accountId: accountId.value },
}));
</script>

<template>
  <section class="flex flex-col gap-4">
    <CrmPageHeader
      :title="$t('CRM.ANALYTICS.TITLE')"
      :description="$t('CRM.ANALYTICS.DESCRIPTION')"
    />

    <nav
      class="flex gap-1 p-1 overflow-x-auto border rounded-xl border-n-weak bg-n-solid-1"
    >
      <button
        v-for="item in TABS"
        :key="item.key"
        type="button"
        class="flex items-center gap-2 px-3 py-2 text-sm rounded-lg whitespace-nowrap transition-colors"
        :class="
          tab === item.key
            ? 'bg-n-teal-3 text-n-teal-11 font-medium'
            : 'text-n-slate-11 hover:text-n-slate-12 hover:bg-n-alpha-2'
        "
        @click="tab = item.key"
      >
        <span :class="item.icon" class="size-4" />
        {{ $t(`CRM.ANALYTICS.TABS.${item.key.toUpperCase()}`) }}
        <span
          v-if="item.live"
          class="px-1.5 text-[0.625rem] font-semibold rounded bg-n-ruby-3 text-n-ruby-11"
        >
          {{ $t('CRM.ANALYTICS.LIVE_BADGE') }}
        </span>
      </button>
      <router-link
        :to="historyRoute"
        class="flex items-center gap-2 px-3 py-2 ml-auto text-sm rounded-lg whitespace-nowrap text-n-slate-11 hover:text-n-slate-12 hover:bg-n-alpha-2"
      >
        <span class="i-lucide-history size-4" />
        {{ $t('CRM.ANALYTICS.TABS.HISTORY') }}
        <span class="i-lucide-arrow-up-right size-3.5" />
      </router-link>
    </nav>

    <div
      class="flex flex-wrap items-end gap-3 p-4 border rounded-xl border-n-weak bg-n-solid-1"
    >
      <template v-if="!current.live">
        <label class="flex flex-col gap-1 text-xs text-n-slate-11">
          {{ $t('CRM.ANALYTICS.FILTERS.PERIOD') }}
          <span class="inline-flex p-1 rounded-lg bg-n-alpha-2">
            <button
              v-for="period in PERIODS"
              :key="period.key"
              type="button"
              class="px-2.5 py-1 text-sm rounded-md"
              :class="
                days === period.days
                  ? 'bg-n-solid-1 text-n-slate-12 shadow-sm font-medium'
                  : 'text-n-slate-11 hover:text-n-slate-12'
              "
              @click="choosePeriod(period.days)"
            >
              {{ $t(`CRM.ANALYTICS.PERIODS.${period.key}`) }}
            </button>
          </span>
        </label>
        <label class="flex flex-col gap-1 text-xs text-n-slate-11">
          {{ $t('CRM.ANALYTICS.FILTERS.FROM') }}
          <input
            v-model="since"
            type="date"
            :max="until"
            class="!mb-0 !h-9 !py-1 text-sm rounded-lg"
            @change="days = 0"
          />
        </label>
        <label class="flex flex-col gap-1 text-xs text-n-slate-11">
          {{ $t('CRM.ANALYTICS.FILTERS.TO') }}
          <input
            v-model="until"
            type="date"
            :min="since"
            class="!mb-0 !h-9 !py-1 text-sm rounded-lg"
            @change="days = 0"
          />
        </label>
      </template>
      <label class="flex flex-col gap-1 text-xs text-n-slate-11">
        {{ $t('CRM.ANALYTICS.FILTERS.CHANNEL') }}
        <select
          v-model="inboxId"
          class="!mb-0 !w-auto min-w-44 !h-9 !py-1 text-sm rounded-lg"
        >
          <option value="">
            {{ $t('CRM.ANALYTICS.FILTERS.ALL_CHANNELS') }}
          </option>
          <option v-for="inbox in inboxes" :key="inbox.id" :value="inbox.id">
            {{ inbox.name }}
          </option>
        </select>
      </label>
      <label class="flex flex-col gap-1 text-xs text-n-slate-11">
        {{ $t('CRM.ANALYTICS.FILTERS.TEAM') }}
        <select
          v-model="teamId"
          class="!mb-0 !w-auto min-w-44 !h-9 !py-1 text-sm rounded-lg"
        >
          <option value="">{{ $t('CRM.ANALYTICS.FILTERS.ALL_TEAMS') }}</option>
          <option v-for="team in teams" :key="team.id" :value="team.id">
            {{ titleCase(team.name) }}
          </option>
        </select>
      </label>
      <label
        v-if="current.live"
        class="flex flex-col gap-1 text-xs text-n-slate-11"
      >
        {{ $t('CRM.ANALYTICS.FILTERS.REFRESH') }}
        <select
          v-model.number="refreshEvery"
          class="!mb-0 !w-auto min-w-36 !h-9 !py-1 text-sm rounded-lg"
        >
          <option v-for="seconds in REFRESH" :key="seconds" :value="seconds">
            {{
              seconds
                ? $t('CRM.ANALYTICS.FILTERS.EVERY', {
                    time: seconds < 60 ? `${seconds}s` : `${seconds / 60} min`,
                  })
                : $t('CRM.ANALYTICS.FILTERS.MANUAL')
            }}
          </option>
        </select>
      </label>
      <div class="flex items-center gap-3 ml-auto">
        <span
          v-if="updatedLabel"
          class="flex items-center gap-1.5 text-xs text-n-slate-11"
        >
          <span
            v-if="current.live"
            class="rounded-full size-2 bg-n-teal-9 animate-pulse"
          />
          {{ $t('CRM.ANALYTICS.UPDATED_AT', { time: updatedLabel }) }}
        </span>
        <button
          v-tooltip.top="$t('CRM.ANALYTICS.REFRESH')"
          type="button"
          class="flex items-center justify-center p-0 border rounded-lg size-9 border-n-weak text-n-slate-11 hover:text-n-slate-12 hover:bg-n-alpha-2"
          @click="fetchData()"
        >
          <span
            class="i-lucide-refresh-cw size-4 shrink-0"
            :class="{ 'animate-spin': loading }"
          />
        </button>
      </div>
    </div>

    <woot-loading-state v-if="!ready" :message="$t('CRM.COMMON.LOADING')" />
    <component
      :is="current.component"
      v-else
      :data="data"
      v-bind="
        current.live ? { mode: tab === 'presence' ? 'agents' : 'monitor' } : {}
      "
      :class="{ 'opacity-60 pointer-events-none': loading }"
    />
  </section>
</template>
