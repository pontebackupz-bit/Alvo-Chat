<script setup>
// On a phone: invites to add AlvoChat to the home screen and, once it is
// opened from there, to turn on notifications for this phone. The iPhone
// only sends web notifications to apps opened from the home screen.
import { ref, computed, onMounted } from 'vue';
import { useI18n, Translation } from 'vue-i18n';
import { useStore } from 'dashboard/composables/store';
import { useAlert } from 'dashboard/composables';
import Button from 'dashboard/components-next/button/Button.vue';
import {
  installPrompt,
  isIOS,
  isPhone,
  isStandalone,
  pushSupported,
} from 'dashboard/helper/pwaHelper';
import { registerSubscription } from 'dashboard/helper/pushHelper';

// Served from public/: a plain path, not a bundled import.
const APP_ICON = '/brand-assets/alvorada-icon-96x96.png?v=20261124';
const SNOOZE_KEY = 'alvochat:mobile-app-banner-snoozed-at';
const SNOOZE_MS = 7 * 24 * 60 * 60 * 1000;
// On the phone people want to hear about their own chats, not only about
// being assigned one (the only push on by default).
const PHONE_PUSH_FLAGS = [
  'push_conversation_assignment',
  'push_assigned_conversation_new_message',
  'push_participating_conversation_new_message',
  'push_conversation_mention',
];

const { t } = useI18n();
const store = useStore();

const readSnooze = () => {
  try {
    const at = Number(window.localStorage.getItem(SNOOZE_KEY));
    return Boolean(at) && Date.now() - at < SNOOZE_MS;
  } catch (error) {
    return false;
  }
};

const snoozed = ref(readSnooze());
const permission = ref(
  pushSupported() ? window.Notification.permission : 'unsupported'
);
const busy = ref(false);

const mode = computed(() => {
  if (snoozed.value || !isPhone()) return null;
  if (!isStandalone()) {
    if (installPrompt.value) return 'install';
    return isIOS() ? 'ios' : 'android';
  }
  if (permission.value === 'default' && window.chatwootConfig?.vapidPublicKey)
    return 'push';
  return null;
});

const title = computed(() =>
  mode.value === 'push'
    ? t('MOBILE_APP.PUSH_TITLE')
    : t('MOBILE_APP.INSTALL_TITLE')
);

const actionLabel = computed(
  () =>
    ({
      install: t('MOBILE_APP.INSTALL_ACTION'),
      push: t('MOBILE_APP.PUSH_ACTION'),
    })[mode.value] || ''
);

const snooze = () => {
  snoozed.value = true;
  try {
    window.localStorage.setItem(SNOOZE_KEY, String(Date.now()));
  } catch (error) {
    // Private mode: the banner simply comes back on the next visit.
  }
};

const install = async () => {
  const prompt = installPrompt.value;
  if (!prompt) return;
  prompt.prompt();
  await prompt.userChoice.catch(() => null);
  installPrompt.value = null;
};

const addPhonePushFlags = async () => {
  await store.dispatch('userNotificationSettings/get');
  const getters = store.getters;
  const current = getters['userNotificationSettings/getSelectedPushFlags'];
  const merged = [...new Set([...(current || []), ...PHONE_PUSH_FLAGS])];
  if (merged.length === (current || []).length) return;

  await store.dispatch('userNotificationSettings/update', {
    selectedEmailFlags:
      getters['userNotificationSettings/getSelectedEmailFlags'] || [],
    selectedPushFlags: merged,
  });
};

const enablePush = async () => {
  busy.value = true;
  try {
    // Must run straight from the tap, or the iPhone refuses to ask.
    permission.value = await window.Notification.requestPermission();
    if (permission.value !== 'granted') {
      useAlert(t('MOBILE_APP.PUSH_DENIED'));
      return;
    }
    registerSubscription(async () => {
      await addPhonePushFlags().catch(() => null);
      useAlert(t('MOBILE_APP.PUSH_ENABLED'));
    });
  } finally {
    busy.value = false;
  }
};

const act = () => (mode.value === 'install' ? install() : enablePush());

// Permission given before (or the app reinstalled) but this phone is not
// subscribed any more: subscribe again quietly.
onMounted(() => {
  if (!isStandalone() || permission.value !== 'granted') return;
  if (!window.chatwootConfig?.vapidPublicKey) return;
  window.navigator.serviceWorker?.ready
    .then(registration => registration.pushManager.getSubscription())
    .then(subscription => {
      if (!subscription) registerSubscription();
    })
    .catch(() => null);
});
</script>

<template>
  <div>
    <div
      v-if="mode"
      class="flex items-start gap-3 px-4 py-3 border-b border-n-weak bg-n-solid-2"
      role="region"
      :aria-label="title"
    >
      <img :src="APP_ICON" alt="" class="rounded-lg size-10 shrink-0" />
      <div class="flex-1 min-w-0 text-sm">
        <p class="m-0 font-medium text-n-slate-12">{{ title }}</p>
        <Translation
          v-if="mode === 'ios'"
          keypath="MOBILE_APP.IOS_STEPS"
          tag="p"
          class="m-0 mt-0.5 text-n-slate-11"
        >
          <template #share>
            <span class="inline-flex items-center gap-1 font-medium">
              <span class="i-lucide-share size-4" aria-hidden="true" />
              {{ t('MOBILE_APP.IOS_SHARE') }}
            </span>
          </template>
          <template #add>
            <span class="font-medium">{{ t('MOBILE_APP.IOS_ADD') }}</span>
          </template>
        </Translation>
        <p v-else class="m-0 mt-0.5 text-n-slate-11">
          {{
            {
              install: t('MOBILE_APP.INSTALL_TEXT'),
              android: t('MOBILE_APP.ANDROID_STEPS'),
              push: t('MOBILE_APP.PUSH_TEXT'),
            }[mode]
          }}
        </p>
        <Button
          v-if="actionLabel"
          class="mt-2"
          size="sm"
          :label="actionLabel"
          :is-loading="busy"
          @click="act"
        />
      </div>
      <Button
        icon="i-lucide-x"
        variant="ghost"
        color="slate"
        size="sm"
        :aria-label="t('MOBILE_APP.LATER')"
        @click="snooze"
      />
    </div>
  </div>
</template>
