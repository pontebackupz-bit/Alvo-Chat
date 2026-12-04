# Análise > Pesquisa CSAT: answers to the satisfaction survey in the period.
class OmnichannelCrm::Analytics::Csat < OmnichannelCrm::Analytics::Base
  LATEST = 30

  def perform
    total = responses.count
    satisfied = responses.where(rating: 4..).count
    {
      total: total,
      average: responses.average(:rating)&.to_f&.round(2),
      satisfaction_rate: percentage(satisfied, total),
      sent: surveys_sent,
      response_rate: percentage(total, surveys_sent),
      distribution: (1..5).index_with { |rating| 0 }.merge(responses.group(:rating).count),
      agents: by_agent,
      latest: latest
    }
  end

  private

  def responses
    ::CsatSurveyResponse.where(account_id: account.id, created_at: range, conversation_id: conversations.select(:id))
  end

  def surveys_sent
    @surveys_sent ||= ::Message.where(account_id: account.id, created_at: range, content_type: :input_csat,
                                      conversation_id: conversations.select(:id)).count
  end

  def by_agent
    counts = responses.group(:assigned_agent_id).count
    averages = responses.group(:assigned_agent_id).average(:rating)
    names = account.users.where(id: counts.keys).pluck(:id, :name).to_h
    counts.map { |id, count| { id: id, name: names[id], responses: count, average: averages[id]&.to_f&.round(2) } }
          .sort_by { |row| [-(row[:average] || 0), -row[:responses]] }
  end

  def latest
    responses.includes(:contact, :assigned_agent, :conversation).order(created_at: :desc).limit(LATEST).map do |response|
      { id: response.id, rating: response.rating, feedback: response.feedback_message, created_at: response.created_at,
        contact: response.contact&.name, agent: response.assigned_agent&.name, conversation_id: response.conversation&.display_id }
    end
  end
end
