<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import AnalyticsChart from './AnalyticsChart.vue';
import StatTile from './StatTile.vue';
import { SERIES, number, percent } from './format';

const props = defineProps({
  data: { type: Object, required: true },
});

const { t } = useI18n();
const EMOJI = { 1: '😞', 2: '😕', 3: '😐', 4: '🙂', 5: '😀' };

const distribution = computed(() => ({
  labels: [1, 2, 3, 4, 5].map(rating => `${EMOJI[rating]} ${rating}`),
  series: [
    {
      label: t('CRM.ANALYTICS.CSAT.RESPONSES'),
      data: [1, 2, 3, 4, 5].map(rating => props.data.distribution[rating] || 0),
      color: SERIES[0],
    },
  ],
}));
const when = value =>
  new Date(value).toLocaleString('pt-BR', {
    dateStyle: 'short',
    timeStyle: 'short',
  });
</script>

<template>
  <div class="flex flex-col gap-4">
    <div class="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
      <StatTile
        :label="$t('CRM.ANALYTICS.CSAT.AVERAGE')"
        :value="data.average ?? '—'"
        icon="i-lucide-star"
        :hint="$t('CRM.ANALYTICS.CSAT.SCALE')"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.CSAT.SATISFACTION')"
        :help="$t('CRM.ANALYTICS.CSAT.SATISFACTION_HELP')"
        :value="percent(data.satisfaction_rate)"
        icon="i-lucide-smile"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.CSAT.RESPONSES')"
        :value="number(data.total)"
        icon="i-lucide-message-square-heart"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.CSAT.RESPONSE_RATE')"
        :value="percent(data.response_rate)"
        :hint="$t('CRM.ANALYTICS.CSAT.SENT', { count: number(data.sent) })"
        icon="i-lucide-send"
      />
    </div>
    <div class="grid gap-4 xl:grid-cols-2">
      <section class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
        <p class="mb-3 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.CSAT.DISTRIBUTION') }}
        </p>
        <AnalyticsChart v-bind="distribution" height="h-64" />
      </section>
      <section
        class="overflow-x-auto border rounded-xl border-n-weak bg-n-solid-1"
      >
        <p class="px-4 pt-4 mb-3 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.CSAT.BY_AGENT') }}
        </p>
        <table class="w-full text-sm">
          <thead class="text-xs text-n-slate-11 bg-n-alpha-1">
            <tr>
              <th class="px-4 py-2 font-medium text-left">
                {{ $t('CRM.ANALYTICS.AGENT') }}
              </th>
              <th class="px-4 py-2 font-medium text-right">
                {{ $t('CRM.ANALYTICS.CSAT.RESPONSES') }}
              </th>
              <th class="px-4 py-2 font-medium text-right">
                {{ $t('CRM.ANALYTICS.CSAT.AVERAGE') }}
              </th>
            </tr>
          </thead>
          <tbody class="divide-y divide-n-weak">
            <tr v-for="row in data.agents" :key="row.id || 'none'">
              <td class="px-4 py-2 text-n-slate-12">
                {{ row.name || $t('CRM.ANALYTICS.NO_AGENT') }}
              </td>
              <td class="px-4 py-2 text-right tabular-nums">
                {{ row.responses }}
              </td>
              <td class="px-4 py-2 text-right tabular-nums">
                {{ row.average ?? '—' }}
              </td>
            </tr>
            <tr v-if="!data.agents.length">
              <td colspan="3" class="py-6 text-center text-n-slate-11">
                {{ $t('CRM.ANALYTICS.EMPTY') }}
              </td>
            </tr>
          </tbody>
        </table>
      </section>
    </div>
    <section
      class="overflow-x-auto border rounded-xl border-n-weak bg-n-solid-1"
    >
      <p class="px-4 pt-4 mb-3 text-sm font-medium text-n-slate-12">
        {{ $t('CRM.ANALYTICS.CSAT.LATEST') }}
      </p>
      <table class="w-full text-sm min-w-[48rem]">
        <thead class="text-xs text-n-slate-11 bg-n-alpha-1">
          <tr>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.CSAT.WHEN') }}
            </th>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.CSAT.CONTACT') }}
            </th>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.AGENT') }}
            </th>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.CSAT.RATING') }}
            </th>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.CSAT.FEEDBACK') }}
            </th>
          </tr>
        </thead>
        <tbody class="divide-y divide-n-weak">
          <tr v-for="row in data.latest" :key="row.id">
            <td class="px-4 py-2 whitespace-nowrap text-n-slate-11">
              {{ when(row.created_at) }}
            </td>
            <td class="px-4 py-2 text-n-slate-12">
              {{ row.contact }}
              <span class="text-xs text-n-slate-10"
                >#{{ row.conversation_id }}</span
              >
            </td>
            <td class="px-4 py-2 text-n-slate-12">{{ row.agent || '—' }}</td>
            <td class="px-4 py-2 whitespace-nowrap">
              {{ EMOJI[row.rating] }} {{ row.rating }}
            </td>
            <td class="px-4 py-2 text-n-slate-11">{{ row.feedback || '—' }}</td>
          </tr>
          <tr v-if="!data.latest.length">
            <td colspan="5" class="py-6 text-center text-n-slate-11">
              {{ $t('CRM.ANALYTICS.EMPTY') }}
            </td>
          </tr>
        </tbody>
      </table>
    </section>
  </div>
</template>
