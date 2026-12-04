// Printable page of a conversation, like the WhatsApp-style PDF of EZ.Chat:
// header with the contact and the attendance data, date separators, bubbles
// left (contact) and right (flow, agents and phone) over the chat wallpaper,
// images inline and numbered pages. Opened in a new window and printed
// (or saved as PDF) from there.

const INCOMING = 0;
const OUTGOING = 1;
const ACTIVITY = 2;

const escapeHtml = text =>
  String(text ?? '').replace(
    /[&<>"']/g,
    char =>
      ({
        '&': '&amp;',
        '<': '&lt;',
        '>': '&gt;',
        '"': '&quot;',
        "'": '&#39;',
      })[char]
  );

// WhatsApp formatting (*bold*, _italic_, ~strike~, ```mono```) on escaped text.
const formatText = text =>
  escapeHtml(text)
    .replace(/```([\s\S]+?)```/g, '<code>$1</code>')
    .replace(/(^|[\s(])\*([^*\n]+)\*(?=[\s).,!?:;]|$)/g, '$1<b>$2</b>')
    .replace(/(^|[\s(])_([^_\n]+)_(?=[\s).,!?:;]|$)/g, '$1<i>$2</i>')
    .replace(/(^|[\s(])~([^~\n]+)~(?=[\s).,!?:;]|$)/g, '$1<s>$2</s>')
    .replace(/\n/g, '<br>');

const initials = name =>
  String(name || '?')
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map(part => part[0])
    .join('')
    .toUpperCase();

const fileName = file =>
  decodeURIComponent(
    (file.data_url || '').split('/').pop()?.split('?')[0] || ''
  ) || file.file_type;

const STYLE = `
  @page { size: A4; margin: 10mm 8mm 14mm; @bottom-right { content: "Página " counter(page); font: 10px system-ui, sans-serif; color: #9ca3af; } }
  * { box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
  body { margin: 0; font: 13px/1.5 "Segoe UI", system-ui, -apple-system, Roboto, sans-serif; color: #1f2937;
    background: #efeae2 url("{{WALLPAPER}}") repeat; background-size: 416px; }
  .wrap { padding: 12px; }
  .card { background: #fff; border: 1px solid #e5e7eb; border-radius: 14px; padding: 14px 18px; margin-bottom: 10px; }
  .head { display: grid; grid-template-columns: 1fr auto 1fr; align-items: center; gap: 12px; }
  .who { display: flex; align-items: center; gap: 12px; min-width: 0; }
  .avatar { position: relative; width: 46px; height: 46px; border-radius: 50%; background: #c084fc; color: #fff;
    display: grid; place-items: center; font-weight: 700; font-size: 16px; flex-shrink: 0; overflow: visible; }
  .avatar img { position: absolute; inset: 0; width: 46px; height: 46px; border-radius: 50%; object-fit: cover; }
  .badge { position: absolute; right: -4px; bottom: -4px; width: 20px; height: 20px; border-radius: 50%; background: #22c55e;
    border: 2px solid #fff; display: grid; place-items: center; }
  .name { font-weight: 700; font-size: 16px; color: #111827; }
  .phone { color: #6b7280; font-size: 12px; }
  .brand { display: flex; align-items: center; gap: 8px; font-weight: 700; font-size: 18px; color: #111827; }
  .brand img { height: 28px; }
  .printed { text-align: right; color: #4b5563; font-size: 11px; line-height: 1.6; }
  .chips { display: flex; flex-wrap: wrap; justify-content: center; gap: 6px; margin-top: 12px; }
  .chip { border: 1px solid #d1d5db; border-radius: 999px; padding: 3px 10px; font-size: 12px; background: #fafafa; }
  .chip b { color: #111827; }
  .day { text-align: center; margin: 14px 0 8px; }
  .day span { background: #fff; border-radius: 8px; padding: 3px 12px; font-size: 12px; color: #4b5563; box-shadow: 0 1px 1px rgba(0,0,0,.06); }
  .row { display: flex; margin: 4px 0; break-inside: avoid; page-break-inside: avoid; }
  .row.out { justify-content: flex-end; }
  .row.center { justify-content: center; }
  .bubble { max-width: 72%; border-radius: 12px; padding: 7px 10px 5px; box-shadow: 0 1px 1px rgba(0,0,0,.08); background: #fff; }
  .row.out .bubble { background: #e9e7fb; }
  .row.out.private .bubble { background: #fef3c7; }
  .row.center .bubble { background: rgba(255,255,255,.85); color: #6b7280; font-size: 11px; max-width: 80%; text-align: center; }
  .sender { font-size: 11px; font-weight: 700; color: #4b5563; margin-bottom: 2px; }
  .kind { font-size: 10px; font-weight: 700; letter-spacing: .04em; color: #6b7280; text-transform: uppercase; margin-bottom: 2px; }
  .text { word-wrap: break-word; }
  .text code { font-family: ui-monospace, Consolas, monospace; font-size: 12px; }
  .forwarded { font-size: 11px; font-style: italic; color: #6b7280; margin-bottom: 2px; }
  .quote { border-left: 3px solid #8b5cf6; background: rgba(0,0,0,.04); border-radius: 6px; padding: 4px 8px; margin-bottom: 4px; color: #4b5563; font-size: 12px; }
  .media img { display: block; max-width: 260px; max-height: 260px; border-radius: 8px; margin: 2px 0 4px; }
  .file { font-size: 12px; color: #374151; margin: 2px 0; }
  .file a { color: #2563eb; text-decoration: none; }
  .opts { margin: 4px 0 0; padding: 0; list-style: none; }
  .opts li { border: 1px solid #e5e7eb; background: rgba(255,255,255,.6); border-radius: 6px; padding: 2px 8px; margin: 3px 0; font-size: 12px; }
  .time { text-align: right; font-size: 10px; color: #6b7280; margin-top: 2px; white-space: nowrap; }
  .tick { margin-left: 4px; }
  .tick.read { color: #3b82f6; }
  .reactions { font-size: 12px; margin-top: 2px; }
  .empty { text-align: center; color: #6b7280; padding: 24px; }
`;

const WHATSAPP_ICON =
  '<svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M7.9 20A9 9 0 1 0 4 16.1L2 22Z"/></svg>';

export const buildConversationPrint = ({
  chat,
  inbox,
  summary,
  agentName,
  brand,
  locale,
  labels,
  origin,
}) => {
  const lang = (locale || 'pt-BR').replace('_', '-');
  const timeZone = Intl.DateTimeFormat().resolvedOptions().timeZone;
  const day = seconds =>
    new Intl.DateTimeFormat(lang, {
      day: '2-digit',
      month: '2-digit',
      year: '2-digit',
    }).format(new Date(seconds * 1000));
  const stamp = seconds =>
    new Intl.DateTimeFormat(lang, {
      day: '2-digit',
      month: '2-digit',
      year: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
    })
      .format(new Date(seconds * 1000))
      .replace(',', '');
  const now = new Intl.DateTimeFormat(lang, {
    dateStyle: 'short',
    timeStyle: 'medium',
  }).format(new Date());

  const contact = chat.meta?.sender || {};
  const contactName = contact.name || contact.phone_number || '';
  const byId = Object.fromEntries(
    (chat.messages || []).map(message => [message.id, message])
  );

  const senderLabel = message => {
    if (message.message_type === INCOMING) return '';
    const attributes = message.content_attributes || {};
    if (attributes.crm_workflow_run_id) return labels.flow;
    if (message.sender?.type === 'captain_assistant') return labels.bot;
    if (message.sender?.available_name || message.sender?.name)
      return message.sender.available_name || message.sender.name;
    if (attributes.external_echo) return labels.phone;
    return inbox?.name || '';
  };

  const kindLabel = message => {
    const content = message.content || '';
    if (/^📊/mu.test(content)) return labels.poll;
    if (/^📋/mu.test(content)) return labels.list;
    return '';
  };

  const attachmentHtml = file => {
    const type = file.file_type;
    if (type === 'image' && file.data_url)
      return `<div class="media"><img src="${escapeHtml(file.data_url)}" alt="${escapeHtml(fileName(file))}" onerror="this.replaceWith('🖼 ' + this.alt)"></div>`;
    if (type === 'location') {
      const lat = Number(file.coordinates_lat).toFixed(6);
      const lng = Number(file.coordinates_long).toFixed(6);
      const url = `https://www.google.com/maps/search/?api=1&query=${lat},${lng}`;
      return `<div class="file">📍 ${escapeHtml(file.fallback_title || `${lat}, ${lng}`)}<br><a href="${url}">${lat}, ${lng}</a></div>`;
    }
    if (type === 'contact')
      return `<div class="file">👤 ${escapeHtml(file.meta?.firstName || '')} ${escapeHtml(file.fallback_title || '')}</div>`;
    const icon = { audio: '🎤', video: '🎬' }[type] || '📎';
    return `<div class="file">${icon} <a href="${escapeHtml(file.data_url || '#')}">${escapeHtml(fileName(file))}</a></div>`;
  };

  const tick = message => {
    if (message.message_type !== OUTGOING || message.private) return '';
    if (message.status === 'read') return '<span class="tick read">✓✓</span>';
    if (message.status === 'delivered') return '<span class="tick">✓✓</span>';
    if (message.status === 'failed') return '<span class="tick">⚠</span>';
    return '<span class="tick">✓</span>';
  };

  let lastDay = '';
  const rows = (chat.messages || [])
    .filter(message =>
      [INCOMING, OUTGOING, ACTIVITY].includes(message.message_type)
    )
    .map(message => {
      const currentDay = day(message.created_at);
      const separator =
        currentDay !== lastDay
          ? `<div class="day"><span>${currentDay}</span></div>`
          : '';
      lastDay = currentDay;
      if (message.message_type === ACTIVITY) {
        return `${separator}<div class="row center"><div class="bubble">${escapeHtml(message.content)} · ${stamp(message.created_at)}</div></div>`;
      }
      const attributes = message.content_attributes || {};
      const side = message.message_type === OUTGOING ? 'out' : 'in';
      const sender = message.private
        ? `${labels.note} · ${senderLabel(message)}`
        : senderLabel(message);
      const reply = attributes.in_reply_to && byId[attributes.in_reply_to];
      const reactions = (attributes.reactions || [])
        .map(reaction => reaction.emoji)
        .join(' ');
      const kind = kindLabel(message);
      const deleted = attributes.deleted;
      return `${separator}<div class="row ${side}${message.private ? ' private' : ''}"><div class="bubble">
        ${sender ? `<div class="sender">${escapeHtml(sender)}</div>` : ''}
        ${attributes.forwarded ? `<div class="forwarded">↪ ${escapeHtml(labels.forwarded)}</div>` : ''}
        ${kind ? `<div class="kind">${escapeHtml(kind)}</div>` : ''}
        ${reply ? `<div class="quote">${escapeHtml((reply.content || labels.attachment).slice(0, 160))}</div>` : ''}
        ${deleted ? `<div class="text"><i>${escapeHtml(labels.deleted)}</i></div>` : ''}
        ${!deleted ? (message.attachments || []).map(attachmentHtml).join('') : ''}
        ${!deleted && message.content ? `<div class="text">${formatText(message.content)}</div>` : ''}
        ${reactions ? `<div class="reactions">${escapeHtml(reactions)}</div>` : ''}
        <div class="time">${stamp(message.created_at)}${tick(message)}</div>
      </div></div>`;
    })
    .join('');

  const chips = [
    [labels.protocol, chat.id],
    [labels.organization, summary.account],
    [labels.channel, inbox?.name],
    [labels.team, summary.team],
    [labels.flow, summary.flow],
    [labels.assignee, chat.meta?.assignee?.name],
  ]
    .filter(([, value]) => value)
    .map(
      ([label, value]) =>
        `<span class="chip"><b>${escapeHtml(label)}:</b> ${escapeHtml(value)}</span>`
    )
    .join('');

  // Initials under the picture, shown when there is none or it fails to load.
  const avatar = `${escapeHtml(initials(contactName))}${
    contact.thumbnail
      ? `<img src="${escapeHtml(contact.thumbnail)}" alt="" onerror="this.remove()">`
      : ''
  }`;
  const brandHtml = brand.logo
    ? `<img src="${escapeHtml(brand.logo)}" alt=""><span>${escapeHtml(brand.name)}</span>`
    : escapeHtml(brand.name);

  return `<!doctype html><html lang="${lang}"><head><meta charset="utf-8">
    <title>${escapeHtml(labels.fileName)}-${chat.id}</title>
    <style>${STYLE.replace('{{WALLPAPER}}', `${origin}/wallpapers/chat-doodle-light.svg`)}</style></head>
    <body><div class="wrap">
      <div class="card">
        <div class="head">
          <div class="who">
            <div class="avatar">${avatar}<span class="badge">${WHATSAPP_ICON}</span></div>
            <div><div class="name">${escapeHtml(contactName)}</div><div class="phone">${escapeHtml(contact.phone_number || contact.email || '')}</div></div>
          </div>
          <div class="brand">${brandHtml}</div>
          <div class="printed">${escapeHtml(agentName)}<br>${escapeHtml(now)}<br>${escapeHtml(labels.timeZone)} ${escapeHtml(timeZone)}</div>
        </div>
        <div class="chips">${chips}</div>
      </div>
      ${rows || `<div class="empty">${escapeHtml(labels.empty)}</div>`}
    </div>
    <script>
      const images = [...document.images];
      Promise.all(images.map(img => img.complete ? null : new Promise(done => { img.onload = img.onerror = done; })))
        .then(() => setTimeout(() => window.print(), 150));
    </script>
    </body></html>`;
};
