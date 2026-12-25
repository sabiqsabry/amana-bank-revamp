// ROUTE REGISTRY: the one table the router, the top bar, the command palette and the page titles all read.
// To add a page: create features/<feature>/<Name>Page.tsx (default export), add a lazy() import and a row here, add a helper to `paths`.
import { lazy, type ComponentType, type LazyExoticComponent } from 'react';
import { BookText, CreditCard, Landmark, Send, Target, type LucideIcon } from 'lucide-react';
import type { AppTarget } from '../domain/models';
import type { StringKey } from '../i18n';

export type NavSection = 'overview' | 'accounts' | 'pay' | 'plan' | 'cards';
export type Section = NavSection | 'me';
export interface RouteDef {
  id: string; path: string; /** English page title (also the palette label and document title). */ title: string; section: Section | null; feature: string;
  /** Listed in the command palette (only for routes without params). */ palette?: boolean; keywords?: string[];
  Component: LazyExoticComponent<ComponentType>;
}

const OverviewPage = lazy(() => import('../features/overview/OverviewPage'));
const MeHubPage = lazy(() => import('../features/me/MeHubPage'));
const SettingsPage = lazy(() => import('../features/me/SettingsPage'));
const AccountDetailPage = lazy(() => import('../features/accounts/AccountDetailPage'));
const AccountHistoryPage = lazy(() => import('../features/accounts/AccountHistoryPage'));
const AccountsListPage = lazy(() => import('../features/accounts/AccountsListPage'));
const ProfitStatementPage = lazy(() => import('../features/accounts/ProfitStatementPage'));
const ReceiptPage = lazy(() => import('../features/accounts/ReceiptPage'));
const StatementsPage = lazy(() => import('../features/accounts/StatementsPage'));
const CardsPage = lazy(() => import('../features/cards/CardsPage'));
const InsightsPage = lazy(() => import('../features/insights/InsightsPage'));
const AboutPage = lazy(() => import('../features/me/AboutPage'));
const BranchesPage = lazy(() => import('../features/me/BranchesPage'));
const DevicesPage = lazy(() => import('../features/me/DevicesPage'));
const HelpPage = lazy(() => import('../features/me/HelpPage'));
const LimitsPage = lazy(() => import('../features/me/LimitsPage'));
const NotificationsPage = lazy(() => import('../features/me/NotificationsPage'));
const SecurityPage = lazy(() => import('../features/me/SecurityPage'));
const FraudPage = lazy(() => import('../features/me/FraudPage'));
const LicencesPage = lazy(() => import('../features/me/LicencesPage'));
const PrivacyPage = lazy(() => import('../features/me/PrivacyPage'));
const BillsPage = lazy(() => import('../features/pay/BillsPage'));
const PayHubPage = lazy(() => import('../features/pay/PayHubPage'));
const PayeesPage = lazy(() => import('../features/pay/PayeesPage'));
const ResultPage = lazy(() => import('../features/pay/ResultPage'));
const ReviewPage = lazy(() => import('../features/pay/ReviewPage'));
const ScanPage = lazy(() => import('../features/pay/ScanPage'));
const ScheduledPage = lazy(() => import('../features/pay/ScheduledPage'));
const TransferPage = lazy(() => import('../features/pay/TransferPage'));
const FinancingPage = lazy(() => import('../features/plan/FinancingPage'));
const GivePage = lazy(() => import('../features/plan/GivePage'));
const IjaraPage = lazy(() => import('../features/plan/IjaraPage'));
const InvestmentDetailPage = lazy(() => import('../features/plan/InvestmentDetailPage'));
const InvestmentsPage = lazy(() => import('../features/plan/InvestmentsPage'));
const MurabahaPage = lazy(() => import('../features/plan/MurabahaPage'));
const MusharakaPage = lazy(() => import('../features/plan/MusharakaPage'));
const PlanHubPage = lazy(() => import('../features/plan/PlanHubPage'));
const PotDetailPage = lazy(() => import('../features/plan/PotDetailPage'));
const PotsPage = lazy(() => import('../features/plan/PotsPage'));
const ZakatPage = lazy(() => import('../features/plan/ZakatPage'));

