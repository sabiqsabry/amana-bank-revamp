// Payees: list with search, detail, add, edit, delete with undo, and a place to check a pasted account number.
import { useId, useMemo, useState, type FormEvent } from 'react';
import { Pencil, Plus, Send, Star, Trash2, UserRound } from 'lucide-react';
import { Button, Dialog, EmptyState, ErrorState, Field, Input, LinkButton, ListRow, ListRows, LoadingRegion, PageHeader, SectionHeader, SkeletonRows, Select, Workspace, useMediaQuery, useToast, BP } from '../../design';
import { useRepo } from '../../data/context';
import { describeError, isRepoError } from '../../data/errors';
import { useQuery } from '../../data/query';
import { issueText, useT } from '../../i18n';
import { paths } from '../../app/routes';
import { formatDate } from '../../domain/dates';
import type { Payee } from '../../domain/models';
import { checkAccountNumber, initialsOf } from '../../domain/pay';
import { maskAccount } from '../../domain/rules';
import { NameCheckLine, PayeeForm, Row, emptyPayeeForm, usePayees, validatePayeeForm, type PayeeFormErrors, type PayeeFormValue } from './PayParts';
import { checkRecipientName } from '../../domain/pay';
import s from './pay.module.css';

type Mode = 'view' | 'add' | 'edit';
const toForm = (p: Payee): PayeeFormValue => ({ name: p.name, nickname: p.nickname, bankName: p.bankName, branch: p.branch, accountNumber: p.accountNumber, favourite: p.favourite });

