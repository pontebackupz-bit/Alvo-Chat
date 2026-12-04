<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import AnalyticsChart from './AnalyticsChart.vue';
import StatTile from './StatTile.vue';
import { SERIES, number, percent, shortDate, titleCase } from './format';

const props = defineProps({
  data: { type: Object, required: true },
});

const { t } = useI18n();

const m = computed(() => props.data.messages);
const p = computed(() => props.data.protocols);
const share = (value, total) => percent(total ? (value / total) * 100 : 0);

const sentVsBot = computed(() => ({
  labels: [
    t('CRM.ANALYTICS.CONSUMPTION.HUMAN'),
    t('CRM.ANALYTICS.CONSUMPTION.BOT'),
    t('CRM.ANALYTICS.CONSUMPTION.PHONE'),
    t('CRM.ANALYTICS.CONSUMPTION.RECEIVED'),
  ],
  series: [
    {
      label: '',
      data: [m.value.human, m.value.bot, m.value.phone, m.value.received],
      colors: SERIES.slice(0, 4),
    },
  ],
}));

const teams = computed(() => ({
  labels: props.data.teams.map(
    row => titleCase(row.name) || t('CRM.ANALYTICS.NO_TEAM')
  ),
  series: [
    {
      label: t('CRM.ANALYTICS.CONSUMPTION.SENT'),
      data: props.data.teams.map(row => row.sent),
      color: SERIES[0],
    },
    {
      label: t('CRM.ANALYTICS.CONSUMPTION.RECEIVED'),
      data: props.data.teams.map(row => row.received),
      color: SERIES[1],
    },
  ],
}));
const teamsHeight = computed(() =>
  props.data.teams.length > 8 ? 'h-[32rem]' : 'h-72'
);

const daily = computed(() => ({
  labels: props.data.daily.map(row => shortDate(row.date)),
  series: [
    {
      label: t('CRM.ANALYTICS.CONSUMPTION.SENT'),
      data: props.data.daily.map(row => row.sent),
      color: SERIES[0],
    },
    {
      label: t('CRM.ANALYTICS.CONSUMPTION.RECEIVED'),
      data: props.data.daily.map(row => row.received),
      color: SERIES[1],
    },
  ],
}));

const agentTotal = computed(() =>
  props.data.agents.reduce((sum, row) => sum + row.sent + row.received, 0)
);
const agentMax = computed(() =>
  Math.max(1, ...props.data.agents.map(row => row.sent + row.received))
);
</script>

