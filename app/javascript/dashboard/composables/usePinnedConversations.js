import { computed } from 'vue';
import { useMapGetter } from 'dashboard/composables/store';
import { useUISettings } from 'dashboard/composables/useUISettings';

// Conversations each agent pinned to the top of their list ("Fixar
// atendimento"). Kept in the agent's own UI settings, per account.
const KEY = 'pinned_conversations';

export function usePinnedConversations() {
  const { uiSettings, updateUISettings } = useUISettings();
  const accountId = useMapGetter('getCurrentAccountId');

  const pinnedIds = computed(
    () => uiSettings.value?.[KEY]?.[accountId.value] || []
  );

  const isPinned = id => pinnedIds.value.includes(id);

  const togglePin = id => {
    const ids = isPinned(id)
      ? pinnedIds.value.filter(pinned => pinned !== id)
      : [id, ...pinnedIds.value];
    updateUISettings({
      [KEY]: { ...(uiSettings.value?.[KEY] || {}), [accountId.value]: ids },
    });
  };

  // Pinned first (most recently pinned on top), the rest in their order.
  const withPinnedFirst = conversations => {
    if (!pinnedIds.value.length) return conversations;
    const rank = id => {
      const index = pinnedIds.value.indexOf(id);
      return index === -1 ? Infinity : index;
    };
    return conversations
      .map((conversation, index) => ({ conversation, index }))
      .sort(
        (a, b) =>
          rank(a.conversation.id) - rank(b.conversation.id) || a.index - b.index
      )
      .map(({ conversation }) => conversation);
  };

  return { pinnedIds, isPinned, togglePin, withPinnedFirst };
}
