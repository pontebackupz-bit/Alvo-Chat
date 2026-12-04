# A change of agent and/or sector of a conversation. `kind` tells how the
# new agent got it:
# - distributed: given by the system (round robin, flow) to an unassigned conversation;
# - assumed: the agent took it;
# - assigned: someone else gave an unassigned conversation to them;
# - transferred: it moved from another agent or sector;
# - unassigned: the agent was removed, without changing the sector.
class OmnichannelCrm::ConversationTransfer < OmnichannelCrm::ApplicationRecord
  self.table_name = 'crm_conversation_transfers'

  KIND_SQL = <<~SQL.squish.freeze
    CASE WHEN crm_conversation_transfers.to_user_id IS NULL
              AND crm_conversation_transfers.from_team_id IS NOT DISTINCT FROM crm_conversation_transfers.to_team_id THEN 'unassigned'
         WHEN crm_conversation_transfers.from_user_id IS NOT NULL
           OR (crm_conversation_transfers.from_team_id IS NOT NULL
               AND crm_conversation_transfers.from_team_id IS DISTINCT FROM crm_conversation_transfers.to_team_id) THEN 'transferred'
         WHEN crm_conversation_transfers.actor_id IS NULL THEN 'distributed'
         WHEN crm_conversation_transfers.actor_id = crm_conversation_transfers.to_user_id THEN 'assumed'
         ELSE 'assigned' END
  SQL

  belongs_to :account, class_name: '::Account'
  belongs_to :conversation, class_name: '::Conversation'

  # Prepended on Conversation: runs after Chatwoot's own assignment handling.
  module Tracking
    private

    def process_assignment_changes
      OmnichannelCrm::ConversationTransfer.record(self) if saved_change_to_assignee_id? || saved_change_to_team_id?
      super
    end
  end

  def self.record(conversation)
    from_user, to_user = conversation.saved_change_to_assignee_id || [conversation.assignee_id, conversation.assignee_id]
    from_team, to_team = conversation.saved_change_to_team_id || [conversation.team_id, conversation.team_id]
    create!(account_id: conversation.account_id, conversation_id: conversation.id, from_user_id: from_user, to_user_id: to_user,
            from_team_id: from_team, to_team_id: to_team, actor_id: Current.user&.id, created_at: Time.current)
  rescue StandardError => e
    Rails.logger.warn("Conversation #{conversation.id} transfer not recorded: #{e.message}")
  end
end
