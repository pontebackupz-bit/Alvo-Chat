<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue';
import BaseBubble from './Base.vue';
import Icon from 'next/icon/Icon.vue';
import { useMessageContext } from '../provider.js';

// Shared location shown on a small OpenStreetMap map (Leaflet, loaded on
// first use), with the address and a link to open it in Google Maps.
const { attachments } = useMessageContext();

const attachment = computed(() => attachments.value[0]);
const lat = computed(() => Number(attachment.value.coordinatesLat));
const long = computed(() => Number(attachment.value.coordinatesLong));
const coordinates = computed(
  () => `${lat.value.toFixed(6)}, ${long.value.toFixed(6)}`
);
const title = computed(
  () => attachment.value.fallbackTitle ?? attachment.value.fallback_title
);
const name = computed(() => attachment.value.meta?.name);
const address = computed(() =>
  title.value && title.value !== coordinates.value ? title.value : ''
);
const mapUrl = computed(
  () =>
    `https://www.google.com/maps/search/?api=1&query=${lat.value},${long.value}`
);
const directionsUrl = computed(
  () =>
    `https://www.google.com/maps/dir/?api=1&destination=${lat.value},${long.value}`
);

// OpenStreetMap tiles (no key needed); darkened by a filter in dark mode.
const TILES = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const DARK_TILES =
  '[filter:invert(1)_hue-rotate(180deg)_brightness(0.9)_contrast(0.9)]';
const ATTRIBUTION =
  '&copy; <a href="https://www.openstreetmap.org/copyright" target="_blank">OpenStreetMap</a>';

const mapElement = ref(null);
const mapFailed = ref(false);
let map = null;

onMounted(async () => {
  if (!Number.isFinite(lat.value) || !Number.isFinite(long.value)) {
    mapFailed.value = true;
    return;
  }
  try {
    const [{ default: L }] = await Promise.all([
      import('leaflet'),
      import('leaflet/dist/leaflet.css'),
    ]);
    if (!mapElement.value) return;
    const dark = document.body.classList.contains('dark');
    map = L.map(mapElement.value, {
      center: [lat.value, long.value],
      zoom: 16,
      scrollWheelZoom: false,
      attributionControl: true,
    });
    map.attributionControl.setPrefix(false);
    L.tileLayer(TILES, {
      attribution: ATTRIBUTION,
      maxZoom: 19,
      className: dark ? DARK_TILES : '',
    }).addTo(map);
    L.circle([lat.value, long.value], {
      radius: 40,
      stroke: false,
      fillColor: '#0D9B8A',
      fillOpacity: 0.18,
    }).addTo(map);
    L.circleMarker([lat.value, long.value], {
      radius: 8,
      color: '#ffffff',
      weight: 3,
      fillColor: '#0D9B8A',
      fillOpacity: 1,
    }).addTo(map);
  } catch (error) {
    mapFailed.value = true;
  }
});

onBeforeUnmount(() => {
  map?.remove();
  map = null;
});
</script>

<template>
  <BaseBubble class="overflow-hidden p-1.5" data-bubble-name="location">
    <div class="flex flex-col gap-2 w-72 max-w-full">
      <div
        class="relative z-0 overflow-hidden rounded-lg h-44 bg-n-alpha-2 isolate"
      >
        <div v-if="!mapFailed" ref="mapElement" class="absolute inset-0" />
        <a
          v-else
          :href="mapUrl"
          target="_blank"
          rel="noopener noreferrer"
          class="flex flex-col items-center justify-center h-full gap-1 text-n-slate-11"
        >
          <Icon icon="i-lucide-map-pinned" class="size-8" />
          <span class="text-xs">{{ coordinates }}</span>
        </a>
      </div>
      <div class="flex items-start gap-2 px-1.5">
        <span
          class="grid mt-0.5 rounded-md size-6 shrink-0 place-content-center bg-[#0D9B8A]"
        >
          <Icon icon="i-lucide-map-pin" class="text-white size-3.5" />
        </span>
        <div class="min-w-0">
          <p class="mb-0 text-sm font-medium text-n-slate-12">
            {{ name || $t('CONVERSATION.LOCATION.TITLE') }}
          </p>
          <p v-if="address" class="mb-0 text-xs text-n-slate-11 line-clamp-2">
            {{ address }}
          </p>
          <p class="mb-0 text-xs tabular-nums text-n-slate-10">
            {{ coordinates }}
          </p>
        </div>
      </div>
      <div class="grid grid-cols-2 gap-1.5 px-1.5">
        <a
          :href="mapUrl"
          target="_blank"
          rel="noopener noreferrer"
          class="flex items-center justify-center gap-1.5 h-8 text-xs font-medium rounded-lg bg-n-alpha-2 text-n-slate-12 hover:bg-n-alpha-3"
        >
          <Icon icon="i-lucide-external-link" class="size-3.5 shrink-0" />
          {{ $t('CONVERSATION.LOCATION.OPEN') }}
        </a>
        <a
          :href="directionsUrl"
          target="_blank"
          rel="noopener noreferrer"
          class="flex items-center justify-center gap-1.5 h-8 text-xs font-medium rounded-lg bg-n-alpha-2 text-n-slate-12 hover:bg-n-alpha-3"
        >
          <Icon icon="i-lucide-navigation" class="size-3.5 shrink-0" />
          {{ $t('CONVERSATION.LOCATION.DIRECTIONS') }}
        </a>
      </div>
    </div>
  </BaseBubble>
</template>
