import type { ReactNode } from 'react';
import { Link } from 'react-router';
import { ChevronRight } from 'lucide-react';
import { cx } from './cx';
import s from './ListRow.module.css';

export interface ListRowProps { title: ReactNode; subtitle?: ReactNode; leading?: ReactNode; trailing?: ReactNode; to?: string; onClick?: () => void; selected?: boolean; chevron?: boolean; className?: string }
/** One row of a list: leading mark, title and subtitle, trailing value. A link, a button, or plain. */
export function ListRow({ title, subtitle, leading, trailing, to, onClick, selected, chevron, className }: ListRowProps) {
  const inner = (
    <>
      {leading && <span className={s.leading}>{leading}</span>}
      <span className={s.text}><span className={s.title}>{title}</span>{subtitle && <span className={s.sub}>{subtitle}</span>}</span>
      {trailing && <span className={s.trailing}>{trailing}</span>}
      {(chevron ?? !!(to || onClick)) && <ChevronRight size={18} aria-hidden className={s.chev} />}
    </>
  );
  const cls = cx(s.row, selected && s.selected, (to || onClick) && s.action, className);
  return <li className={s.li}>{to ? <Link to={to} className={cls} aria-current={selected ? 'true' : undefined}>{inner}</Link> : onClick ? <button type="button" className={cls} onClick={onClick} aria-current={selected ? 'true' : undefined}>{inner}</button> : <div className={cls}>{inner}</div>}</li>;
}
export const ListRows = ({ children, label, className }: { children: ReactNode; label?: string; className?: string }) => <ul aria-label={label} className={cx(s.list, className)}>{children}</ul>;
