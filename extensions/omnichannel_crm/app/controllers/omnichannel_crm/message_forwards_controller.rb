# Agent forwarding a message to other conversations they can see.
class OmnichannelCrm::MessageForwardsController < OmnichannelCrm::ApplicationController
  def create
    message = visible_conversation(params[:conversation_id]).messages.find(params[:message_id])
    targets = Array(params[:conversation_ids]).uniq.first(OmnichannelCrm::MessageForward::MAX_TARGETS + 1)
                                              .map { |display_id| visible_conversation(display_id) }
    forwarded = OmnichannelCrm::MessageForward.perform(message, targets, current_user)
    render json: { forwarded: forwarded.map { |copy| { id: copy.id, conversation_id: copy.conversation.display_id } } }
  rescue OmnichannelCrm::MessageForward::Invalid => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  private

  def visible_conversation(display_id)
    conversation = current_account.conversations.find_by!(display_id: display_id)
    context = { user: current_user, account: current_account, account_user: Current.account_user }
    raise Pundit::NotAuthorizedError unless ConversationPolicy.new(context, conversation).show?

    conversation
  end
end
