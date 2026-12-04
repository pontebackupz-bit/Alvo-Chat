# Shared ground of the Análise sections (administrators): the period in the
# browser's time zone, the channel/sector filters and SQL helpers.
class OmnichannelCrm::Analytics::Base
  MAX_DAYS = 92
  ATTRIBUTES = OmnichannelCrm::MessageAttributesSql
  FLOW_RUN_SQL = "#{ATTRIBUTES.field('crm_workflow_run_id')} IS NOT NULL".freeze
  PHONE_SQL = "#{ATTRIBUTES.field('external_echo')} = 'true'".freeze
  NOT_IMPORTED_SQL = OmnichannelCrm::ReplySources::IMPORTED_SQL
  BOT_SENDERS = %w[AgentBot Captain::Assistant].freeze
  IN_FLOW_STATUSES = %w[running waiting_reply waiting_delay].freeze

  attr_reader :account, :range, :time_zone

  def initialize(account:, params:)
    @account = account
    @params = params
    @time_zone = valid_zone(params[:time_zone])
    @range = build_range
  end

  private

  def valid_zone(name)
    ActiveSupport::TimeZone[name.to_s].present? ? ActiveSupport::TimeZone[name.to_s].tzinfo.name : 'America/Sao_Paulo'
  end

  def zone
    ActiveSupport::TimeZone[time_zone]
  end

  def build_range
    finish = parse_date(@params[:until]) || zone.today
    start = parse_date(@params[:since]) || finish
    start = [start, finish - (MAX_DAYS - 1)].max
    zone.local(start.year, start.month, start.day).beginning_of_day..zone.local(finish.year, finish.month, finish.day).end_of_day
  end

  def parse_date(value)
    Date.iso8601(value.to_s)
  rescue Date::Error
    nil
  end

  # The same span right before the period, for "vs período anterior".
  def previous_range
    length = range.end - range.begin
    (range.begin - length - 1.second)..(range.begin - 1.second)
  end

  def inbox_id
    @params[:inbox_id].presence&.to_i
  end

  def team_id
    @params[:team_id].presence&.to_i
  end

  # Conversations of the account narrowed by the channel/sector filters.
  def conversations
    scope = account.conversations
    scope = scope.where(inbox_id: inbox_id) if inbox_id
    scope = scope.where(team_id: team_id) if team_id
    scope
  end

  def period_conversations
    conversations.where(created_at: range)
  end

  def messages(span = range)
    scope = ::Message.where(account_id: account.id, created_at: span).where(private: false).where(NOT_IMPORTED_SQL)
    scope = scope.where(inbox_id: inbox_id) if inbox_id
    scope = scope.where(conversation_id: conversations.select(:id)) if team_id
    scope
  end

  def reporting_events(name)
    scope = ::ReportingEvent.where(account_id: account.id, name: name, created_at: range)
    scope = scope.where(inbox_id: inbox_id) if inbox_id
    scope = scope.where(conversation_id: conversations.select(:id)) if team_id
    scope
  end

  # Local time of a UTC timestamp column, for grouping by day and hour.
  def local(column)
    "((#{column}) AT TIME ZONE 'UTC') AT TIME ZONE #{::ActiveRecord::Base.connection.quote(time_zone)}"
  end

  def human_sql
    "messages.sender_type = 'User'"
  end

  def bot_sql
    "(messages.sender_type IN (#{BOT_SENDERS.map { |sender| "'#{sender}'" }.join(', ')}) OR #{FLOW_RUN_SQL})"
  end

  # Conversations that are running a chatbot flow now.
  def in_flow_ids
    OmnichannelCrm::WorkflowRun.where(account_id: account.id, status: IN_FLOW_STATUSES).select(:conversation_id)
  end

  # Agents of the account; administrators manage it and are left out of the
  # agent reports, as in the Painel comercial.
  def agents
    @agents ||= account.users.where.not(id: account.account_users.administrator.select(:user_id))
                       .order(:name).pluck(:id, :name).map { |id, name| { id: id, name: name } }
  end

  def percentage(part, total)
    total.to_i.zero? ? 0 : (part.to_f / total * 100).round(1)
  end

  def change(current, previous)
    previous.to_i.zero? ? nil : ((current - previous).to_f / previous * 100).round(1)
  end

  def average(relation, column)
    relation.average(column)&.to_f&.round
  end
end
