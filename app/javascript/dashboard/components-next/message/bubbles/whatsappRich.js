// WhatsApp polls and option lists are stored as text ("📊 *Pergunta*",
// "▫️ opção", "[Botão]"), with the structured data in content attributes
// when AlvoChat sent them. These read either form for the poll/list cards.
const POLL_HEAD = /^📊\s*\*(.+)\*\s*$/u;
const LIST_HEAD = /^📋\s*(.*)$/u;
const OPTION = /^▫️?\s*(.+)$/u;
const BUTTON = /^\[(.+)\]$/;

const lines = content => (content || '').split('\n').map(line => line.trim());

export const parsePoll = (content, contentAttributes = {}) => {
  const poll = contentAttributes?.whatsappPoll;
  if (poll?.name) {
    return {
      name: poll.name,
      options: poll.options || [],
      multiple: Number(poll.selectableCount) !== 1,
    };
  }
  const all = lines(content);
  const start = all.findIndex(line => POLL_HEAD.test(line));
  if (start === -1) return null;
  const options = all
    .slice(start + 1)
    .map(line => line.match(OPTION)?.[1])
    .filter(Boolean);
  if (!options.length) return null;
  return {
    author: all.slice(0, start).join(' ').replace(/[*:]/g, '').trim(),
    name: all[start].match(POLL_HEAD)[1],
    options,
    multiple: null,
  };
};

export const parseList = (content, contentAttributes = {}) => {
  const list = contentAttributes?.whatsappList;
  if (list?.description) {
    return {
      text: list.description,
      button: list.buttonText,
      sections: list.sections || [],
    };
  }
  const all = lines(content);
  const start = all.findIndex(line => LIST_HEAD.test(line));
  if (start === -1) return null;
  const text = [all[start].match(LIST_HEAD)[1]];
  const rows = [];
  let button = '';
  all.slice(start + 1).forEach(line => {
    const option = line.match(OPTION)?.[1];
    const label = line.match(BUTTON)?.[1];
    if (option) rows.push({ title: option });
    else if (label) button = label;
    else if (!rows.length) text.push(line);
  });
  return {
    author: all.slice(0, start).join(' ').replace(/[*:]/g, '').trim(),
    text: text.join('\n').trim(),
    button,
    sections: rows.length ? [{ title: '', rows }] : [],
  };
};
