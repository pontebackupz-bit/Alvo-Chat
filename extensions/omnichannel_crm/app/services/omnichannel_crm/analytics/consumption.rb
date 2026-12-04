# Análise > Consumo: messages exchanged in the period (by agents in
# AlvoChat, by the flow/bot, typed on the phone, received), compared with the
# period before, per sector, agent, channel and day; and the attendances
# (protocols) opened, active or receptive.
class OmnichannelCrm::Analytics::Consumption < OmnichannelCrm::Analytics::Base
  def perform
    current = totals(range)
    previous = totals(previous_range)
    {
      messages: current.merge(changes: current.to_h { |key, value| [key, change(value, previous[key])] }),
      protocols: protocols,
      teams: by_team,
      agents: by_agent,
      channels: by_channel,
      daily: daily
    }
  end

  private

  def totals(span)
    outgoing = messages(span).outgoing.reorder(nil)
    human = outgoing.where(human_sql).count
    bot = outgoing.where(bot_sql).count
    phone = outgoing.where(PHONE_SQL).count
    sent = outgoing.count
    received = messages(span).incoming.count
    { sent: sent, human: human, bot: bot, phone: phone, other: sent - human - bot - phone, received: received, total: sent + received }
  end

  def protocols
    scope = period_conversations
    total = scope.count
    first = ::Message.where(conversation_id: scope.select(:id), message_type: [:incoming, :outgoing])
                     .select('DISTINCT ON (messages.conversation_id) messages.message_type')
                     .reorder(Arel.sql('messages.conversation_id, messages.created_at')).to_sql
    origin = ::Message.connection.select_rows("SELECT message_type, COUNT(*) FROM (#{first}) firsts GROUP BY message_type")
                      .to_h { |type, count| [type.to_i, count.to_i] }
    in_scope = ::Message.where(conversation_id: scope.select(:id), private: false)
    {
      total: total, active: origin.fetch(1, 0), receptive: origin.fetch(0, 0),
      unique_contacts: scope.distinct.count(:contact_id),
      sent_per_protocol: total.zero? ? 0 : (in_scope.outgoing.count.to_f / total).round(1),
      received_per_protocol: total.zero? ? 0 : (in_scope.incoming.count.to_f / total).round(1)
    }
  end

  def by_team
    sent = messages.outgoing.joins(:conversation).reorder(nil).group('conversations.team_id').count
    received = messages.incoming.joins(:conversation).reorder(nil).group('conversations.team_id').count
    names = account.teams.where(id: sent.keys | received.keys).pluck(:id, :name).to_h
    (sent.keys | received.keys).map do |id|
      { id: id, name: names[id], sent: sent.fetch(id, 0), received: received.fetch(id, 0) }
    end.sort_by { |row| -(row[:sent] + row[:received]) }
  end

  # Sent: written by the agent. Received: arrived in conversations assigned to them.
  def by_agent
    sent = messages.outgoing.where(human_sql).reorder(nil).group(:sender_id).count
    received = messages.incoming.joins(:conversation).reorder(nil).group('conversations.assignee_id').count
    agents.map { |agent| agent.merge(sent: sent.fetch(agent[:id], 0), received: received.fetch(agent[:id], 0)) }
          .select { |agent| (agent[:sent] + agent[:received]).positive? }
          .sort_by { |agent| -(agent[:sent] + agent[:received]) }
  end

  def by_channel
    sent = messages.outgoing.reorder(nil).group(:inbox_id).count
    received = messages.incoming.reorder(nil).group(:inbox_id).count
    inboxes = account.inboxes.where(id: sent.keys | received.keys).pluck(:id, :name, :channel_type)
    inboxes.map do |id, name, type|
      { id: id, name: name, channel_type: type, sent: sent.fetch(id, 0), received: received.fetch(id, 0) }
    end.sort_by { |row| -(row[:sent] + row[:received]) }
  end

  def daily
    day = Arel.sql("DATE(#{local('messages.created_at')})")
    sent = messages.outgoing.reorder(nil).group(day).count
    received = messages.incoming.reorder(nil).group(day).count
    created = period_conversations.group(Arel.sql("DATE(#{local('conversations.created_at')})")).count
    (sent.keys | received.keys | created.keys).sort.map do |date|
      { date: date, sent: sent.fetch(date, 0), received: received.fetch(date, 0), protocols: created.fetch(date, 0) }
    end
  end
end
