// Scan to pay (LANKAQR). The web has no camera dependence: paste a QR payload or upload a picture (decoded with the
// browser's BarcodeDetector where it exists), then confirm through the same review / authorise / result pipeline.
import { useRef, useState, type FormEvent } from 'react';
import { ArrowRight, ImageUp, ScanLine, Smartphone } from 'lucide-react';
import { AmountInput, Button, ErrorState, Field, Money, PageHeader, Select, SectionHeader, Textarea } from '../../design';
import { issueText, useT } from '../../i18n';
import { paths } from '../../app/routes';
import { formatMoney } from '../../domain/money';
import { buildLankaQr, parseLankaQr, type QrPayload } from '../../domain/pay';
import { Row, payableAccounts, useAccounts } from './PayParts';
import { useGoToReview } from './usePay';
import { resumableDraft, useFlow } from './flow';
import s from './pay.module.css';

const SAMPLES = [
  { label: 'Hill Street Grocers', payload: buildLankaQr({ merchantName: 'Hill Street Grocers', city: 'Colombo 4', qrId: 'LQR-77024106', mcc: '5411' }) },
  { label: 'Bambalapitiya Bakery · LKR 1,250.00', payload: buildLankaQr({ merchantName: 'Bambalapitiya Bakery', city: 'Colombo 4', qrId: 'LQR-68951595', mcc: '5462', amountMinor: 125000, billRef: 'INV-2291' }) },
];

type Detector = { detect: (b: ImageBitmap) => Promise<{ rawValue: string }[]> };
declare global { interface Window { BarcodeDetector?: new (o: { formats: string[] }) => Detector } }

