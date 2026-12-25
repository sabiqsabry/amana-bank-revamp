/// Strings for the Plan room hub and headings (en complete; si/ta are drafts awaiting native review,
/// with per-key English fallback). Longer explanatory copy inside the plan screens is English only for now.
library;

import '../domain/l10n.dart';

abstract final class PlanStr {
  static const plan = L10n('Plan', 'සැලසුම', 'திட்டம்');
  static const planSub = L10n('What you give, set aside, invest and owe, in one place.', 'ඔබ දෙන, තබන, ආයෝජනය කරන සහ ණයගැති දේ එක තැනක.', 'நீங்கள் கொடுப்பது, சேமிப்பது, முதலீடு செய்வது, செலுத்த வேண்டியது ஒரே இடத்தில்.');
  static const zakat = L10n('Zakat', 'සකාත්', 'ஜகாத்');
  static const give = L10n('Give', 'දානය', 'கொடை');
  static const pots = L10n('Pots', 'බඳුන්', 'பானைகள்');
  static const investments = L10n('Investments', 'ආයෝජන', 'முதலீடுகள்');
  static const financing = L10n('Financing', 'මූල්‍යකරණය', 'நிதியுதவி');
  static const insights = L10n('Insights', 'තීක්ෂ්ණතා', 'நுண்ணறிவு');
  static const zakatSub = L10n('A calculator you control. Never an automatic deduction.', 'ඔබ පාලනය කරන ගණකයක්. ස්වයංක්‍රීය අඩු කිරීමක් නොවේ.', 'நீங்கள் கட்டுப்படுத்தும் கணிப்பான். தானியங்கி கழிவு அல்ல.');
  static const giveSub = L10n('Charities, sadaqah round-up and receipts.', 'පුණ්‍ය, සදකා රවුම්-අප් සහ රිසිට්පත්.', 'தொண்டுகள், சதகா ரவுண்ட்-அப், ரசீதுகள்.');
  static const potsSub = L10n('Hajj, Eid, emergencies. Plan against actual.', 'හජ්, අයිඩ්, හදිසි. සැලසුම සහ සත්‍ය.', 'ஹஜ், ஈத், அவசரம். திட்டம் vs உண்மை.');
  static const investmentsSub = L10n('Mudaraba terms, shared by a stated ratio.', 'මුදාරබා කාල, නිශ්චිත අනුපාතයකින් බෙදේ.', 'முதராபா கால முதலீடுகள், குறிப்பிட்ட விகிதத்தில் பகிர்வு.');
  static const financingSub = L10n('Murabaha, Diminishing Musharaka, Ijara.', 'මුරාබහා, අඩුවන මුශාරකා, ඉජාරා.', 'முராபஹா, குறைந்து வரும் முஷாரகா, இஜாரா.');
  static const insightsSub = L10n('Where your money went, by category and month.', 'ඔබේ මුදල් ගියේ කොතැනටද?', 'உங்கள் பணம் எங்கே சென்றது.');
  static const howWorked = L10n('How this was worked out', 'මෙය ගණනය කළ ආකාරය', 'இது எப்படிக் கணிக்கப்பட்டது');
  static const yourAssets = L10n('What you own', 'ඔබට අයත් දේ', 'உங்களிடம் உள்ளவை');
  static const deductions = L10n('What you owe', 'ඔබ ගෙවිය යුතු දේ', 'நீங்கள் செலுத்த வேண்டியவை');
  static const nisab = L10n('Nisab', 'නිසාබ්', 'நிசாப்');
  static const receipts = L10n('Receipts', 'රිසිට්පත්', 'ரசீதுகள்');
  static const roundUp = L10n('Sadaqah round-up', 'සදකා රවුම්-අප්', 'சதகா ரவுண்ட்-அப்');
  static const purification = L10n('Purification', 'පවිත්‍ර කිරීම', 'தூய்மைப்படுத்தல்');
  static const ratios = L10n('Profit-sharing ratios', 'ලාභ බෙදාගැනීමේ අනුපාත', 'லாபப் பகிர்வு விகிதங்கள்');
  static const schedule = L10n('Schedule', 'කාලසටහන', 'அட்டவணை');
  static const spendByCategory = L10n('Spending by category', 'ප්‍රවර්ග අනුව වියදම', 'வகைப்படி செலவு');
  static const monthTrend = L10n('Month by month', 'මාසයෙන් මාසයට', 'மாதம் மாதமாக');
  static const topMerchants = L10n('Top merchants', 'ප්‍රධාන වෙළඳුන්', 'முக்கிய வணிகர்கள்');
  static const givingTotals = L10n('Giving', 'දානය', 'கொடை');
}
