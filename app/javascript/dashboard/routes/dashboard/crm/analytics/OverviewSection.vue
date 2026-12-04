<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import AnalyticsChart from './AnalyticsChart.vue';
import StatTile from './StatTile.vue';
import AgentStatusDot from './AgentStatusDot.vue';
import { SERIES, duration, number, percent, shortDate } from './format';

const props = defineProps({
  data: { type: Object, required: true },
});

const { t } = useI18n();

const s = computed(() => props.data.statuses);
const total = computed(() => s.value.total || 0);
const share = value => percent(total.value ? (value / total.value) * 100 : 0);

const statusTiles = computed(() => [
  { key: 'TOTAL', value: s.value.total, icon: 'i-lucide-database' },
  {
    key: 'IN_SERVICE',
    value: s.value.in_service,
    icon: 'i-lucide-message-circle',
    hint: share(s.value.in_service),
  },
  {
    key: 'WAITING',
    value: s.value.waiting,
    icon: 'i-lucide-users',
    hint: share(s.value.waiting),
    tone: s.value.waiting ? 'warning' : 'default',
  },
  {
    key: 'IN_FLOW',
    value: s.value.in_flow,
    icon: 'i-lucide-git-branch',
    hint: share(s.value.in_flow),
  },
  {
    key: 'SNOOZED',
    value: s.value.snoozed,
    icon: 'i-lucide-pause',
    hint: share(s.value.snoozed),
  },
  {
    key: 'RESOLVED',
    value: s.value.resolved,
    icon: 'i-lucide-circle-check',
    hint: share(s.value.resolved),
  },
  {
    key: 'ABANDONED',
    value: s.value.abandoned,
    icon: 'i-lucide-user-x',
    hint: share(s.value.abandoned),
    tone: s.value.abandoned ? 'alert' : 'default',
  },
]);

const automation = computed(() => props.data.automation);

const botVsHuman = computed(() => ({
  labels: props.data.bot_vs_human.map(row => shortDate(row.date)),
  series: [
    {
      label: t('CRM.ANALYTICS.OVERVIEW.HUMAN'),
      data: props.data.bot_vs_human.map(row => row.human),
      color: SERIES[0],
    },
    {
      label: t('CRM.ANALYTICS.OVERVIEW.BOT'),
      data: props.data.bot_vs_human.map(row => row.bot),
      color: SERIES[1],
    },
  ],
}));

const hourly = computed(() => ({
  labels: props.data.hourly.map(row => `${String(row.hour).padStart(2, '0')}h`),
  series: [
    {
      label: t('CRM.ANALYTICS.OVERVIEW.CREATED'),
      data: props.data.hourly.map(row => row.created),
      color: SERIES[0],
    },
    {
      label: t('CRM.ANALYTICS.OVERVIEW.FINISHED'),
      data: props.data.hourly.map(row => row.resolved),
      color: SERIES[2],
    },
  ],
}));

const origin = computed(() => ({
  labels: [
    t('CRM.ANALYTICS.OVERVIEW.ACTIVE'),
    t('CRM.ANALYTICS.OVERVIEW.RECEPTIVE'),
  ],
  series: [
    {
      label: '',
      data: [props.data.origin.active, props.data.origin.receptive],
      colors: [SERIES[0], SERIES[1]],
    },
  ],
}));

const channels = computed(() => ({
  labels: props.data.channels.map(row => row.name),
  series: [
    {
      label: '',
      data: props.data.channels.map(row => row.count),
      colors: props.data.channels.map(
        (_, index) => SERIES[index % SERIES.length]
      ),
    },
  ],
}));

