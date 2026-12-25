import { useEffect, useRef, type ElementType, type ReactNode } from 'react';
import { takeNavigationFocus } from './focus';
import { useT } from '../i18n';
import { Breadcrumb, type Crumb } from './Navigation';
import { cx } from './cx';
import s from './Page.module.css';

export interface PageHeaderProps { title: ReactNode; lead?: ReactNode; breadcrumb?: Crumb[]; actions?: ReactNode; meta?: ReactNode; /** Standing "Illustrative. Not a Shariah ruling." line for Islamic-finance pages. */ shariah?: boolean; className?: string }
/** One h1 per page. Serif title, short lead, actions on the right. */
export function PageHeader({ title, lead, breadcrumb, actions, meta, shariah, className }: PageHeaderProps) {
  const t = useT();
  const h1 = useRef<HTMLHeadingElement>(null);
  useEffect(() => { if (takeNavigationFocus()) h1.current?.focus({ preventScroll: true }); }, []);
  return (
    <header className={cx(s.header, className)}>
      {breadcrumb && <Breadcrumb items={breadcrumb} className={s.crumbs} />}
      <div className={s.row}>
        <div className={s.titles}>
          <h1 ref={h1} className={s.title} tabIndex={-1} data-page-title>{title}</h1>
          {lead && <p className={s.lead}>{lead}</p>}
          {meta && <div className={s.meta}>{meta}</div>}
          {shariah && <p className={s.fine}>{t('common.disclaimer')}</p>}
        </div>
        {actions && <div className={s.actions}>{actions}</div>}
      </div>
    </header>
  );
}

/** Ledger-style section title: a 2px ink rule, serif title, optional note and action. */
export function SectionHeader({ title, note, action, level = 2, id, className }: { title: ReactNode; note?: ReactNode; action?: ReactNode; level?: 2 | 3; id?: string; className?: string }) {
  const H = `h${level}` as ElementType;
  return (
    <div className={cx(s.section, className)}>
      <div className={s.sectionRow}><H id={id} className={s.sectionTitle}>{title}</H>{action && <div className={s.sectionAction}>{action}</div>}</div>
      {note && <p className={s.sectionNote}>{note}</p>}
    </div>
  );
}
