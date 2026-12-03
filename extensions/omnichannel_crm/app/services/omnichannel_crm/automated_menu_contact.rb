# Contacts that are robots answering with a numbered menu ("1 - Suporte,
# 2 - Financeiro... digite o número"), like the TOTVS support number. They
# read the agent's name label above a reply as part of the answer and reply
# "opção inválida", so replies to them go without it (see AgentSignature).
#
# A contact is taken as such once one of its recent messages looks like a
# menu; it is saved on the contact (`automated_menu`) so later replies, even
# before the next menu arrives, also go without the name. Setting the
# attribute to false on the contact turns this off for it.
module OmnichannelCrm::AutomatedMenuContact
  ATTRIBUTE = 'automated_menu'.freeze
  RECENT_MESSAGES = 10
  # "1 - Suporte", "2) Financeiro", "*3.* Vendas", "4️⃣ Outros"
  MENU_LINE = /^\s*[*_]*\d{1,2}[*_]*\s*(?:[-–—.):]|️?⃣)/
  MENU_HINT = /digit|escolh|selecion|op[cç][aãoõ]|menu|informe o n[uú]mero/i
  # A bare option answer ("1", "02") never needs the name either.
  OPTION_ANSWER = /\A\s*\d{1,3}\s*\z/

  module_function

  def unsigned?(message, text)
    return true if text.to_s.match?(OPTION_ANSWER)

    contact = message.conversation&.contact
    return false unless contact

    flag = contact.additional_attributes.to_h[ATTRIBUTE]
    return flag if [true, false].include?(flag)

    recent_menu?(message.conversation).tap { |menu| remember(contact) if menu }
  rescue StandardError => e
    Rails.logger.warn("Automated menu check for message #{message.id} failed: #{e.message}")
    false
  end

  def menu?(text)
    text = text.to_s
    text.scan(MENU_LINE).size >= 2 && text.match?(MENU_HINT)
  end

  def recent_menu?(conversation)
    conversation.messages.incoming.order(created_at: :desc).limit(RECENT_MESSAGES).pluck(:content).any? { |text| menu?(text) }
  end

  def remember(contact)
    contact.update!(additional_attributes: contact.additional_attributes.to_h.merge(ATTRIBUTE => true))
  end
end
