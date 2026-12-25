// Deterministic, entirely fictional demo data for the UNOFFICIAL Amãna Bank redesign concept.
// Money is integer minor units (LKR cents). Run: node shared/generate-mock.mjs  (writes shared/mock-data.json)
import { writeFileSync } from 'node:fs';
import {
  roundHalfUp, addDays, addMonths, daysInMonth, dayNumber, ymd, parseYmd, monthKey,
  profitCredited, buildDmSchedule, chooseDmInstalment, buildMurabahaSchedule, nisabMinor, zakatDue, roundUpMinor,
} from './finance.mjs';
import { contracts, faqs, TRANSLATION_REVIEW_NOTE, SHARIAH_DISCLAIMER } from './content.mjs';

// ---------- seeded PRNG ----------
let _s = 1448;
const rand = () => { _s |= 0; _s = (_s + 0x6d2b79f5) | 0; let t = Math.imul(_s ^ (_s >>> 15), 1 | _s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rnd = (a, b) => a + Math.floor(rand() * (b - a + 1));
const pick = (arr) => arr[rnd(0, arr.length - 1)];
const L = (lkr) => Math.round(lkr * 100); // LKR -> cents
const pad = (n, w = 2) => String(n).padStart(w, '0');
const digits = (n) => Array.from({ length: n }, () => rnd(0, 9)).join('');

// ---------- the world's clock ----------
const NOW = '2026-12-24T09:30:00+05:30'; // = 2026-12-24T04:00:00Z
const TODAY = '2026-12-24';
const WINDOW_START = '2026-06-24';
const NOW_TIME = '09:30';

// ---------- static reference data ----------
const banks = ['Amãna Bank', 'Bank of Ceylon', 'Commercial Bank', 'DFCC Bank', 'Hatton National Bank', 'National Development Bank', 'National Savings Bank', 'Nations Trust Bank', 'Pan Asia Bank', "People's Bank", 'Sampath Bank', 'Seylan Bank', 'Union Bank'];

const rails = [
  { id: 'AMANA_INTERNAL', name: 'Amãna to Amãna', feeMinor: 0, minMinor: 100, maxMinor: 500000000, arrival: 'Instant', cutoff: null, note: 'Own accounts and other Amãna customers. Demo limits.' },
  { id: 'CEFTS', name: 'CEFTS', feeMinor: 2500, minMinor: 100, maxMinor: 50000000, arrival: 'Within minutes, any day', cutoff: null, note: 'Common Electronic Fund Transfer Switch. Fee and limit are demo values.' },
  { id: 'SLIPS', name: 'SLIPS', feeMinor: 1500, minMinor: 100, maxMinor: 500000000, arrival: 'Next business day', cutoff: '14:00', note: 'Batch service. Fee and cut-off are demo values.' },
  { id: 'RTGS', name: 'RTGS', feeMinor: 30000, minMinor: 50000000, maxMinor: 100000000000, arrival: 'Same business day', cutoff: '15:30', note: 'High-value, minimum Rs 500,000 (demo). Fee and cut-off are demo values.' },
  { id: 'LANKAQR', name: 'LANKAQR', feeMinor: 0, minMinor: 100, maxMinor: 10000000, arrival: 'Instant', cutoff: null, note: 'Scan-to-pay at merchants. Simulated in this concept.' },
  { id: 'CARD_POS', name: 'Visa debit at merchant', feeMinor: 0, minMinor: 100, maxMinor: 25000000, arrival: 'Authorised instantly, settles in 1 to 3 days', cutoff: null, note: 'Daily POS limit Rs 250,000.' },
  { id: 'CARD_ATM', name: 'ATM withdrawal', feeMinor: 0, minMinor: 100000, maxMinor: 20000000, arrival: 'Instant', cutoff: null, note: 'Daily ATM limit Rs 200,000.' },
  { id: 'BILL', name: 'Bill payment', feeMinor: 0, minMinor: 100, maxMinor: 500000000, arrival: 'Same day', cutoff: null, note: 'Utilities and telecom.' },
  { id: 'STANDING', name: 'Standing instruction', feeMinor: 0, minMinor: 100, maxMinor: 500000000, arrival: 'On the due date', cutoff: null, note: 'Scheduled by you.' },
  { id: 'BANK', name: 'Amãna', feeMinor: 0, minMinor: 0, maxMinor: 0, arrival: 'n/a', cutoff: null, note: 'Entries made by the bank, for example profit credits.' },
];
const purposes = ['Family support', 'Rent', 'Goods and services', 'Education', 'Medical', 'Gift', 'Charity (Sadaqah)', 'Other'];

const payees = [
  { id: 'pay-1', name: 'Fathima Nazeer', nickname: 'Umma', bankName: 'Sampath Bank', branch: 'Wellawatte', accountNumber: '100488327715', isAmana: false, favourite: true, addedOn: '2020-01-12' },
  { id: 'pay-2', name: 'Rizwan Nazeer', nickname: 'Rizwan', bankName: 'Hatton National Bank', branch: 'Dehiwala', accountNumber: '058010042278', isAmana: false, favourite: true, addedOn: '2020-03-02' },
  { id: 'pay-3', name: 'Lotus Hill International School (demo)', nickname: 'School fees', bankName: 'Commercial Bank', branch: 'Colombo 7', accountNumber: '800311265407', isAmana: false, favourite: true, addedOn: '2023-09-01' },
  { id: 'pay-4', name: 'Nusrath Ismail', nickname: 'Nusrath', bankName: 'Amãna Bank', branch: 'Maradana', accountNumber: '110055620481', isAmana: true, favourite: false, addedOn: '2022-05-19' },
  { id: 'pay-5', name: 'Kirulapone Plumbing Works (demo)', nickname: 'Plumber', bankName: 'Bank of Ceylon', branch: 'Kirulapone', accountNumber: '007120558834', isAmana: false, favourite: false, addedOn: '2025-08-07' },
  { id: 'pay-6', name: 'Mr R Silva (tenant)', nickname: 'Tenant, Dehiwala', bankName: "People's Bank", branch: 'Dehiwala', accountNumber: '147200336619', isAmana: false, favourite: false, addedOn: '2024-02-20' },
];

const billers = [
  { id: 'biller-ceb', name: 'Ceylon Electricity Board', short: 'CEB', category: 'Electricity', referenceLabel: 'CEB account number', referenceHint: '10 digits' },
  { id: 'biller-leco', name: 'Lanka Electricity Company', short: 'LECO', category: 'Electricity', referenceLabel: 'LECO account number', referenceHint: '10 digits' },
  { id: 'biller-slt', name: 'SLT-Mobitel (fixed line and fibre)', short: 'SLT', category: 'Telephone and internet', referenceLabel: 'Telephone number', referenceHint: '011 followed by 7 digits' },
  { id: 'biller-dialog', name: 'Dialog Axiata', short: 'Dialog', category: 'Mobile', referenceLabel: 'Mobile number', referenceHint: '077 or 076 followed by 7 digits' },
  { id: 'biller-mobitel', name: 'Mobitel', short: 'Mobitel', category: 'Mobile', referenceLabel: 'Mobile number', referenceHint: '071 or 070 followed by 7 digits' },
  { id: 'biller-nwsdb', name: 'National Water Supply and Drainage Board', short: 'NWSDB', category: 'Water', referenceLabel: 'Account number', referenceHint: 'As on your bill' },
  { id: 'biller-gas', name: 'LankaHearth Gas (demo)', short: 'LankaHearth', category: 'Cooking gas', referenceLabel: 'Customer number', referenceHint: 'As on your delivery slip' },
];
const billAccounts = [
  { id: 'bill-ceb', billerId: 'biller-ceb', nickname: 'Apartment electricity', reference: '0123456789', typicalAmountMinor: L(10500), dueDay: 14 },
  { id: 'bill-slt', billerId: 'biller-slt', nickname: 'Home fibre', reference: '0112345678', typicalAmountMinor: L(6150), dueDay: 10 },
  { id: 'bill-dialog', billerId: 'biller-dialog', nickname: 'My mobile', reference: '0770000134', typicalAmountMinor: L(2450), dueDay: 8 },
  { id: 'bill-nwsdb', billerId: 'biller-nwsdb', nickname: 'Apartment water', reference: '4021 118 77', typicalAmountMinor: L(1380), dueDay: 12 },
  { id: 'bill-gas', billerId: 'biller-gas', nickname: 'Cooking gas', reference: 'LH-30981', typicalAmountMinor: L(3900), dueDay: 20 },
];

const merchants = {
  groceries: [
    { name: 'Hill Street Grocers', city: 'Colombo 4', mcc: '5411' },
    { name: 'Cinnamon Mart Supermarket', city: 'Colombo 6', mcc: '5411' },
    { name: 'Bambalapitiya Fresh Market', city: 'Colombo 4', mcc: '5499' },
  ],
  pharmacy: [{ name: 'Healthguard Pharmacy', city: 'Colombo 4', mcc: '5912' }, { name: 'Ceylon Care Pharmacy', city: 'Colombo 6', mcc: '5912' }],
  fuel: [{ name: 'Narahenpita Fuel Station (demo)', city: 'Colombo 5', mcc: '5541' }, { name: 'Galle Road Fuel Stop (demo)', city: 'Colombo 4', mcc: '5541' }],
  dining: [{ name: 'Pettah Spice Kitchen', city: 'Colombo 11', mcc: '5812' }, { name: 'Galle Face Chai House', city: 'Colombo 3', mcc: '5814' }, { name: 'Bambalapitiya Bakery', city: 'Colombo 4', mcc: '5462' }],
  qr: [{ name: 'Colombo 4 Juice Bar', city: 'Colombo 4', mcc: '5814' }, { name: 'Dehiwala Fish Market Stall 12', city: 'Dehiwala', mcc: '5499' }, { name: 'Kirulapone Hardware (demo)', city: 'Colombo 5', mcc: '5200' }],
  shopping: [{ name: 'Fort Fabrics (demo)', city: 'Colombo 1', mcc: '5651' }, { name: 'Lanka Books and Stationers (demo)', city: 'Colombo 4', mcc: '5942' }],
  taxi: [{ name: 'RideLanka (demo)', city: 'Colombo', mcc: '4121' }],
};

const charities = [
  { id: 'ch-hope', name: 'Hope Orphan Home, Kalutara (demo)', cause: 'Orphan care', description: 'Fictional charity for the demo. Meals, schooling and care for children.', zakatEligible: true, registration: { status: 'demo', label: 'demo', note: 'Fictional organisation. Not a real registration.' } },
  { id: 'ch-dialysis', name: 'Sunrise Dialysis Fund (demo)', cause: 'Health', description: 'Fictional charity for the demo. Pays for dialysis sessions.', zakatEligible: true, registration: { status: 'demo', label: 'demo', note: 'Fictional organisation. Not a real registration.' } },
  { id: 'ch-scholar', name: 'Bright Futures Scholarship Trust (demo)', cause: 'Education', description: 'Fictional charity for the demo. School and university scholarships.', zakatEligible: true, registration: { status: 'demo', label: 'demo', note: 'Fictional organisation. Not a real registration.' } },
  { id: 'ch-kitchen', name: 'Ceylon Relief Kitchen (demo)', cause: 'Relief', description: 'Fictional charity for the demo. Cooked meals during floods and hardship.', zakatEligible: false, registration: { status: 'demo', label: 'demo', note: 'Fictional organisation. Not a real registration.' } },
  { id: 'ch-wells', name: 'Village Water Wells Fund (demo)', cause: 'Water', description: 'Fictional charity for the demo. Wells and pumps for rural villages.', zakatEligible: false, registration: { status: 'demo', label: 'demo', note: 'Fictional organisation. Not a real registration.' } },
];

// ---------- financing definitions ----------
const DM = { unitMinor: L(1000), totalUnits: 18000, bankUnits0: 11700, rentRateBps: 850, months: 240, firstDueDate: '2025-03-05' };
DM.targetInstalment = chooseDmInstalment(DM);
const dmRows = buildDmSchedule(DM);
const DM_PAID = 22;
const MUR = { costMinor: L(295000), marginMinor: L(41000), count: 24, firstDueDate: '2026-01-18' };
const murRows = buildMurabahaSchedule(MUR);
const MUR_PAID = 11; // instalment 12 (18 Dec) failed and is overdue
const IJ = { rentalMinor: L(20500), count: 36, firstDueDate: '2026-02-12', assetCostMinor: L(650000) };
const ijRows = Array.from({ length: IJ.count }, (_, i) => ({ no: i + 1, dueDate: addMonths(IJ.firstDueDate, i), rentalMinor: IJ.rentalMinor }));
const IJ_PAID = 11;

// ---------- transaction events ----------
let SEQ = 0;
const events = [];
const pairSeq = new Map();
const ev = (o) => { const seq = ++SEQ; const pk = o.meta?.pairKey; if (pk && !pairSeq.has(pk)) pairSeq.set(pk, seq); events.push({ seq, tsSeq: pk ? pairSeq.get(pk) : seq, status: 'completed', meta: {}, tags: [], counterparty: null, ...o }); return events[events.length - 1]; };
const inWindow = (d) => d >= WINDOW_START && d <= TODAY;
const timeOk = (d, t) => d < TODAY || t <= NOW_TIME;
const months = []; for (let m = 6; m <= 12; m++) months.push(`2026-${pad(m)}`);
const dayIn = (mk, dom) => ymd(+mk.slice(0, 4), +mk.slice(5), Math.min(dom, daysInMonth(+mk.slice(0, 4), +mk.slice(5))));
const hhmm = (h, m) => `${pad(h)}:${pad(m)}`;
const SAV = 'acc-sav', CUR = 'acc-cur', TI = 'acc-ti';

for (const mk of months) {
  const at = (dom) => dayIn(mk, dom);
  const add = (dom, time, o) => { const d = at(dom); if (inWindow(d) && timeOk(d, time)) return ev({ date: d, time, ...o }); };

  add(24, '06:10', { accountId: SAV, amount: L(395000), description: 'Salary', counterparty: { name: 'Colombo Harbour Audit Associates (demo)', bank: 'Commercial Bank' }, category: 'income', rail: 'SLIPS', tags: ['salary'] });
  add(3, '10:20', { accountId: SAV, amount: L(45000), description: 'Rent received, Dehiwala house', counterparty: { name: 'Mr R Silva (tenant)', bank: "People's Bank", account: '147200336619' }, category: 'income', rail: 'CEFTS', meta: { payeeId: 'pay-6' }, tags: ['rent'] });
  // own-account top-up savings -> current
  const mkPair = (d, time, amt, label) => { if (!(inWindow(d) && timeOk(d, time))) return; const key = `tu-${d}`; ev({ date: d, time, accountId: SAV, amount: -amt, description: label, counterparty: { name: 'Amãna Current', bank: 'Amãna Bank' }, category: 'transfer', rail: 'AMANA_INTERNAL', meta: { pairKey: key } }); ev({ date: d, time, accountId: CUR, amount: amt, description: label.replace('to Amãna Current', 'from Amãna Savings'), counterparty: { name: 'Amãna Savings', bank: 'Amãna Bank' }, category: 'transfer', rail: 'AMANA_INTERNAL', meta: { pairKey: key } }); };
  mkPair(at(2), '07:45', L(30000), 'Top-up to Amãna Current');
  // financing
  const dm = dmRows.find((r) => r.dueDate.startsWith(mk) && r.no <= DM_PAID);
  if (dm && inWindow(dm.dueDate)) ev({ date: dm.dueDate, time: '06:00', accountId: SAV, amount: -dm.instalmentMinor, description: `Home finance instalment ${dm.no}`, counterparty: { name: 'Amãna Bank, Home Finance (Diminishing Musharaka)' }, category: 'financing', rail: 'STANDING', meta: { financingId: 'fin-dm-home', instalmentNo: dm.no }, tags: ['home-finance'] });
  const ij = ijRows.find((r) => r.dueDate.startsWith(mk) && r.no <= IJ_PAID);
  if (ij && inWindow(ij.dueDate)) ev({ date: ij.dueDate, time: '06:05', accountId: SAV, amount: -ij.rentalMinor, description: `Scooter lease rental ${ij.no}`, counterparty: { name: 'Amãna Bank, Ijara' }, category: 'financing', rail: 'STANDING', meta: { financingId: 'fin-ijara-scooter', instalmentNo: ij.no } });
  const mu = murRows.find((r) => r.dueDate.startsWith(mk));
  if (mu && inWindow(mu.dueDate)) {
    if (mu.no <= MUR_PAID) ev({ date: mu.dueDate, time: '06:00', accountId: CUR, amount: -mu.amountMinor, description: `Easy Payment Plan instalment ${mu.no}`, counterparty: { name: 'Amãna Bank, Easy Payment Plan (Murabaha)' }, category: 'financing', rail: 'STANDING', meta: { financingId: 'fin-mur-solar', instalmentNo: mu.no } });
    else if (mu.no === MUR_PAID + 1) ev({ date: mu.dueDate, time: '06:00', accountId: CUR, amount: -mu.amountMinor, status: 'failed', description: `Easy Payment Plan instalment ${mu.no}`, counterparty: { name: 'Amãna Bank, Easy Payment Plan (Murabaha)' }, category: 'financing', rail: 'STANDING', meta: { financingId: 'fin-mur-solar', instalmentNo: mu.no, failureReason: 'Not enough available in Amãna Current when the standing instruction ran. The price does not change and no late-payment fee is added.' }, tags: ['failed-si'] });
  }
  // bills from current
  const bill = (dom, time, billId, amt, name) => add(dom, time, { accountId: CUR, amount: -amt, description: name, counterparty: { name: billers.find((b) => b.id === billAccounts.find((x) => x.id === billId).billerId).name }, category: 'bills', rail: 'BILL', meta: { billAccountId: billId } });
  bill(8, '07:15', 'bill-dialog', L(2450), 'Dialog mobile');
  bill(10, '07:15', 'bill-slt', L(6150), 'SLT fibre');
  bill(12, '07:15', 'bill-nwsdb', L(1380), 'Water bill');
  bill(14, '07:15', 'bill-ceb', L(rnd(8200, 13900) + 0.5 * rnd(0, 1)), 'Electricity bill');
  if (['2026-07', '2026-09', '2026-11'].includes(mk)) bill(20, '16:40', 'bill-gas', L(3900), 'Cooking gas');
  // school fees
  if (mk === '2026-09') { ev({ date: '2026-09-02', time: '11:05', accountId: SAV, amount: -L(48500), description: 'School fees, Term 3', counterparty: { name: 'Lotus Hill International School (demo)', bank: 'Commercial Bank', account: '800311265407' }, category: 'education', rail: 'CEFTS', meta: { payeeId: 'pay-3', feeKey: 'fee-sf1' } }); }
  if (mk === '2026-12') { ev({ date: '2026-12-12', time: '10:30', accountId: SAV, amount: -L(47000), description: 'School fees, Term 1 2027', counterparty: { name: 'Lotus Hill International School (demo)', bank: 'Commercial Bank', account: '800311265407' }, category: 'education', rail: 'CEFTS', meta: { payeeId: 'pay-3', feeKey: 'fee-sf2' } }); }
  // family transfer
  { const d = at(rnd(6, 9)); const t = hhmm(rnd(18, 20), rnd(0, 59)); if (inWindow(d) && timeOk(d, t)) ev({ date: d, time: t, accountId: SAV, amount: -L(40000), description: 'Support for Umma', counterparty: { name: 'Fathima Nazeer', bank: 'Sampath Bank', account: '100488327715' }, category: 'transfer', rail: 'CEFTS', meta: { payeeId: 'pay-1', feeKey: `fee-fam-${mk}`, purpose: 'Family support' } }); }

  // random card / QR spending in this month
  const avail = []; for (let d = 1; d <= daysInMonth(+mk.slice(0, 4), +mk.slice(5)); d++) { const ds = at(d); if (inWindow(ds) && ds < TODAY) avail.push(ds); }
  const scale = avail.length / daysInMonth(+mk.slice(0, 4), +mk.slice(5));
  const spend = (n, kind, lo, hi, cat, rails2) => { const cnt = Math.max(0, Math.round(n * scale)); for (let i = 0; i < cnt; i++) { const d = pick(avail); const m = pick(merchants[kind]); const rail = pick(rails2); const amt = L(rnd(lo, hi) + pick([0, 0, 0.5, 0.25, 0.75])); ev({ date: d, time: hhmm(rnd(8, 21), rnd(0, 59)), accountId: SAV, amount: -amt, description: m.name, counterparty: { name: m.name, merchant: { ...m, qrId: rail === 'LANKAQR' ? `LQR-${digits(8)}` : null } }, category: cat, rail, meta: { merchant: { ...m, qrId: rail === 'LANKAQR' ? `LQR-${digits(8)}` : null } } }); } };
  spend(2.5, 'groceries', 3200, 14500, 'groceries', ['CARD_POS', 'CARD_POS', 'LANKAQR']);
  spend(1, 'pharmacy', 1800, 6900, 'health', ['CARD_POS']);
  spend(1.2, 'fuel', 5000, 9500, 'transport', ['CARD_POS']);
  spend(1.5, 'dining', 1400, 6200, 'dining', ['CARD_POS', 'LANKAQR']);
  spend(1, 'qr', 600, 4800, 'shopping', ['LANKAQR']);
  spend(1, 'shopping', 4500, 18000, 'shopping', ['CARD_POS']);
  spend(0.7, 'taxi', 650, 2400, 'transport', ['CARD_POS']);
  { const d = pick(avail); if (d) ev({ date: d, time: hhmm(rnd(9, 17), rnd(0, 59)), accountId: SAV, amount: -L(pick([20000, 30000])), description: 'ATM withdrawal', counterparty: { name: 'Amãna ATM, Bambalapitiya (demo)' }, category: 'cash', rail: 'CARD_ATM' }); }
}
// one-offs
ev({ date: '2026-08-20', time: '19:10', accountId: SAV, amount: -L(30000), description: 'Top-up to Amãna Current', counterparty: { name: 'Amãna Current', bank: 'Amãna Bank' }, category: 'transfer', rail: 'AMANA_INTERNAL', meta: { pairKey: 'tu-extra-aug' } });
ev({ date: '2026-08-20', time: '19:10', accountId: CUR, amount: L(30000), description: 'Top-up from Amãna Savings', counterparty: { name: 'Amãna Savings', bank: 'Amãna Bank' }, category: 'transfer', rail: 'AMANA_INTERNAL', meta: { pairKey: 'tu-extra-aug' } });
ev({ date: '2026-12-22', time: '18:20', accountId: SAV, amount: -L(50000), description: 'Top-up to Amãna Current', counterparty: { name: 'Amãna Current', bank: 'Amãna Bank' }, category: 'transfer', rail: 'AMANA_INTERNAL', meta: { pairKey: 'tu-extra-dec' } });
ev({ date: '2026-12-22', time: '18:20', accountId: CUR, amount: L(50000), description: 'Top-up from Amãna Savings', counterparty: { name: 'Amãna Savings', bank: 'Amãna Bank' }, category: 'transfer', rail: 'AMANA_INTERNAL', meta: { pairKey: 'tu-extra-dec' } });
// term investment opening
ev({ date: '2026-10-05', time: '11:40', accountId: SAV, amount: -L(1000000), description: 'Term Investment opened (12 months)', counterparty: { name: 'Amãna Term Investment', bank: 'Amãna Bank' }, category: 'savings', rail: 'AMANA_INTERNAL', meta: { pairKey: 'ti-open' } });
ev({ date: '2026-10-05', time: '11:40', accountId: TI, amount: L(1000000), description: 'Term Investment opened (12 months)', counterparty: { name: 'Amãna Savings', bank: 'Amãna Bank' }, category: 'savings', rail: 'AMANA_INTERNAL', meta: { pairKey: 'ti-open' } });
// giving: donations paid out of the Giving pot
ev({ date: '2026-10-09', time: '13:15', accountId: SAV, amount: -L(3000), description: 'Sadaqah, Hope Orphan Home (demo)', counterparty: { name: 'Hope Orphan Home, Kalutara (demo)', charityId: 'ch-hope' }, category: 'giving', rail: 'AMANA_INTERNAL', meta: { potId: 'pot-giving', charityId: 'ch-hope' }, tags: ['sadaqah'] });
ev({ date: '2026-12-04', time: '09:50', accountId: SAV, amount: -L(2500), description: 'Sadaqah, Ceylon Relief Kitchen (demo)', counterparty: { name: 'Ceylon Relief Kitchen (demo)', charityId: 'ch-kitchen' }, category: 'giving', rail: 'AMANA_INTERNAL', meta: { potId: 'pot-giving', charityId: 'ch-kitchen' }, tags: ['sadaqah'] });
// pending / held / failed (recent)
ev({ date: '2026-12-23', time: '17:42', accountId: SAV, amount: -L(1240), status: 'pending', description: 'Bambalapitiya Bakery', counterparty: { name: 'Bambalapitiya Bakery', merchant: { ...merchants.dining[2], qrId: null } }, category: 'dining', rail: 'CARD_POS', meta: { merchant: { ...merchants.dining[2], qrId: null }, note: 'Card authorisation. It will settle in 1 to 3 days.' } });
ev({ date: '2026-12-23', time: '18:05', accountId: SAV, amount: -L(8000), status: 'held', description: 'Narahenpita Fuel Station (demo): pre-authorisation', counterparty: { name: 'Narahenpita Fuel Station (demo)', merchant: { ...merchants.fuel[0], qrId: null } }, category: 'transport', rail: 'CARD_POS', meta: { holdExpiresAt: '2026-12-26T18:05:00+05:30', note: 'A hold, not a charge. The final amount replaces it when the merchant settles.' } });
ev({ date: '2026-12-24', time: '08:45', accountId: SAV, amount: -L(25000), status: 'pending', description: 'Transfer to Rizwan', counterparty: { name: 'Rizwan Nazeer', bank: 'Hatton National Bank', account: '058010042278' }, category: 'transfer', rail: 'CEFTS', meta: { payeeId: 'pay-2', purpose: 'Family support', note: 'Waiting for the receiving bank to confirm. Money has left your available balance; you will see the result here.' } });
ev({ date: '2026-12-23', time: '12:13', accountId: SAV, amount: -L(48500), status: 'failed', description: 'ShopGlobal Ltd (overseas)', counterparty: { name: 'ShopGlobal Ltd', merchant: { name: 'ShopGlobal Ltd', city: 'Overseas', mcc: '5999', qrId: null } }, category: 'shopping', rail: 'CARD_POS', meta: { failureReason: 'Declined: overseas payments are switched off for this card.', note: 'Security alert sent.' } });
ev({ date: '2026-11-21', time: '12:35', accountId: SAV, amount: -L(1850), status: 'failed', description: 'Colombo 4 Juice Bar', counterparty: { name: 'Colombo 4 Juice Bar', merchant: { ...merchants.qr[0], qrId: 'LQR-40418822' } }, category: 'dining', rail: 'LANKAQR', meta: { merchant: { ...merchants.qr[0], qrId: 'LQR-40418822' }, failureReason: 'The merchant did not confirm in time. You were not charged.' } });

// ---------- ordering, fees, ids ----------
const timeOf = (e) => `${e.date}T${e.time}:${pad((e.tsSeq ?? e.seq) % 60)}`;
function sortEvents(list) { return list.sort((a, b) => (timeOf(a) < timeOf(b) ? -1 : timeOf(a) > timeOf(b) ? 1 : a.seq - b.seq)); }
// fee events for transfers that carry feeKey (completed or pending: pending ones get no fee yet)
for (const e of [...events]) if (e.meta.feeKey && e.status === 'completed') { const r = rails.find((x) => x.id === e.rail); ev({ date: e.date, time: e.time, accountId: e.accountId, amount: -r.feeMinor, description: `${r.name} fee (demo)`, counterparty: { name: 'Amãna Bank' }, category: 'fees', rail: e.rail, meta: { parentSeq: e.seq } }); }

const savingsBase = events.filter((e) => e.accountId === SAV);
const profitMonths = ['2026-07', '2026-08', '2026-09', '2026-10', '2026-11'];
const announced = [ // customer-visible, announced after each month; DEMO figures
  ['2025-12', 830], ['2026-01', 825], ['2026-02', 835], ['2026-03', 840], ['2026-04', 845], ['2026-05', 840],
  ['2026-06', 835], ['2026-07', 830], ['2026-08', 835], ['2026-09', 845], ['2026-10', 850], ['2026-11', 845],
].map(([month, grossRateBps]) => ({ month, grossRateBps, announcedOn: addDays(addMonths(`${month}-01`, 1), 0), customerRatioPct: 60 }));
const SAV_RATIO = 60;

function runRunning(sorted, accountId, opening) { let bal = opening; for (const e of sorted) if (e.accountId === accountId) { if (e.status === 'completed') { bal += e.amount; e.balanceAfter = bal; } else e.balanceAfter = null; } return bal; }

function buildSavings(opening) {
  const pending = events.filter((e) => e.accountId === SAV && !e.profitEntry).slice();
  const profit = [];
  for (const mk of profitMonths) {
    const all = sortEvents([...pending, ...profit]);
    runRunning(all, SAV, opening);
    const y = +mk.slice(0, 4), m = +mk.slice(5), days = daysInMonth(y, m);
    const start = ymd(y, m, 1), end = ymd(y, m, days);
    const closingOn = (d) => { let b = opening; for (const e of all) if (e.accountId === SAV && e.status === 'completed' && e.date <= d) b = e.balanceAfter; return b; };
    let sum = 0; for (let d = 1; d <= days; d++) sum += closingOn(ymd(y, m, d));
    const avg = roundHalfUp(sum, days);
    const ann = announced.find((a) => a.month === mk);
    const p = profitCredited({ avgDailyBalance: avg, grossRateBps: ann.grossRateBps, customerRatioPct: SAV_RATIO, days });
    const creditDate = addDays(end, 1);
    profit.push({ seq: 100000 + profit.length, date: creditDate, time: '08:30', accountId: SAV, amount: p, status: 'completed', description: `Profit credited for ${['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][m]} 2026`, counterparty: { name: 'Amãna Bank, Mudaraba profit' }, category: 'profit', rail: 'BANK', meta: { profitMonth: mk }, tags: ['profit'], profitEntry: true,
      _ph: { month: mk, periodStart: start, periodEnd: end, days, dailyBalanceSum: sum, avgDailyBalance: avg, openingBalance: closingOn(addDays(start, -1)), closingBalance: closingOn(end), poolGrossRateBps: ann.grossRateBps, customerRatioPct: SAV_RATIO } });
  }
  const all = sortEvents([...pending, ...profit]);
  const final = runRunning(all, SAV, opening);
  return { all, profit, final };
}
const SAV_TARGET = L(1486935.4);
let savOpen = L(1500000), built;
for (let i = 0; i < 40; i++) { built = buildSavings(savOpen); const diff = SAV_TARGET - built.final; if (Math.abs(diff) <= 5) break; savOpen += diff; } // lands within a few cents of the target; rounding in profit credits makes exact convergence unnecessary
if (Math.abs(SAV_TARGET - built.final) > 5) throw new Error('savings opening did not converge');
const profitEvents = built.profit;

// current account opening: balance just before the failed standing instruction is Rs 12,900.00 (below the Rs 14,000 instalment)
const nonSav = events.filter((e) => e.accountId !== SAV);
const merged = sortEvents([...built.all, ...nonSav]);
const failedMur = merged.find((e) => e.accountId === CUR && e.status === 'failed');
const curBefore = merged.filter((e) => e.accountId === CUR && e.status === 'completed' && merged.indexOf(e) < merged.indexOf(failedMur)).reduce((s, e) => s + e.amount, 0);
const curOpen = L(12900) - curBefore;
runRunning(merged, CUR, curOpen);
runRunning(merged, TI, 0);
const curFinal = merged.filter((e) => e.accountId === CUR && e.status === 'completed').slice(-1)[0].balanceAfter;

// ids
merged.forEach((e, i) => { e.id = `txn-${pad(i + 1, 4)}`; });
const bySeq = new Map(merged.map((e) => [e.seq, e]));
const refFor = (e) => {
  const d = e.date.replace(/-/g, '').slice(2);
  switch (e.rail) { case 'CEFTS': return `CF${d}${digits(6)}`; case 'SLIPS': return `SL${d}${digits(6)}`; case 'LANKAQR': return `LQ${d}${digits(6)}`; case 'CARD_POS': case 'CARD_ATM': return `RRN${digits(12)}`; case 'BILL': return `BP${d}${digits(6)}`; case 'STANDING': return `SI${d}${digits(6)}`; case 'BANK': return `PR${d}${digits(6)}`; default: return `IT${d}${digits(6)}`; }
};
const pairs = new Map();
for (const e of merged) if (e.meta.pairKey) { (pairs.get(e.meta.pairKey) || pairs.set(e.meta.pairKey, []).get(e.meta.pairKey)).push(e); }
// round-ups (Sadaqah) on completed card/QR spends, capped per month
const RU = { enabled: true, incrementMinor: L(50), monthlyCapMinor: L(1500), potId: 'pot-giving' };
const ruByMonth = {};
for (const e of merged) {
  if (e.accountId === SAV && e.status === 'completed' && (e.rail === 'CARD_POS' || e.rail === 'LANKAQR') && e.amount < 0) {
    let ru = roundUpMinor(-e.amount, RU.incrementMinor); const mk = monthKey(e.date);
    ru = Math.min(ru, RU.monthlyCapMinor - (ruByMonth[mk] || 0)); if (ru > 0) { ruByMonth[mk] = (ruByMonth[mk] || 0) + ru; e.meta.roundUpMinor = ru; }
  }
}

const transactions = merged.map((e) => {
  const meta = { ...e.meta }; delete meta.pairKey; delete meta.feeKey; delete meta.parentSeq;
  if (e.meta.pairKey) { const other = pairs.get(e.meta.pairKey).find((x) => x !== e); if (other) meta.counterTxnId = other.id; }
  if (e.meta.parentSeq) meta.parentTxnId = bySeq.get(e.meta.parentSeq).id;
  return {
    id: e.id, accountId: e.accountId, postedAt: `${timeOf(e)}+05:30`, valueDate: e.date, direction: e.amount < 0 ? 'debit' : 'credit', amount: e.amount, currency: 'LKR',
    description: e.description, counterparty: e.counterparty, category: e.category, rail: e.rail, reference: refFor(e), status: e.status,
    balanceAfter: e.balanceAfter ?? null, tags: e.tags, meta,
  };
}).sort((a, b) => (a.id < b.id ? 1 : -1)); // newest first
const txById = new Map(transactions.map((t) => [t.id, t]));

// ---------- accounts ----------
const sumBy = (acc, f) => transactions.filter((t) => t.accountId === acc && f(t)).reduce((s, t) => s + (t.amount < 0 ? -t.amount : 0), 0);
const holdsOf = (acc) => sumBy(acc, (t) => t.status === 'pending' || t.status === 'held');
const lastBal = (acc, open) => { const p = transactions.filter((t) => t.accountId === acc && t.status === 'completed'); return p.length ? p[0].balanceAfter : open; };

// ---------- pots (sub-ledgers of savings) ----------
let plN = 0;
const entry = (potId, at, amount, kind, extra = {}) => ({ id: `pl-${pad(++plN, 4)}`, potId, at, amount, kind, txnId: null, note: null, ...extra });
const ledger = { hajj: [], eid: [], emergency: [], giving: [] };
const HAJJ = { target: L(3600000), months: 64, start: '2026-01', monthly: L(56250) };
const hajjActual = { '2026-01': 56250, '2026-02': 56250, '2026-03': 30000, '2026-04': 56250, '2026-05': 56250, '2026-06': 56250, '2026-07': 56250, '2026-08': 56250, '2026-09': 56250, '2026-10': 56250, '2026-11': 56250 };
for (const [mk, v] of Object.entries(hajjActual)) ledger.hajj.push(entry('pot-hajj', `${mk}-26T09:00:00+05:30`, L(v), 'contribution'));
ledger.hajj.push(entry('pot-hajj', '2026-09-10T20:15:00+05:30', L(40000), 'topup', { note: 'Extra from a work bonus' }));
ledger.emergency.push(entry('pot-emergency', '2026-01-05T09:00:00+05:30', L(200000), 'initial'));
for (let m = 1; m <= 11; m++) ledger.emergency.push(entry('pot-emergency', `2026-${pad(m)}-26T09:00:00+05:30`, L(15000), 'contribution'));
for (const m of [8, 9, 10, 11]) ledger.eid.push(entry('pot-eid', `2026-${pad(m)}-26T09:00:00+05:30`, L(15000), 'contribution'));
ledger.giving.push(entry('pot-giving', '2026-06-24T00:30:00+05:30', L(2000), 'initial'));
for (const mk of ['2026-06', '2026-07', '2026-08', '2026-09', '2026-10', '2026-11']) ledger.giving.push(entry('pot-giving', `${mk}-26T09:00:00+05:30`, L(1000), 'contribution'));
for (const t of [...transactions].reverse()) {
  if (t.meta.roundUpMinor) ledger.giving.push(entry('pot-giving', t.postedAt, t.meta.roundUpMinor, 'roundup', { txnId: t.id, note: `Round-up on ${t.description}` }));
  if (t.meta.potId === 'pot-giving' && t.amount < 0) ledger.giving.push(entry('pot-giving', t.postedAt, t.amount, 'payout', { txnId: t.id, note: t.description }));
}
for (const k of Object.keys(ledger)) ledger[k].sort((a, b) => (a.at < b.at ? -1 : a.at > b.at ? 1 : a.id < b.id ? -1 : 1));
// re-number ledger ids chronologically per file
plN = 0; const allLedger = Object.values(ledger).flat().sort((a, b) => (a.at < b.at ? -1 : a.at > b.at ? 1 : 0)); allLedger.forEach((l) => { l.id = `pl-${pad(++plN, 4)}`; });
let run;
const withRunning = (arr) => { run = 0; return arr.map((l) => { run += l.amount; return { ...l, balanceAfter: run }; }); };
const potBal = (arr) => arr.reduce((s, l) => s + l.amount, 0);

const planSeries = Array.from({ length: HAJJ.months }, (_, i) => {
  const mk = addMonths(`${HAJJ.start}-01`, i).slice(0, 7);
  const plan = Math.min(HAJJ.target, HAJJ.monthly * (i + 1));
  const past = mk <= '2026-11';
  let actual = null;
  if (past) { actual = 0; for (const l of ledger.hajj) if (monthKey(l.at) <= mk) actual += l.amount; }
  return { month: mk, planMinor: plan, actualMinor: actual };
});

const pots = [
  { id: 'pot-hajj', accountId: SAV, name: 'Hajj 2031', kind: 'goal', contractIds: ['mudaraba'], targetMinor: HAJJ.target, targetDate: '2031-04-30', monthlyPlanMinor: HAJJ.monthly, contributionDay: 26, startMonth: HAJJ.start, balanceMinor: potBal(ledger.hajj), includedNote: 'Target is your own estimate and can be edited. It is not a package quote.', planSeries, ledger: withRunning(ledger.hajj) },
  { id: 'pot-eid', accountId: SAV, name: 'Eid', kind: 'dated', contractIds: ['mudaraba'], targetMinor: L(105000), targetDate: '2027-03-08', monthlyPlanMinor: L(15000), contributionDay: 26, startMonth: '2026-08', balanceMinor: potBal(ledger.eid), planSeries: null, ledger: withRunning(ledger.eid) },
  { id: 'pot-emergency', accountId: SAV, name: 'Emergency', kind: 'buffer', contractIds: ['mudaraba'], targetMinor: L(600000), targetDate: null, monthlyPlanMinor: L(15000), contributionDay: 26, startMonth: '2026-01', balanceMinor: potBal(ledger.emergency), planSeries: null, ledger: withRunning(ledger.emergency) },
  { id: 'pot-giving', accountId: SAV, name: 'Giving', kind: 'giving', contractIds: ['mudaraba'], targetMinor: null, targetDate: null, monthlyPlanMinor: L(1000), contributionDay: 26, startMonth: '2026-06', balanceMinor: potBal(ledger.giving), planSeries: null, ledger: withRunning(ledger.giving) },
];
const potsTotal = pots.reduce((s, p) => s + p.balanceMinor, 0);

// ---------- term investment ----------
const tiAnnounced = [['2026-01', 905], ['2026-02', 910], ['2026-03', 915], ['2026-04', 920], ['2026-05', 915], ['2026-06', 910], ['2026-07', 905], ['2026-08', 915], ['2026-09', 925], ['2026-10', 930], ['2026-11', 925]]
  .map(([month, annualisedRateBps]) => ({ month, annualisedRateBps, announcedOn: addMonths(`${month}-01`, 1), basis: 'Announced for 12-month Term Investments, customer share after the 65:35 split' }));
const termInvestmentRatios = [
  { tenor: '3 months', customer: 55, bank: 45 }, { tenor: '6 months', customer: 60, bank: 40 }, { tenor: '12 months', customer: 65, bank: 35 },
  { tenor: '12 months, monthly profit', customer: 60, bank: 40 }, { tenor: '2 years', customer: 70, bank: 30 }, { tenor: '3 years', customer: 75, bank: 25 }, { tenor: '5 years', customer: 90, bank: 10 },
].map((r) => ({ ...r, source: 'Ratios as published in Amãna public key fact documents (2026); used here as demo values.' }));

const accounts = [
  { id: SAV, type: 'savings', name: 'Amãna Savings', number: '110048273016', branch: 'Colombo 4, Bambalapitiya (demo)', currency: 'LKR', contractIds: ['mudaraba'], status: 'active', openedOn: '2019-08-14', openingBalanceMinor: savOpen, openingDate: WINDOW_START,
    balanceMinor: lastBal(SAV, savOpen), holdsMinor: holdsOf(SAV), availableMinor: 0, potsTotalMinor: potsTotal, freeToSpendMinor: 0, profitSharing: { customerPct: SAV_RATIO, bankPct: 100 - SAV_RATIO, label: 'demo ratio' }, minimumBalanceMinor: L(1500), salaryAccount: true, private: false },
  { id: CUR, type: 'current', name: 'Amãna Current', number: '100062914477', branch: 'Colombo 4, Bambalapitiya (demo)', currency: 'LKR', contractIds: ['wadiah', 'qard'], status: 'active', openedOn: '2020-02-03', openingBalanceMinor: curOpen, openingDate: WINDOW_START,
    balanceMinor: lastBal(CUR, curOpen), holdsMinor: holdsOf(CUR), availableMinor: 0, potsTotalMinor: 0, freeToSpendMinor: 0, profitSharing: null, minimumBalanceMinor: 0, salaryAccount: false, private: false },
  { id: TI, type: 'term_investment', name: 'Amãna Term Investment', number: '120071905526', branch: 'Colombo 4, Bambalapitiya (demo)', currency: 'LKR', contractIds: ['mudaraba'], status: 'active', openedOn: '2026-10-05', openingBalanceMinor: 0, openingDate: WINDOW_START,
    balanceMinor: lastBal(TI, 0), holdsMinor: 0, availableMinor: 0, potsTotalMinor: 0, freeToSpendMinor: 0, profitSharing: { customerPct: 65, bankPct: 35, label: 'demo ratio' }, minimumBalanceMinor: L(25000), salaryAccount: false, private: false,
    term: { principalMinor: L(1000000), tenorMonths: 12, openedOn: '2026-10-05', maturityDate: addMonths('2026-10-05', 12), ratio: { customerPct: 65, bankPct: 35 }, profitPayout: 'at_maturity', autoRenew: false, certificateNo: 'TI-2026-000731', announcedRatesPast: tiAnnounced,
      indicativeNote: 'Profit is announced, not guaranteed. Past announced rates are shown for reference only; no profit for this term is promised or projected.',
      earlyWithdrawalText: 'If you withdraw before maturity, profit for the period held, if any, is determined and paid by Amãna on the basis announced for that period. Demo wording, not the contract.' } },
];
for (const a of accounts) { a.availableMinor = a.balanceMinor - a.holdsMinor; a.freeToSpendMinor = a.availableMinor - a.potsTotalMinor; }

// ---------- profit history ----------
const profitHistory = profitEvents.map((p) => {
  const tx = transactions.find((t) => t.category === 'profit' && t.meta.profitMonth === p.meta.profitMonth);
  const h = p._ph;
  return { id: `ph-${h.month}`, accountId: SAV, month: h.month, periodStart: h.periodStart, periodEnd: h.periodEnd, days: h.days, openingBalanceMinor: h.openingBalance, closingBalanceMinor: h.closingBalance, dailyBalanceSumMinor: h.dailyBalanceSum, avgDailyBalanceMinor: h.avgDailyBalance,
    poolGrossRateBps: h.poolGrossRateBps, customerRatioPct: h.customerRatioPct, bankRatioPct: 100 - h.customerRatioPct, effectiveCustomerRateBps: (h.poolGrossRateBps * h.customerRatioPct) / 100, profitMinor: p.amount, creditedOn: p.date, txnId: tx.id, announcedOn: h.periodEnd,
    note: 'Announced profit, not guaranteed. profit = round(avgDailyBalance x poolGrossRate x customerRatio x days / 365).' };
});
const announcedRates = announced.map((a) => ({ accountType: 'savings', month: a.month, poolGrossRateBps: a.grossRateBps, customerRatioPct: a.customerRatioPct, bankRatioPct: 100 - a.customerRatioPct, announcedOn: addDays(addMonths(`${a.month}-01`, 1), -1), label: 'demo' }));

// ---------- financing ----------
const dmPaidRows = dmRows.slice(0, DM_PAID);
const dmNow = dmRows[DM_PAID - 1];
const rowState = (no, paid, dueDate) => (no <= paid ? 'paid' : dueDate < TODAY ? 'overdue' : dayNumber(dueDate) - dayNumber(TODAY) <= 31 ? 'due' : 'upcoming');
const txnFor = (fid, no) => transactions.find((t) => t.meta.financingId === fid && t.meta.instalmentNo === no && t.status === 'completed')?.id ?? null;
const dmSchedule = dmRows.map((r) => ({ ...r, state: rowState(r.no, DM_PAID, r.dueDate), paidOn: r.no <= DM_PAID ? r.dueDate : null, txnId: r.no <= DM_PAID ? txnFor('fin-dm-home', r.no) : null }));
const murSchedule = murRows.map((r) => { const state = r.no <= MUR_PAID ? 'paid' : r.dueDate < TODAY ? 'overdue' : dayNumber(r.dueDate) - dayNumber(TODAY) <= 31 ? 'due' : 'upcoming'; return { ...r, state, paidOn: r.no <= MUR_PAID ? r.dueDate : null, txnId: r.no <= MUR_PAID ? txnFor('fin-mur-solar', r.no) : null, failedTxnId: r.no === MUR_PAID + 1 ? transactions.find((t) => t.meta.financingId === 'fin-mur-solar' && t.status === 'failed')?.id ?? null : null }; });
const ijSchedule = ijRows.map((r) => ({ ...r, state: rowState(r.no, IJ_PAID, r.dueDate), paidOn: r.no <= IJ_PAID ? r.dueDate : null, txnId: r.no <= IJ_PAID ? txnFor('fin-ijara-scooter', r.no) : null }));
const sum = (arr, f) => arr.reduce((s, x) => s + f(x), 0);

const financing = [
  { id: 'fin-dm-home', type: 'diminishing_musharaka', name: 'Home Finance', contractIds: ['diminishingMusharaka'], status: 'active', accountId: SAV,
    property: { description: 'Apartment 4B, Sample Residencies, Colombo 4 (demo)', valueMinor: DM.totalUnits * DM.unitMinor, totalUnits: DM.totalUnits, unitMinor: DM.unitMinor },
    startedOn: DM.firstDueDate, termMonths: DM.months, rentRateBps: DM.rentRateBps, rentRateLabel: 'Illustrative rent rate on the bank\'s share (demo)', dueDay: 5,
    initial: { customerUnits: DM.totalUnits - DM.bankUnits0, bankUnits: DM.bankUnits0, customerShareBps: Math.round(((DM.totalUnits - DM.bankUnits0) * 10000) / DM.totalUnits), bankShareBps: 10000 - Math.round(((DM.totalUnits - DM.bankUnits0) * 10000) / DM.totalUnits) },
    current: { instalmentsPaid: DM_PAID, bankUnits: dmNow.bankUnitsAfter, customerUnits: dmNow.customerUnitsAfter, customerShareBps: dmNow.customerShareBpsAfter, bankShareBps: dmNow.bankShareBpsAfter, paidRentMinor: sum(dmPaidRows, (r) => r.rentMinor), paidBuyoutMinor: sum(dmPaidRows, (r) => r.buyoutMinor), nextDueNo: DM_PAID + 1, nextDueDate: dmRows[DM_PAID].dueDate, nextInstalmentMinor: dmRows[DM_PAID].instalmentMinor, nextRentMinor: dmRows[DM_PAID].rentMinor, nextBuyoutMinor: dmRows[DM_PAID].buyoutMinor },
    targetInstalmentMinor: DM.targetInstalment, scheduleNote: 'Each month: rent = bank units x unit value x rent rate / 12; buy-out = units bought x unit value; instalment = rent + buy-out. The last instalment buys all remaining units.',
    earlySettlementText: 'You may buy extra units at any time at the unit value on that date. Any extra amount reduces Amãna\'s share, and therefore the rent, from the next month. No penalty is charged for extra payments (demo wording).',
    disclaimer: SHARIAH_DISCLAIMER, schedule: dmSchedule },
  { id: 'fin-mur-solar', type: 'murabaha', name: 'Easy Payment Plan: solar water heater', contractIds: ['murabaha'], status: 'active', accountId: CUR,
    asset: { description: 'Solar water heater, 200 litre, installed (demo)', supplier: 'SunRay Solar Systems (Pvt) Ltd (demo)' },
    costPriceMinor: MUR.costMinor, profitMarginMinor: MUR.marginMinor, sellingPriceMinor: MUR.costMinor + MUR.marginMinor, instalmentCount: MUR.count, instalmentMinor: (MUR.costMinor + MUR.marginMinor) / MUR.count, startedOn: '2026-01-18', dueDay: 18,
    paidCount: MUR_PAID, paidMinor: sum(murRows.slice(0, MUR_PAID), (r) => r.amountMinor), remainingMinor: sum(murRows.slice(MUR_PAID), (r) => r.amountMinor), overdueCount: 1,
    contractText: { en: 'The cost price, the profit margin and the selling price were disclosed to you and agreed on the contract date, and they do not change. If you settle early, Amãna may, at its own discretion, grant a rebate (ibra\') on part of the unearned profit; this is not a right and is not promised in advance. Amãna says it charges no late-payment fees. Demo wording, not the contract.',
      si: 'පිරිවැය මිල, ලාභ ආන්තිකය සහ විකුණුම් මිල ගිවිසුම් දිනයේදී ඔබට හෙළි කර එකඟ වූ අතර ඒවා වෙනස් නොවේ. ඔබ කලින් නිරවුල් කළහොත්, නොලැබූ ලාභයෙන් කොටසකට බැංකුව තම අභිමතය පරිදි සහනයක් (ඉබ්රා) ලබා දිය හැකි නමුත්, එය අයිතියක් නොවන අතර කලින් පොරොන්දු වන්නේ නැත. ප්‍රමාද ගෙවීම් ගාස්තු අය නොකරන බව අමාන බැංකුව පවසයි. නිදර්ශන වචන, ගිවිසුම නොවේ.',
      ta: 'அடக்க விலை, இலாப விளிம்பு, விற்பனை விலை ஆகியவை ஒப்பந்த நாளில் உங்களுக்கு வெளிப்படுத்தப்பட்டு ஒப்புக்கொள்ளப்பட்டன; அவை மாறாது. நீங்கள் முன்கூட்டியே முடித்தால், ஈட்டப்படாத இலாபத்தின் ஒரு பகுதிக்கு வங்கி தன் விருப்பத்தின்படி தள்ளுபடி (இப்ரா) வழங்கலாம்; இது உரிமை அல்ல, முன்கூட்டியே உறுதியளிக்கப்படுவதும் இல்லை. தாமதக் கட்டணம் வசூலிக்கப்படுவதில்லை என்று வங்கி கூறுகிறது. விளக்க வாசகம், ஒப்பந்தம் அல்ல.' },
    disclaimer: SHARIAH_DISCLAIMER, schedule: murSchedule },
  { id: 'fin-ijara-scooter', type: 'ijara', name: 'Vehicle lease: electric scooter', contractIds: ['ijara'], status: 'active', accountId: SAV,
    asset: { description: 'Electric scooter (demo), owned by Amãna during the lease', supplier: 'VoltRide Lanka (demo)' }, assetCostMinor: IJ.assetCostMinor, rentalMinor: IJ.rentalMinor, termMonths: IJ.count, startedOn: IJ.firstDueDate, dueDay: 12,
    paidCount: IJ_PAID, paidMinor: IJ_PAID * IJ.rentalMinor, remainingMinor: (IJ.count - IJ_PAID) * IJ.rentalMinor, ownershipAtEnd: 'Transferred to the customer at the end of the term as agreed in the contract (demo wording).', disclaimer: SHARIAH_DISCLAIMER, schedule: ijSchedule },
];

// ---------- scheduled payments ----------
const nextRun = (dom) => { const d = dayIn(TODAY.slice(0, 7), dom); return d > TODAY ? d : addMonths(d, 1); };
const lastRunOf = (filterFn) => { const t = transactions.find(filterFn); return t ? { txnId: t.id, date: t.valueDate, status: t.status } : null; };
const scheduled = [
  { id: 'sch-dm', name: 'Home Finance instalment', kind: 'financing', fromAccountId: SAV, to: { type: 'financing', id: 'fin-dm-home' }, amountMinor: dmRows[DM_PAID].instalmentMinor, amountIsVariable: true, frequency: 'monthly', dayOfMonth: 5, nextRunOn: dmRows[DM_PAID].dueDate, status: 'active', lastRun: lastRunOf((t) => t.meta.financingId === 'fin-dm-home') },
  { id: 'sch-ij', name: 'Scooter lease rental', kind: 'financing', fromAccountId: SAV, to: { type: 'financing', id: 'fin-ijara-scooter' }, amountMinor: IJ.rentalMinor, amountIsVariable: false, frequency: 'monthly', dayOfMonth: 12, nextRunOn: ijRows[IJ_PAID].dueDate, status: 'active', lastRun: lastRunOf((t) => t.meta.financingId === 'fin-ijara-scooter') },
  { id: 'sch-mur', name: 'Easy Payment Plan instalment', kind: 'financing', fromAccountId: CUR, to: { type: 'financing', id: 'fin-mur-solar' }, amountMinor: murRows[0].amountMinor, amountIsVariable: false, frequency: 'monthly', dayOfMonth: 18, nextRunOn: murRows[MUR_PAID + 1].dueDate, status: 'active', lastRun: lastRunOf((t) => t.meta.financingId === 'fin-mur-solar'), note: 'Instalment 12 is overdue and will not retry by itself. Pay it from the financing screen.' },
  { id: 'sch-topup', name: 'Top-up to Amãna Current', kind: 'transfer', fromAccountId: SAV, to: { type: 'account', id: CUR }, amountMinor: L(30000), amountIsVariable: false, frequency: 'monthly', dayOfMonth: 2, nextRunOn: nextRun(2), status: 'active', lastRun: lastRunOf((t) => t.accountId === SAV && t.description === 'Top-up to Amãna Current') },
  { id: 'sch-hajj', name: 'Hajj 2031 contribution', kind: 'pot', fromAccountId: SAV, to: { type: 'pot', id: 'pot-hajj' }, amountMinor: HAJJ.monthly, amountIsVariable: false, frequency: 'monthly', dayOfMonth: 26, nextRunOn: '2026-12-26', status: 'active', lastRun: { txnId: null, date: '2026-11-26', status: 'completed' } },
  { id: 'sch-eid', name: 'Eid pot contribution', kind: 'pot', fromAccountId: SAV, to: { type: 'pot', id: 'pot-eid' }, amountMinor: L(15000), amountIsVariable: false, frequency: 'monthly', dayOfMonth: 26, nextRunOn: '2026-12-26', status: 'active', lastRun: { txnId: null, date: '2026-11-26', status: 'completed' } },
  { id: 'sch-emerg', name: 'Emergency pot contribution', kind: 'pot', fromAccountId: SAV, to: { type: 'pot', id: 'pot-emergency' }, amountMinor: L(15000), amountIsVariable: false, frequency: 'monthly', dayOfMonth: 26, nextRunOn: '2026-12-26', status: 'active', lastRun: { txnId: null, date: '2026-11-26', status: 'completed' } },
  { id: 'sch-slt', name: 'SLT fibre', kind: 'bill', fromAccountId: CUR, to: { type: 'billAccount', id: 'bill-slt' }, amountMinor: L(6150), amountIsVariable: false, frequency: 'monthly', dayOfMonth: 10, nextRunOn: nextRun(10), status: 'active', lastRun: lastRunOf((t) => t.meta.billAccountId === 'bill-slt') },
  { id: 'sch-dialog', name: 'Dialog mobile', kind: 'bill', fromAccountId: CUR, to: { type: 'billAccount', id: 'bill-dialog' }, amountMinor: L(2450), amountIsVariable: false, frequency: 'monthly', dayOfMonth: 8, nextRunOn: nextRun(8), status: 'active', lastRun: lastRunOf((t) => t.meta.billAccountId === 'bill-dialog') },
  { id: 'sch-umma', name: 'Support for Umma', kind: 'transfer', fromAccountId: SAV, to: { type: 'payee', id: 'pay-1' }, amountMinor: L(40000), amountIsVariable: false, frequency: 'monthly', dayOfMonth: 8, nextRunOn: nextRun(8), status: 'paused', lastRun: lastRunOf((t) => t.meta.payeeId === 'pay-1' && t.status === 'completed' && t.category === 'transfer'), note: 'Paused by you. Payments are currently made by hand.' },
];

// ---------- cards ----------
const cards = [{
  id: 'card-visa-1', kind: 'debit', network: 'Visa', productName: 'Amãna Visa Debit', last4: '4417', holderName: 'S NAZEER', expiry: '09/29', accountId: SAV, status: 'active', frozen: false,
  controls: { online: true, overseas: false, contactless: true, atm: true },
  limits: { atmDailyBankMaxMinor: L(200000), posDailyBankMaxMinor: L(250000), atmDailyUserMinor: L(100000), posDailyUserMinor: L(150000), atmSpentTodayMinor: 0, posSpentTodayMinor: 0 },
  hotline: '011 7 756 777', onlineEnableNote: 'Online use is enabled through a message in online banking (public bank process); here it is a toggle.', issuedOn: '2024-09-12',
  note: 'Issued under Islamic banking principles and not for prohibited transactions. Amãna offers debit cards only.',
}];

// ---------- notifications ----------
const prayerTimes = { city: 'Colombo', label: 'demo times for late December', fajr: '04:58', dhuhr: '12:09', asr: '15:32', maghrib: '18:06', isha: '19:17' };
const notifications = [
  { id: 'n-01', kind: 'payment', title: 'Salary credited', body: 'Rs 395,000.00 reached Amãna Savings.', createdAt: '2026-12-24T06:10:30+05:30', deliveredAt: '2026-12-24T06:10:30+05:30', read: false, severity: 'info', alwaysDeliver: false, quiet: { inWindow: false, prayer: null, delayed: false }, link: { screen: 'transaction', id: transactions.find((t) => t.category === 'income' && t.valueDate === '2026-12-24')?.id } },
  { id: 'n-02', kind: 'reminder', title: 'Ramadan is about 46 days away', body: 'Your Eid pot holds Rs 60,000.00 of its Rs 105,000.00 target. Nothing to do now; your next contribution is on 26 December.', createdAt: '2026-12-24T07:00:00+05:30', deliveredAt: '2026-12-24T07:00:00+05:30', read: false, severity: 'info', alwaysDeliver: false, quiet: { inWindow: false, prayer: null, delayed: false }, link: { screen: 'pot', id: 'pot-eid' } },
  { id: 'n-03', kind: 'security', title: 'Card payment declined', body: 'A payment of Rs 48,500.00 to ShopGlobal Ltd (overseas) on your card ending 4417 was declined because overseas payments are off. If this was not you, freeze your card now.', createdAt: '2026-12-23T12:13:10+05:30', deliveredAt: '2026-12-23T12:13:10+05:30', read: false, severity: 'high', alwaysDeliver: true, quiet: { inWindow: true, prayer: 'dhuhr', delayed: false, reason: 'Fraud and security alerts always pass the quiet window.' }, link: { screen: 'card', id: 'card-visa-1' } },
  { id: 'n-04', kind: 'financing', title: 'Instalment 12 was not collected', body: 'Your Easy Payment Plan instalment of Rs 14,000.00 could not be collected on 18 December because Amãna Current did not have enough available. The price does not change and no late-payment fee is added. You can pay it now.', createdAt: '2026-12-18T06:00:20+05:30', deliveredAt: '2026-12-18T06:00:20+05:30', read: true, severity: 'warning', alwaysDeliver: false, quiet: { inWindow: false, prayer: null, delayed: false }, link: { screen: 'financing', id: 'fin-mur-solar' } },
  { id: 'n-05', kind: 'security', title: 'New sign-in on a web browser', body: 'Chrome on macOS, Colombo, 10 December at 20:42. If this was you, no action is needed.', createdAt: '2026-12-10T20:42:00+05:30', deliveredAt: '2026-12-10T20:42:00+05:30', read: true, severity: 'high', alwaysDeliver: true, quiet: { inWindow: false, prayer: null, delayed: false }, link: { screen: 'devices', id: 'dev-web' } },
  { id: 'n-06', kind: 'profit', title: 'Profit announced and credited', body: `Rs ${(profitHistory.at(-1).profitMinor / 100).toLocaleString('en-US', { minimumFractionDigits: 2 })} profit for November was credited. Open the statement to see how it was worked out. Profit is announced, not guaranteed.`, createdAt: '2026-12-01T12:10:00+05:30', deliveredAt: '2026-12-01T12:24:00+05:30', read: true, severity: 'info', alwaysDeliver: false, quiet: { inWindow: true, prayer: 'dhuhr', delayed: true, reason: 'Held until the Dhuhr quiet window ended (12:09, plus or minus 15 minutes).' }, link: { screen: 'profit', id: profitHistory.at(-1).id } },
  { id: 'n-07', kind: 'payment', title: 'Transfer waiting for the receiving bank', body: 'Your CEFTS transfer of Rs 25,000.00 to Rizwan Nazeer has not been confirmed yet. Your money has not been lost; we will update you here.', createdAt: '2026-12-24T08:45:30+05:30', deliveredAt: '2026-12-24T08:45:30+05:30', read: false, severity: 'warning', alwaysDeliver: false, quiet: { inWindow: false, prayer: null, delayed: false }, link: { screen: 'transaction', id: transactions.find((t) => t.status === 'pending' && t.rail === 'CEFTS')?.id } },
];

// ---------- zakat ----------
const GOLD = { milligrams: 87480, pricePerGramMinor: L(38200) };
const SILVER = { milligrams: 612360, pricePerGramMinor: L(480) };
const dueIn12 = (rows, from, f) => rows.slice(from, from + 12).reduce((s, r) => s + f(r), 0);
const zakat = {
  nisab: { gold: { ...GOLD, nisabMinor: nisabMinor(GOLD.milligrams, GOLD.pricePerGramMinor), explainer: { en: 'Based on 87.48 g of gold. A higher threshold, so fewer people owe Zakat on it.' } }, silver: { ...SILVER, nisabMinor: nisabMinor(SILVER.milligrams, SILVER.pricePerGramMinor), explainer: { en: 'Based on 612.36 g of silver. A lower threshold, often preferred as it brings in more people who may owe Zakat.' } },
    priceDate: '2026-12-22', source: 'demo', sourceNote: 'Demo prices, not a market quote. A real app must show a dated, named source.', defaultBasis: 'silver', ratePermille: 25 },
  zakatDate: { hijriMonth: 9, hijriDay: 1, label: '1 Ramadan', nextGregorianApprox: '2027-02-08', daysAway: dayNumber('2027-02-08') - dayNumber(TODAY), note: 'Approximate. The start of Ramadan depends on moon sighting.' },
  lastPayment: { paidOn: '2026-02-16', hijriLabel: '29 Shaban 1447 (approx.)', zakatDateGregorian: '2026-02-18', receiptNo: 'ZK-2026-000412', totalMinor: 0, basis: 'silver', netZakatableMinor: L(3700000), recipients: [{ charityId: 'ch-hope', amountMinor: L(60000) }, { charityId: 'ch-dialysis', amountMinor: 0 }], note: 'Paid before the ledger window shown in this demo, so there is no matching transaction.', aqad: 'Digital receipt (demo): the donor states the intention of Zakat al-mal and the recipient charity acknowledges receipt.' },
  assetSuggestions: [
    { id: 'zs-sav', kind: 'asset', label: 'Amãna Savings balance', sourceAccountId: SAV, valueMinor: accounts[0].balanceMinor, readWithConsent: true, editable: true },
    { id: 'zs-cur', kind: 'asset', label: 'Amãna Current balance', sourceAccountId: CUR, valueMinor: accounts[1].balanceMinor, readWithConsent: true, editable: true },
    { id: 'zs-ti', kind: 'asset', label: 'Term Investment principal', sourceAccountId: TI, valueMinor: accounts[2].balanceMinor, readWithConsent: true, editable: true },
    { id: 'zs-gold', kind: 'asset', label: 'Gold jewellery you own (25 g)', sourceAccountId: null, valueMinor: nisabMinor(25000, GOLD.pricePerGramMinor), milligrams: 25000, readWithConsent: false, editable: true, note: 'Entered by you. Valued at the demo gold price on the price date.' },
    { id: 'zl-due', kind: 'liability', label: 'Financing instalments due in the next 12 months', sourceAccountId: null, valueMinor: dueIn12(dmRows, DM_PAID, (r) => r.instalmentMinor) + dueIn12(murRows, MUR_PAID, (r) => r.amountMinor) + dueIn12(ijRows, IJ_PAID, (r) => r.rentalMinor), readWithConsent: true, editable: true, note: 'Scholars differ on how much to deduct. Edit this to suit your own guidance.' },
  ],
  disclaimer: 'A helper only. You can change every number. Please ask a qualified scholar about rulings.',
};
// last year's payment, internally consistent: assets 3,700,000 => 2.5% = 92,500
zakat.lastPayment.totalMinor = zakatDue(zakat.lastPayment.netZakatableMinor);
zakat.lastPayment.recipients = [{ charityId: 'ch-hope', amountMinor: L(60000) }, { charityId: 'ch-dialysis', amountMinor: zakat.lastPayment.totalMinor - L(60000) }];

// ---------- misc ----------
const devices = [
  { id: 'dev-phone', name: 'Pixel 8 (this phone)', platform: 'android', kind: 'mobile', lastActiveAt: NOW, location: 'Colombo, Sri Lanka', trusted: true, biometric: true, current: true, addedOn: '2024-09-12' },
  { id: 'dev-web', name: 'Chrome on macOS', platform: 'web', kind: 'browser', lastActiveAt: '2026-12-10T20:42:00+05:30', location: 'Colombo, Sri Lanka', trusted: false, biometric: false, current: false, addedOn: '2026-12-10' },
  { id: 'dev-old', name: 'Galaxy A52', platform: 'android', kind: 'mobile', lastActiveAt: '2024-09-11T19:00:00+05:30', location: 'Colombo, Sri Lanka', trusted: false, biometric: false, current: false, addedOn: '2021-03-04', revokedOn: '2024-09-12' },
];
const limits = {
  ownAccount: { perTxnMaxMinor: L(5000000), dailyMaxMinor: L(5000000), dailyUserMinor: L(1000000), usedTodayMinor: 0 },
  amana: { perTxnMaxMinor: L(1000000), dailyMaxMinor: L(2000000), dailyUserMinor: L(500000), usedTodayMinor: 0 },
  otherBank: { perTxnMaxMinor: L(500000), dailyMaxMinor: L(1000000), dailyUserMinor: L(500000), usedTodayMinor: L(25000), note: 'Demo limits. CEFTS per-transaction maximum is shown on the review screen.' },
  bills: { perTxnMaxMinor: L(500000), dailyMaxMinor: L(1000000), dailyUserMinor: L(300000), usedTodayMinor: 0 },
  lankaQr: { perTxnMaxMinor: L(100000), dailyMaxMinor: L(250000), dailyUserMinor: L(100000), usedTodayMinor: 0 },
  card: { atmDailyMaxMinor: L(200000), posDailyMaxMinor: L(250000) },
};
const branches = [
  { id: 'br-hq', kind: 'branch', name: 'Head Office, Colombo 3', address: '353 Galle Road, Colombo 3', city: 'Colombo 3', lat: 6.9078, lng: 79.8519, hours: 'Mon to Fri 9:00 to 17:00 (demo)', services: ['Teller', 'Advisory', 'Safe deposit'], source: 'public', note: 'Head office address is public information.' },
  { id: 'br-bam', kind: 'branch', name: 'Bambalapitiya (demo)', address: 'Galle Road, Bambalapitiya, Colombo 4', city: 'Colombo 4', lat: 6.8932, lng: 79.8553, hours: 'Mon to Fri 9:00 to 16:00, Sat 9:00 to 13:00 (demo)', services: ['Teller', 'Advisory', 'Ladies unit', 'CDM'], source: 'demo' },
  { id: 'br-fort', kind: 'branch', name: 'Fort (demo)', address: 'Janadhipathi Mawatha, Colombo 1', city: 'Colombo 1', lat: 6.9344, lng: 79.8428, hours: 'Mon to Fri 9:00 to 16:00 (demo)', services: ['Teller', 'Trade services'], source: 'demo' },
  { id: 'br-wel', kind: 'branch', name: 'Wellawatte (demo)', address: 'Galle Road, Wellawatte, Colombo 6', city: 'Colombo 6', lat: 6.8748, lng: 79.8606, hours: 'Mon to Fri 9:00 to 16:00, Sat 9:00 to 13:00 (demo)', services: ['Teller', 'Advisory'], source: 'demo' },
  { id: 'atm-narahenpita', kind: 'atm', name: 'ATM, Narahenpita (demo)', address: 'Kirula Road, Colombo 5', city: 'Colombo 5', lat: 6.8987, lng: 79.8777, hours: '24 hours', services: ['Cash withdrawal'], source: 'demo' },
  { id: 'cdm-bam', kind: 'cdm', name: 'Cash deposit machine, Bambalapitiya (demo)', address: 'Galle Road, Colombo 4', city: 'Colombo 4', lat: 6.8935, lng: 79.8551, hours: '24 hours', services: ['Cash deposit'], source: 'demo' },
  { id: 'atm-dehi', kind: 'atm', name: 'ATM, Dehiwala (demo)', address: 'Galle Road, Dehiwala', city: 'Dehiwala', lat: 6.8512, lng: 79.8651, hours: '24 hours', services: ['Cash withdrawal'], source: 'demo' },
];
const help = {
  contacts: { callCentre: '+94 11 7 756 756', callCentreHours: '24 hours', whatsapp: '+94 70 775 6756', cardHotline: '011 7 756 777', ombudsmanNote: 'The Financial Ombudsman Sri Lanka handles unresolved complaints (public information).', note: 'Public numbers of the real bank, shown for realism. This concept app does not connect to them.' },
  faqs,
};

const user = { id: 'cust-0001', firstName: 'Safiya', fullName: 'Safiya Nazeer', initials: 'SN', dateOfBirth: '1992-05-17', age: 34, occupation: 'Accountant', city: 'Colombo 4', address: 'Apartment 4B, Sample Residencies, Colombo 4 (demo)', email: 'safiya.demo@example.com', mobile: '+94 77 000 0134', username: 'demo', password: 'demo1234', otp: '123456', lastLoginAt: '2026-12-23T21:05:00+05:30', customerSince: '2019-08-14', segment: 'Salary Savings', preferredLanguage: 'en',
  preferences: { language: 'en', theme: 'system', textScale: 1, reducedMotion: false, hideBalances: false, biometricEnabled: true, hijriDates: true,
    quietWindow: { enabled: true, minutesAround: 15, prayers: ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'], city: 'Colombo', exceptions: ['security', 'fraud'] },
    giving: { roundUp: { ...RU, paused: false } }, ramadanMode: { enabled: false } } };

const data = {
  notice: 'UNOFFICIAL redesign concept. Not affiliated with Amãna Bank PLC. Every person, account, balance, rate, price and charity here is fictional demo data.',
  translationNote: TRANSLATION_REVIEW_NOTE,
  shariahDisclaimer: SHARIAH_DISCLAIMER,
  schemaVersion: 1,
  now: '2026-12-24T04:00:00Z',
  nowLocal: NOW,
  timezone: 'Asia/Colombo',
  currency: 'LKR',
  calendar: { today: TODAY, hijriApprox: '13 Rajab 1448', hijriNote: 'Approximate, from moon-sighting convention in Sri Lanka. Compute Hijri dates from this anchor rather than a library, which may differ by a day or two.', ramadanStartApprox: '2027-02-08', daysToRamadan: dayNumber('2027-02-08') - dayNumber(TODAY), ledgerWindowStart: WINDOW_START, prayerTimes },
  user, accounts, contracts, pots, profitHistory, announcedRates, termInvestmentRatios, transactions, payees, banks, purposes, rails, billers, billAccounts, scheduled, cards, financing, charities, zakat, notifications, devices, limits, branches, help,
};

writeFileSync(new URL('./mock-data.json', import.meta.url), JSON.stringify(data, null, 1) + '\n');
const bal = (id) => (accounts.find((a) => a.id === id).balanceMinor / 100).toFixed(2);
console.log(`mock-data.json written: ${transactions.length} txns | savings ${bal(SAV)} current ${bal(CUR)} term ${bal(TI)} | pots ${(potsTotal / 100).toFixed(2)} | DM instalment target ${DM.targetInstalment / 100}`);
