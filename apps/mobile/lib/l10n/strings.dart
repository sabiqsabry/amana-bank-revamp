/// Typed dictionary. English is complete; Sinhala and Tamil are DRAFTS awaiting native review
/// and cover navigation, sign-in, home, pay hub, contract explainers (from mock data) and settings.
/// Missing si/ta fall back to English per key.
library;

import '../domain/l10n.dart';

abstract final class Str {
  // ---- brand / notices
  static const appName = L10n('Amãna (concept)');
  static const unofficial = L10n('Unofficial redesign concept · demo data', 'නිල නොවන නව නිර්මාණ සංකල්පයක් · demo දත්ත', 'அதிகாரப்பூர்வமற்ற மறுவடிவமைப்பு கருத்து · demo தரவு');
  static const translationNote = L10n('Sinhala and Tamil are drafts awaiting native review.', 'සිංහල සහ දෙමළ කෙටුම්පත් පමණි; පරීක්ෂාව අවශ්‍යයි.', 'சிங்களம் மற்றும் தமிழ் வரைவுகள்; சரிபார்ப்பு தேவை.');
  static const heldInTrust = L10n('Held in trust', 'භාරයේ තබා ඇත', 'நம்பிக்கையில் வைக்கப்பட்டது');
  static const illustrative = L10n('Illustrative. Not a Shariah ruling.', 'නිදර්ශනයකි. ෂරියා තීන්දුවක් නොවේ.', 'விளக்கத்திற்கு மட்டும். ஷரீஆ தீர்ப்பு அல்ல.');

  // ---- nav
  static const navHome = L10n('Home', 'මුල', 'முகப்பு');
  static const navAccounts = L10n('Accounts', 'ගිණුම්', 'கணக்குகள்');
  static const navPlan = L10n('Plan', 'සැලසුම', 'திட்டம்');
  static const navMe = L10n('Me', 'මම', 'நான்');
  static const navPay = L10n('Pay', 'ගෙවන්න', 'செலுத்து');

  // ---- common
  static const cancel = L10n('Cancel', 'අවලංගු', 'ரத்து');
  static const done = L10n('Done', 'අවසන්', 'முடிந்தது');
  static const close = L10n('Close', 'වසන්න', 'மூடு');
  static const back = L10n('Back', 'ආපසු', 'பின்');
  static const next = L10n('Next', 'ඊළඟ', 'அடுத்து');
  static const continueLabel = L10n('Continue', 'ඉදිරියට', 'தொடரவும்');
  static const retry = L10n('Try again', 'නැවත උත්සාහ කරන්න', 'மீண்டும் முயல்க');
  static const save = L10n('Save', 'සුරකින්න', 'சேமி');
  static const skip = L10n('Skip', 'මඟ හරින්න', 'தவிர்');
  static const show = L10n('Show', 'පෙන්වන්න', 'காட்டு');
  static const hide = L10n('Hide', 'සඟවන්න', 'மறை');
  static const seeAll = L10n('See all', 'සියල්ල', 'அனைத்தும்');
  static const offlineBanner = L10n('You are offline. Showing what we last had. Payments are paused.', 'ඔබ සබැඳිව නැත. අවසන් දත්ත පෙන්වයි. ගෙවීම් නවතා ඇත.', 'இணைப்பு இல்லை. கடைசியாக இருந்த தரவு காட்டப்படுகிறது. கட்டணங்கள் நிறுத்தப்பட்டுள்ளன.');
  static const loadFailedTitle = L10n('Could not load this', 'මෙය පූරණය කළ නොහැකි විය', 'இதை ஏற்ற முடியவில்லை');
  static const loadFailedBody = L10n('Check your connection and try again. Nothing you entered was lost.', 'සම්බන්ධතාව පරීක්ෂා කර නැවත උත්සාහ කරන්න.', 'இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.');
  static const asOf = L10n('as of', 'වන විට', 'நிலவரப்படி');
  static const debit = L10n('debit', 'හර', 'பற்று');
  static const credit = L10n('credit', 'බැර', 'வரவு');
  static const demo = L10n('demo', 'demo', 'demo');

