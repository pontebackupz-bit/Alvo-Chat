# "Encaminhar": a copy of a message (text, files, location, contact, poll or
# list) sent by the agent to other conversations. It goes out as a new
# message from the number, without the agent's name, and the panel marks it
# as forwarded.
module OmnichannelCrm::MessageForward
  MAX_TARGETS = 10
  COPIED_ATTRIBUTES = %w[whatsapp_poll whatsapp_list].freeze
  COPIED_CONTENT_TYPES = %w[text sticker].freeze

  class Invalid < StandardError; end

  module_function

  def perform(message, conversations, user)
    raise Invalid, 'Escolha pelo menos uma conversa.' if conversations.empty?
    raise Invalid, "Encaminhe para no máximo #{MAX_TARGETS} conversas por vez." if conversations.size > MAX_TARGETS
    raise Invalid, 'Esta mensagem não pode ser encaminhada.' unless forwardable?(message)

    conversations.map { |conversation| copy(message, conversation, user) }
  end

  def forwardable?(message)
    !message.private? && !message.activity? && (message.content.present? || message.attachments.any?)
  end

  def copy(message, conversation, user)
    forwarded = conversation.messages.new(
      account_id: conversation.account_id, inbox_id: conversation.inbox_id, message_type: :outgoing, sender: user,
      content: message.content, content_type: COPIED_CONTENT_TYPES.include?(message.content_type) ? message.content_type : 'text',
      content_attributes: message.content_attributes.to_h.slice(*COPIED_ATTRIBUTES).merge('forwarded' => true)
    )
    message.attachments.each { |attachment| copy_attachment(attachment, forwarded) }
    forwarded.save!
    forwarded
  end

  def copy_attachment(attachment, forwarded)
    copied = forwarded.attachments.new(
      account_id: forwarded.account_id, file_type: attachment.file_type, external_url: attachment.external_url,
      coordinates_lat: attachment.coordinates_lat, coordinates_long: attachment.coordinates_long,
      fallback_title: attachment.fallback_title, extension: attachment.extension, meta: attachment.meta
    )
    copied.file.attach(attachment.file.blob) if attachment.file.attached?
  end
end