// Heatmap: one blue, light to dark by volume.
const WEEKDAYS = [0, 1, 2, 3, 4, 5, 6];
const HOURS = [...Array(24).keys()];
const heat = computed(() => {
  const map = {};
  props.data.heatmap.forEach(cell => {
    map[`${cell.weekday}-${cell.hour}`] = cell.count;
  });
  return map;
});
const heatMax = computed(() =>
  Math.max(1, ...props.data.heatmap.map(cell => cell.count))
);
const HEAT_STEPS = [
  'bg-[#cde2fb]',
  'bg-[#9ec5f4]',
  'bg-[#6da7ec]',
  'bg-[#3987e5]',
  'bg-[#256abf]',
  'bg-[#184f95]',
];
const heatClass = count => {
  if (!count) return 'bg-n-alpha-1';
  const index = Math.min(
    HEAT_STEPS.length - 1,
    Math.floor((count / heatMax.value) * HEAT_STEPS.length)
  );
  return `${HEAT_STEPS[index]} ${index >= 3 ? 'text-white' : 'text-[#0d366b]'}`;
};

const tagMax = computed(() =>
  Math.max(1, ...props.data.tags.top.map(tag => tag.count))
);
</script>

<template>
  <div class="flex flex-col gap-6">
    <section>
      <h3 class="text-base font-semibold text-n-slate-12">
        {{ $t('CRM.ANALYTICS.OVERVIEW.STATUSES') }}
      </h3>
      <p class="mb-3 text-sm text-n-slate-11">
        {{ $t('CRM.ANALYTICS.OVERVIEW.STATUSES_HELP') }}
      </p>
      <div class="grid gap-3 sm:grid-cols-2 lg:grid-cols-4 2xl:grid-cols-7">
        <StatTile
          v-for="tile in statusTiles"
          :key="tile.key"
          :label="$t(`CRM.ANALYTICS.STATUS.${tile.key}`)"
          :help="$t(`CRM.ANALYTICS.STATUS_HELP.${tile.key}`)"
          :value="number(tile.value)"
          :hint="tile.hint"
          :icon="tile.icon"
          :tone="tile.tone || 'default'"
        />
      </div>
    </section>

    <section class="grid gap-4 xl:grid-cols-2">
      <div class="flex flex-col gap-3">
        <h3 class="mb-0 text-base font-semibold text-n-slate-12">
          {{ $t('CRM.ANALYTICS.OVERVIEW.AUTOMATION') }}
        </h3>
        <div class="grid gap-3 sm:grid-cols-3">
          <StatTile
            :label="$t('CRM.ANALYTICS.OVERVIEW.AUTOMATION_RATE')"
            :help="$t('CRM.ANALYTICS.OVERVIEW.AUTOMATION_RATE_HELP')"
            :value="percent(automation.automation_rate)"
            :hint="
              $t('CRM.ANALYTICS.OVERVIEW.OF_RESOLVED', {
                count: automation.bot_resolved,
                total: automation.resolved,
              })
            "
          />
          <StatTile
            :label="$t('CRM.ANALYTICS.OVERVIEW.OVERFLOW_RATE')"
            :help="$t('CRM.ANALYTICS.OVERVIEW.OVERFLOW_RATE_HELP')"
            :value="percent(automation.overflow_rate)"
            :hint="
              $t('CRM.ANALYTICS.OVERVIEW.OF_FLOW', {
                count: automation.overflowed,
                total: automation.with_flow,
              })
            "
          />
          <StatTile
            :label="$t('CRM.ANALYTICS.OVERVIEW.TIME_TO_HUMAN')"
            :help="$t('CRM.ANALYTICS.OVERVIEW.TIME_TO_HUMAN_HELP')"
            :value="duration(automation.time_to_human_seconds)"
          />
        </div>
        <div class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
          <p class="mb-2 text-sm font-medium text-n-slate-12">
            {{ $t('CRM.ANALYTICS.OVERVIEW.FLOWS') }}
          </p>
          <table class="w-full text-sm">
            <thead class="text-xs text-n-slate-11">
              <tr>
                <th class="py-1.5 font-medium text-left">
                  {{ $t('CRM.ANALYTICS.OVERVIEW.FLOW') }}
                </th>
                <th class="py-1.5 font-medium text-right">
                  {{ $t('CRM.ANALYTICS.OVERVIEW.OVERFLOWED') }}
                </th>
                <th class="py-1.5 font-medium text-right">
                  {{ $t('CRM.ANALYTICS.OVERVIEW.TOTAL') }}
                </th>
                <th class="py-1.5 font-medium text-right">%</th>
              </tr>
            </thead>
            <tbody class="divide-y divide-n-weak">
              <tr v-for="flow in data.flows" :key="flow.id">
                <td class="py-2 text-n-slate-12">{{ flow.name }}</td>
                <td class="py-2 text-right tabular-nums">
                  {{ number(flow.overflowed) }}
                </td>
                <td class="py-2 text-right tabular-nums">
                  {{ number(flow.total) }}
                </td>
                <td class="py-2 text-right tabular-nums text-n-slate-11">
                  {{ percent(flow.rate) }}
                </td>
              </tr>
              <tr v-if="!data.flows.length">
                <td colspan="4" class="py-6 text-center text-n-slate-11">
                  {{ $t('CRM.ANALYTICS.EMPTY') }}
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
      <div class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
        <p class="mb-0 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.OVERVIEW.BOT_VS_HUMAN') }}
        </p>
        <p class="mb-3 text-xs text-n-slate-11">
          {{ $t('CRM.ANALYTICS.OVERVIEW.BOT_VS_HUMAN_HELP') }}
        </p>
        <AnalyticsChart v-bind="botVsHuman" stacked height="h-72" />
      </div>
    </section>

    <section class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
      <p class="mb-0 text-sm font-medium text-n-slate-12">
        {{ $t('CRM.ANALYTICS.OVERVIEW.HOURLY') }}
      </p>
      <p class="mb-3 text-xs text-n-slate-11">
        {{ $t('CRM.ANALYTICS.OVERVIEW.HOURLY_HELP') }}
      </p>
      <AnalyticsChart v-bind="hourly" height="h-64" />
    </section>

    <section class="grid gap-4 lg:grid-cols-2 2xl:grid-cols-[1fr_1fr_2fr]">
      <div class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
        <p class="mb-0 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.OVERVIEW.ORIGIN') }}
        </p>
        <p class="mb-3 text-xs text-n-slate-11">
          {{ $t('CRM.ANALYTICS.OVERVIEW.ORIGIN_HELP') }}
        </p>
        <AnalyticsChart type="doughnut" v-bind="origin" height="h-56" />
      </div>
      <div class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
        <p class="mb-0 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.OVERVIEW.CHANNELS') }}
        </p>
        <p class="mb-3 text-xs text-n-slate-11">
          {{ $t('CRM.ANALYTICS.OVERVIEW.CHANNELS_HELP') }}
        </p>
        <AnalyticsChart type="doughnut" v-bind="channels" height="h-56" />
      </div>
      <div
        class="p-4 overflow-x-auto border rounded-xl border-n-weak bg-n-solid-1 lg:col-span-2 2xl:col-span-1"
      >
        <p class="mb-0 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.OVERVIEW.HEATMAP') }}
        </p>
        <p class="mb-3 text-xs text-n-slate-11">
          {{ $t('CRM.ANALYTICS.OVERVIEW.HEATMAP_HELP') }}
        </p>
        <div
          class="grid grid-cols-[2.5rem_repeat(24,minmax(1.25rem,1fr))] gap-0.5 min-w-[36rem] text-[0.625rem]"
        >
          <span />
          <span
            v-for="hour in HOURS"
            :key="`h${hour}`"
            class="text-center text-n-slate-11"
            >{{ hour }}</span
          >
          <template v-for="weekday in WEEKDAYS" :key="`d${weekday}`">
            <span class="flex items-center text-n-slate-11">{{
              $t(`CRM.ANALYTICS.WEEKDAYS.${weekday}`)
            }}</span>
            <span
              v-for="hour in HOURS"
              :key="`${weekday}-${hour}`"
              v-tooltip.top="
                `${$t(`CRM.ANALYTICS.WEEKDAYS.${weekday}`)} ${hour}h: ${heat[`${weekday}-${hour}`] || 0}`
              "
              class="flex items-center justify-center rounded h-6 tabular-nums"
              :class="heatClass(heat[`${weekday}-${hour}`])"
            >
              {{ heat[`${weekday}-${hour}`] || '' }}
            </span>
          </template>
        </div>
      </div>
    </section>

    <section class="grid gap-4 lg:grid-cols-[1fr_2fr]">
      <div class="grid content-start gap-3">
        <StatTile
          :label="$t('CRM.ANALYTICS.OVERVIEW.TAGS_APPLIED')"
          :value="number(data.tags.total)"
          :hint="
            $t('CRM.ANALYTICS.OVERVIEW.TAGS_HINT', {
              count: data.tags.conversations,
              multiple: data.tags.multiple,
            })
          "
          icon="i-lucide-tag"
        />
      </div>
      <div class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
        <p class="mb-3 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.OVERVIEW.TOP_TAGS') }}
        </p>
        <ul class="flex flex-col gap-2 p-0 m-0 list-none">
          <li
            v-for="tag in data.tags.top.slice(0, 10)"
            :key="tag.name"
            class="grid grid-cols-[minmax(8rem,14rem)_1fr_3rem] items-center gap-3 text-sm"
          >
            <span class="flex items-center min-w-0 gap-2 text-n-slate-12">
              <span
                class="rounded-full size-2.5 shrink-0"
                :style="{ backgroundColor: tag.color || '#8b8d98' }"
              />
              <span class="truncate">{{ tag.name }}</span>
            </span>
            <span class="h-2 rounded-full bg-n-alpha-2">
              <span
                class="block h-full rounded-full bg-[#3987e5]"
                :style="{ width: `${(tag.count / tagMax) * 100}%` }"
              />
            </span>
            <span class="text-right tabular-nums text-n-slate-12">{{
              number(tag.count)
            }}</span>
          </li>
          <li
            v-if="!data.tags.top.length"
            class="py-6 text-sm text-center text-n-slate-11"
          >
            {{ $t('CRM.ANALYTICS.EMPTY') }}
          </li>
        </ul>
      </div>
    </section>

    <section>
      <h3 class="text-base font-semibold text-n-slate-12">
        {{ $t('CRM.ANALYTICS.OVERVIEW.AGENTS') }}
      </h3>
      <p class="mb-3 text-sm text-n-slate-11">
        {{ $t('CRM.ANALYTICS.OVERVIEW.AGENTS_HELP') }}
      </p>
      <div class="grid gap-3 sm:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-5">
        <article
          v-for="agent in data.agents"
          :key="agent.id"
          class="p-4 border rounded-xl border-n-weak bg-n-solid-1"
        >
          <div class="flex items-center gap-2 mb-3">
            <AgentStatusDot :status="agent.status" />
            <span class="text-sm font-semibold truncate text-n-slate-12">{{
              agent.name
            }}</span>
          </div>
          <dl class="grid grid-cols-2 gap-2 m-0 text-xs">
            <div>
              <dt class="text-n-slate-11">
                {{ $t('CRM.ANALYTICS.OVERVIEW.OPEN_NOW') }}
              </dt>
              <dd
                class="m-0 text-base font-semibold tabular-nums text-n-slate-12"
              >
                {{ agent.open }}
              </dd>
            </div>
            <div>
              <dt class="text-n-slate-11">
                {{ $t('CRM.ANALYTICS.OVERVIEW.WAITING_REPLY') }}
              </dt>
              <dd
                class="m-0 text-base font-semibold tabular-nums text-n-slate-12"
              >
                {{ agent.waiting }}
              </dd>
            </div>
            <div>
              <dt class="text-n-slate-11">
                {{ $t('CRM.ANALYTICS.OVERVIEW.ATTENDED') }}
              </dt>
              <dd
                class="m-0 text-base font-semibold tabular-nums text-n-slate-12"
              >
                {{ agent.attended }}
              </dd>
            </div>
            <div>
              <dt class="text-n-slate-11">
                {{ $t('CRM.ANALYTICS.OVERVIEW.RESOLVED') }}
              </dt>
              <dd
                class="m-0 text-base font-semibold tabular-nums text-n-slate-12"
              >
                {{ agent.resolved }}
              </dd>
            </div>
          </dl>
        </article>
        <p v-if="!data.agents.length" class="text-sm text-n-slate-11">
          {{ $t('CRM.ANALYTICS.EMPTY') }}
        </p>
      </div>
    </section>
  </div>
</template>