export default function PayeesPage() {
  const t = useT(); const repo = useRepo(); const toast = useToast();
  const payees = usePayees();
  const banks = useQuery(['banks'], (r) => r.listBanks(), { live: false });
  const [q, setQ] = useState('');
  const [sel, setSel] = useState<string | null>(null);
  const [mode, setMode] = useState<Mode>('view');
  const [form, setForm] = useState<PayeeFormValue>(emptyPayeeForm);
  const [errors, setErrors] = useState<PayeeFormErrors>({});
  const [saveError, setSaveError] = useState('');
  const [saving, setSaving] = useState(false);
  const [confirmDel, setConfirmDel] = useState<Payee | null>(null);
  const [delError, setDelError] = useState('');
  const [reveal, setReveal] = useState(false);
  const [dismissed, setDismissed] = useState(false);
  const narrow = useMediaQuery(BP.narrow);

  const list = useMemo(() => payees.data ?? [], [payees.data]);
  const needle = q.trim().toLowerCase();
  const shown = useMemo(() => list.filter((p) => !needle || [p.name, p.nickname, p.bankName, p.branch].join(' ').toLowerCase().includes(needle) || p.accountNumber.includes(needle.replace(/\s/g, ''))), [list, needle]);
  const effectiveSel = sel ?? (!narrow && mode === 'view' && !dismissed ? [...list].sort((a, b) => Number(b.favourite) - Number(a.favourite) || a.name.localeCompare(b.name))[0]?.id ?? null : null);
  const current = list.find((p) => p.id === effectiveSel) ?? null;

  if (payees.error) return <ErrorState error={payees.error} onRetry={() => void payees.refetch()} />;
  if (payees.isLoading || banks.isLoading) return <><PageHeader title={t('pay.pe.title')} /><LoadingRegion><SkeletonRows rows={6} cols={2} /></LoadingRegion></>;

  const openAdd = () => { setForm(emptyPayeeForm); setErrors({}); setSaveError(''); setSel(null); setMode('add'); };
  const openEdit = (p: Payee) => { setForm(toForm(p)); setErrors({}); setSaveError(''); setMode('edit'); };
  const back = () => { setSel(null); setDismissed(true); setMode('view'); };

  const save = async (e: FormEvent) => {
    e.preventDefault(); setSaveError('');
    const errs = validatePayeeForm(form, { needNickname: true }, t); setErrors(errs);
    if (Object.keys(errs).length) return;
    setSaving(true);
    try {
      const input = { name: form.name.trim(), nickname: form.nickname.trim(), bankName: form.bankName, branch: form.branch.trim(), accountNumber: checkAccountNumber(form.accountNumber).normalized, favourite: form.favourite };
      if (mode === 'add') { const p = await repo.createPayee(input); toast.push({ title: t('pay.pe.added', { name: p.nickname }), tone: 'success' }); setSel(p.id); }
      else if (current) { await repo.updatePayee(current.id, input); toast.push({ title: t('pay.pe.saved'), tone: 'success' }); }
      setMode('view');
    } catch (err) {
      if (isRepoError(err) && err.field && ['name', 'nickname', 'accountNumber', 'bankName'].includes(err.field)) setErrors({ [err.field]: err.message }); else setSaveError(describeError(err).detail);
    } finally { setSaving(false); }
  };

  const doDelete = async () => {
    if (!confirmDel) return; const p = confirmDel; setDelError('');
    try {
      await repo.deletePayee(p.id); setConfirmDel(null); setSel(null); setMode('view');
      toast.push({ title: t('pay.pe.deleted', { name: p.nickname }), tone: 'info', duration: 8000, action: { label: t('pay.pe.undo'), onClick: () => { void repo.createPayee({ name: p.name, nickname: p.nickname, bankName: p.bankName, branch: p.branch, accountNumber: p.accountNumber, favourite: p.favourite }).then(() => toast.push({ title: t('pay.pe.restored', { name: p.nickname }), tone: 'success' })).catch((e) => toast.push({ title: describeError(e).title, body: describeError(e).detail, tone: 'error' })); } } });
    } catch (e) { setDelError(describeError(e).detail); }
  };
  const toggleFav = async (p: Payee) => { try { await repo.updatePayee(p.id, { favourite: !p.favourite }); } catch (e) { toast.push({ title: describeError(e).detail, tone: 'error' }); } };

  const listPane = (
    <div className={s.peList}>
      <SectionHeader title={t('pay.pe.list')} note={t('pay.pe.count', { n: list.length })} action={<Button size="sm" variant="secondary" icon={<Plus size={16} aria-hidden />} onClick={openAdd}>{t('pay.pe.add')}</Button>} />
      <Field label={t('pay.pe.search')}><Input type="search" value={q} onChange={(e) => setQ(e.target.value)} autoComplete="off" /></Field>
      {list.length === 0 ? <EmptyState compact title={t('pay.pe.emptyTitle')} action={<Button variant="primary" onClick={openAdd}>{t('pay.pe.add')}</Button>}>{t('pay.pe.emptyBody')}</EmptyState>
        : shown.length === 0 ? <p className={s.noMatch} role="status">{t('pay.pe.noMatch', { q })}</p>
          : (
            <ListRows label={t('pay.pe.list')}>
              {shown.map((p) => (
                <ListRow key={p.id} selected={p.id === effectiveSel && mode !== 'add'} onClick={() => { setSel(p.id); setMode('view'); setReveal(false); }}
                  leading={<span className={s.avatar} aria-hidden>{initialsOf(p.name)}</span>}
                  title={<span className={s.choiceTitle}>{p.nickname}{p.favourite && <Star size={14} aria-label={t('pay.payee.favourite')} className={s.star} />}</span>}
                  subtitle={`${p.bankName} · ••••${p.accountNumber.slice(-4)}`} />
              ))}
            </ListRows>
          )}
    </div>
  );

  let detail;
  if (mode === 'add' || mode === 'edit') {
    detail = (
      <form className={s.block} onSubmit={(e) => void save(e)} noValidate aria-labelledby="pe-form">
        <h2 id="pe-form" className={s.blockTitle}>{mode === 'add' ? t('pay.pe.newTitle') : t('pay.pe.editTitle', { name: current?.nickname ?? '' })}</h2>
        <PayeeForm value={form} onChange={setForm} errors={errors} banks={banks.data ?? []} payees={list} withNickname withFavourite ignoreId={mode === 'edit' ? current?.id : undefined} />
        {saveError && <p role="alert" className={s.errLine}>{saveError}</p>}
        <div className={s.actions}><Button variant="quiet" onClick={() => setMode('view')}>{t('common.cancel')}</Button><Button type="submit" variant="primary" loading={saving}>{t('pay.pe.save')}</Button></div>
      </form>
    );
  } else if (current) {
    detail = (
      <article className={s.block} aria-labelledby="pe-name">
        <div className={s.peHead}>
          <span className={s.avatarLg} aria-hidden>{initialsOf(current.name)}</span>
          <div><h2 id="pe-name" className={s.blockTitle}>{current.nickname}</h2><p className={s.sub}>{current.name}</p></div>
          <Button variant="quiet" size="sm" aria-pressed={current.favourite} icon={<Star size={16} aria-hidden fill={current.favourite ? 'currentColor' : 'none'} />} onClick={() => void toggleFav(current)}>{t('pay.payee.favourite')}</Button>
        </div>
        <dl className={s.rows}>
          <Row label={t('pay.f.bank')}>{current.bankName}</Row>
          {current.branch && <Row label={t('pay.f.branch')}>{current.branch}</Row>}
          <Row label={t('pay.f.account')} action={<button type="button" className={s.linkBtn} onClick={() => setReveal((v) => !v)} aria-pressed={reveal}>{reveal ? t('pay.pe.hideNumber') : t('pay.pe.showNumber')}</button>}><span className="mono">{reveal ? checkAccountNumber(current.accountNumber).grouped : maskAccount(current.accountNumber)}</span></Row>
          <Row label={t('pay.pe.since', { date: '' }).trim()}>{formatDate(current.addedOn)}</Row>
        </dl>
        <div className={s.actions}>
          <LinkButton to={paths.pay.transfer({ payee: current.id })} variant="primary" icon={<Send size={16} aria-hidden />}>{t('pay.pe.send')}</LinkButton>
          <Button variant="secondary" icon={<Pencil size={16} aria-hidden />} onClick={() => openEdit(current)}>{t('pay.pe.edit')}</Button>
          <Button variant="quiet" icon={<Trash2 size={16} aria-hidden />} onClick={() => { setDelError(''); setConfirmDel(current); }}>{t('pay.pe.delete')}</Button>
        </div>
      </article>
    );
  } else {
    detail = <EmptyState title={t('pay.pe.title')} action={<Button variant="secondary" icon={<UserRound size={16} aria-hidden />} onClick={openAdd}>{t('pay.pe.add')}</Button>}>{t('pay.pe.select')}</EmptyState>;
  }

  return (
    <div className={s.pePage}>
      <PageHeader title={t('pay.pe.title')} lead={t('pay.pe.lead')} breadcrumb={[{ label: t('pay.title'), to: paths.pay.hub() }, { label: t('pay.pe.title') }]} />
      <Workspace list={listPane} detail={detail} context={<VerifyNumber payees={list} banks={banks.data ?? []} />} listLabel={t('pay.pe.list')} detailLabel={t('pay.pe.title')} contextTitle={t('pay.pe.verify')} contextButtonLabel={t('pay.pe.verify')}
        view={sel || mode !== 'view' ? 'detail' : 'list'} onBack={back} />
      <Dialog open={!!confirmDel} onClose={() => setConfirmDel(null)} alert title={t('pay.pe.confirmTitle', { name: confirmDel?.nickname ?? '' })} description={t('pay.pe.confirmBody')}
        actions={<><Button variant="quiet" onClick={() => setConfirmDel(null)}>{t('common.cancel')}</Button><Button variant="destructive" onClick={() => void doDelete()}>{t('pay.pe.delete')}</Button></>}>
        {delError && <p role="alert" className={s.errLine}>{delError}</p>}
      </Dialog>
    </div>
  );
}

