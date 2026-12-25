import { Suspense, lazy, type ReactNode } from 'react';
import { BrowserRouter, Navigate, Route, Routes, useLocation } from 'react-router';
import { RepoProvider } from '../data/context';
import { ContractProvider, ToastProvider } from '../design';
import { PrefsProvider } from './prefs';
import { ROUTES } from './routes';
import { Shell } from './Shell';
import { SessionProvider, useSession } from './session';
import NotFoundPage from './NotFoundPage';
import { DocumentChrome } from './DocumentChrome';
const SessionExpiredPage = lazy(() => import('./SessionExpiredPage'));
const OfflinePage = lazy(() => import('./OfflinePage'));

const SignInPage = lazy(() => import('../features/auth/SignInPage'));

function RequireAuth({ children }: { children: ReactNode }) {
  const { session } = useSession();
  const loc = useLocation();
  if (!session) return <Navigate to="/sign-in" replace state={{ from: loc.pathname + loc.search }} />;
  return children;
}

function AppRoutes() {
  const { session } = useSession();
  return (
    <Routes>
      <Route path="/session-expired" element={<Suspense fallback={null}><SessionExpiredPage /></Suspense>} />
      <Route path="/offline" element={<Suspense fallback={null}><OfflinePage /></Suspense>} />
      <Route path="/sign-in" element={session ? <Navigate to="/" replace /> : <Suspense fallback={null}><SignInPage /></Suspense>} />
      <Route element={<RequireAuth><ContractProvider><Shell /></ContractProvider></RequireAuth>}>
        {ROUTES.map((r) => <Route key={r.id} path={r.path} element={<r.Component />} />)}
        <Route path="*" element={<NotFoundPage />} />
      </Route>
    </Routes>
  );
}

export function App() {
  return (
    <PrefsProvider>
      <RepoProvider>
        <BrowserRouter>
          <ToastProvider>
            <DocumentChrome />
            <SessionProvider>
              <AppRoutes />
            </SessionProvider>
          </ToastProvider>
        </BrowserRouter>
      </RepoProvider>
    </PrefsProvider>
  );
}
