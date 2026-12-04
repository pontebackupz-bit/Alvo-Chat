# Análise > Transferências: conversations that moved from one agent (or
# sector) to another in the period, who passes them to whom and how often.
# Recorded from the day the tracking was deployed (crm_conversation_transfers).
class OmnichannelCrm::Analytics::Transfers < OmnichannelCrm::Analytics::Base
  TOP_PAIRS = 15

  def perform
    users = account.users.pluck(:id, :name).to_h
    teams = account.teams.pluck(:id, :name).to_h
    total = transfers.count
    conversations_count = transfers.distinct.count(:conversation_id)
    same_team = transfers.where('crm_conversation_transfers.from_team_id IS NOT DISTINCT FROM crm_conversation_transfers.to_team_id').count
    {
      summary: {
        total: total, conversations: conversations_count, period_conversations: period_conversations.count,
        conversations_rate: percentage(conversations_count, period_conversations.count),
        same_team: same_team, same_team_rate: percentage(same_team, total),
        per_conversation: conversations_count.zero? ? 0 : (total.to_f / conversations_count).round(2)
      },
      pairs: pairs(users, total),
      team_pairs: team_pairs(teams),
      agents: by_agent(users),
      tracked_since: OmnichannelCrm::ConversationTransfer.where(account_id: account.id).minimum(:created_at)
    }
  end

  private

  def transfers
    scope = OmnichannelCrm::ConversationTransfer.where(account_id: account.id, created_at: range)
                                                .where(Arel.sql("(#{OmnichannelCrm::ConversationTransfer::KIND_SQL}) = 'transferred'"))
    scope = scope.where(conversation_id: conversations.select(:id)) if inbox_id || team_id
    scope
  end

  def pairs(users, total)
    transfers.where.not(from_user_id: nil).where.not(to_user_id: nil).group(:from_user_id, :to_user_id).count
             .sort_by { |_, count| -count }.first(TOP_PAIRS).map do |(from, to), count|
      { from: { id: from, name: users[from] }, to: { id: to, name: users[to] }, count: count, rate: percentage(count, total) }
    end
  end

  def team_pairs(teams)
    transfers.where('crm_conversation_transfers.from_team_id IS DISTINCT FROM crm_conversation_transfers.to_team_id')
             .group(:from_team_id, :to_team_id).count.sort_by { |_, count| -count }.first(TOP_PAIRS).map do |(from, to), count|
      { from: teams[from], to: teams[to], count: count }
    end
  end

  # Sent: left the agent's hands. Received: came to them. By someone else:
  # moved by a third person (a supervisor, for example).
  def by_agent(users)
    sent = transfers.where.not(from_user_id: nil).group(:from_user_id).count
    received = transfers.where.not(to_user_id: nil).group(:to_user_id).count
    by_others = transfers.where.not(from_user_id: nil)
                         .where('crm_conversation_transfers.actor_id IS DISTINCT FROM crm_conversation_transfers.from_user_id')
                         .group(:from_user_id).count
    (sent.keys | received.keys).map do |id|
      { id: id, name: users[id], sent: sent.fetch(id, 0), received: received.fetch(id, 0), by_others: by_others.fetch(id, 0) }
    end.sort_by { |row| -(row[:sent] + row[:received]) }
  end
end
