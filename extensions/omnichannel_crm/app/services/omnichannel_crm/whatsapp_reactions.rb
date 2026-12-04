# Emoji reactions on WhatsApp messages, kept in the message's
# `content_attributes['reactions']` so the panel shows them below the bubble:
#
#   [{ 'key' => '5561...@c.us', 'emoji' => '👍', 'name' => 'Pablo', 'from' => 'contact', 'at' => ... }]
#
# WhatsApp allows one reaction per person: a new one replaces the previous and
# an empty emoji removes it. Every agent reacts as the connected number, so the
# agents' reaction is a single one (key `me`), named after the last agent.
module OmnichannelCrm::WhatsappReactions
  ATTRIBUTE = 'reactions'.freeze
  OWN_KEY = 'me'.freeze
  MAX_EMOJI_LENGTH = 16

  class Invalid < StandardError; end

  module_function

  def record(message, key:, emoji:, name: nil, from: 'contact')
    others = list(message).reject { |reaction| reaction['key'] == key.to_s }
    emoji = emoji.to_s.strip
    reactions = emoji.present? ? others + [{ 'key' => key.to_s, 'emoji' => emoji, 'name' => name.to_s, 'from' => from, 'at' => Time.current.iso8601 }] : others
    message.update!(content_attributes: message.content_attributes.to_h.merge(ATTRIBUTE => reactions))
  end

  # Reaction chosen by an agent in the panel; an empty emoji takes it back.
  def react(message, emoji:, user:)
    emoji = emoji.to_s.strip
    raise Invalid, 'Reação inválida.' if emoji.length > MAX_EMOJI_LENGTH || emoji.match?(/[[:alnum:]]/)
    raise Invalid, 'Esta mensagem ainda não chegou ao WhatsApp.' if message.source_id.blank?

    inbox = message.inbox
    raise Invalid, 'Reações só funcionam em números conectados pelo WPPConnect.' unless provider(inbox) == 'wppconnect'

    session_id = inbox.channel.additional_attributes.to_h['session_id']
    OmnichannelCrm::WppconnectBridgeClient.new.react_message(session_id, message.source_id, emoji)
    record(message, key: OWN_KEY, emoji: emoji, name: user.available_name, from: 'agent')
  end

  def list(message)
    Array(message.content_attributes.to_h[ATTRIBUTE]).select { |reaction| reaction.is_a?(Hash) }
  end

  def provider(inbox)
    inbox.channel.try(:additional_attributes).to_h['provider']
  end
end
