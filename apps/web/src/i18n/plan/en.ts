// Plan and Insights strings (English defines the keys). si/ta counterparts: plan/si.*.ts and plan/ta.*.ts.
import { hubEn } from './en.hub';
import { zakatEn } from './en.zakat';
import { giveEn } from './en.give';
import { potsEn } from './en.pots';
import { investEn } from './en.invest';
import { finEn } from './en.fin';
import { insightsEn } from './en.insights';
export const planEn = { ...hubEn, ...zakatEn, ...giveEn, ...potsEn, ...investEn, ...finEn, ...insightsEn } as const;
