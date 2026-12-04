# Every change of agent or sector of a conversation, for the Análise >
# Transferências report (Chatwoot only keeps it as activity text).
class CreateCrmConversationTransfers < ActiveRecord::Migration[7.1]
  def change
    create_table :crm_conversation_transfers do |t|
      t.bigint :account_id, null: false
      t.bigint :conversation_id, null: false
      t.bigint :from_user_id
      t.bigint :to_user_id
      t.bigint :from_team_id
      t.bigint :to_team_id
      t.bigint :actor_id
      t.datetime :created_at, null: false
    end

    add_index :crm_conversation_transfers, [:account_id, :created_at]
    add_index :crm_conversation_transfers, :conversation_id
  end
end
