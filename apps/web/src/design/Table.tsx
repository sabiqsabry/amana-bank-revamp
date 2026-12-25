import { useRef, type KeyboardEvent, type ReactNode } from 'react';
import { cx } from './cx';
import s from './Table.module.css';

export interface Column<T> {
  id: string; header: ReactNode; /** Plain text label used when rows stack on narrow widths. Defaults to `header` if it is a string. */ label?: string;
  cell: (row: T) => ReactNode; align?: 'start' | 'end'; width?: string;
  /** In stacked rows this cell becomes the row title (full width, no label). Exactly one column should set it. */ primary?: boolean;
  /** Hide this column when the table is narrower than this (container width). */ hideBelow?: 'sm' | 'md';
}
export interface TableProps<T> {
  columns: Column<T>[]; rows: T[]; getRowId: (row: T) => string; /** Accessible name of the table (rendered as a visually hidden caption). */ caption: string;
  /** Makes rows keyboard-navigable (Up/Down/Home/End) and activatable (Enter/Space/click). */ onRowActivate?: (row: T) => void;
  selectedId?: string | null; sticky?: boolean; /** Shown in place of the body when `rows` is empty. */ empty?: ReactNode; density?: 'comfortable' | 'compact'; className?: string;
  /** Row-level extra class. */ rowClassName?: (row: T) => string | undefined;
}
/** Real <table> semantics, sticky header, tabular figures, roving-focus rows, and stacked rows when its own container is narrow. */
export function Table<T>({ columns, rows, getRowId, caption, onRowActivate, selectedId, sticky, empty, density = 'comfortable', className, rowClassName }: TableProps<T>) {
  const body = useRef<HTMLTableSectionElement>(null);
  const interactive = !!onRowActivate;
  const firstTab = rows.findIndex((r) => getRowId(r) === selectedId);
  const tabIdx = firstTab >= 0 ? firstTab : 0;
  const focusRow = (i: number) => { const el = body.current?.querySelectorAll<HTMLTableRowElement>('tr[data-row]')[i]; el?.focus(); };
  const onKey = (e: KeyboardEvent<HTMLTableRowElement>, i: number, row: T) => {
    if (!interactive || e.target !== e.currentTarget) return;
    if (e.key === 'ArrowDown') { e.preventDefault(); focusRow(Math.min(rows.length - 1, i + 1)); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); focusRow(Math.max(0, i - 1)); }
    else if (e.key === 'Home') { e.preventDefault(); focusRow(0); }
    else if (e.key === 'End') { e.preventDefault(); focusRow(rows.length - 1); }
    else if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); onRowActivate?.(row); }
  };
  return (
    <div className={cx(s.scope, className)}>
      <table className={cx(s.table, s[density], sticky && s.sticky)}>
        <caption className="sr-only">{caption}</caption>
        <thead><tr>{columns.map((c) => <th key={c.id} scope="col" className={cx(s.th, c.align === 'end' && s.end, c.hideBelow && s[`hide-${c.hideBelow}`])} style={{ width: c.width }}>{c.header}</th>)}</tr></thead>
        <tbody ref={body}>
          {rows.map((row, i) => {
            const id = getRowId(row);
            return (
              <tr
                key={id} data-row className={cx(s.tr, interactive && s.interactive, id === selectedId && s.selected, rowClassName?.(row))} tabIndex={interactive ? (i === tabIdx ? 0 : -1) : undefined}
                aria-current={id === selectedId ? 'true' : undefined} onKeyDown={(e) => onKey(e, i, row)} onClick={interactive ? () => onRowActivate?.(row) : undefined}
                onFocus={interactive ? (e) => { if (e.target === e.currentTarget) e.currentTarget.scrollIntoView?.({ block: 'nearest' }); } : undefined}
              >
                {columns.map((c) => (
                  <td key={c.id} data-label={c.label ?? (typeof c.header === 'string' ? c.header : undefined)} data-primary={c.primary || undefined} className={cx(s.td, c.align === 'end' && s.end, c.hideBelow && s[`hide-${c.hideBelow}`])}>{c.cell(row)}</td>
                ))}
              </tr>
            );
          })}
        </tbody>
      </table>
      {rows.length === 0 && empty}
    </div>
  );
}
