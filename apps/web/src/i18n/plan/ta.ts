// Plan and Insights, Tamil draft (needs native review).
import { taHub } from './ta.hub'; import { taZakat } from './ta.zakat'; import { taGive } from './ta.give'; import { taPots } from './ta.pots'; import { taInvest } from './ta.invest'; import { taFin } from './ta.fin'; import { taInsights } from './ta.insights';
export const planTa = { ...taHub, ...taZakat, ...taGive, ...taPots, ...taInvest, ...taFin, ...taInsights };