/** Paste an account number: checks its shape (spaces and dashes are fine) and says whether it is already saved. */
function VerifyNumber({ payees, banks }: { payees: Payee[]; banks: string[] }) {
  const t = useT(); const id = useId();
  const [num, setNum] = useState(''); const [bank, setBank] = useState('');
  const c = checkAccountNumber(num);
  const known = c.ok ? payees.find((p) => p.accountNumber === c.normalized && (!bank || p.bankName === bank)) : undefined;
  const nc = c.ok && bank ? checkRecipientName('', c.normalized, bank, payees) : null;
  return (
    <div className={s.verify} aria-labelledby={`${id}-h`}>
      <SectionHeader id={`${id}-h`} level={3} title={t('pay.pe.verify')} note={t('pay.pe.verifyLead')} />
      <Field label={t('pay.f.account')} error={num && !c.ok ? issueText(t, { message: c.issue ?? '', key: c.issueKey, params: c.issueParams }) : undefined}><Input value={num} onChange={(e) => setNum(e.target.value)} inputMode="numeric" autoComplete="off" spellCheck={false} className="mono" /></Field>
      <Field label={t('pay.f.bank')} optionalText={t('pay.f.optional')}><Select value={bank} onChange={(e) => setBank(e.target.value)}><option value="" />{banks.map((b) => <option key={b} value={b}>{b}</option>)}</Select></Field>
      <div aria-live="polite" className={s.verifyOut}>
        {c.ok && <p className={s.okLine}>{t('pay.f.checked', { grouped: c.grouped })}</p>}
        {c.ok && (known ? <p className={s.warnLine}>{t('pay.pe.verifyKnown', { name: known.name, nickname: known.nickname })}</p> : <p className={s.sub}>{t('pay.pe.verifyNew')}</p>)}
        {nc && !known && <NameCheckLine check={nc} />}
      </div>
    </div>
  );
}