  // ---- splash / onboarding
  static const onbTitle1 = L10n('Your money, held in trust', 'ඔබේ මුදල්, භාරයේ', 'உங்கள் பணம், நம்பிக்கையில்');
  static const onbBody1 = L10n('Every balance says what it is held as: Wadiah, Mudaraba, Murabaha. Tap a chip for two plain sentences.', 'සෑම ශේෂයක්ම එය තබා ඇති ගිවිසුම පවසයි. චිපයක් ස්පර්ශ කර වාක්‍ය දෙකක් කියවන්න.', 'ஒவ்வொரு இருப்பும் அது எந்த ஒப்பந்தத்தில் உள்ளது என்பதைக் கூறும். சிப்பைத் தொட்டு இரு எளிய வாக்கியங்களைப் படியுங்கள்.');
  static const onbTitle2 = L10n('Shares are drawn, not hidden', 'කොටස් පෙන්වයි, සඟවන්නේ නැත', 'பங்குகள் வரைந்து காட்டப்படும்');
  static const onbBody2 = L10n('Profit sharing and ownership are shown as a bar. Profit is announced, never promised.', 'ලාභ බෙදාගැනීම සහ හිමිකම තීරුවකින් පෙන්වයි. ලාභය නිවේදනය කරයි, පොරොන්දු වන්නේ නැත.', 'லாப பங்கீடும் உரிமையும் பட்டையாகக் காட்டப்படும். லாபம் அறிவிக்கப்படும், உறுதியளிக்கப்படாது.');
  static const onbTitle3 = L10n('An honest prototype', 'අව්‍යාජ මූලාකෘතියක්', 'நேர்மையான முன்மாதிரி');
  static const onbBody3 = L10n('This is an unofficial concept by novusian. Not affiliated with Amãna Bank PLC. Every name and number is demo data.', 'මෙය novusian ගේ නිල නොවන සංකල්පයකි. Amãna Bank PLC සමඟ සම්බන්ධයක් නැත. සියලු දත්ත demo ය.', 'இது novusian உருவாக்கிய அதிகாரப்பூர்வமற்ற கருத்து. Amãna Bank PLC உடன் தொடர்பில்லை. அனைத்தும் demo தரவு.');
  static const getStarted = L10n('Get started', 'ආරම්භ කරන්න', 'தொடங்கு');

  // ---- sign-in
  static const signInTitle = L10n('Sign in', 'පිවිසෙන්න', 'உள்நுழை');
  static const username = L10n('Username', 'පරිශීලක නාමය', 'பயனர்பெயர்');
  static const password = L10n('Password', 'මුරපදය', 'கடவுச்சொல்');
  static const showPassword = L10n('Show password', 'මුරපදය පෙන්වන්න', 'கடவுச்சொல்லைக் காட்டு');
  static const hidePassword = L10n('Hide password', 'මුරපදය සඟවන්න', 'கடவுச்சொல்லை மறை');
  static const signInAction = L10n('Sign in', 'පිවිසෙන්න', 'உள்நுழை');
  static const useBiometrics = L10n('Use fingerprint or face', 'ඇඟිලි සලකුණ හෝ මුහුණ භාවිතා කරන්න', 'கைரேகை அல்லது முகம் பயன்படுத்து');
  static const demoHint = L10n('Demo sign-in: username demo, password demo1234, code 123456', 'Demo පිවිසුම: demo / demo1234, කේතය 123456', 'Demo உள்நுழைவு: demo / demo1234, குறியீடு 123456');
  static const otpTitle = L10n('Enter the 6-digit code', 'ඉලක්කම් 6 කේතය ඇතුළත් කරන්න', '6 இலக்கக் குறியீட்டை உள்ளிடவும்');
  static const otpBody = L10n('We sent it by SMS to your registered mobile. You can paste it.', 'ලියාපදිංචි ජංගම අංකයට SMS කළා. අලවන්න පුළුවන්.', 'பதிவு செய்த மொபைலுக்கு SMS அனுப்பினோம். ஒட்டலாம்.');
  static const attemptsLeft = L10n('attempts left', 'උත්සාහ ඉතිරියි', 'முயற்சிகள் மீதம்');
  static const sessionWarnTitle = L10n('Still there?', 'ඔබ සිටීද?', 'இங்கே இருக்கிறீர்களா?');
  static const sessionWarnBody = L10n('For your safety we sign you out after a few quiet minutes.', 'ආරක්ෂාවට, මඳ වේලාවක් නිශ්ශබ්ද නම් ඔබව පිටවීමට සලස්වමු.', 'பாதுகாப்புக்காக, சில நிமிடங்கள் செயலற்றிருந்தால் வெளியேற்றுவோம்.');
  static const staySignedIn = L10n('Stay signed in', 'පිවිස සිටින්න', 'உள்நுழைந்திரு');
  static const signOut = L10n('Sign out', 'පිටවන්න', 'வெளியேறு');

  // ---- home
  static const today = L10n('Today', 'අද', 'இன்று');
  static const youHold = L10n('Total across your accounts', 'ඔබගේ ගිණුම් පුරා මුළු මුදල', 'உங்கள் கணக்குகளில் மொத்தம்');
  static const accounts = L10n('Accounts', 'ගිණුම්', 'கணக்குகள்');
  static const pots = L10n('Pots', 'බඳුන්', 'பானைகள்');
  static const recentActivity = L10n('Recent activity', 'මෑත ක්‍රියාකාරකම්', 'சமீபத்திய செயல்பாடு');
  static const nothingNeedsYou = L10n('Nothing needs you today.', 'අද ඔබගෙන් කිසිවක් අවශ්‍ය නැත.', 'இன்று உங்களிடம் எதுவும் தேவையில்லை.');
  static const balanceHidden = L10n('Balance hidden', 'ශේෂය සඟවා ඇත', 'இருப்பு மறைக்கப்பட்டது');
  static const showBalances = L10n('Show balances', 'ශේෂ පෙන්වන්න', 'இருப்புகளைக் காட்டு');
  static const hideBalances = L10n('Hide balances', 'ශේෂ සඟවන්න', 'இருப்புகளை மறை');
  static const notifications = L10n('Notifications', 'දැනුම්දීම්', 'அறிவிப்புகள்');
  static const planVsActual = L10n('plan vs actual', 'සැලසුම vs සත්‍ය', 'திட்டம் vs உண்மை');
  static const freeToSpend = L10n('free to spend', 'වියදම් කළ හැකි', 'செலவழிக்கக் கூடியது');

