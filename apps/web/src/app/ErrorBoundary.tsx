import { Component, type ErrorInfo, type ReactNode } from 'react';
import { Button, EmptyState, LinkButton } from '../design';
import { translate } from '../i18n';
import type { Lang } from '../domain/models';

/** Catches render errors in a page so the shell (nav, palette, sign-out) keeps working. Reset by changing `resetKey`. */
export class ErrorBoundary extends Component<{ children: ReactNode; resetKey?: string; lang?: Lang }, { error: Error | null }> {
  state = { error: null as Error | null };
  static getDerivedStateFromError(error: Error) { return { error }; }
  componentDidCatch(error: Error, info: ErrorInfo) { console.error('Page error', error, info.componentStack); }
  componentDidUpdate(prev: { resetKey?: string }) { if (this.state.error && prev.resetKey !== this.props.resetKey) this.setState({ error: null }); }
  render() {
    if (!this.state.error) return this.props.children;
    const lang = this.props.lang ?? 'en';
    return (
      <div role="alert" style={{ paddingBlock: '2rem', display: 'grid', gap: '1rem' }}>
        <h1 tabIndex={-1} data-page-title style={{ fontSize: 'var(--fs-h1)', fontWeight: 500 }}>{translate(lang, 'error.boundaryTitle')}</h1>
        <EmptyState title={translate(lang, 'error.boundaryTitle')} action={<><Button variant="primary" onClick={() => window.location.reload()}>{translate(lang, 'common.retry')}</Button>{' '}<LinkButton to="/" variant="secondary">{translate(lang, 'error.goOverview')}</LinkButton></>}>{translate(lang, 'error.boundaryBody')}</EmptyState>
        <details style={{ fontSize: 'var(--fs-caption)', color: 'var(--c-text-muted)' }}><summary style={{ minHeight: '2.5rem', display: 'flex', alignItems: 'center', cursor: 'pointer' }}>{translate(lang, 'err.boundaryRef', { msg: '' })}</summary><pre style={{ whiteSpace: 'pre-wrap', fontFamily: 'var(--font-mono)' }}>{this.state.error.message}</pre></details>
      </div>
    );
  }
}
