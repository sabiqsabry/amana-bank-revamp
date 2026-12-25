import { useState, type ReactNode } from 'react';
import { ArrowLeft, PanelRight } from 'lucide-react';
import { useT } from '../i18n';
import { Button } from './Button';
import { cx } from './cx';
import { BP, useMediaQuery } from './hooks';
import { Drawer } from './Overlay';
import s from './Workspace.module.css';

export interface WorkspaceProps {
  /** Left pane: a list or ledger. Optional (two-pane pages). */ list?: ReactNode; /** Centre pane: the detail. Required. */ detail: ReactNode;
  /** Right pane: context (contract explainer, Share Bar, related actions). Optional. */ context?: ReactNode;
  listLabel?: string; detailLabel?: string; contextLabel?: string;
  /** Under 1024 px with a `list`: which pane is showing (stacked navigation). Default 'detail'. */ view?: 'list' | 'detail'; onBack?: () => void;
  /** Under 1024 px show ALL panes one after another instead of navigating between them. */ stackAll?: boolean;
  /** What the context column does under 1024 px: below the detail (default; a bottom sheet under 640 px), or hidden. */ narrowContext?: 'stack' | 'hide';
  contextTitle?: string; contextButtonLabel?: string; className?: string;
}
/** list | detail | context. >=1024 px three panes with sticky side columns; below, stacked navigation; below 640 px the context becomes a bottom sheet. */
export function Workspace({ list, detail, context, listLabel, detailLabel, contextLabel, view = 'detail', onBack, stackAll, narrowContext = 'stack', contextTitle, contextButtonLabel, className }: WorkspaceProps) {
  const t = useT();
  const narrow = useMediaQuery(BP.narrow);
  const phone = useMediaQuery(BP.phone);
  const [sheet, setSheet] = useState(false);
  const showList = !!list && (!narrow || stackAll || view === 'list');
  const showDetail = !narrow || stackAll || !list || view === 'detail';
  const inlineContext = !!context && (!narrow || (narrowContext === 'stack' && !phone));
  const sheetContext = !!context && narrow && narrowContext === 'stack' && phone;
  return (
    <div className={cx(s.ws, !!list && s.hasList, inlineContext && s.hasContext, className)}>
      {showList && <section aria-label={listLabel} className={s.list}>{list}</section>}
      {showDetail && (
        <section aria-label={detailLabel} className={s.detail}>
          {narrow && list && !stackAll && <div className={s.back}><Button variant="quiet" size="sm" icon={<ArrowLeft size={16} aria-hidden />} onClick={onBack}>{t('common.back')}</Button></div>}
          {sheetContext && <div className={s.sheetBtn}><Button variant="secondary" size="sm" icon={<PanelRight size={16} aria-hidden />} onClick={() => setSheet(true)} aria-haspopup="dialog">{contextButtonLabel ?? contextTitle ?? 'Details'}</Button></div>}
          {detail}
        </section>
      )}
      {inlineContext && showDetail && <aside aria-label={contextLabel ?? contextTitle} className={s.context}>{context}</aside>}
      {sheetContext && <Drawer open={sheet} onClose={() => setSheet(false)} title={contextTitle ?? 'Details'}>{context}</Drawer>}
    </div>
  );
}
