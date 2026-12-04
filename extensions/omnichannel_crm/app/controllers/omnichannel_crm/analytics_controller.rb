# Análise: the administrators' view of the whole operation, one section per
# request (GET crm/analytics/:section).
class OmnichannelCrm::AnalyticsController < OmnichannelCrm::ApplicationController
  SECTIONS = {
    'overview' => OmnichannelCrm::Analytics::Overview,
    'consumption' => OmnichannelCrm::Analytics::Consumption,
    'agents' => OmnichannelCrm::Analytics::AgentMetrics,
    'transfers' => OmnichannelCrm::Analytics::Transfers,
    'live' => OmnichannelCrm::Analytics::Live,
    'csat' => OmnichannelCrm::Analytics::Csat
  }.freeze

  before_action :ensure_administrator

  def show
    service = SECTIONS.fetch(params[:section]) { raise ActionController::RoutingError, 'Unknown section' }
                      .new(account: current_account, params: params.permit(:since, :until, :time_zone, :inbox_id, :team_id))
    render json: service.perform.merge(since: service.range.begin.to_date, until: service.range.end.to_date)
  end

  private

  def ensure_administrator
    render json: { error: 'Somente administradores.' }, status: :forbidden unless Current.account_user&.administrator?
  end
end
