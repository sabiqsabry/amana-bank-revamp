import type { ContractId } from '../domain/models';
import { useContracts } from '../data/query';
import { useI18n } from '../i18n';
import { cx } from './cx';
import { CONTRACT_NAMES, useContractPanel } from './ContractPanel';
import s from './ContractChip.module.css';

export interface ContractChipProps {
  id: ContractId; /** Called instead of opening the global drawer (e.g. to show the explainer in a context column). */ onActivate?: (id: ContractId) => void;
  selected?: boolean; size?: 'sm' | 'md'; className?: string;
}
/** "Held as Mudaraba": every figure says what it is held under. Press to read the plain-language explainer. */
export function ContractChip({ id, onActivate, selected, size = 'md', className }: ContractChipProps) {
  const { lang, t } = useI18n();
  const { open } = useContractPanel();
  const contracts = useContracts().data;
  const name = contracts?.[id].name[lang] ?? CONTRACT_NAMES[id];
  return (
    <button
      type="button" className={cx(s.chip, s[size], selected && s.selected, className)} aria-haspopup={onActivate ? undefined : 'dialog'} aria-pressed={onActivate ? !!selected : undefined}
      aria-label={t('contract.open', { name })} onClick={(e) => { e.stopPropagation(); (onActivate ?? open)(id); }}
    >
      <span className={s.mark} aria-hidden />
      <span lang={lang}>{name}</span>
    </button>
  );
}
