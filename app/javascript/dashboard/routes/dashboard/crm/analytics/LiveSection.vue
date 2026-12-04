<script setup>
import { computed, ref } from 'vue';
import StatTile from './StatTile.vue';
import AgentStatusDot from './AgentStatusDot.vue';
import { duration, number, titleCase } from './format';

// Monitoramento (per sector) or Status dos atendentes, right now.
const props = defineProps({
  data: { type: Object, required: true },
  mode: {
    type: String,
    default: 'monitor',
    validator: value => ['monitor', 'agents'].includes(value),
  },
});

const summary = computed(() => props.data.summary);
const waitingTeams = computed(() =>
  props.data.teams.filter(team => team.waiting > 0)
);
const quietTeams = computed(() =>
  props.data.teams.filter(team => team.waiting === 0)
);

const statusFilter = ref('');
const presenceCounts = computed(() => {
  const counts = { online: 0, busy: 0, offline: 0 };
  props.data.agents.forEach(agent => {
    counts[agent.status] += 1;
  });
  return counts;
});
const agents = computed(() =>
  statusFilter.value
    ? props.data.agents.filter(agent => agent.status === statusFilter.value)
    : props.data.agents
);
const lastActive = value =>
  value
    ? new Date(value).toLocaleString('pt-BR', {
        dateStyle: 'short',
        timeStyle: 'short',
      })
    : '—';

const teamAlert = team => {
  if (!team.members) return 'NO_MEMBERS';
  if (!team.online && !team.busy) return 'NO_ONLINE';
  return null;
};
</script>