/** Order matters only for the palette. Paths are absolute. */
export const ROUTES: RouteDef[] = [
  { id: 'overview', path: '/', title: 'Overview', section: 'overview', feature: 'overview', palette: true, keywords: ['home', 'total', 'today'], Component: OverviewPage },
  { id: 'me.hub', path: '/me', title: 'Me', section: 'me', feature: 'me', palette: true, keywords: ['profile'], Component: MeHubPage },
  { id: 'me.settings', path: '/me/settings', title: 'Settings', section: 'me', feature: 'me', palette: true, keywords: ['theme', 'language', 'text size', 'dark', 'motion'], Component: SettingsPage },
  { id: 'accounts.accountDetail', path: '/accounts/:id', title: 'Account', section: 'accounts', feature: 'accounts', Component: AccountDetailPage },
  { id: 'accounts.accountHistory', path: '/accounts/:id/history', title: 'Account history', section: 'accounts', feature: 'accounts', Component: AccountHistoryPage },
  { id: 'accounts.accountsList', path: '/accounts', title: 'Accounts', section: 'accounts', feature: 'accounts', palette: true, Component: AccountsListPage },
  { id: 'accounts.profitStatement', path: '/accounts/profit-statement/:statementId?', title: 'Profit statement', section: 'accounts', feature: 'accounts', Component: ProfitStatementPage },
  { id: 'accounts.receipt', path: '/accounts/receipt/:txnId', title: 'Receipt', section: 'accounts', feature: 'accounts', Component: ReceiptPage },
  { id: 'accounts.statements', path: '/accounts/statements/:accountId?', title: 'Statements', section: 'accounts', feature: 'accounts', Component: StatementsPage },
  { id: 'cards.cards', path: '/cards', title: 'Cards', section: 'cards', feature: 'cards', palette: true, Component: CardsPage },
  { id: 'insights.insights', path: '/insights', title: 'Spending insights', section: 'plan', feature: 'insights', palette: true, Component: InsightsPage },
  { id: 'me.about', path: '/me/about', title: 'About', section: 'me', feature: 'me', palette: true, Component: AboutPage },
  { id: 'me.branches', path: '/me/branches', title: 'Branches and ATMs', section: 'me', feature: 'me', palette: true, Component: BranchesPage },
  { id: 'me.devices', path: '/me/devices', title: 'Devices', section: 'me', feature: 'me', palette: true, Component: DevicesPage },
  { id: 'me.help', path: '/me/help', title: 'Help', section: 'me', feature: 'me', palette: true, Component: HelpPage },
  { id: 'me.limits', path: '/me/limits', title: 'Limits', section: 'me', feature: 'me', palette: true, Component: LimitsPage },
  { id: 'me.notifications', path: '/me/notifications', title: 'Notifications', section: 'me', feature: 'me', palette: true, Component: NotificationsPage },
  { id: 'me.security', path: '/me/security', title: 'Security', section: 'me', feature: 'me', palette: true, Component: SecurityPage },
  { id: 'me.fraud', path: '/me/help/fraud', title: 'If you suspect fraud', section: 'me', feature: 'me', palette: true, keywords: ['scam', 'stolen', 'lost card', 'phishing'], Component: FraudPage },
  { id: 'me.licences', path: '/me/about/licences', title: 'Open-source licences', section: 'me', feature: 'me', palette: true, keywords: ['third party', 'licence'], Component: LicencesPage },
  { id: 'me.privacy', path: '/me/privacy', title: 'Data and privacy', section: 'me', feature: 'me', palette: true, keywords: ['reset', 'demo data', 'storage'], Component: PrivacyPage },
  { id: 'pay.bills', path: '/pay/bills', title: 'Pay a bill', section: 'pay', feature: 'pay', palette: true, keywords: ['bill', 'electricity', 'water', 'ceb', 'leco', 'slt', 'dialog', 'mobitel', 'nwsdb'], Component: BillsPage },
  { id: 'pay.payHub', path: '/pay', title: 'Pay', section: 'pay', feature: 'pay', palette: true, Component: PayHubPage },
  { id: 'pay.payees', path: '/pay/payees', title: 'Payees', section: 'pay', feature: 'pay', palette: true, Component: PayeesPage },
  { id: 'pay.result', path: '/pay/result', title: 'Payment result', section: 'pay', feature: 'pay', Component: ResultPage },
  { id: 'pay.review', path: '/pay/review', title: 'Review payment', section: 'pay', feature: 'pay', Component: ReviewPage },
  { id: 'pay.scan', path: '/pay/scan', title: 'Scan to pay', section: 'pay', feature: 'pay', palette: true, keywords: ['qr', 'lankaqr', 'merchant'], Component: ScanPage },
  { id: 'pay.scheduled', path: '/pay/scheduled', title: 'Scheduled payments', section: 'pay', feature: 'pay', palette: true, Component: ScheduledPage },
  { id: 'pay.transfer', path: '/pay/transfer', title: 'Send money', section: 'pay', feature: 'pay', palette: true, keywords: ['transfer', 'send', 'pay someone', 'cefts', 'slips', 'rtgs'], Component: TransferPage },
  { id: 'plan.financing', path: '/plan/financing', title: 'Financing', section: 'plan', feature: 'plan', palette: true, Component: FinancingPage },
  { id: 'plan.give', path: '/plan/give', title: 'Give', section: 'plan', feature: 'plan', palette: true, Component: GivePage },
  { id: 'plan.ijara', path: '/plan/financing/ijara', title: 'Ijara', section: 'plan', feature: 'plan', palette: true, Component: IjaraPage },
  { id: 'plan.investmentDetail', path: '/plan/investments/:id', title: 'Term investment', section: 'plan', feature: 'plan', Component: InvestmentDetailPage },
  { id: 'plan.investments', path: '/plan/investments', title: 'Term investments', section: 'plan', feature: 'plan', palette: true, Component: InvestmentsPage },
  { id: 'plan.murabaha', path: '/plan/financing/murabaha', title: 'Murabaha', section: 'plan', feature: 'plan', palette: true, Component: MurabahaPage },
  { id: 'plan.musharaka', path: '/plan/financing/musharaka', title: 'Diminishing Musharaka', section: 'plan', feature: 'plan', palette: true, Component: MusharakaPage },
  { id: 'plan.planHub', path: '/plan', title: 'Plan', section: 'plan', feature: 'plan', palette: true, Component: PlanHubPage },
  { id: 'plan.potDetail', path: '/plan/pots/:id', title: 'Pot', section: 'plan', feature: 'plan', Component: PotDetailPage },
  { id: 'plan.pots', path: '/plan/pots', title: 'Pots', section: 'plan', feature: 'plan', palette: true, Component: PotsPage },
  { id: 'plan.zakat', path: '/plan/zakat', title: 'Zakat', section: 'plan', feature: 'plan', palette: true, Component: ZakatPage },
];

