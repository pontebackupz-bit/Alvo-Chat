# Prepended on Notification::PushNotificationService: browser pushes carry
# the message text ("Fulano: oi, tudo bem?") under the title, as the mobile
# app pushes already do, so a phone with AlvoChat on the home screen shows
# what arrived without opening it.
module OmnichannelCrm::PushMessageBody
  MAX_LENGTH = 180

  private

  def push_message
    @push_message ||= super.merge(body: push_body)
  end

  def push_body
    # Messages without a sender (sent from the phone) come as ": text".
    notification.push_message_body.to_s.squish.delete_prefix(':').strip.truncate(MAX_LENGTH)
  rescue StandardError => e
    Rails.logger.warn("Push body for notification #{notification.id} failed: #{e.message}")
    ''
  end
end
