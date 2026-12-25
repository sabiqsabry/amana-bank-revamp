/// Strings for the Accounts and Cards rooms. English is complete; si/ta cover titles, states and the
/// honesty lines (drafts awaiting native review). Missing si/ta fall back to English per key.
library;

import '../../domain/l10n.dart';

abstract final class AStr {
  static const accounts = L10n('Accounts', 'ගිණුම්', 'கணக்குகள்');
  static const heldAs = L10n('Held as', 'තබා ඇත්තේ', 'வைக்கப்பட்டது');
  static const balance = L10n('Balance', 'ශේෂය', 'இருப்பு');
  static const available = L10n('Available', 'පවතින', 'கிடைக்கும்');
  static const onHold = L10n('On hold', 'රඳවා ඇත', 'நிறுத்தி வைக்கப்பட்டது');
  static const inPots = L10n('Set aside in pots', 'බඳුන්වල වෙන් කර ඇත', 'பானைகளில் ஒதுக்கப்பட்டது');
  static const freeToSpend = L10n('Free to spend', 'වියදම් කළ හැකි', 'செலவழிக்கக் கூடியது');
  static const whatYouCanUse = L10n('What you can use', 'ඔබට භාවිතා කළ හැක්කේ', 'நீங்கள் பயன்படுத்தக்கூடியது');
  static const whatYouCanUseBody = L10n(
      'Balance is what the account holds. Money on hold is already promised (a card authorisation or a payment in flight), so it cannot be spent twice. Pots stay in this account but are set aside for their goals.',
      'ශේෂය යනු ගිණුමේ ඇති මුදලයි. රඳවා ඇති මුදල් දැනටමත් පොරොන්දු වී ඇත, එබැවින් දෙවරක් වියදම් කළ නොහැක.',
      'இருப்பு என்பது கணக்கில் உள்ள தொகை. நிறுத்தி வைத்த தொகை ஏற்கனவே ஒதுக்கப்பட்டது, எனவே இரண்டு முறை செலவழிக்க முடியாது.');
  static const history = L10n('Transactions', 'ගනුදෙනු', 'பரிவர்த்தனைகள்');
  static const historyHint = L10n('Search, filter and open receipts', 'සොයන්න, පෙරන්න, රිසිට්පත් විවෘත කරන්න', 'தேடு, வடிகட்டு, ரசீதுகளைத் திற');
  static const profitStatement = L10n('Profit statement', 'ලාභ ප්‍රකාශය', 'லாப அறிக்கை');
  static const profitStatementHint = L10n('Announced profit and how it was worked out', 'නිවේදනය කළ ලාභය සහ ගණනය', 'அறிவிக்கப்பட்ட லாபமும் கணக்கீடும்');
  static const statements = L10n('Statements and certificates', 'ප්‍රකාශ සහ සහතික', 'அறிக்கைகளும் சான்றிதழ்களும்');
  static const statementsShort = L10n('Statements', 'ප්‍රකාශ', 'அறிக்கைகள்');
  static const statementsHint = L10n('Request and keep documents', 'ලේඛන ඉල්ලන්න', 'ஆவணங்களைக் கோரு');
  static const services = L10n('Services', 'සේවා', 'சேவைகள்');
  static const send = L10n('Send', 'යවන්න', 'அனுப்பு');
  static const search = L10n('Search transactions', 'ගනුදෙනු සොයන්න', 'பரிவர்த்தனைகளைத் தேடு');
  static const filters = L10n('Filters', 'පෙරහන්', 'வடிப்பான்கள்');
  static const clear = L10n('Clear', 'මකන්න', 'அழி');
  static const apply = L10n('Show results', 'ප්‍රතිඵල පෙන්වන්න', 'முடிவுகளைக் காட்டு');
  static const reset = L10n('Reset', 'යළි සකසන්න', 'மீட்டமை');
  static const noMatchTitle = L10n('Nothing matches', 'කිසිවක් ගැළපෙන්නේ නැත', 'எதுவும் பொருந்தவில்லை');
  static const noMatchBody = L10n('Try a shorter search or clear a filter.', 'කෙටි සෙවුමක් උත්සාහ කරන්න හෝ පෙරහනක් ඉවත් කරන්න.', 'சிறிய தேடலை முயலவும் அல்லது வடிப்பானை நீக்கவும்.');
  static const pending = L10n('Pending', 'අපේක්ෂිත', 'நிலுவையில்');
  static const failed = L10n('Failed', 'අසාර්ථක', 'தோல்வி');
  static const completed = L10n('Completed', 'සම්පූර්ණ', 'முடிந்தது');
  static const copyReference = L10n('Copy reference', 'යොමුව පිටපත් කරන්න', 'குறிப்பை நகலெடு');
  static const copyReceipt = L10n('Copy receipt as text', 'රිසිට්පත පිටපත් කරන්න', 'ரசீதை உரையாக நகலெடு');
  static const copied = L10n('Copied', 'පිටපත් කළා', 'நகலெடுக்கப்பட்டது');
  static const receipt = L10n('Receipt', 'රිසිට්පත', 'ரசீது');
  static const howWorkedOut = L10n('How this was worked out', 'මෙය ගණනය කළ ආකාරය', 'இது எப்படி கணக்கிடப்பட்டது');
  static const announcedNotGuaranteed = L10n('Announced, not guaranteed', 'නිවේදනය කළ, සහතික නොකළ', 'அறிவிக்கப்பட்டது, உத்தரவாதமில்லை');
  static const announcedNote = L10n('Profit is announced each month. It is not guaranteed and can differ next month.', 'ලාභය සෑම මාසයකම නිවේදනය කෙරේ. එය සහතික නොකෙරේ.', 'லாபம் ஒவ்வொரு மாதமும் அறிவிக்கப்படும். அது உத்தரவாதமல்ல.');
  static const monthly = L10n('Monthly', 'මාසික', 'மாதாந்திர');
  static const annual = L10n('Annual', 'වාර්ෂික', 'ஆண்டு');
  static const requestStatement = L10n('Request a statement', 'ප්‍රකාශයක් ඉල්ලන්න', 'அறிக்கையைக் கோரு');
  static const myRequests = L10n('Your requests', 'ඔබේ ඉල්ලීම්', 'உங்கள் கோரிக்கைகள்');
  static const ready = L10n('Ready', 'සූදානම්', 'தயார்');
  static const processing = L10n('Preparing', 'සකසමින්', 'தயாராகிறது');

