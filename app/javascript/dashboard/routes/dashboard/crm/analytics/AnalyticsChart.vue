<script setup>
import { computed } from 'vue';
import { Bar, Doughnut, Line } from 'vue-chartjs';
import {
  Chart as ChartJS,
  ArcElement,
  BarElement,
  CategoryScale,
  Filler,
  Legend,
  LinearScale,
  LineElement,
  PointElement,
  Tooltip,
} from 'chart.js';

const props = defineProps({
  type: {
    type: String,
    default: 'bar',
    validator: value => ['bar', 'line', 'doughnut'].includes(value),
  },
  labels: { type: Array, default: () => [] },
  // [{ label, data, color }]
  series: { type: Array, default: () => [] },
  stacked: { type: Boolean, default: false },
  horizontal: { type: Boolean, default: false },
  height: { type: String, default: 'h-64' },
});

// Bar, line (area) or doughnut chart with the Análise look: thin marks,
// rounded bar ends, recessive axes, legend for 2+ series and tooltips.
ChartJS.register(
  ArcElement,
  BarElement,
  CategoryScale,
  Filler,
  Legend,
  LinearScale,
  LineElement,
  PointElement,
  Tooltip
);

const dark = document.body.classList.contains('dark');
const ink = dark ? '#a1a1aa' : '#52525b';
const grid = dark ? 'rgba(255,255,255,0.07)' : 'rgba(0,0,0,0.07)';
const surface = dark ? '#18181b' : '#ffffff';

const data = computed(() => ({
  labels: props.labels,
  datasets: props.series.map(item => {
    if (props.type === 'doughnut') {
      return {
        label: item.label,
        data: item.data,
        backgroundColor: item.colors,
        borderColor: surface,
        borderWidth: 2,
      };
    }
    if (props.type === 'line') {
      return {
        label: item.label,
        data: item.data,
        borderColor: item.color,
        backgroundColor: `${item.color}33`,
        fill: true,
        tension: 0.35,
        borderWidth: 2,
        pointRadius: 0,
        pointHoverRadius: 5,
      };
    }
    return {
      label: item.label,
      data: item.data,
      backgroundColor: item.color,
      borderRadius: 4,
      borderSkipped: 'start',
      borderColor: surface,
      borderWidth: props.stacked ? { top: 2, right: 2 } : 0,
      maxBarThickness: 28,
    };
  }),
}));

const options = computed(() => {
  const legend = {
    display: props.series.length > 1 || props.type === 'doughnut',
    position: 'bottom',
    labels: { color: ink, boxWidth: 10, boxHeight: 10, usePointStyle: true },
  };
  const base = {
    responsive: true,
    maintainAspectRatio: false,
    animation: { duration: 250 },
    interaction: { mode: 'index', intersect: false },
    plugins: { legend, tooltip: { padding: 10, boxPadding: 4 } },
  };
  if (props.type === 'doughnut') {
    return { ...base, cutout: '62%', interaction: { mode: 'nearest' } };
  }
  const valueAxis = {
    beginAtZero: true,
    stacked: props.stacked,
    ticks: { color: ink, precision: 0 },
    grid: { color: grid },
    border: { display: false },
  };
  const categoryAxis = {
    stacked: props.stacked,
    ticks: { color: ink, autoSkip: true, maxRotation: 0 },
    grid: { display: false },
    border: { color: grid },
  };
  return {
    ...base,
    indexAxis: props.horizontal ? 'y' : 'x',
    scales: props.horizontal
      ? { x: valueAxis, y: categoryAxis }
      : { x: categoryAxis, y: valueAxis },
  };
});

const isEmpty = computed(() =>
  props.series.every(item => !item.data.some(value => Number(value) > 0))
);

const component = computed(
  () => ({ bar: Bar, line: Line, doughnut: Doughnut })[props.type]
);
</script>

<template>
  <div class="relative" :class="height">
    <p
      v-if="isEmpty"
      class="flex items-center justify-center h-full mb-0 text-sm text-n-slate-11"
    >
      {{ $t('CRM.ANALYTICS.EMPTY') }}
    </p>
    <component :is="component" v-else :data="data" :options="options" />
  </div>
</template>
