# Agent reacting with an emoji to a WhatsApp message from the panel.
class OmnichannelCrm::MessageReactionsController < OmnichannelCrm::ApplicationController
  def create
    conversation = current_account.conversations.find_by!(display_id: params[:conversation_id])
    context = { user: current_user, account: current_account, account_user: Current.account_user }
    return head :forbidden unless ConversationPolicy.new(context, conversation).show?

    message = conversation.messages.find(params[:message_id])
    OmnichannelCrm::WhatsappReactions.react(message, emoji: params[:emoji], user: current_user)
    render json: { reactions: OmnichannelCrm::WhatsappReactions.list(message.reload) }
  rescue OmnichannelCrm::WhatsappReactions::Invalid => e
    render json: { error: e.message }, status: :unprocessable_entity
  rescue StandardError => e
    raise if e.is_a?(ActiveRecord::RecordNotFound)

    Rails.logger.warn("Reaction on message #{params[:message_id]} failed: #{e.message}")
    render json: { error: 'Não foi possível enviar a reação ao WhatsApp.' }, status: :bad_gateway
  end
end
