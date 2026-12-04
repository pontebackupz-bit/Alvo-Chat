# Análise > Métricas de atendimento: how much each agent worked in the
# period and how fast, whoever the conversation is assigned to now.
#
# - origin: how the conversations reached them (distributed by the system,
#   transferred, assumed by themselves, assigned by someone else);
# - first response (TMPR), reply (TMR) and resolution (TMA) times, from
#   Chatwoot's reporting events;
# - tickets: open now, waiting for their reply now, resolved in the period;
# - CSAT of their conversations.
class OmnichannelCrm::Analytics::AgentMetrics < OmnichannelCrm::Analytics::Base
  def perform
    origin = origins
    first_response = average_by_user('first_response')
    reply = average_by_user('reply_time')
    resolution = average_by_user('conversation_resolved')
    resolved = resolved_by_user
    attended = messages.outgoing.where(human_sql).reorder(nil).group(:sender_id).distinct.count(:conversation_id)
    open_now = conversations.open.group(:assignee_id).count
    waiting_now = conversations.open.where.not(waiting_since: nil).group(:assignee_id).count
    unanswered = conversations.open.where(first_reply_created_at: nil).group(:assignee_id).count
    csat = csat_by_agent

    rows = agents.map do |agent|
      id = agent[:id]
      agent.merge(
        origin: origin.fetch(id, {}), attended: attended.fetch(id, 0), resolved: resolved.fetch(id, 0),
        open: open_now.fetch(id, 0), waiting: waiting_now.fetch(id, 0), unanswered: unanswered.fetch(id, 0),
        first_response_seconds: first_response[id], reply_seconds: reply[id], resolution_seconds: resolution[id],
        csat: csat[id]
      )
    end
    { agents: rows.select { |row| active?(row) }.sort_by { |row| [-(row[:attended] + row[:resolved]), row[:name].to_s] } }
  end

  private

  def active?(row)
    tickets(row).positive? || row[:attended].positive? || row[:open].positive?
  end

  def tickets(row)
    row[:origin].values.sum
  end

  def origins
    transfers = OmnichannelCrm::ConversationTransfer.where(account_id: account.id, created_at: range).where.not(to_user_id: nil)
    transfers = transfers.where(conversation_id: conversations.select(:id)) if inbox_id || team_id
    transfers.group(:to_user_id, Arel.sql(OmnichannelCrm::ConversationTransfer::KIND_SQL)).count
             .each_with_object(Hash.new { |hash, key| hash[key] = {} }) do |((user_id, kind), count), map|
      map[user_id][kind] = count
    end
  end

  def average_by_user(name)
    reporting_events(name).where.not(user_id: nil).group(:user_id).average(:value)
                          .transform_values { |value| value&.to_f&.round }
  end

  def resolved_by_user
    OmnichannelCrm::ResolutionAuthor.counts(
      OmnichannelCrm::ResolutionAuthor.messages(conversations).where(created_at: range), account.users.pluck(:id, :name)
    )
  end

  def csat_by_agent
    responses = ::CsatSurveyResponse.where(account_id: account.id, created_at: range, conversation_id: conversations.select(:id))
    counts = responses.group(:assigned_agent_id).count
    averages = responses.group(:assigned_agent_id).average(:rating)
    counts.to_h { |id, count| [id, { responses: count, average: averages[id]&.to_f&.round(2) }] }
  end
end
