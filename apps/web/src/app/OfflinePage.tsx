import { Button, EmptyState } from '../design';
import { useOnline } from '../data/connectivity';
import { useT } from '../i18n';
import { Standalone } from './Standalone';
import s from './Standalone.module.css';

/** Public route /offline. Honest about what works without a connection. */
export default function OfflinePage() {
  const t = useT();
  const online = useOnline();
  return (
    <Standalone>
      <h1 tabIndex={-1}>{t('off.title')}</h1>
      <EmptyState title={online ? t('cmp.checking') : t('off.title')} action={<Button variant="primary" onClick={() => window.location.assign('/')}>{t('off.retry')}</Button>}>{t('off.body')}</EmptyState>
      <section aria-labelledby="off-can">
        <h2 id="off-can" style={{ fontSize: 'var(--fs-h3)' }}>{t('off.canTitle')}</h2>
        <ul className={s.list}><li>{t('off.can1')}</li><li>{t('off.can2')}</li><li>{t('off.can3')}</li></ul>
        <p className={s.detail} style={{ marginTop: 'var(--s-md)' }}>{t('off.wait')}</p>
      </section>
    </Standalone>
  );
}
