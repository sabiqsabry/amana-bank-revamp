import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from 'react';
import { useContracts } from '../data/query';
import type { ContractId } from '../domain/models';
import { useI18n } from '../i18n';
import { Drawer } from './Overlay';
import { Skeleton, SkeletonText } from './Skeleton';
import s from './ContractPanel.module.css';

/** English fallbacks so a chip never waits on the network to say what it is. */
export const CONTRACT_NAMES: Record<ContractId, string> = { wadiah: 'Wadiah', qard: 'Qard', mudaraba: 'Mudaraba', murabaha: 'Murabaha', ijara: 'Ijara', diminishingMusharaka: 'Diminishing Musharaka', wakala: 'Wakala', tijara: 'Tijara' };

/** The explainer for one contract in the current language: two plain sentences, what it applies to, and the standing disclaimer. */
export function ContractPanel({ id, children }: { id: ContractId; children?: ReactNode }) {
  const { lang, t } = useI18n();
  const q = useContracts();
  const c = q.data?.[id];
  if (q.isLoading || !c) return <div role="status" aria-busy={q.isLoading}><span className="sr-only">{t('common.loading')}</span><Skeleton h="1.5rem" w="55%" /><br /><SkeletonText lines={3} /></div>;
  return (
    <div className={s.panel}>
      <h3 className={s.name} lang={lang}>{c.name[lang]}</h3>
      <p className={s.meaning} lang={lang}>{c.meaning[lang]}</p>
      <p className={s.explainer} lang={lang}>{c.explainer[lang]}</p>
      {children}
      <dl className={s.facts}><dt>{t('contract.usedFor')}</dt><dd>{c.appliesTo.map((x) => x.replace(/[-_]/g, ' ')).join(', ')}</dd></dl>
      <p className={s.fine}>{t('common.disclaimer')}{lang !== 'en' && <> {t('common.translationNote')}</>}</p>
    </div>
  );
}

interface Ctl { open: (id: ContractId) => void }
const Ctx = createContext<Ctl | null>(null);
/** One drawer for the whole app: any ContractChip opens it. */
export function ContractProvider({ children }: { children: ReactNode }) {
  const [id, setId] = useState<ContractId | null>(null);
  const open = useCallback((c: ContractId) => setId(c), []);
  const v = useMemo(() => ({ open }), [open]);
  const { t } = useI18n();
  return (
    <Ctx.Provider value={v}>
      {children}
      <Drawer open={id !== null} onClose={() => setId(null)} title={t('contract.whatItMeans')}>{id && <ContractPanel id={id} />}</Drawer>
    </Ctx.Provider>
  );
}
export const useContractPanel = (): Ctl => useContext(Ctx) ?? { open: () => {} };
