<script setup>
import { computed, ref } from 'vue';
import { duration, number, percent } from './format';

const props = defineProps({
  data: { type: Object, required: true },
});

const ORIGINS = ['distributed', 'transferred', 'assumed', 'assigned'];
const ORIGIN_DOT = {
  distributed: 'bg-[#3987e5]',
  transferred: 'bg-[#d95926]',
  assumed: 'bg-[#199e70]',
  assigned: 'bg-[#c98500]',
};
const TIMES = [
  { key: 'FIRST_RESPONSE', field: 'first_response_seconds' },
  { key: 'REPLY', field: 'reply_seconds' },
  { key: 'RESOLUTION', field: 'resolution_seconds' },
];

const query = ref('');
const view = ref('cards');

const rows = computed(() => {
  const term = query.value.trim().toLowerCase();
  return props.data.agents.filter(agent =>
    agent.name.toLowerCase().includes(term)
  );
});

const originTotal = agent =>
  ORIGINS.reduce((sum, key) => sum + (agent.origin[key] || 0), 0);
const originShare = (agent, key) => {
  const total = originTotal(agent);
  return percent(total ? ((agent.origin[key] || 0) / total) * 100 : 0);
};
</script>

<template>
  <div class="flex flex-col gap-4">
    <details
      class="p-4 border rounded-xl border-n-teal-6 bg-n-teal-2 text-n-slate-12"
    >
      <summary class="text-sm font-medium cursor-pointer">
        {{ $t('CRM.ANALYTICS.AGENTS.ABOUT_TITLE') }}
      </summary>
      <p class="mt-2 mb-1 text-sm">{{ $t('CRM.ANALYTICS.AGENTS.ABOUT_1') }}</p>
      <p class="mb-1 text-sm">{{ $t('CRM.ANALYTICS.AGENTS.ABOUT_2') }}</p>
      <p class="mb-0 text-sm">{{ $t('CRM.ANALYTICS.AGENTS.ABOUT_3') }}</p>
    </details>

    <div class="flex flex-wrap items-center gap-3">
      <input
        v-model="query"
        type="search"
        class="!mb-0 !w-64 !h-9 text-sm rounded-lg"
        :placeholder="$t('CRM.ANALYTICS.AGENTS.SEARCH')"
      />
      <div class="inline-flex p-1 rounded-lg bg-n-alpha-2">
        <button
          v-for="option in ['cards', 'table']"
          :key="option"
          type="button"
          class="flex items-center gap-1.5 px-3 py-1 text-sm rounded-md"
          :class="
            view === option
              ? 'bg-n-solid-1 text-n-slate-12 shadow-sm font-medium'
              : 'text-n-slate-11'
          "
          @click="view = option"
        >
          <span
            :class="
              option === 'cards' ? 'i-lucide-layout-grid' : 'i-lucide-table'
            "
            class="size-4"
          />
          {{ $t(`CRM.ANALYTICS.AGENTS.VIEW_${option.toUpperCase()}`) }}
        </button>
      </div>
    </div>

    <div
      v-if="view === 'cards'"
      class="grid gap-3 md:grid-cols-2 xl:grid-cols-3 2xl:grid-cols-4"
    >
      <article
        v-for="agent in rows"
        :key="agent.id"
        class="flex flex-col gap-3 p-4 border rounded-xl border-n-weak bg-n-solid-1"
      >
        <header>
          <p class="mb-0 text-sm font-semibold text-n-slate-12">
            {{ agent.name }}
          </p>
          <p class="mb-0 text-xs text-n-slate-11">
            <span class="text-lg font-semibold tabular-nums text-n-slate-12">{{
              number(agent.attended)
            }}</span>
            {{ $t('CRM.ANALYTICS.AGENTS.ATTENDED') }}
          </p>
        </header>
        <div>
          <p class="mb-1.5 text-xs font-medium uppercase text-n-slate-11">
            {{ $t('CRM.ANALYTICS.AGENTS.ORIGIN') }}
          </p>
          <div class="grid grid-cols-4 gap-1.5">
            <div
              v-for="key in ORIGINS"
              :key="key"
              v-tooltip.top="
                $t(`CRM.ANALYTICS.ORIGIN_HELP.${key.toUpperCase()}`)
              "
              class="p-1.5 rounded-lg bg-n-alpha-1"
            >
              <p
                class="flex items-center gap-1 mb-0 text-[0.625rem] truncate text-n-slate-11"
              >
                <span
                  class="rounded-full size-1.5 shrink-0"
                  :class="ORIGIN_DOT[key]"
                />
                {{ $t(`CRM.ANALYTICS.ORIGIN.${key.toUpperCase()}`) }}
              </p>
              <p
                class="mb-0 text-sm font-semibold tabular-nums text-n-slate-12"
              >
                {{ agent.origin[key] || 0 }}
              </p>
              <p class="mb-0 text-[0.625rem] text-n-slate-10">
                {{ originShare(agent, key) }}
              </p>
            </div>
          </div>
        </div>
        <div>
          <p class="mb-1.5 text-xs font-medium uppercase text-n-slate-11">
            {{ $t('CRM.ANALYTICS.AGENTS.TIMES') }}
          </p>
          <dl class="m-0 text-xs">
            <div
              v-for="time in TIMES"
              :key="time.key"
              class="flex justify-between py-0.5"
            >
              <dt
                v-tooltip.top="$t(`CRM.ANALYTICS.AGENTS.${time.key}_HELP`)"
                class="text-n-slate-11"
              >
                {{ $t(`CRM.ANALYTICS.AGENTS.${time.key}`) }}
              </dt>
              <dd class="m-0 font-medium tabular-nums text-n-slate-12">
                {{ duration(agent[time.field]) }}
              </dd>
            </div>
          </dl>
        </div>
        <div class="grid grid-cols-3 gap-1.5">
          <div
            v-for="item in [
              ['OPEN', agent.open],
              ['WAITING', agent.waiting],
              ['UNANSWERED', agent.unanswered],
              ['RESOLVED', agent.resolved],
              ['CSAT', agent.csat ? agent.csat.average : '—'],
              ['CSAT_RESPONSES', agent.csat ? agent.csat.responses : 0],
            ]"
            :key="item[0]"
            class="p-1.5 rounded-lg border border-n-weak"
          >
            <p class="mb-0 text-[0.625rem] truncate text-n-slate-11">
              {{ $t(`CRM.ANALYTICS.AGENTS.${item[0]}`) }}
            </p>
            <p class="mb-0 text-sm font-semibold tabular-nums text-n-slate-12">
              {{ item[1] }}
            </p>
          </div>
        </div>
      </article>
      <p v-if="!rows.length" class="text-sm text-n-slate-11">
        {{ $t('CRM.ANALYTICS.EMPTY') }}
      </p>
    </div>

    <div
      v-else
      class="overflow-x-auto border rounded-xl border-n-weak bg-n-solid-1"
    >
      <table class="w-full text-sm min-w-[64rem]">
        <thead class="text-xs text-n-slate-11 bg-n-alpha-1">
          <tr>
            <th class="px-3 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.AGENT') }}
            </th>
            <th class="px-3 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.AGENTS.ATTENDED') }}
            </th>
            <th
              v-for="key in ORIGINS"
              :key="key"
              class="px-3 py-2 font-medium text-right"
            >
              {{ $t(`CRM.ANALYTICS.ORIGIN.${key.toUpperCase()}`) }}
            </th>
            <th
              v-for="time in TIMES"
              :key="time.key"
              class="px-3 py-2 font-medium text-right"
            >
              {{ $t(`CRM.ANALYTICS.AGENTS.${time.key}`) }}
            </th>
            <th class="px-3 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.AGENTS.OPEN') }}
            </th>
            <th class="px-3 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.AGENTS.RESOLVED') }}
            </th>
            <th class="px-3 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.AGENTS.CSAT') }}
            </th>
          </tr>
        </thead>
        <tbody class="divide-y divide-n-weak">
          <tr v-for="agent in rows" :key="agent.id">
            <td class="px-3 py-2 text-n-slate-12">{{ agent.name }}</td>
            <td class="px-3 py-2 text-right tabular-nums">
              {{ number(agent.attended) }}
            </td>
            <td
              v-for="key in ORIGINS"
              :key="key"
              class="px-3 py-2 text-right tabular-nums"
            >
              {{ agent.origin[key] || 0 }}
            </td>
            <td
              v-for="time in TIMES"
              :key="time.key"
              class="px-3 py-2 text-right tabular-nums"
            >
              {{ duration(agent[time.field]) }}
            </td>
            <td class="px-3 py-2 text-right tabular-nums">{{ agent.open }}</td>
            <td class="px-3 py-2 text-right tabular-nums">
              {{ agent.resolved }}
            </td>
            <td class="px-3 py-2 text-right tabular-nums">
              {{ agent.csat ? agent.csat.average : '—' }}
            </td>
          </tr>
          <tr v-if="!rows.length">
            <td colspan="13" class="py-6 text-center text-n-slate-11">
              {{ $t('CRM.ANALYTICS.EMPTY') }}
            </td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</template>