export default function ScanPage() {
  const t = useT();
  const accounts = useAccounts();
  const goReview = useGoToReview();
  const f = useFlow();
  const resumed = resumableDraft(f, 'qr');
  const resumedTo = resumed?.request.to.type === 'qr' ? resumed.request.to : null;
  const [raw, setRaw] = useState('');
  const [error, setError] = useState('');
  const [qr, setQr] = useState<QrPayload | null>(() => (resumedTo ? { merchantName: resumedTo.merchantName, city: resumedTo.city, qrId: resumedTo.qrId, mcc: '', amountMinor: null, billRef: null, currencyOk: true } : null));
  const [amount, setAmount] = useState<number | null>(resumed?.request.amountMinor ?? null);
  const [fromId, setFromId] = useState(resumed?.request.fromAccountId ?? 'acc-sav');
  const [submitted, setSubmitted] = useState(false);
  const [busy, setBusy] = useState(false);
  const [issues, setIssues] = useState<string[]>([]);
  const [serverError, setServerError] = useState<unknown>(null);
  const file = useRef<HTMLInputElement>(null);
  const canDecode = typeof window !== 'undefined' && !!window.BarcodeDetector;

  const read = (text: string) => {
    const r = parseLankaQr(text);
    if (!r.ok) { setError(r.error); setQr(null); return; }
    if (!r.payload.currencyOk) { setError(t('pay.scan.badCurrency')); setQr(null); return; }
    setError(''); setQr(r.payload); setAmount(r.payload.amountMinor); setSubmitted(false); setIssues([]);
  };
  const onFile = async (file: File | undefined) => {
    if (!file) return;
    if (!canDecode) { setError(t('pay.scan.uploadNo')); return; }
    try {
      const bmp = await createImageBitmap(file);
      const found = await new window.BarcodeDetector!({ formats: ['qr_code'] }).detect(bmp);
      if (!found[0]) { setError(t('pay.scan.uploadFail')); return; }
      setRaw(found[0].rawValue); read(found[0].rawValue);
    } catch { setError(t('pay.scan.uploadFail')); }
  };
  const clear = () => { setQr(null); setRaw(''); setError(''); setAmount(null); setIssues([]); };

  const accs = payableAccounts(accounts.data);
  const from = accs.find((a) => a.id === fromId) ?? accs[0];
  const submit = async (e: FormEvent) => {
    e.preventDefault(); setSubmitted(true); setIssues([]); setServerError(null);
    if (!qr || !from || !amount) return;
    setBusy(true);
    const r = await goReview({ kind: 'qr', request: { fromAccountId: from.id, to: { type: 'qr', merchantName: qr.merchantName, qrId: qr.qrId, city: qr.city }, amountMinor: amount, note: qr.billRef ?? undefined }, schedule: { mode: 'now', date: null }, recipientName: qr.merchantName, recipientNote: qr.city, editPath: paths.pay.scan(), railPicked: false, label: `QR · ${qr.merchantName}` });
    setBusy(false);
    if (r.issues.length) setIssues(r.issues.map((i) => issueText(t, i)));
    if (r.error) setServerError(r.error);
  };

  return (
    <div className={s.flowPage}>
      <PageHeader title={t('pay.scan.title')} lead={t('pay.scan.lead')} breadcrumb={[{ label: t('pay.title'), to: paths.pay.hub() }, { label: t('pay.scan.title') }]} />
      <div className={s.twoCol}>
        <div className={s.mainCol}>
          {!qr ? (
            <section className={s.block} aria-labelledby="scan-in">
              <h2 id="scan-in" className={s.blockTitle}><ScanLine size={20} aria-hidden className={s.titleIcon} />{t('pay.scan.paste')}</h2>
              <Field label={t('pay.scan.paste')} hint={t('pay.scan.pasteHint')} error={error || undefined}>
                <Textarea value={raw} onChange={(e) => setRaw(e.target.value)} rows={4} spellCheck={false} autoComplete="off" className="mono" />
              </Field>
              <div className={s.actions}>
                <Button variant="primary" onClick={() => read(raw)}>{t('pay.scan.read')}</Button>
                <Button variant="secondary" icon={<ImageUp size={16} aria-hidden />} onClick={() => file.current?.click()}>{t('pay.scan.upload')}</Button>
                <input ref={file} type="file" accept="image/*" hidden onChange={(e) => { void onFile(e.target.files?.[0]); e.target.value = ''; }} />
              </div>
              <div className={s.samples}>
                <h3 className={s.groupLabel}>{t('pay.scan.samples')}</h3>
                <ul>{SAMPLES.map((x) => <li key={x.label}><Button variant="quiet" size="sm" onClick={() => { setRaw(x.payload); read(x.payload); }}>{x.label}</Button></li>)}</ul>
              </div>
            </section>
          ) : (
            <form className={s.block} onSubmit={(e) => void submit(e)} noValidate aria-labelledby="scan-pay">
              <div className={s.blockHead}><h2 id="scan-pay" className={s.blockTitle}>{t('pay.scan.found')}</h2><Button size="sm" variant="quiet" onClick={clear}>{t('pay.scan.clear')}</Button></div>
              <dl className={s.rows}>
                <Row label={t('pay.scan.merchant')} strong><span className={s.bigName}>{qr.merchantName}</span></Row>
                {qr.city && <Row label={t('pay.scan.city')}>{qr.city}</Row>}
                <Row label={t('pay.scan.qrId')}><span className="mono">{qr.qrId}</span></Row>
                {qr.billRef && <Row label={t('pay.rv.reference')}>{qr.billRef}</Row>}
              </dl>
              <p className={s.noteBox}>{t('pay.scan.untrusted')}</p>
              {qr.amountMinor ? (
                <p className={s.availLine}>{t('pay.scan.fixed')}: <Money minor={qr.amountMinor} size="lead" alwaysShow /></p>
              ) : (
                <Field label={t('pay.scan.enterAmount')} required error={submitted && !amount ? t('pay.am.enter') : undefined}><AmountInput valueMinor={amount} onChange={(m) => { setAmount(m); setIssues([]); }} name="amount" /></Field>
              )}
              <Field label={t('pay.am.from')}>
                <Select value={from?.id ?? ''} onChange={(e) => setFromId(e.target.value)}>{accs.map((a) => <option key={a.id} value={a.id}>{a.name} · ••••{a.number.slice(-4)} · {formatMoney(a.availableMinor)}</option>)}</Select>
              </Field>
              {issues.length > 0 && <div role="alert" className={s.issueBox}><p className={s.issueTitle}>{t('pay.am.errorSummary')}</p><ul>{issues.map((i) => <li key={i}>{i}</li>)}</ul><p className={s.issueKeep}>{t('pay.am.errorKeep')}</p></div>}
              {serverError != null && <ErrorState error={serverError} compact />}
              <div className={s.actions}><Button type="submit" variant="primary" size="lg" loading={busy} iconAfter={<ArrowRight size={18} aria-hidden />}>{t('pay.scan.pay')}</Button></div>
            </form>
          )}
        </div>
        <aside className={s.sideCol} aria-labelledby="scan-pair">
          <SectionHeader id="scan-pair" level={3} title={t('pay.scan.pair')} />
          <p className={s.pairNote}><Smartphone size={18} aria-hidden />{t('pay.scan.pairBody')}</p>
        </aside>
      </div>
    </div>
  );
}
