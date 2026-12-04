<script setup>
import { computed, ref } from 'vue';
import StatTile from './StatTile.vue';
import { number, percent, titleCase } from './format';

const props = defineProps({
  data: { type: Object, required: true },
});

const agentView = ref('sent');
const summary = computed(() => props.data.summary);
const pairMax = computed(() =>
  Math.max(1, ...props.data.pairs.map(pair => pair.count))
);
const agents = computed(() =>
  [...props.data.agents].sort((a, b) => b[agentView.value] - a[agentView.value])
);
const agentMax = computed(() =>
  Math.max(1, ...props.data.agents.map(row => row[agentView.value]))
);
const trackedSince = computed(() =>
  props.data.tracked_since
    ? new Date(props.data.tracked_since).toLocaleDateString('pt-BR')
    : null
);
</script>

<template>
  <div class="flex flex-col gap-4">
    <p
      class="flex items-start gap-2 px-4 py-3 mb-0 text-sm border rounded-xl border-n-weak bg-n-alpha-1 text-n-slate-11"
    >
      <span class="i-lucide-info size-4 shrink-0 mt-0.5" />
      {{
        trackedSince
          ? $t('CRM.ANALYTICS.TRANSFERS.TRACKED_SINCE', { date: trackedSince })
          : $t('CRM.ANALYTICS.TRANSFERS.NOT_TRACKED')
      }}
    </p>
    <div class="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
      <StatTile
        :label="$t('CRM.ANALYTICS.TRANSFERS.TOTAL')"
        :value="number(summary.total)"
        :hint="$t('CRM.ANALYTICS.TRANSFERS.TOTAL_HINT')"
        icon="i-lucide-shuffle"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.TRANSFERS.CONVERSATIONS')"
        :value="number(summary.conversations)"
        :hint="
          $t('CRM.ANALYTICS.TRANSFERS.CONVERSATIONS_HINT', {
            rate: percent(summary.conversations_rate),
            total: number(summary.period_conversations),
          })
        "
        icon="i-lucide-message-square"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.TRANSFERS.SAME_TEAM')"
        :value="number(summary.same_team)"
        :hint="
          $t('CRM.ANALYTICS.TRANSFERS.SAME_TEAM_HINT', {
            rate: percent(summary.same_team_rate),
          })
        "
        icon="i-lucide-network"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.TRANSFERS.PER_CONVERSATION')"
        :value="number(summary.per_conversation)"
        :hint="$t('CRM.ANALYTICS.TRANSFERS.PER_CONVERSATION_HINT')"
        icon="i-lucide-repeat"
      />
    </div>

    <div class="grid gap-4 xl:grid-cols-2">
      <section class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
        <p class="mb-0 text-sm font-medium text-n-slate-12">
          {{ $t('CRM.ANALYTICS.TRANSFERS.PAIRS') }}
        </p>
        <p class="mb-3 text-xs text-n-slate-11">
          {{ $t('CRM.ANALYTICS.TRANSFERS.PAIRS_HELP') }}
        </p>
        <ol class="flex flex-col gap-2 p-0 m-0 list-none">
          <li
            v-for="(pair, index) in data.pairs"
            :key="`${pair.from.id}-${pair.to.id}`"
            class="grid grid-cols-[1.5rem_1fr_1rem_1fr_6rem_3.5rem] items-center gap-2 text-sm"
          >
            <span class="text-xs text-n-slate-10">{{ index + 1 }}</span>
            <span class="truncate text-n-slate-12">{{ pair.from.name }}</span>
            <span class="i-lucide-arrow-right size-3.5 text-n-slate-10" />
            <span class="truncate text-n-slate-12">{{ pair.to.name }}</span>
            <span class="h-2 rounded-full bg-n-alpha-2">
              <span
                class="block h-full rounded-full bg-[#3987e5]"
                :style="{ width: `${(pair.count / pairMax) * 100}%` }"
              />
            </span>
            <span class="text-right tabular-nums">
              <span class="font-semibold text-n-slate-12">{{
                pair.count
              }}</span>
              <span class="block text-[0.625rem] text-n-slate-11">{{
                percent(pair.rate)
              }}</span>
            </span>
          </li>
          <li
            v-if="!data.pairs.length"
            class="py-6 text-sm text-center text-n-slate-11"
          >
            {{ $t('CRM.ANALYTICS.EMPTY') }}
          </li>
        </ol>
      </section>

      <section class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
        <div class="flex items-start justify-between gap-3 mb-3">
          <div>
            <p class="mb-0 text-sm font-medium text-n-slate-12">
              {{ $t('CRM.ANALYTICS.TRANSFERS.BY_AGENT') }}
            </p>
            <p class="mb-0 text-xs text-n-slate-11">
              {{ $t('CRM.ANALYTICS.TRANSFERS.BY_AGENT_HELP') }}
            </p>
          </div>
          <div class="inline-flex p-1 rounded-lg bg-n-alpha-2 shrink-0">
            <button
              v-for="option in ['sent', 'received']"
              :key="option"
              type="button"
              class="px-3 py-1 text-sm rounded-md"
              :class="
                agentView === option
                  ? 'bg-n-solid-1 text-n-slate-12 shadow-sm font-medium'
                  : 'text-n-slate-11'
              "
              @click="agentView = option"
            >
              {{ $t(`CRM.ANALYTICS.TRANSFERS.${option.toUpperCase()}`) }}
            </button>
          </div>
        </div>
        <table class="w-full text-sm">
          <thead class="text-xs text-n-slate-11">
            <tr>
              <th class="py-1.5 font-medium text-left">
                {{ $t('CRM.ANALYTICS.AGENT') }}
              </th>
              <th class="py-1.5 font-medium text-right">
                {{ $t('CRM.ANALYTICS.TRANSFERS.SENT') }}
              </th>
              <th class="py-1.5 font-medium text-right">
                {{ $t('CRM.ANALYTICS.TRANSFERS.RECEIVED') }}
              </th>
              <th
                v-tooltip.top="$t('CRM.ANALYTICS.TRANSFERS.BY_OTHERS_HELP')"
                class="py-1.5 font-medium text-right underline decoration-dotted"
              >
                {{ $t('CRM.ANALYTICS.TRANSFERS.BY_OTHERS') }}
              </th>
            </tr>
          </thead>
          <tbody class="divide-y divide-n-weak">
            <tr v-for="row in agents" :key="row.id">
              <td class="py-2 text-n-slate-12">
                {{ row.name }}
                <span
                  class="block h-1 mt-1 rounded-full bg-[#3987e5]"
                  :style="{ width: `${(row[agentView] / agentMax) * 100}%` }"
                />
              </td>
              <td class="py-2 text-right tabular-nums">{{ row.sent }}</td>
              <td class="py-2 text-right tabular-nums">{{ row.received }}</td>
              <td class="py-2 text-right tabular-nums">{{ row.by_others }}</td>
            </tr>
            <tr v-if="!agents.length">
              <td colspan="4" class="py-6 text-center text-n-slate-11">
                {{ $t('CRM.ANALYTICS.EMPTY') }}
              </td>
            </tr>
          </tbody>
        </table>
      </section>
    </div>

    <section class="p-4 border rounded-xl border-n-weak bg-n-solid-1">
      <p class="mb-3 text-sm font-medium text-n-slate-12">
        {{ $t('CRM.ANALYTICS.TRANSFERS.TEAM_PAIRS') }}
      </p>
      <ul class="grid gap-2 p-0 m-0 list-none md:grid-cols-2">
        <li
          v-for="pair in data.team_pairs"
          :key="`${pair.from}-${pair.to}`"
          class="flex items-center gap-2 px-3 py-2 text-sm rounded-lg bg-n-alpha-1"
        >
          <span class="truncate text-n-slate-12">{{
            titleCase(pair.from) || $t('CRM.ANALYTICS.NO_TEAM')
          }}</span>
          <span
            class="i-lucide-arrow-right size-3.5 shrink-0 text-n-slate-10"
          />
          <span class="truncate text-n-slate-12">{{
            titleCase(pair.to) || $t('CRM.ANALYTICS.NO_TEAM')
          }}</span>
          <span class="ml-auto font-semibold tabular-nums">{{
            pair.count
          }}</span>
        </li>
        <li
          v-if="!data.team_pairs.length"
          class="py-6 text-sm text-center text-n-slate-11 md:col-span-2"
        >
          {{ $t('CRM.ANALYTICS.EMPTY') }}
        </li>
      </ul>
    </section>
  </div>
</template>
