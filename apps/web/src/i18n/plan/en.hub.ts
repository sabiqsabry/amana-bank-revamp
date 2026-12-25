// Plan and Insights: shared words, the flow dialog, and the Plan hub. English defines the keys; si/ta files carry the same keys.
export const hubEn = {
  // shared words
  'pl.plan': 'Plan', 'pl.you': 'You', 'pl.amana': 'Amãna', 'pl.none': 'None', 'pl.on': 'On', 'pl.off': 'Off', 'pl.paused': 'Paused', 'pl.optional': 'optional', 'pl.today': 'Today',
  'pl.fee': 'Fee', 'pl.from': 'From', 'pl.to': 'To', 'pl.amount': 'Amount', 'pl.arrives': 'Arrives', 'pl.total': 'Total', 'pl.date': 'Date', 'pl.no': 'No.', 'pl.state': 'State', 'pl.kind': 'Kind',
  'pl.rail': 'Rail', 'pl.balanceAfter': 'Balance after', 'pl.heldAs': 'Held as', 'pl.payFrom': 'Pay from', 'pl.viewReceipt': 'View receipt', 'pl.receipt': 'Receipt', 'pl.reset': 'Reset', 'pl.demo': 'demo',
  'pl.theContract': 'The contract', 'pl.contractFacts': 'Contract facts', 'pl.asset': 'Asset', 'pl.supplier': 'Supplier', 'pl.started': 'Started', 'pl.term': 'Term', 'pl.dueDay': 'Due day', 'pl.dueDayVal': '{n} of each month',
  'pl.roundUp': 'Round-up', 'pl.ramadan': 'Ramadan', 'pl.onPlanLower': 'on plan', 'pl.hijriNote': 'Hijri dates are approximate and can shift by a day with moon sighting.',
  'pl.basis.gold': 'Gold', 'pl.basis.silver': 'Silver', 'pl.basisNisab': '{basis} nisab', 'pl.c.murabaha': 'Murabaha', 'pl.c.ijara': 'Ijara', 'pl.c.musharaka': 'Diminishing Musharaka', 'pl.c.mudaraba': 'Mudaraba',
  'pl.paidOf': '{a} of {b} paid', 'pl.rentalsPaidOf': '{a} of {b} rentals paid', 'pl.nMonth': '{n} month', 'pl.nMonths': '{n} months', 'pl.nDay': '{n} day', 'pl.nDays': '{n} days',
  'pl.ratio.desc': 'Profit-sharing ratio', 'pl.ratio.descDemo': 'Profit-sharing ratio for this term (demo)', 'pl.inv.none': 'No term investments yet', 'pl.illustrative': 'Illustrative. Not a Shariah ruling.',
  'pl.state.paid': 'Paid', 'pl.state.due': 'Due', 'pl.state.overdue': 'Overdue', 'pl.state.upcoming': 'Upcoming',
  'pl.ch.legend': 'Legend', 'pl.ch.table': 'Show the figures as a table',
  'pl.split.alt': '{label}: {a} {ap}%, {b} {bp}%',
  'pl.room.zakat': 'Zakat', 'pl.room.give': 'Give', 'pl.room.pots': 'Pots', 'pl.room.investments': 'Investments', 'pl.room.financing': 'Financing',
  // money-flow dialog
  'pl.flow.review': 'Review', 'pl.flow.authorise': 'Authorise', 'pl.flow.result': 'Result', 'pl.flow.reference': 'Reference',
  'pl.flow.sent': '{what} sent', 'pl.flow.failed': '{what} did not go through', 'pl.flow.unconfirmed': '{what} is not confirmed yet',
  // hub
  'pl.hub.title': 'Plan', 'pl.hub.lead': 'Five rooms for money you keep, give, grow and owe. Each one says what it is held as, and nothing moves unless you say so.', 'pl.hub.rooms': 'Plan rooms',
  'pl.hub.when': 'about {date}, in {n} days',
  'pl.hub.zakat.desc': 'Work out what you owe, see the working, then decide who receives it.', 'pl.hub.zakat.date': 'Zakat date', 'pl.hub.zakat.lastPaid': 'Last paid', 'pl.hub.zakat.on': 'on {date}', 'pl.hub.zakat.nisab': 'Nisab ({basis})', 'pl.hub.zakat.priceDate': 'price date {date}',
  'pl.hub.give.desc': 'Sadaqah, round-ups and purification, kept as three separate things.', 'pl.hub.give.month': 'This month', 'pl.hub.give.step': 'to the next {step}, up to {cap} a month', 'pl.hub.give.since': 'Given since June',
  'pl.hub.pots.desc': 'Money set aside inside your savings, for Hajj, Eid and a rainy day.', 'pl.hub.pots.hold': '{n} pots hold', 'pl.hub.pots.ahead': '{amt} ahead of plan', 'pl.hub.pots.behind': '{amt} behind plan',
  'pl.hub.inv.desc': 'Term investments held as Mudaraba. Profit is shared by a ratio and announced, never promised.', 'pl.hub.inv.open': 'Open one from this room.', 'pl.hub.inv.matures': '{n} months, matures {date}',
  'pl.hub.fin.desc': 'Murabaha, Diminishing Musharaka and Ijara, with the cost, the margin and who owns what shown in full.', 'pl.hub.fin.overdue': '{n} overdue', 'pl.hub.fin.home': 'Home finance', 'pl.hub.fin.youOwn': 'You own {pct}%', 'pl.hub.fin.next': 'next {date}',
  'pl.hub.insightsNote': 'Looking for where money went? {link} reads your own transactions and sits beside these rooms.', 'pl.hub.insightsLink': 'Spending insights',
  'pl.hub.coming': 'Coming up', 'pl.hub.daysOverdue': '{n} days overdue', 'pl.hub.inDays': 'In {n} days', 'pl.hub.todayIs': 'Today is {hijri}.',
} as const;
