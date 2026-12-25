// Self-service device management. Fixes the audit finding that a lost or replaced phone locks people out until they visit a branch:
// any signed-in device can rename or remove any other device, no call needed.
import { useState } from 'react';
import { Globe, KeyRound, Smartphone } from 'lucide-react';
import { Button, Dialog, Field, Input, LinkButton, PageHeader, SectionHeader, Switch, useToast } from '../../design';
import { useQuery } from '../../data/query';
import { useRepo } from '../../data/context';
import { describeError } from '../../data/errors';
import { paths } from '../../app/routes';
import { formatDateTime, formatDate } from '../../domain/dates';
import type { Device } from '../../domain/models';
import { useI18n } from '../../i18n';
import { Async, Note } from './parts';
import s from './Me.module.css';

export default function DevicesPage() {
  const { t, lang } = useI18n();
  const repo = useRepo();
  const toast = useToast();
  const q = useQuery(['devices'], (r) => r.listDevices());
  const [renaming, setRenaming] = useState<Device | null>(null);
  const [name, setName] = useState('');
  const [nameErr, setNameErr] = useState<string | null>(null);
  const [removing, setRemoving] = useState<Device | null>(null);
  const [busy, setBusy] = useState(false);

  const doRename = async () => {
    if (!renaming) return;
    if (name.trim().length < 1 || name.trim().length > 40) { setNameErr(t('dev.nameErr')); return; }
    setBusy(true);
    try { await repo.renameDevice(renaming.id, name); toast.push({ title: t('dev.renamed'), tone: 'success' }); setRenaming(null); }
    catch (e) { setNameErr(describeError(e).detail); } finally { setBusy(false); }
  };
  const doRemove = async () => {
    if (!removing) return;
    setBusy(true);
    try { await repo.revokeDevice(removing.id); toast.push({ title: t('dev.removedToast', { name: removing.name }), body: t('dev.removedBody'), tone: 'success' }); setRemoving(null); }
    catch (e) { toast.push({ title: t('dev.removeFailed'), body: describeError(e).detail, tone: 'error' }); } finally { setBusy(false); }
  };
  const trust = async (d: Device, v: boolean) => { try { await repo.setDeviceTrusted(d.id, v); } catch (e) { toast.push({ title: describeError(e).title, tone: 'error' }); } };

  return (
    <div>
      <PageHeader title={t('dev.title')} lead={t('dev.lead')} actions={<LinkButton to={paths.me.fraud()} variant="secondary">{t('dev.lost')}</LinkButton>} />
      <Async q={q}>{(all) => {
        const active = all.filter((d) => !d.revokedOn); const gone = all.filter((d) => d.revokedOn);
        return (
          <div className={s.stack}>
            <Note title={t('dev.replaceTitle')}>{t('dev.replaceBody')}</Note>
            <div className={s.section}>
              <SectionHeader title={t('dev.active')} note={t('dev.activeNote', { n: active.length })} />
              <ul className={s.plain} aria-label={t('dev.active')}>
                {active.map((d) => {
                  const Icon = d.kind === 'browser' ? Globe : Smartphone;
                  return (
                    <li key={d.id} className={s.item} data-testid="device">
                      <div className={s.itemHead}>
                        <span className={s.itemIcon}><Icon size={22} aria-hidden /></span>
                        <div className={s.itemBody}>
                          <p className={s.itemTitle}>{d.name}</p>
                          <p className={s.itemMeta}>
                            {d.current && <span className={`${s.tag} ${s.tagGood}`}>{t('dev.thisDevice')}</span>}
                            {d.biometric && <span className={s.tag}><KeyRound size={12} aria-hidden />{t('dev.biometric')}</span>}
                            <span>{t('dev.lastActive', { when: formatDateTime(d.lastActiveAt, lang) })}</span>
                            <span>{d.location}</span>
                            <span>{t('dev.added', { when: formatDate(d.addedOn, lang) })}</span>
                          </p>
                        </div>
                      </div>
                      <div className={s.itemActions}>
                        <Button size="sm" onClick={() => { setRenaming(d); setName(d.name); setNameErr(null); }}>{t('dev.rename')}<span className="sr-only">: {d.name}</span></Button>
                        {d.current ? <span className={s.fine} style={{ alignSelf: 'center' }}>{t('dev.currentNote')}</span>
                          : <Button size="sm" variant="destructive" onClick={() => setRemoving(d)}>{t('dev.remove')}<span className="sr-only">: {d.name}</span></Button>}
                      </div>
                      <div style={{ marginInlineStart: 'calc(2.25rem + var(--s-md))', maxWidth: '28rem' }}>
                        <Switch label={t('dev.trusted')} hint={t('dev.trustedHint')} checked={d.trusted} disabled={d.current} onChange={(v) => void trust(d, v)} />
                      </div>
                    </li>
                  );
                })}
              </ul>
            </div>
            {gone.length > 0 && (
              <div className={s.section}>
                <SectionHeader title={t('dev.removed')} />
                <ul className={s.plain}>{gone.map((d) => <li key={d.id} className={s.item}><p className={s.itemTitle}>{d.name}</p><p className={s.itemMeta}><span className={`${s.tag} ${s.tagWarn}`}>{t('dev.removedTag', { when: formatDate(d.revokedOn!, lang) })}</span><span>{d.location}</span></p></li>)}</ul>
              </div>
            )}
          </div>
        );
      }}</Async>

      <Dialog open={!!renaming} onClose={() => setRenaming(null)} title={t('dev.renameTitle')} actions={<><Button variant="secondary" onClick={() => setRenaming(null)}>{t('common.cancel')}</Button><Button variant="primary" loading={busy} onClick={() => void doRename()}>{t('common.save')}</Button></>}>
        <form onSubmit={(e) => { e.preventDefault(); void doRename(); }}>
          <Field label={t('dev.nameLabel')} hint={t('dev.nameHint')} error={nameErr}><Input value={name} maxLength={40} autoComplete="off" onChange={(e) => { setName(e.target.value); setNameErr(null); }} /></Field>
        </form>
      </Dialog>
      <Dialog open={!!removing} alert onClose={() => setRemoving(null)} title={t('dev.removeTitle', { name: removing?.name ?? '' })} description={t('dev.removeBody')}
        actions={<><Button variant="secondary" onClick={() => setRemoving(null)}>{t('common.cancel')}</Button><Button variant="destructive" loading={busy} onClick={() => void doRemove()}>{t('dev.removeConfirm')}</Button></>}>
        <p className={s.fine}>{t('dev.removeFine')}</p>
      </Dialog>
    </div>
  );
}
