import { ExternalLink } from 'lucide-react';
import { PageHeader, SectionHeader, Table, type Column } from '../../design';
import { paths } from '../../app/routes';
import { useI18n } from '../../i18n';
import lic from './licences.generated.json';
import s from './Me.module.css';

interface Pkg { name: string; version?: string; license: string; url?: string; file?: string }
export default function LicencesPage() {
  const { t } = useI18n();
  const cols = (withVersion: boolean): Column<Pkg>[] => [
    { id: 'n', header: t('lic.name'), label: t('lic.name'), primary: true, cell: (r) => <span style={{ fontWeight: 500 }}>{r.url ? <a href={r.url} rel="noreferrer noopener" target="_blank">{r.name}<ExternalLink size={12} aria-hidden style={{ display: 'inline', marginInlineStart: 4 }} /><span className="sr-only"> ({t('lic.external')})</span></a> : r.name}</span> },
    ...(withVersion ? [{ id: 'v', header: t('lic.version'), label: t('lic.version'), cell: (r: Pkg) => <span className="mono">{r.version}</span> }] : []),
    { id: 'l', header: t('lic.licence'), label: t('lic.licence'), cell: (r) => r.license },
  ];
  return (
    <div>
      <PageHeader title={t('lic.title')} lead={t('lic.lead')} breadcrumb={[{ label: t('about.title'), to: paths.me.about() }, { label: t('lic.title') }]} />
      <div className={s.stackWide} style={{ maxWidth: '52rem' }}>
        <div className={s.section}><SectionHeader title={t('lic.runtime')} note={t('lic.runtimeNote')} /><Table columns={cols(true)} rows={lic.runtime as Pkg[]} getRowId={(r) => r.name} caption={t('lic.runtime')} density="compact" /></div>
        <div className={s.section}><SectionHeader title={t('lic.fonts')} note={t('lic.fontsNote')} /><Table columns={cols(false)} rows={lic.fonts as Pkg[]} getRowId={(r) => r.name} caption={t('lic.fonts')} density="compact" /></div>
        <div className={s.section}><SectionHeader title={t('lic.tools')} note={t('lic.toolsNote')} /><Table columns={cols(true)} rows={lic.tools as Pkg[]} getRowId={(r) => r.name} caption={t('lic.tools')} density="compact" /></div>
        <div className={s.section}><SectionHeader title={t('lic.marks')} /><p style={{ maxWidth: 'var(--measure)' }}>{t('lic.marksBody')}</p></div>
        <p className={s.fine}>{t('lic.generated')}</p>
      </div>
    </div>
  );
}
