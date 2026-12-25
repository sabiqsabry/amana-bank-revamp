import { Link } from 'react-router';
import { LinkButton, PageHeader, SectionHeader } from '../../design';
import { paths } from '../../app/routes';
import { useI18n } from '../../i18n';
import lic from './licences.generated.json';
import { Note } from './parts';
import s from './Me.module.css';

export default function AboutPage() {
  const { t } = useI18n();
  return (
    <div>
      <PageHeader title={t('about.title')} lead={t('common.unofficial')} />
      <div className={s.stack}>
        <Note title={t('about.noticeTitle')}>{t('about.noticeBody')}</Note>
        <div className={s.section}>
          <SectionHeader title={t('about.what')} />
          <p style={{ maxWidth: 'var(--measure)' }}>{t('about.whatBody')}</p>
        </div>
        <div className={s.section}>
          <SectionHeader title={t('about.disclaimers')} />
          <ul style={{ display: 'grid', gap: 'var(--s-sm)', paddingInlineStart: '1.25rem', listStyle: 'disc', maxWidth: 'var(--measure)' }}>
            <li>{t('common.disclaimer')} {t('about.d1')}</li><li>{t('about.d2')}</li><li>{t('about.d3')}</li><li>{t('common.notAffiliated')}</li><li>{t('about.d4')}</li>
          </ul>
        </div>
        <div className={s.section}>
          <SectionHeader title={t('about.version')} />
          <dl className={s.dl}><dt>{t('about.build')}</dt><dd>{lic.app.name} {lic.app.version}</dd><dt>{t('about.data')}</dt><dd>{t('about.dataBody')}</dd><dt>{t('about.langs')}</dt><dd>{t('common.translationNote')}</dd></dl>
        </div>
        <div className={s.section}>
          <SectionHeader title={t('about.licences')} note={t('about.licencesNote', { n: lic.runtime.length + lic.fonts.length })} />
          <div><LinkButton to={paths.me.licences()} variant="secondary">{t('about.licencesCta')}</LinkButton></div>
        </div>
        <div className={s.section}>
          <SectionHeader title={t('about.reset')} note={t('about.resetNote')} />
          <div><LinkButton to={paths.me.privacy()} variant="secondary">{t('about.resetCta')}</LinkButton></div>
        </div>
        <p className={s.fine}>{t('common.developedBy')} · <Link to={paths.me.privacy()}>{t('priv.title')}</Link></p>
      </div>
    </div>
  );
}