  // ---- cards
  static const card = L10n('Visa debit card', 'Visa හර කාඩ්පත', 'Visa பற்று அட்டை');
  static const freeze = L10n('Freeze card', 'කාඩ්පත අත්හිටුවන්න', 'அட்டையை முடக்கு');
  static const unfreeze = L10n('Unfreeze card', 'කාඩ්පත යළි සක්‍රීය කරන්න', 'அட்டையை முடக்கம் நீக்கு');
  static const frozen = L10n('Frozen', 'අත්හිටුවා ඇත', 'முடக்கப்பட்டது');
  static const active = L10n('Active', 'සක්‍රීයයි', 'செயலில்');
  static const blocked = L10n('Blocked', 'අවහිර කර ඇත', 'தடுக்கப்பட்டது');
  static const controls = L10n('Where it works', 'ක්‍රියා කරන තැන්', 'எங்கு செயல்படும்');
  static const limits = L10n('Daily limits', 'දෛනික සීමා', 'தினசரி வரம்புகள்');
  static const editLimits = L10n('Change limits', 'සීමා වෙනස් කරන්න', 'வரம்புகளை மாற்று');
  static const online = L10n('Online payments', 'ඔන්ලයින් ගෙවීම්', 'இணையக் கட்டணங்கள்');
  static const overseas = L10n('Overseas use', 'විදේශ භාවිතය', 'வெளிநாட்டு பயன்பாடு');
  static const contactless = L10n('Contactless', 'ස්පර්ශ රහිත', 'தொடுதலற்றது');
  static const atm = L10n('ATM withdrawals', 'ATM මුදල් ලබාගැනීම්', 'ATM பணம் எடுத்தல்');
  static const reveal = L10n('Show card details', 'කාඩ්පත් විස්තර පෙන්වන්න', 'அட்டை விவரங்களைக் காட்டு');
  static const changePin = L10n('Change PIN', 'PIN වෙනස් කරන්න', 'PIN மாற்று');
  static const reportLost = L10n('Report lost or stolen', 'නැතිවූ/සොරකම් වූ බව වාර්තා කරන්න', 'தொலைந்தது/திருடப்பட்டது என புகாரளி');
  static const blockedBody = L10n('This card is blocked for good. A replacement is on its way (see the steps below).', 'මෙම කාඩ්පත සදහටම අවහිර කර ඇත. ආදේශක කාඩ්පතක් එනවා.', 'இந்த அட்டை நிரந்தரமாகத் தடுக்கப்பட்டது. மாற்று அட்டை வருகிறது.');
}