<template>
  <div class="flex flex-col gap-6">
    <section class="grid gap-4 xl:grid-cols-[3fr_2fr]">
      <div class="grid gap-3 sm:grid-cols-2">
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.SENT')"
          :value="number(m.sent)"
          :change="m.changes.sent"
          icon="i-lucide-send"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.RECEIVED')"
          :value="number(m.received)"
          :change="m.changes.received"
          icon="i-lucide-inbox"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.HUMAN')"
          :value="number(m.human)"
          :change="m.changes.human"
          icon="i-lucide-user"
          :hint="share(m.human, m.sent)"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.BOT')"
          :value="number(m.bot)"
          :change="m.changes.bot"
          icon="i-lucide-bot"
          :hint="share(m.bot, m.sent)"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.PHONE')"
          :help="$t('CRM.ANALYTICS.CONSUMPTION.PHONE_HELP')"
          :value="number(m.phone)"
          :change="m.changes.phone"
          icon="i-lucide-smartphone"
          :hint="share(m.phone, m.sent)"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.TOTAL')"
          :value="number(m.total)"
          :change="m.changes.total"
          icon="i-lucide-messages-square"
        />
      </div>
      <div class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
        <p class="mb-0 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.CONSUMPTION.SPLIT') }}
        </p>
        <p class="mb-3 text-xs text-n-slate-11">
          {{ $t('CRM.ANALYTICS.CONSUMPTION.SPLIT_HELP') }}
        </p>
        <AnalyticsChart type="doughnut" v-bind="sentVsBot" height="h-72" />
      </div>
    </section>

    <section>
      <h3 class="text-base font-semibold text-n-slate-12">
        {{ $t('CRM.ANALYTICS.CONSUMPTION.PROTOCOLS') }}
      </h3>
      <p class="mb-3 text-sm text-n-slate-11">
        {{ $t('CRM.ANALYTICS.CONSUMPTION.PROTOCOLS_HELP') }}
      </p>
      <div class="grid gap-3 sm:grid-cols-3 xl:grid-cols-6">
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.TOTAL')"
          :value="number(p.total)"
          icon="i-lucide-hash"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.OVERVIEW.ACTIVE')"
          :value="number(p.active)"
          :hint="share(p.active, p.total)"
          icon="i-lucide-phone-outgoing"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.OVERVIEW.RECEPTIVE')"
          :value="number(p.receptive)"
          :hint="share(p.receptive, p.total)"
          icon="i-lucide-phone-incoming"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.UNIQUE_CONTACTS')"
          :value="number(p.unique_contacts)"
          icon="i-lucide-contact"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.SENT_PER_PROTOCOL')"
          :value="number(p.sent_per_protocol)"
          icon="i-lucide-message-square-share"
        />
        <StatTile
          :label="$t('CRM.ANALYTICS.CONSUMPTION.RECEIVED_PER_PROTOCOL')"
          :value="number(p.received_per_protocol)"
          icon="i-lucide-message-square-reply"
        />
      </div>
    </section>

    <section class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
      <p class="mb-0 text-sm font-medium text-n-slate-12">
        {{ $t('CRM.ANALYTICS.CONSUMPTION.BY_TEAM') }}
      </p>
      <p class="mb-3 text-xs text-n-slate-11">
        {{ $t('CRM.ANALYTICS.CONSUMPTION.BY_TEAM_HELP') }}
      </p>
      <AnalyticsChart
        v-if="data.teams.length"
        v-bind="teams"
        horizontal
        stacked
        :height="teamsHeight"
      />
      <p v-else class="py-6 text-sm text-center text-n-slate-11">
        {{ $t('CRM.ANALYTICS.EMPTY') }}
      </p>
    </section>

    <section
      class="overflow-x-auto border rounded-xl border-n-weak bg-n-solid-1"
    >
      <p class="px-4 pt-4 mb-3 text-sm font-medium text-n-slate-12">
        {{ $t('CRM.ANALYTICS.CONSUMPTION.BY_AGENT') }}
      </p>
      <table class="w-full text-sm min-w-[40rem]">
        <thead class="text-xs text-n-slate-11 bg-n-alpha-1">
          <tr>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.AGENT') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.CONSUMPTION.SENT') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.CONSUMPTION.RECEIVED') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.CONSUMPTION.TOTAL') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.CONSUMPTION.SHARE') }}
            </th>
            <th class="w-1/4 px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.CONSUMPTION.SENT_X_RECEIVED') }}
            </th>
          </tr>
        </thead>
        <tbody class="divide-y divide-n-weak">
          <tr v-for="row in data.agents" :key="row.id">
            <td class="px-4 py-2.5 text-n-slate-12">{{ row.name }}</td>
            <td class="px-4 py-2.5 text-right tabular-nums">
              {{ number(row.sent) }}
            </td>
            <td class="px-4 py-2.5 text-right tabular-nums">
              {{ number(row.received) }}
            </td>
            <td class="px-4 py-2.5 text-right tabular-nums font-medium">
              {{ number(row.sent + row.received) }}
            </td>
            <td class="px-4 py-2.5 text-right tabular-nums text-n-slate-11">
              {{ share(row.sent + row.received, agentTotal) }}
            </td>
            <td class="px-4 py-2.5">
              <span
                class="flex h-2 gap-0.5 overflow-hidden rounded-full bg-n-alpha-2"
                :style="{
                  width: `${((row.sent + row.received) / agentMax) * 100}%`,
                }"
              >
                <span
                  class="h-full rounded-l-full bg-[#3987e5]"
                  :style="{ flexGrow: row.sent }"
                />
                <span
                  class="h-full rounded-r-full bg-[#d95926]"
                  :style="{ flexGrow: row.received }"
                />
              </span>
            </td>
          </tr>
          <tr v-if="!data.agents.length">
            <td colspan="6" class="py-6 text-center text-n-slate-11">
              {{ $t('CRM.ANALYTICS.EMPTY') }}
            </td>
          </tr>
        </tbody>
      </table>
      <p class="flex gap-4 px-4 py-3 mb-0 text-xs text-n-slate-11">
        <span class="flex items-center gap-1.5"
          ><span class="rounded-full size-2.5 bg-[#3987e5]" />{{
            $t('CRM.ANALYTICS.CONSUMPTION.SENT')
          }}</span
        >
        <span class="flex items-center gap-1.5"
          ><span class="rounded-full size-2.5 bg-[#d95926]" />{{
            $t('CRM.ANALYTICS.CONSUMPTION.RECEIVED')
          }}</span
        >
      </p>
    </section>

    <section class="grid gap-4 xl:grid-cols-2">
      <div class="overflow-x-auto border rounded-xl border-n-weak bg-n-solid-1">
        <p class="px-4 pt-4 mb-3 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.CONSUMPTION.BY_CHANNEL') }}
        </p>
        <table class="w-full text-sm">
          <thead class="text-xs text-n-slate-11 bg-n-alpha-1">
            <tr>
              <th class="px-4 py-2 font-medium text-left">
                {{ $t('CRM.ANALYTICS.CHANNEL') }}
              </th>
              <th class="px-4 py-2 font-medium text-right">
                {{ $t('CRM.ANALYTICS.CONSUMPTION.SENT') }}
              </th>
              <th class="px-4 py-2 font-medium text-right">
                {{ $t('CRM.ANALYTICS.CONSUMPTION.RECEIVED') }}
              </th>
              <th class="px-4 py-2 font-medium text-right">
                {{ $t('CRM.ANALYTICS.CONSUMPTION.TOTAL') }}
              </th>
            </tr>
          </thead>
          <tbody class="divide-y divide-n-weak">
            <tr v-for="row in data.channels" :key="row.id">
              <td class="px-4 py-2.5 text-n-slate-12">{{ row.name }}</td>
              <td class="px-4 py-2.5 text-right tabular-nums">
                {{ number(row.sent) }}
              </td>
              <td class="px-4 py-2.5 text-right tabular-nums">
                {{ number(row.received) }}
              </td>
              <td class="px-4 py-2.5 text-right tabular-nums font-medium">
                {{ number(row.sent + row.received) }}
              </td>
            </tr>
            <tr v-if="!data.channels.length">
              <td colspan="4" class="py-6 text-center text-n-slate-11">
                {{ $t('CRM.ANALYTICS.EMPTY') }}
              </td>
            </tr>
          </tbody>
        </table>
      </div>
      <div class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
        <p class="mb-3 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.CONSUMPTION.DAILY') }}
        </p>
        <AnalyticsChart type="line" v-bind="daily" height="h-64" />
      </div>
    </section>
  </div>
</template>
