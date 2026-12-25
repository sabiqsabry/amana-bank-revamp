import 'virtual:tokens.css';
import './design/fonts.css';
import './design/theme.css';
import './design/base.css';
import './app/print.css';
import './app/printHooks';
import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { App } from './app/App';
import { loadLanguage } from './i18n';

// The inline script in index.html has already put the stored language on <html lang>. Load its strings first so the first paint is in it.
const stored = document.documentElement.lang;
const first = stored === 'si' || stored === 'ta' ? loadLanguage(stored) : Promise.resolve();
void first.catch(() => undefined).finally(() => createRoot(document.getElementById('root')!).render(<StrictMode><App /></StrictMode>));