  // ---- pay hub
  static const payTitle = L10n('Pay or move money', 'ගෙවන්න හෝ මුදල් මාරු කරන්න', 'செலுத்த அல்லது பணம் நகர்த்த');
  static const paySend = L10n('Send', 'යවන්න', 'அனுப்பு');
  static const paySendHint = L10n('To a person or another bank', 'පුද්ගලයෙකුට හෝ වෙනත් බැංකුවකට', 'ஒருவருக்கு அல்லது வேறு வங்கிக்கு');
  static const payScan = L10n('Scan', 'ස්කෑන්', 'ஸ்கேன்');
  static const payScanHint = L10n('LANKAQR at a shop', 'වෙළඳසැලක LANKAQR', 'கடையில் LANKAQR');
  static const payBill = L10n('Pay a bill', 'බිල් ගෙවන්න', 'பில் செலுத்து');
  static const payBillHint = L10n('Electricity, water, phone', 'විදුලිය, ජලය, දුරකථන', 'மின்சாரம், நீர், தொலைபேசி');
  static const payOwn = L10n('Own accounts', 'මගේ ගිණුම් අතර', 'சொந்தக் கணக்குகள்');
  static const payOwnHint = L10n('Move between your accounts', 'ඔබගේ ගිණුම් අතර මාරු කරන්න', 'உங்கள் கணக்குகளுக்கிடையே நகர்த்து');
  static const payScheduled = L10n('Scheduled', 'කාලසටහන්ගත', 'திட்டமிடப்பட்டவை');
  static const payScheduledHint = L10n('Standing payments and instalments', 'ස්ථිර ගෙවීම් සහ වාරික', 'நிலையான கட்டணங்கள், தவணைகள்');
  static const payPayees = L10n('Payees', 'ගෙවුම් ලාභීන්', 'பெறுநர்கள்');
  static const payPayeesHint = L10n('People and businesses you pay', 'ඔබ ගෙවන අය', 'நீங்கள் செலுத்துபவர்கள்');

  // ---- me / settings
  static const settings = L10n('Settings', 'සැකසුම්', 'அமைப்புகள்');
  static const theme = L10n('Theme', 'තේමාව', 'தோற்றம்');
  static const themeSystem = L10n('System', 'පද්ධතිය', 'கணினி');
  static const themeLight = L10n('Light', 'ආලෝක', 'ஒளி');
  static const themeDark = L10n('Dark', 'අඳුරු', 'இருள்');
  static const language = L10n('Language', 'භාෂාව', 'மொழி');
  static const textSize = L10n('Text size', 'අකුරු ප්‍රමාණය', 'எழுத்து அளவு');
  static const reduceMotion = L10n('Reduce motion', 'චලනය අඩු කරන්න', 'அசைவைக் குறை');
  static const reduceMotionHint = L10n('Replaces movement with a quick fade.', 'චලනය වෙනුවට ඉක්මන් අඳුරුවීමක්.', 'அசைவுக்குப் பதில் விரைவான மங்கல்.');
  static const hideBalancesHint = L10n('Masks figures on Home and lists until you tap to show.', 'ඔබ ස්පර්ශ කරන තුරු ඉලක්කම් සඟවයි.', 'தொடும் வரை எண்களை மறைக்கும்.');
  static const display = L10n('Display', 'සංදර්ශනය', 'காட்சி');
  static const sample = L10n('Sample: LKR 1,486,935.42', 'නිදර්ශනය: LKR 1,486,935.42', 'மாதிரி: LKR 1,486,935.42');
  static const about = L10n('About', 'විස්තර', 'பற்றி');
  static const security = L10n('Security', 'ආරක්ෂාව', 'பாதுகாப்பு');
  static const cards = L10n('Cards', 'කාඩ්පත්', 'அட்டைகள்');
  static const help = L10n('Help', 'උදව්', 'உதவி');
  static const hijriDates = L10n('Show Hijri dates', 'හිජ්රි දිනයන් පෙන්වන්න', 'ஹிஜ்ரி தேதிகளைக் காட்டு');

  // ---- contracts
  static const whatThisMeans = L10n('What this means', 'මෙහි තේරුම', 'இதன் பொருள்');
  static const heldAs = L10n('Held as', 'තබා ඇත්තේ', 'வைக்கப்பட்டது');
}
