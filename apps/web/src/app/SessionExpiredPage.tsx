import { EmptyState, LinkButton } from '../design';
import { useT } from '../i18n';
import { Standalone } from './Standalone';
import s from './Standalone.module.css';

/** Public route /session-expired. */
export default function SessionExpiredPage() {
  const t = useT();
  return (
    <Standalone>
      <h1 tabIndex={-1}>{t('exp.title')}</h1>
      <EmptyState title={t('exp.title')} action={<LinkButton to="/sign-in" variant="primary">{t('exp.cta')}</LinkButton>}>{t('exp.body')}</EmptyState>
      <p className={s.code}>{t('common.disclaimer')}</p>
    </Standalone>
  );
}
