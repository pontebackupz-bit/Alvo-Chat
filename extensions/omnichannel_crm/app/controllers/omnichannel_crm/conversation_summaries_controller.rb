# Details for the printed conversation that the panel does not load: the
# chatbot flow that attended it, its sector and the account name.
class OmnichannelCrm::ConversationSummariesController < OmnichannelCrm::ApplicationController
  def show
    conversation = current_account.conversations.find_by!(display_id: params[:conversation_id])
    context = { user: current_user, account: current_account, account_user: Current.account_user }
    return head :forbidden unless ConversationPolicy.new(context, conversation).show?

    run = OmnichannelCrm::WorkflowRun.where(conversation_id: conversation.id).includes(:workflow).order(:created_at).last
    render json: { flow: run&.workflow&.name, team: conversation.team&.name, account: current_account.name }
  end
end
