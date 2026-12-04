// Formatting shared by the Análise sections.

// Categorical series colors, always in this order (validated palette).
export const SERIES = [
  '#3987e5',
  '#d95926',
  '#199e70',
  '#c98500',
  '#d55181',
  '#0ca30c',
];

export const number = value =>
  Number(value || 0).toLocaleString('pt-BR', { maximumFractionDigits: 1 });

export const percent = value =>
  value === null || value === undefined
    ? '—'
    : `${Number(value).toLocaleString('pt-BR', { maximumFractionDigits: 1 })}%`;

// Seconds as hh:mm:ss, or "2 dias 03:10" past a day.
export const duration = seconds => {
  if (seconds === null || seconds === undefined) return '—';
  const total = Math.max(0, Math.round(seconds));
  const days = Math.floor(total / 86400);
  const rest = total % 86400;
  const clock = [
    Math.floor(rest / 3600),
    Math.floor((rest % 3600) / 60),
    rest % 60,
  ]
    .map(part => String(part).padStart(2, '0'))
    .join(':');
  if (!days) return clock;
  return `${days} ${days === 1 ? 'dia' : 'dias'} ${clock.slice(0, 5)}`;
};

// Sector names are stored in lower case ("vendas - internas i df").
export const titleCase = text =>
  String(text || '').replace(
    /(^|[\s\-/(])(\p{L})/gu,
    (match, before, letter) => `${before}${letter.toUpperCase()}`
  );

export const shortDate = iso => {
  const [year, month, day] = String(iso).split('-');
  return year && month && day ? `${day}/${month}/${year.slice(2)}` : iso;
};

export const toIsoDate = date => {
  const pad = value => String(value).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
};
