# Análise > Visão geral: what happened to the conversations opened in the
# period (status now, bot x human, overflow to agents), when they arrive,
# through which channels, with which tags, and each agent's load.
class OmnichannelCrm::Analytics::Overview < OmnichannelCrm::Analytics::Base
  def perform
    {
      statuses: statuses,
      automation: automation,
      bot_vs_human: bot_vs_human,
      flows: flows,
      hourly: hourly,
      heatmap: heatmap,
      origin: origin,
      channels: channels,
      tags: tags,
      agents: agent_cards
    }
  end

  private

  def scope
    period_conversations
  end

  # Conversations with at least one message written by an agent (in AlvoChat or on the phone).
  def human_ids
    ::Message.where(conversation_id: scope.select(:id), message_type: :outgoing, private: false)
             .where("#{human_sql} OR #{PHONE_SQL}").select(:conversation_id)
  end

  def flow_ids
    OmnichannelCrm::WorkflowRun.where(account_id: account.id, conversation_id: scope.select(:id)).select(:conversation_id)
  end

  def resolved
    scope.resolved
  end

  def bot_resolved
    resolved.where.not(id: human_ids).where(id: flow_ids)
  end

  def statuses
    open = scope.open.where.not(id: in_flow_ids)
    resolved_count = resolved.count
    bot = bot_resolved.count
    {
      total: scope.count,
      in_service: open.where.not(assignee_id: nil).count,
      waiting: open.where(assignee_id: nil).count,
      in_flow: scope.where(id: in_flow_ids).count,
      snoozed: scope.where(status: [:snoozed, :pending]).where.not(id: in_flow_ids).count,
      resolved: resolved_count,
      bot_resolved: bot,
      abandoned: resolved.where.not(id: human_ids).where.not(id: bot_resolved.select(:id)).count
    }
  end

  # Automation: resolved by the flow alone. Overflow: flow conversations an
  # agent had to answer, and how long it took them to get the first answer.
  def automation
    with_flow = scope.where(id: flow_ids)
    overflowed = with_flow.where(id: human_ids)
    resolved_count = resolved.count
    bot = bot_resolved.count
    {
      resolved: resolved_count,
      bot_resolved: bot,
      automation_rate: percentage(bot, resolved_count),
      with_flow: with_flow.count,
      overflowed: overflowed.count,
      overflow_rate: percentage(overflowed.count, with_flow.count),
      time_to_human_seconds: average(overflowed.where.not(first_reply_created_at: nil),
                                     Arel.sql('EXTRACT(EPOCH FROM conversations.first_reply_created_at - conversations.created_at)'))
    }
  end

  def bot_vs_human
    day = "DATE(#{local('conversations.created_at')})"
    human = resolved.where(id: human_ids).group(Arel.sql(day)).count
    bot = bot_resolved.group(Arel.sql(day)).count
    (human.keys | bot.keys).sort.map { |date| { date: date, human: human.fetch(date, 0), bot: bot.fetch(date, 0) } }
  end

  # Flows that most hand conversations over to agents.
  def flows
    runs = OmnichannelCrm::WorkflowRun.where(account_id: account.id, conversation_id: scope.select(:id))
    totals = runs.group(:workflow_id).distinct.count(:conversation_id)
    overflowed = runs.where(conversation_id: human_ids).group(:workflow_id).distinct.count(:conversation_id)
    names = OmnichannelCrm::Workflow.where(id: totals.keys).pluck(:id, :name).to_h
    totals.map do |id, total|
      { id: id, name: names[id], total: total, overflowed: overflowed.fetch(id, 0), rate: percentage(overflowed.fetch(id, 0), total) }
    end.sort_by { |row| -row[:overflowed] }
  end

  def hourly
    created = scope.group(Arel.sql("EXTRACT(HOUR FROM #{local('conversations.created_at')})::int")).count
    finished = reporting_events('conversation_resolved')
               .group(Arel.sql("EXTRACT(HOUR FROM #{local('reporting_events.created_at')})::int")).count
    (0..23).map { |value| { hour: value, created: created.fetch(value, 0), resolved: finished.fetch(value, 0) } }
  end

  # Conversations opened by weekday (0 = Sunday) and hour.
  def heatmap
    local_created = local('conversations.created_at')
    scope.group(Arel.sql("EXTRACT(DOW FROM #{local_created})::int"), Arel.sql("EXTRACT(HOUR FROM #{local_created})::int"))
         .count.map { |(weekday, hour), count| { weekday: weekday, hour: hour, count: count } }
  end

  # Active: the first message was ours (we started it); receptive: the contact's.
  def origin
    first = ::Message.where(conversation_id: scope.select(:id), message_type: [:incoming, :outgoing])
                     .select('DISTINCT ON (messages.conversation_id) messages.message_type')
                     .reorder(Arel.sql('messages.conversation_id, messages.created_at')).to_sql
    counts = ::Message.connection.select_rows("SELECT message_type, COUNT(*) FROM (#{first}) firsts GROUP BY message_type")
                      .to_h { |type, count| [type.to_i, count.to_i] }
    { active: counts.fetch(1, 0), receptive: counts.fetch(0, 0) }
  end

  def channels
    counts = scope.group(:inbox_id).count
    names = account.inboxes.where(id: counts.keys).pluck(:id, :name, :channel_type).to_h { |id, name, type| [id, [name, type]] }
    counts.map { |id, count| { id: id, name: names.dig(id, 0), channel_type: names.dig(id, 1), count: count } }
          .sort_by { |row| -row[:count] }
  end

  def tags
    taggings = ActsAsTaggableOn::Tagging.where(taggable_type: 'Conversation', context: 'labels', taggable_id: scope.select(:id))
    counts = taggings.joins(:tag).group('tags.name').count
    colors = account.labels.where(title: counts.keys).pluck(:title, :color).to_h
    {
      total: counts.values.sum,
      conversations: taggings.distinct.count(:taggable_id),
      multiple: taggings.group(:taggable_id).having('COUNT(*) > 1').count.size,
      top: counts.sort_by { |_, count| -count }.map { |name, count| { name: name, count: count, color: colors[name] } }
    }
  end

  def agent_cards
    open_now = conversations.open.where(assignee_id: agents.pluck(:id)).group(:assignee_id).count
    waiting_now = conversations.open.where.not(waiting_since: nil).group(:assignee_id).count
    resolved = OmnichannelCrm::ResolutionAuthor.counts(
      OmnichannelCrm::ResolutionAuthor.messages(conversations).where(created_at: range), account.users.pluck(:id, :name)
    )
    attended = messages.outgoing.where(human_sql).reorder(nil).group(:sender_id).distinct.count(:conversation_id)
    online = OnlineStatusTracker.get_available_users(account.id)
    agents.map do |agent|
      id = agent[:id]
      agent.merge(status: online[id.to_s] || online[id] || 'offline', open: open_now.fetch(id, 0), waiting: waiting_now.fetch(id, 0),
                  attended: attended.fetch(id, 0), resolved: resolved.fetch(id, 0))
    end.sort_by { |agent| [-agent[:open], -agent[:resolved], agent[:name].to_s] }
  end
end
