// Opening hours parser for the demo strings ("Mon to Fri 9:00 to 16:00, Sat 9:00 to 13:00 (demo)", "24 hours"). Pure.
const DAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
export interface Span { days: number[]; open: number; close: number }
const mins = (s: string) => { const [h, m] = s.split(':').map(Number) as [number, number]; return h * 60 + m; };

export function parseHours(text: string): Span[] | 'always' | null {
  if (/24\s*hours/i.test(text)) return 'always';
  const spans: Span[] = [];
  for (const part of text.replace(/\(.*?\)/g, '').split(',')) {
    const m = /(Mon|Tue|Wed|Thu|Fri|Sat|Sun)(?:\s+to\s+(Mon|Tue|Wed|Thu|Fri|Sat|Sun))?\s+(\d{1,2}:\d{2})\s+to\s+(\d{1,2}:\d{2})/.exec(part);
    if (!m) continue;
    const a = DAYS.indexOf(m[1]!), b = m[2] ? DAYS.indexOf(m[2]) : a;
    const days: number[] = []; for (let d = a; ; d = (d + 1) % 7) { days.push(d); if (d === b) break; }
    spans.push({ days, open: mins(m[3]!), close: mins(m[4]!) });
  }
  return spans.length ? spans : null;
}
export interface OpenState { open: boolean; label: string; known: boolean }
/** `weekday` 0 = Sunday; `minute` minutes since midnight, Colombo time. */
export function openNow(text: string, weekday: number, minute: number): OpenState {
  const p = parseHours(text);
  if (p === 'always') return { open: true, known: true, label: 'Open 24 hours' };
  if (!p) return { open: false, known: false, label: 'Hours not known' };
  const hhmm = (n: number) => `${Math.floor(n / 60)}:${String(n % 60).padStart(2, '0')}`;
  const today = p.find((s) => s.days.includes(weekday));
  if (today && minute >= today.open && minute < today.close) return { open: true, known: true, label: `Open until ${hhmm(today.close)}` };
  if (today && minute < today.open) return { open: false, known: true, label: `Closed, opens ${hhmm(today.open)}` };
  for (let i = 1; i <= 7; i++) { const d = (weekday + i) % 7; const s = p.find((x) => x.days.includes(d)); if (s) return { open: false, known: true, label: `Closed, opens ${i === 1 ? 'tomorrow' : DAYS[d]} ${hhmm(s.open)}` }; }
  return { open: false, known: true, label: 'Closed' };
}
