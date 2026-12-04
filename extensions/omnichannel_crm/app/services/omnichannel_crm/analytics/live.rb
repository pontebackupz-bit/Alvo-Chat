# Análise > Monitoramento and Status dos atendentes: the operation right
# now, whatever the period. Per sector: conversations waiting for an agent,
# the oldest wait, and how many of its agents are online.
class OmnichannelCrm::Analytics::Live < OmnichannelCrm::Analytics::Base
  STATUSES = %w[online busy offline].freeze

  def perform
    { summary: summary, teams: teams, agents: agent_statuses }
  end

  private

  def open_now
    conversations.open.where.not(id: in_flow_ids)
  end

  # Waiting: open and still without an agent.
  def waiting
    open_now.where(assignee_id: nil)
  end

  def wait_start_sql
    'COALESCE(conversations.waiting_since, conversations.created_at)'
  end

  def summary
    oldest = waiting.minimum(Arel.sql(wait_start_sql))
    {
      in_service: open_now.where.not(assignee_id: nil).count,
      waiting: waiting.count,
      snoozed: conversations.where(status: [:snoozed, :pending]).where.not(id: in_flow_ids).count,
      in_flow: conversations.where(id: in_flow_ids).count,
      awaiting_reply: open_now.where.not(assignee_id: nil).where.not(waiting_since: nil).count,
      oldest_wait_seconds: oldest && (Time.current - oldest).round
    }
  end

  def presence
    @presence ||= OnlineStatusTracker.get_available_users(account.id).transform_keys(&:to_i)
  end

  def status_of(user_id)
    STATUSES.include?(presence[user_id].to_s) ? presence[user_id].to_s : 'offline'
  end

  def teams
    waiting_counts = waiting.group(:team_id).count
    oldest = waiting.group(:team_id).minimum(Arel.sql(wait_start_sql))
    in_service = open_now.where.not(assignee_id: nil).group(:team_id).count
    members = TeamMember.joins(:team).where(teams: { account_id: account.id }).pluck(:team_id, :user_id)
                        .group_by(&:first).transform_values { |rows| rows.map(&:last) }
    rows = account.teams.order(:name).map do |team|
      ids = members.fetch(team.id, [])
      team_row(team.id, team.name, ids, waiting_counts, oldest, in_service)
    end
    rows << team_row(nil, nil, [], waiting_counts, oldest, in_service) if waiting_counts[nil].to_i.positive? || in_service[nil].to_i.positive?
    rows.sort_by { |row| [-row[:waiting], -row[:in_service], row[:name].to_s] }
  end

  def team_row(id, name, member_ids, waiting_counts, oldest, in_service)
    statuses = member_ids.map { |user_id| status_of(user_id) }.tally
    {
      id: id, name: name, waiting: waiting_counts.fetch(id, 0), in_service: in_service.fetch(id, 0),
      oldest_wait_seconds: oldest[id] && (Time.current - oldest[id]).round,
      members: member_ids.size, online: statuses.fetch('online', 0), busy: statuses.fetch('busy', 0),
      offline: statuses.fetch('offline', 0)
    }
  end

  def agent_statuses
    team_names = TeamMember.joins(:team).where(teams: { account_id: account.id }).pluck(:user_id, 'teams.name')
                           .group_by(&:first).transform_values { |rows| rows.map(&:last).sort }
    open_counts = conversations.open.group(:assignee_id).count
    resolved_today = OmnichannelCrm::ResolutionAuthor.counts(
      OmnichannelCrm::ResolutionAuthor.messages(conversations).where(created_at: zone.now.all_day), account.users.pluck(:id, :name)
    )
    last_seen = account.account_users.pluck(:user_id, :active_at).to_h
    agents.map do |agent|
      id = agent[:id]
      agent.merge(status: status_of(id), teams: team_names.fetch(id, []), open: open_counts.fetch(id, 0),
                  resolved_today: resolved_today.fetch(id, 0), last_active_at: last_seen[id])
    end.sort_by { |agent| [STATUSES.index(agent[:status]), agent[:name].to_s] }
  end
end