<template>
  <div v-if="mode === 'monitor'" class="flex flex-col gap-4">
    <div class="grid gap-3 sm:grid-cols-3 xl:grid-cols-6">
      <StatTile
        :label="$t('CRM.ANALYTICS.STATUS.IN_SERVICE')"
        :value="number(summary.in_service)"
        icon="i-lucide-message-circle"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.STATUS.WAITING')"
        :value="number(summary.waiting)"
        icon="i-lucide-users"
        :tone="summary.waiting ? 'alert' : 'default'"
        :hint="
          summary.oldest_wait_seconds
            ? $t('CRM.ANALYTICS.LIVE.OLDEST', {
                time: duration(summary.oldest_wait_seconds),
              })
            : ''
        "
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.LIVE.AWAITING_REPLY')"
        :help="$t('CRM.ANALYTICS.LIVE.AWAITING_REPLY_HELP')"
        :value="number(summary.awaiting_reply)"
        icon="i-lucide-hourglass"
        :tone="summary.awaiting_reply ? 'warning' : 'default'"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.STATUS.SNOOZED')"
        :value="number(summary.snoozed)"
        icon="i-lucide-pause"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.STATUS.IN_FLOW')"
        :value="number(summary.in_flow)"
        icon="i-lucide-git-branch"
      />
      <StatTile
        :label="$t('CRM.ANALYTICS.LIVE.AGENTS_ONLINE')"
        :value="`${presenceCounts.online + presenceCounts.busy}/${data.agents.length}`"
        icon="i-lucide-headset"
      />
    </div>

    <section
      class="p-4 border rounded-xl"
      :class="
        waitingTeams.length
          ? 'border-n-ruby-6 bg-n-ruby-2'
          : 'border-n-weak bg-n-solid-1'
      "
    >
      <p
        class="flex items-center gap-2 mb-3 text-sm font-semibold"
        :class="waitingTeams.length ? 'text-n-ruby-11' : 'text-n-slate-12'"
      >
        <span
          :class="
            waitingTeams.length ? 'i-lucide-siren' : 'i-lucide-circle-check'
          "
          class="size-4"
        />
        {{
          waitingTeams.length
            ? $t('CRM.ANALYTICS.LIVE.WAITING_TITLE', { count: summary.waiting })
            : $t('CRM.ANALYTICS.LIVE.NOBODY_WAITING')
        }}
      </p>
      <div class="grid gap-3 md:grid-cols-2 xl:grid-cols-4">
        <article
          v-for="team in waitingTeams"
          :key="team.id || 'none'"
          class="flex flex-col gap-2 p-4 border rounded-xl border-n-ruby-6 bg-n-solid-1"
        >
          <div class="flex items-start justify-between gap-2">
            <p class="mb-0 text-sm font-semibold text-n-slate-12">
              {{ titleCase(team.name) || $t('CRM.ANALYTICS.NO_TEAM') }}
            </p>
            <span class="text-2xl font-semibold tabular-nums text-n-ruby-11">{{
              team.waiting
            }}</span>
          </div>
          <p class="flex items-center gap-1 mb-0 text-sm text-n-slate-11">
            <span class="i-lucide-clock size-3.5" />
            {{ $t('CRM.ANALYTICS.LIVE.LONGEST') }}
            <span class="font-mono font-semibold text-n-ruby-11">{{
              duration(team.oldest_wait_seconds)
            }}</span>
          </p>
          <p
            v-if="teamAlert(team)"
            class="flex items-center gap-1.5 px-2 py-1.5 mb-0 text-xs font-semibold uppercase rounded-md bg-n-ruby-9 text-white"
          >
            <span class="i-lucide-user-x size-3.5" />
            {{ $t(`CRM.ANALYTICS.LIVE.${teamAlert(team)}`) }}
          </p>
          <div class="grid grid-cols-3 gap-1.5 text-center">
            <div
              v-for="key in ['online', 'busy', 'offline']"
              :key="key"
              class="py-1 rounded-md border border-n-weak"
            >
              <AgentStatusDot :status="key" show-label />
              <p
                class="mb-0 text-sm font-semibold tabular-nums text-n-slate-12"
              >
                {{ team[key] }}
              </p>
            </div>
          </div>
        </article>
      </div>
    </section>

    <section
      class="overflow-x-auto border rounded-xl border-n-weak bg-n-solid-1"
    >
      <p class="px-4 pt-4 mb-3 text-sm font-medium text-n-slate-12">
        {{ $t('CRM.ANALYTICS.LIVE.ALL_TEAMS') }}
      </p>
      <table class="w-full text-sm min-w-[40rem]">
        <thead class="text-xs text-n-slate-11 bg-n-alpha-1">
          <tr>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.TEAM') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.STATUS.WAITING') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.STATUS.IN_SERVICE') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.LIVE.LONGEST') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.LIVE.MEMBERS') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.PRESENCE.ONLINE') }}
            </th>
          </tr>
        </thead>
        <tbody class="divide-y divide-n-weak">
          <tr
            v-for="team in [...waitingTeams, ...quietTeams]"
            :key="team.id || 'none'"
          >
            <td class="px-4 py-2 text-n-slate-12">
              {{ titleCase(team.name) || $t('CRM.ANALYTICS.NO_TEAM') }}
            </td>
            <td
              class="px-4 py-2 text-right tabular-nums"
              :class="team.waiting ? 'text-n-ruby-11 font-semibold' : ''"
            >
              {{ team.waiting }}
            </td>
            <td class="px-4 py-2 text-right tabular-nums">
              {{ team.in_service }}
            </td>
            <td class="px-4 py-2 font-mono text-right">
              {{ duration(team.oldest_wait_seconds) }}
            </td>
            <td class="px-4 py-2 text-right tabular-nums">
              {{ team.members }}
            </td>
            <td class="px-4 py-2 text-right tabular-nums">
              {{ team.online + team.busy }}
            </td>
          </tr>
        </tbody>
      </table>
    </section>
  </div>

  <div v-else class="flex flex-col gap-4">
    <div class="grid gap-3 sm:grid-cols-3">
      <button
        v-for="key in ['online', 'busy', 'offline']"
        :key="key"
        type="button"
        class="text-left rounded-xl"
        :class="statusFilter === key ? 'ring-2 ring-n-brand' : ''"
        @click="statusFilter = statusFilter === key ? '' : key"
      >
        <StatTile
          :label="$t(`CRM.ANALYTICS.PRESENCE.${key.toUpperCase()}`)"
          :value="number(presenceCounts[key])"
          :tone="key === 'busy' ? 'warning' : 'default'"
          :hint="$t('CRM.ANALYTICS.LIVE.FILTER_HINT')"
        />
      </button>
    </div>
    <section
      class="overflow-x-auto border rounded-xl border-n-weak bg-n-solid-1"
    >
      <table class="w-full text-sm min-w-[48rem]">
        <thead class="text-xs text-n-slate-11 bg-n-alpha-1">
          <tr>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.LIVE.STATUS') }}
            </th>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.AGENT') }}
            </th>
            <th class="px-4 py-2 font-medium text-left">
              {{ $t('CRM.ANALYTICS.LIVE.TEAMS') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.AGENTS.OPEN') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.LIVE.RESOLVED_TODAY') }}
            </th>
            <th class="px-4 py-2 font-medium text-right">
              {{ $t('CRM.ANALYTICS.LIVE.LAST_ACTIVE') }}
            </th>
          </tr>
        </thead>
        <tbody class="divide-y divide-n-weak">
          <tr v-for="agent in agents" :key="agent.id">
            <td class="px-4 py-2">
              <AgentStatusDot :status="agent.status" show-label />
            </td>
            <td class="px-4 py-2 text-n-slate-12">{{ agent.name }}</td>
            <td class="px-4 py-2">
              <span class="flex flex-wrap gap-1">
                <span
                  v-for="team in agent.teams"
                  :key="team"
                  class="px-2 py-0.5 text-xs border rounded-md border-n-weak text-n-slate-12"
                >
                  {{ titleCase(team) }}
                </span>
                <span
                  v-if="!agent.teams.length"
                  class="text-xs text-n-slate-10"
                >
                  {{ $t('CRM.ANALYTICS.NONE') }}
                </span>
              </span>
            </td>
            <td class="px-4 py-2 text-right tabular-nums">{{ agent.open }}</td>
            <td class="px-4 py-2 text-right tabular-nums">
              {{ agent.resolved_today }}
            </td>
            <td class="px-4 py-2 text-right text-n-slate-11">
              {{ lastActive(agent.last_active_at) }}
            </td>
          </tr>
          <tr v-if="!agents.length">
            <td colspan="6" class="py-6 text-center text-n-slate-11">
              {{ $t('CRM.ANALYTICS.LIVE.NO_AGENTS') }}
            </td>
          </tr>
        </tbody>
      </table>
    </section>
  </div>
</template>