export interface NavItem { section: NavSection; to: string; labelKey: StringKey; icon: LucideIcon }
/** Top bar and bottom bar. Pay sits in the centre of the bottom bar. */
export const NAV: NavItem[] = [
  { section: 'overview', to: '/', labelKey: 'nav.overview', icon: BookText },
  { section: 'accounts', to: '/accounts', labelKey: 'nav.accounts', icon: Landmark },
  { section: 'pay', to: '/pay', labelKey: 'nav.pay', icon: Send },
  { section: 'plan', to: '/plan', labelKey: 'nav.plan', icon: Target },
  { section: 'cards', to: '/cards', labelKey: 'nav.cards', icon: CreditCard },
];

export function sectionOf(pathname: string): Section | null {
  if (pathname === '/') return 'overview';
  const first = pathname.split('/')[1];
  if (first === 'accounts' || first === 'pay' || first === 'cards' || first === 'plan' || first === 'me') return first;
  if (first === 'insights') return 'plan';
  return null;
}

/** Typed URL builders. Never hand-write a path in a feature. */
const q = (o: Record<string, string | number | undefined>) => { const p = new URLSearchParams(); for (const [k, v] of Object.entries(o)) if (v !== undefined) p.set(k, String(v)); const s = p.toString(); return s ? `?${s}` : ''; };
export const paths = {
  overview: () => '/',
  signIn: () => '/sign-in',
  accounts: {
    list: () => '/accounts', detail: (id: string) => `/accounts/${id}`, history: (id: string, query?: { search?: string; txn?: string }) => `/accounts/${id}/history${q(query ?? {})}`,
    receipt: (txnId: string) => `/accounts/receipt/${txnId}`, profitStatement: (statementId?: string) => `/accounts/profit-statement${statementId ? `/${statementId}` : ''}`,
    statements: (accountId?: string) => `/accounts/statements${accountId ? `/${accountId}` : ''}`,
  },
  pay: {
    hub: () => '/pay', transfer: (query?: { payee?: string; from?: string; to?: string; amountMinor?: number }) => `/pay/transfer${q(query ?? {})}`, review: () => '/pay/review', result: () => '/pay/result',
    bills: (query?: { bill?: string }) => `/pay/bills${q(query ?? {})}`, scan: () => '/pay/scan', payees: () => '/pay/payees', scheduled: () => '/pay/scheduled',
  },
  cards: () => '/cards',
  plan: {
    hub: () => '/plan', zakat: () => '/plan/zakat', give: () => '/plan/give', pots: () => '/plan/pots', pot: (id: string) => `/plan/pots/${id}`,
    investments: () => '/plan/investments', investment: (id: string) => `/plan/investments/${id}`,
    financing: () => '/plan/financing', murabaha: () => '/plan/financing/murabaha', musharaka: () => '/plan/financing/musharaka', ijara: () => '/plan/financing/ijara',
  },
  insights: () => '/insights',
  me: { hub: () => '/me', notifications: () => '/me/notifications', security: () => '/me/security', devices: () => '/me/devices', limits: () => '/me/limits', settings: () => '/me/settings', help: () => '/me/help', branches: () => '/me/branches', about: () => '/me/about', fraud: () => '/me/help/fraud', licences: () => '/me/about/licences', privacy: () => '/me/privacy' },
} as const;

/** Data code returns AppTarget; this turns it into a URL. */
export function routeFor(t: AppTarget): string {
  switch (t.name) {
    case 'financing': return t.id === 'fin-mur-solar' ? paths.plan.murabaha() : t.id === 'fin-dm-home' ? paths.plan.musharaka() : t.id === 'fin-ijara-scooter' ? paths.plan.ijara() : paths.plan.financing();
    case 'zakat': return paths.plan.zakat();
    case 'payBills': return paths.pay.bills(t.id ? { bill: t.id } : undefined);
    case 'transaction': return paths.accounts.receipt(t.id);
    case 'pots': return t.id ? paths.plan.pot(t.id) : paths.plan.pots();
    case 'cards': return paths.cards();
    case 'notifications': return paths.me.notifications();
    case 'accounts': return t.id ? paths.accounts.detail(t.id) : paths.accounts.list();
  }
}
