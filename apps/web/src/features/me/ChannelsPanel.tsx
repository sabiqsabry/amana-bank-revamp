import { SectionHeader, Switch } from '../../design';
import { useT, type StringKey } from '../../i18n';
import { Note } from './parts';
import { useMePrefs, type ChannelCategory } from './logic/store';
import s from './Me.module.css';

const CATS: { id: ChannelCategory; label: StringKey; hint: StringKey }[] = [
  { id: 'security', label: 'nt.kind.security', hint: 'ch.hint.security' }, { id: 'payment', label: 'nt.kind.payment', hint: 'ch.hint.payment' },
  { id: 'financing', label: 'nt.kind.financing', hint: 'ch.hint.financing' }, { id: 'profit', label: 'nt.kind.profit', hint: 'ch.hint.profit' }, { id: 'reminder', label: 'nt.kind.reminder', hint: 'ch.hint.reminder' },
];
const CH = ['push', 'sms', 'email'] as const;

export function ChannelsPanel() {
  const t = useT();
  const [p, set] = useMePrefs();
  const toggle = (c: ChannelCategory, ch: (typeof CH)[number], v: boolean) => set({ channels: { ...p.channels, [c]: { ...p.channels[c], [ch]: v } } });
  return (
    <div className={s.stack}>
      <SectionHeader title={t('ch.title')} note={t('ch.lead')} />
      <div className={s.tableWrap}>
        <table className={s.matrix}>
          <caption className="sr-only">{t('ch.title')}</caption>
          <thead><tr><th scope="col">{t('ch.category')}</th>{CH.map((c) => <th key={c} scope="col">{t(`ch.${c}` as StringKey)}</th>)}</tr></thead>
          <tbody>
            {CATS.map((c) => (
              <tr key={c.id}>
                <th scope="row" style={{ fontWeight: 500 }}>{t(c.label)}<br /><span className="muted" style={{ fontWeight: 400, fontSize: 'var(--fs-caption)' }}>{t(c.hint)}</span></th>
                {CH.map((ch) => {
                  const locked = c.id === 'security' && ch !== 'email';
                  return (
                    <td key={ch}>
                      <label className={s.checkLabel}>
                        <input type="checkbox" className={s.check} checked={p.channels[c.id][ch]} disabled={locked} onChange={(e) => toggle(c.id, ch, e.target.checked)} />
                        <span className="sr-only">{t(c.label)}, {t(`ch.${ch}` as StringKey)}{locked ? `, ${t('ch.locked')}` : ''}</span>
                      </label>
                    </td>
                  );
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <Note title={t('ch.lockedTitle')}>{t('ch.lockedBody')}</Note>
      <Switch label={t('ch.signInAlerts')} hint={t('ch.signInAlertsHint')} checked={p.signInAlerts} onChange={(signInAlerts) => set({ signInAlerts })} />
      <p className={s.fine}>{t('ch.simulated')}</p>
    </div>
  );
}
