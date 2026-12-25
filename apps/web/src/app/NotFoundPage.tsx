import { Link, useLocation } from 'react-router';
import { EmptyState, LinkButton, PageHeader } from '../design';
import { useT } from '../i18n';
import { paths } from './routes';

export default function NotFoundPage() {
  const t = useT();
  const { pathname } = useLocation();
  return (
    <div>
      <PageHeader title="404" lead={t('err.notFoundCode')} />
      <EmptyState title={t('error.notFoundTitle')} action={<><LinkButton to="/" variant="primary">{t('error.goOverview')}</LinkButton>{' '}<LinkButton to={paths.me.help()} variant="secondary">{t('err.helpLink')}</LinkButton></>}>
        {t('error.notFoundBody')} <span className="mono muted" style={{ overflowWrap: 'anywhere' }}>{pathname}</span>
      </EmptyState>
      <p className="muted" style={{ marginTop: 'var(--s-lg)' }}>{t('err.search')} <Link to={paths.pay.hub()}>{t('nav.pay')}</Link> · <Link to={paths.accounts.list()}>{t('nav.accounts')}</Link> · <Link to={paths.plan.hub()}>{t('nav.plan')}</Link></p>
    </div>
  );
}
