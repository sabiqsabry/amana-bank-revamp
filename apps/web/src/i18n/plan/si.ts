// Plan and Insights, Sinhala draft (needs native review).
import { siHub } from './si.hub'; import { siZakat } from './si.zakat'; import { siGive } from './si.give'; import { siPots } from './si.pots'; import { siInvest } from './si.invest'; import { siFin } from './si.fin'; import { siInsights } from './si.insights';
export const planSi = { ...siHub, ...siZakat, ...siGive, ...siPots, ...siInvest, ...siFin, ...siInsights };
