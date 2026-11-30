# Where a WPPConnect login is after the QR code was scanned.
#
# WPPConnect keeps reporting the session as QRCODE (with the old code) until
# WhatsApp finishes syncing the phone, which takes minutes on busy numbers, so
# the QR window kept waiting as if nobody had scanned. Its `status-find`
# webhook does tell each step (qrReadSuccess, isLogged, inChat, ...): the last
# one is kept here for a while and read by ConnectionsService.session_state.
module OmnichannelCrm::WppconnectLoginProgress
  TTL = 15.minutes.to_i
  # Scanned, WhatsApp is syncing the phone.
  SYNCING = %w[qrreadsuccess islogged inchat].freeze
  # The phone did not finish syncing in time and WPPConnect closed the page.
  SYNC_FAILED = %w[phonenotconnected qrreadfail qrreaderror].freeze

  module_function

  def record(session_id, status)
    return if session_id.blank? || status.blank?

    Redis::Alfred.setex(key(session_id), status.to_s.downcase, TTL)
  end

  def clear(session_id)
    Redis::Alfred.delete(key(session_id)) if session_id.present?
  end

  def last(session_id)
    session_id.present? ? Redis::Alfred.get(key(session_id)) : nil
  rescue StandardError
    nil
  end

  # The state to show for a session the bridge reports as `status`.
  def adjust(session_id, state)
    progress = last(session_id)
    return state if progress.blank?
    # Done: a later sign-out must show its new QR code again.
    return state.tap { clear(session_id) } if state[:status] == 'connected'

    if SYNCING.include?(progress) && %w[needs_qr connecting].include?(state[:status])
      { status: 'connecting', qr: nil, stage: 'syncing' }
    elsif SYNC_FAILED.include?(progress) && state[:status] != 'needs_qr'
      state.merge(stage: 'sync_failed')
    else
      state
    end
  end

  def key(session_id)
    "omnichannel_crm:wppconnect_login:#{session_id}"
  end
end
