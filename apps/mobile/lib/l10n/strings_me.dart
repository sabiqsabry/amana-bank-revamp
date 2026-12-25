/// Strings for the Me room, localisation and polish screens (owner: me). English complete; Sinhala and Tamil are
/// DRAFTS awaiting native review. Same rules as strings.dart: per-key English fallback.
library;

import '../domain/l10n.dart';

abstract final class MeStr {
  // ---- hub
  static const customerSince = L10n('Customer since', 'ගනුදෙනුකරුවෙකු වී', 'வாடிக்கையாளராக');
  static const groupMoney = L10n('Money and cards', 'මුදල් සහ කාඩ්පත්', 'பணமும் அட்டைகளும்');
  static const groupSafety = L10n('Safety', 'ආරක්ෂාව', 'பாதுகாப்பு');
  static const groupHelp = L10n('Help and places', 'උදව් සහ ස්ථාන', 'உதவியும் இடங்களும்');
  static const groupApp = L10n('This app', 'මෙම යෙදුම', 'இந்தச் செயலி');
  static const limits = L10n('Limits', 'සීමා', 'வரம்புகள்');
  static const limitsHint = L10n('Daily limits for each way of paying', 'ගෙවීම් ක්‍රමයකට දෛනික සීමා', 'ஒவ்வொரு கட்டண முறைக்கும் தினசரி வரம்பு');
  static const cardsHint = L10n('Freeze, controls and limits', 'අත්හිටුවීම, පාලන සහ සීමා', 'முடக்கம், கட்டுப்பாடுகள், வரம்புகள்');
  static const securityHint = L10n('Password, fingerprint, sign-in history', 'මුරපදය, ඇඟිලි සලකුණ, පිවිසුම් ඉතිහාසය', 'கடவுச்சொல், கைரேகை, உள்நுழைவு வரலாறு');
  static const devices = L10n('Devices', 'උපාංග', 'சாதனங்கள்');
  static const devicesHint = L10n('Phones and browsers that can sign in', 'පිවිසිය හැකි දුරකථන සහ බ්‍රවුසර', 'உள்நுழையக்கூடிய தொலைபேசிகள், உலாவிகள்');
  static const notificationsHint = L10n('Alerts, quiet window, channels', 'ඇඟවීම්, නිහඬ කාලය, නාලිකා', 'எச்சரிக்கைகள், அமைதி நேரம், வழிகள்');
  static const branches = L10n('Branches and ATMs', 'ශාඛා සහ ATM', 'கிளைகளும் ATM-களும்');
  static const branchesHint = L10n('Find one, see if it is open', 'සොයන්න, විවෘතදැයි බලන්න', 'தேடுங்கள், திறந்திருக்கிறதா எனப் பாருங்கள்');
  static const helpHint = L10n('Answers, contact, report fraud', 'පිළිතුරු, සම්බන්ධ වීම, වංචා වාර්තා කිරීම', 'பதில்கள், தொடர்பு, மோசடி புகார்');
  static const settingsHint = L10n('Theme, language, text size, privacy', 'තේමාව, භාෂාව, අකුරු ප්‍රමාණය, පෞද්ගලිකත්වය', 'தோற்றம், மொழி, எழுத்து அளவு, தனியுரிமை');
  static const aboutHint = L10n('Unofficial concept, licences', 'නිල නොවන සංකල්පය, බලපත්‍ර', 'அதிகாரப்பூர்வமற்ற கருத்து, உரிமங்கள்');
  static const unreadSecurity = L10n('unread security alert', 'නොකියවූ ආරක්ෂක ඇඟවීම', 'படிக்காத பாதுகாப்பு எச்சரிக்கை');
  static const unreadSecurityPlural = L10n('unread security alerts', 'නොකියවූ ආරක්ෂක ඇඟවීම්', 'படிக்காத பாதுகாப்பு எச்சரிக்கைகள்');
  static const signOutHint = L10n('Ends this session on this phone only.', 'මෙම දුරකථනයේ සැසිය පමණක් අවසන් කරයි.', 'இந்தத் தொலைபேசியில் மட்டும் அமர்வை முடிக்கும்.');
  static const signOutTitle = L10n('Sign out of Amãna?', 'Amãna වෙතින් පිටවෙනවාද?', 'Amãna-விலிருந்து வெளியேறவா?');
  static const signOutBody = L10n('You will need your password and an SMS code, or your fingerprint, to come back.', 'නැවත පිවිසීමට මුරපදය සහ SMS කේතය, නැතහොත් ඇඟිලි සලකුණ අවශ්‍යයි.', 'திரும்ப வர கடவுச்சொல்லும் SMS குறியீடும், அல்லது கைரேகை தேவை.');

  // ---- notifications
  static const filterAll = L10n('All', 'සියල්ල', 'அனைத்தும்');
  static const filterUnread = L10n('Unread', 'නොකියවූ', 'படிக்காதவை');
  static const filterSecurity = L10n('Security', 'ආරක්ෂාව', 'பாதுகாப்பு');
  static const filterPayments = L10n('Payments', 'ගෙවීම්', 'கட்டணங்கள்');
  static const filterFinancing = L10n('Financing', 'මූල්‍යකරණය', 'நிதியுதவி');
  static const filterProfit = L10n('Profit', 'ලාභ', 'இலாபம்');
  static const filterReminders = L10n('Reminders', 'මතක් කිරීම්', 'நினைவூட்டல்கள்');
  static const markAllRead = L10n('Mark all as read', 'සියල්ල කියවූ ලෙස සලකුණු කරන්න', 'அனைத்தையும் படித்ததாகக் குறி');
  static const allCaughtUp = L10n('All caught up', 'සියල්ල බලා අවසන්', 'அனைத்தும் பார்த்தாயிற்று');
  static const nothingHere = L10n('Nothing here', 'මෙහි කිසිවක් නැත', 'இங்கே எதுவுமில்லை');
  static const nothingHereBody = L10n('No notifications match this filter. Try All.', 'මෙම පෙරහනට ගැළපෙන දැනුම්දීමක් නැත. “සියල්ල” උත්සාහ කරන්න.', 'இந்த வடிகட்டிக்குப் பொருந்தும் அறிவிப்பு இல்லை. “அனைத்தும்” என்பதை முயலுங்கள்.');
  static const notifSettings = L10n('Notification settings', 'දැනුම්දීම් සැකසුම්', 'அறிவிப்பு அமைப்புகள்');
  static const heldUntil = L10n('Held until', 'තෙක් රඳවා ගන්නා ලදී', 'வரை நிறுத்தி வைக்கப்பட்டது');
  static const passedQuiet = L10n('Passed the quiet window', 'නිහඬ කාලයෙන් ඔබ්බට ලැබුණි', 'அமைதி நேரத்தையும் மீறி வந்தது');
  static const unread = L10n('Unread', 'නොකියවූ', 'படிக்கவில்லை');
  static const openIt = L10n('Open', 'විවෘත කරන්න', 'திற');
  static const sevHigh = L10n('Important', 'වැදගත්', 'முக்கியம்');
  static const sevWarning = L10n('Needs a look', 'බැලිය යුතුයි', 'கவனிக்கவும்');

  static const yesterday = L10n('Yesterday', 'ඊයේ', 'நேற்று');
  static const actReceipt = L10n('View receipt', 'රිසිට්පත බලන්න', 'ரசீதைப் பார்');
  static const actPot = L10n('Open pot', 'බඳුන විවෘත කරන්න', 'பானையைத் திற');
  static const actCard = L10n('Open card', 'කාඩ්පත විවෘත කරන්න', 'அட்டையைத் திற');
  static const actFinancing = L10n('See financing', 'මූල්‍යකරණය බලන්න', 'நிதியுதவியைப் பார்');
  static const actDevices = L10n('Review devices', 'උපාංග සමාලෝචනය', 'சாதனங்களை மதிப்பாய்வு செய்');
  static const actProfit = L10n('Open statement', 'ප්‍රකාශය විවෘත කරන්න', 'அறிக்கையைத் திற');

  // ---- notification settings / quiet window
  static const quietTitle = L10n('Prayer-aware quiet window', 'සලාත් වේලාවට නිහඬ කාලය', 'தொழுகை நேர அமைதிக் காலம்');
  static const quietLead = L10n('Hold non-urgent notifications for a few minutes around each prayer. Opt-in. Fraud and security alerts always come through.', 'සලාත් වේලාවක් වටා විනාඩි කිහිපයක් හදිසි නොවන දැනුම්දීම් රඳවා ගනී. ඔබට කැමති නම් පමණි. වංචා සහ ආරක්ෂක ඇඟවීම් සැමවිටම ලැබේ.', 'ஒவ்வொரு தொழுகையைச் சுற்றி சில நிமிடங்கள் அவசரமற்ற அறிவிப்புகளை நிறுத்தி வைக்கும். விருப்பத்தின் பேரில் மட்டும். மோசடி, பாதுகாப்பு எச்சரிக்கைகள் எப்போதும் வரும்.');
  static const quietSwitch = L10n('Use the quiet window', 'නිහඬ කාලය භාවිතා කරන්න', 'அமைதிக் காலத்தைப் பயன்படுத்து');
  static const quietCity = L10n('City', 'නගරය', 'நகரம்');
  static const quietCityHint = L10n('Pick a city. We never use your location.', 'නගරයක් තෝරන්න. ඔබගේ ස්ථානය කිසිවිටෙක භාවිතා නොකරමු.', 'ஒரு நகரைத் தேர்ந்தெடுங்கள். உங்கள் இருப்பிடத்தைப் பயன்படுத்த மாட்டோம்.');
  static const quietAround = L10n('Minutes either side', 'දෙපසින් විනාඩි', 'இருபுறமும் நிமிடங்கள்');
  static const quietPrayers = L10n('Prayers', 'සලාත්', 'தொழுகைகள்');
  static const quietToday = L10n('Your quiet times', 'ඔබගේ නිහඬ වේලාවන්', 'உங்கள் அமைதி நேரங்கள்');
  static const demoTimes = L10n('demo times for late December', 'දෙසැම්බර් අගභාගය සඳහා demo වේලාවන්', 'டிசம்பர் இறுதிக்கான demo நேரங்கள்');
  static const fajr = L10n('Fajr', 'ෆජ්ර්', 'ஃபஜ்ர்');
  static const dhuhr = L10n('Dhuhr', 'ලුහර්', 'லுஹர்');
  static const asr = L10n('Asr', 'අස්ර්', 'அஸ்ர்');
  static const maghrib = L10n('Maghrib', 'මග්රිබ්', 'மஃரிப்');
  static const isha = L10n('Isha', 'ඉෂා', 'இஷா');
  static const exampleTitle = L10n('How it works, with an example', 'එය ක්‍රියා කරන ආකාරය, උදාහරණයක් සමඟ', 'இது எப்படி வேலை செய்கிறது, ஓர் எடுத்துக்காட்டு');
  static const exampleIntro = L10n('Two things happen at', 'මෙහිදී දෙයක් සිදුවේ', 'இந்த நேரத்தில் இரண்டு நிகழ்வுகள்');
  static const exampleProfit = L10n('A profit notice arrives', 'ලාභ දැනුම්දීමක් පැමිණේ', 'இலாப அறிவிப்பு வருகிறது');
  static const exampleFraud = L10n('A card fraud alert arrives', 'කාඩ්පත් වංචා ඇඟවීමක් පැමිණේ', 'அட்டை மோசடி எச்சரிக்கை வருகிறது');
  static const exampleHeld = L10n('Held until', 'තෙක් රඳවයි', 'வரை நிறுத்தும்');
  static const exampleNow = L10n('Delivered at once, always', 'වහාම ලැබේ, සැමවිටම', 'உடனே வரும், எப்போதும்');
  static const exampleOff = L10n('Quiet window is off, so both arrive at once.', 'නිහඬ කාලය අක්‍රියයි, එබැවින් දෙකම වහාම ලැබේ.', 'அமைதிக் காலம் அணைந்திருப்பதால் இரண்டும் உடனே வரும்.');
  static const channelsTitle = L10n('Channels', 'නාලිකා', 'வழிகள்');
  static const channelsLead = L10n('Choose how each kind of message reaches you.', 'එක් එක් පණිවිඩ වර්ගය ඔබට ලැබෙන ආකාරය තෝරන්න.', 'ஒவ்வொரு வகைச் செய்தியும் உங்களை எப்படி அடைய வேண்டும் என்பதைத் தேர்ந்தெடுங்கள்.');
  static const chPush = L10n('Push', 'Push', 'Push');
  static const chSms = L10n('SMS', 'SMS', 'SMS');
  static const chEmail = L10n('Email', 'ඊමේල්', 'மின்னஞ்சல்');
  static const chSecurityLocked = L10n('Security alerts always use push and SMS. They cannot be switched off.', 'ආරක්ෂක ඇඟවීම් සැමවිටම push සහ SMS භාවිතා කරයි. ඒවා අක්‍රිය කළ නොහැක.', 'பாதுகாப்பு எச்சரிக்கைகள் எப்போதும் push, SMS வழியாக வரும். அவற்றை அணைக்க முடியாது.');
  static const kindPayment = L10n('Payments and salary', 'ගෙවීම් සහ වැටුප', 'கட்டணங்களும் சம்பளமும்');
  static const kindReminder = L10n('Reminders', 'මතක් කිරීම්', 'நினைவூட்டல்கள்');
  static const kindSecurity = L10n('Security and fraud', 'ආරක්ෂාව සහ වංචා', 'பாதுகாப்பும் மோசடியும்');
  static const kindFinancing = L10n('Financing instalments', 'මූල්‍යකරණ වාරික', 'நிதியுதவித் தவணைகள்');
  static const kindProfit = L10n('Profit announcements', 'ලාභ නිවේදන', 'இலாப அறிவிப்புகள்');
  static const off = L10n('Off', 'අක්‍රිය', 'அணைவு');
  static const on = L10n('On', 'සක්‍රිය', 'இயக்கம்');
  static const savedToast = L10n('Saved', 'සුරකින ලදී', 'சேமிக்கப்பட்டது');
  static const minutesShort = L10n('min', 'වි.', 'நி.');

  // ---- security
  static const secSignIn = L10n('Signing in', 'පිවිසීම', 'உள்நுழைவு');
  static const changePassword = L10n('Change password', 'මුරපදය වෙනස් කරන්න', 'கடவுச்சொல்லை மாற்று');
  static const changePasswordHint = L10n('No forced changes. Change it when you want to.', 'බලෙන් වෙනස් කිරීමක් නැත. කැමති විට වෙනස් කරන්න.', 'கட்டாய மாற்றம் இல்லை. விரும்பும்போது மாற்றுங்கள்.');
  static const currentPassword = L10n('Current password', 'වත්මන් මුරපදය', 'தற்போதைய கடவுச்சொல்');
  static const newPassword = L10n('New password', 'නව මුරපදය', 'புதிய கடவுச்சொல்');
  static const confirmPassword = L10n('Type the new password again', 'නව මුරපදය නැවත ටයිප් කරන්න', 'புதிய கடவுச்சொல்லை மீண்டும் தட்டச்சிடுங்கள்');
  static const pwRulesLead = L10n('Length matters more than symbols. A few random words work well. Pasting and password managers are fine.', 'සංකේතවලට වඩා දිග වැදගත්. අහඹු වචන කිහිපයක් හොඳයි. අලවන්න සහ මුරපද කළමනාකරුවන් භාවිතා කළ හැක.', 'குறியீடுகளை விட நீளம் முக்கியம். சில தற்செயல் சொற்கள் நன்று. ஒட்டுவதும் கடவுச்சொல் மேலாளரும் சரி.');
  static const pwCurrentMissing = L10n('Enter your current password.', 'ඔබගේ වත්මන් මුරපදය ඇතුළත් කරන්න.', 'தற்போதைய கடவுச்சொல்லை உள்ளிடுங்கள்.');
  static const pwTooShort = L10n('Use at least 12 characters.', 'අවම වශයෙන් අක්ෂර 12ක් භාවිතා කරන්න.', 'குறைந்தது 12 எழுத்துகள் பயன்படுத்துங்கள்.');
  static const pwTooLong = L10n('Use 128 characters or fewer.', 'අක්ෂර 128 හෝ ඊට අඩු භාවිතා කරන්න.', '128 எழுத்துகள் அல்லது குறைவாகப் பயன்படுத்துங்கள்.');
  static const pwSame = L10n('The new password must differ from the current one.', 'නව මුරපදය වත්මන් මුරපදයට වඩා වෙනස් විය යුතුයි.', 'புதிய கடவுச்சொல் தற்போதையதிலிருந்து வேறுபட வேண்டும்.');
  static const pwUsername = L10n('Do not include your username.', 'ඔබගේ පරිශීලක නාමය ඇතුළත් නොකරන්න.', 'உங்கள் பயனர்பெயரைச் சேர்க்க வேண்டாம்.');
  static const pwMismatch = L10n('The two new passwords do not match.', 'නව මුරපද දෙක නොගැළපේ.', 'இரு புதிய கடவுச்சொற்களும் பொருந்தவில்லை.');
  static const pwChanged = L10n('Password changed', 'මුරපදය වෙනස් කරන ලදී', 'கடவுச்சொல் மாற்றப்பட்டது');
  static const biometric = L10n('Fingerprint or face to sign in', 'පිවිසීමට ඇඟිලි සලකුණ හෝ මුහුණ', 'உள்நுழைய கைரேகை அல்லது முகம்');
  static const biometricHint = L10n('Simulated in this demo. Your password still works.', 'මෙම demo හි අනුකරණයකි. ඔබගේ මුරපදය තවමත් ක්‍රියා කරයි.', 'இந்த demo-வில் உருவகம். கடவுச்சொல் தொடர்ந்து வேலை செய்யும்.');
  static const biometricPrompt = L10n('Touch the sensor (simulated)', 'සංවේදකය ස්පර්ශ කරන්න (අනුකරණය)', 'உணரியைத் தொடுங்கள் (உருவகம்)');
  static const biometricOn = L10n('Fingerprint sign-in is on', 'ඇඟිලි සලකුණු පිවිසුම සක්‍රියයි', 'கைரேகை உள்நுழைவு இயக்கத்தில் உள்ளது');
  static const biometricOff = L10n('Fingerprint sign-in is off', 'ඇඟිලි සලකුණු පිවිසුම අක්‍රියයි', 'கைரேகை உள்நுழைவு அணைந்துள்ளது');
  static const timeoutTitle = L10n('Sign out after being idle', 'අක්‍රිය වූ පසු පිටවීම', 'செயலற்ற பின் வெளியேறு');
  static const timeoutHint = L10n('We warn you 30 seconds before. Shorter is safer on a shared phone.', 'තත්පර 30කට පෙර අනතුරු අඟවමු. හවුල් දුරකථනයක නම් කෙටි කාලය ආරක්ෂිතයි.', '30 வினாடிகளுக்கு முன் எச்சரிப்போம். பகிரப்பட்ட தொலைபேசியில் குறைவான நேரம் பாதுகாப்பு.');
  static const minutes = L10n('min', 'වි.', 'நி.');
  static const history = L10n('Recent sign-ins', 'මෑත පිවිසුම්', 'சமீபத்திய உள்நுழைவுகள்');
  static const historyBlocked = L10n('Blocked', 'වැළැක්වූවා', 'தடுக்கப்பட்டது');
  static const historyOk = L10n('Signed in', 'පිවිසියා', 'உள்நுழைந்தது');
  static const mFingerprint = L10n('fingerprint', 'ඇඟිලි සලකුණ', 'கைரேகை');
  static const mPasswordCode = L10n('password and code', 'මුරපදය සහ කේතය', 'கடவுச்சொல்லும் குறியீடும்');
  static const mPassword = L10n('password only', 'මුරපදය පමණි', 'கடவுச்சொல் மட்டும்');
  static const notYou = L10n('Not you? Remove the device and change your password.', 'ඔබ නොවේද? උපාංගය ඉවත් කර මුරපදය වෙනස් කරන්න.', 'நீங்கள் இல்லையா? சாதனத்தை நீக்கி கடவுச்சொல்லை மாற்றுங்கள்.');
  static const reportFraud = L10n('Report suspected fraud', 'සැක සහිත වංචාවක් වාර්තා කරන්න', 'சந்தேக மோசடியைப் புகாரளி');
  static const reportFraudHint = L10n('What to do in the first ten minutes', 'පළමු විනාඩි දහය තුළ කළ යුතු දේ', 'முதல் பத்து நிமிடங்களில் செய்ய வேண்டியவை');

  // ---- devices
  static const devLead = L10n('Every phone and browser that can open your accounts. Remove any you do not know.', 'ඔබගේ ගිණුම් විවෘත කළ හැකි සෑම දුරකථනයක් සහ බ්‍රවුසරයක්ම. ඔබ නොදන්නා ඒවා ඉවත් කරන්න.', 'உங்கள் கணக்குகளைத் திறக்கக்கூடிய ஒவ்வொரு தொலைபேசியும் உலாவியும். தெரியாதவற்றை நீக்குங்கள்.');
  static const devReplaceTitle = L10n('Lost or replaced your phone?', 'දුරකථනය නැති වුණාද, මාරු කළාද?', 'தொலைபேசி தொலைந்ததா, மாற்றினீர்களா?');
  static const devReplaceBody = L10n('You do not need a branch visit or a call. Sign in on this phone or any other, remove the old one here, and it stops working at once.', 'ශාඛාවකට යාම හෝ ඇමතුමක් අවශ්‍ය නැත. මෙම දුරකථනයෙන් හෝ වෙනත් එකකින් පිවිස, පැරණි එක මෙතැනින් ඉවත් කරන්න. එය වහාම ක්‍රියා විරහිත වේ.', 'கிளைக்குச் செல்லவோ அழைக்கவோ தேவையில்லை. இந்தத் தொலைபேசியிலோ வேறொன்றிலோ உள்நுழைந்து, பழையதை இங்கே நீக்குங்கள்; அது உடனே செயலிழக்கும்.');
  static const devActive = L10n('Signed in', 'පිවිසී ඇත', 'உள்நுழைந்தவை');
  static const devRemoved = L10n('Removed', 'ඉවත් කළ', 'நீக்கப்பட்டவை');
  static const devThis = L10n('This phone', 'මෙම දුරකථනය', 'இந்தத் தொலைபேசி');
  static const devBiometric = L10n('Fingerprint on', 'ඇඟිලි සලකුණ සක්‍රිය', 'கைரேகை இயக்கம்');
  static const devLastActive = L10n('Last active', 'අවසන් ක්‍රියාකාරී', 'கடைசியாகப் பயன்படுத்தியது');
  static const devAdded = L10n('Added', 'එක් කළේ', 'சேர்த்தது');
  static const devRename = L10n('Rename', 'නම වෙනස් කරන්න', 'பெயர் மாற்று');
  static const devRemove = L10n('Remove', 'ඉවත් කරන්න', 'நீக்கு');
  static const devTrusted = L10n('Trusted device', 'විශ්වාසනීය උපාංගය', 'நம்பகமான சாதனம்');
  static const devTrustedHint = L10n('Skips the SMS code on small actions.', 'කුඩා ක්‍රියා සඳහා SMS කේතය මඟ හරියි.', 'சிறிய செயல்களுக்கு SMS குறியீட்டைத் தவிர்க்கும்.');
  static const devCurrentNote = L10n('To leave this phone, sign out from Me.', 'මෙම දුරකථනය හැරයාමට, “මම” තුළින් පිටවන්න.', 'இந்தத் தொலைபேசியை விட, “நான்” பகுதியில் வெளியேறுங்கள்.');
  static const devNameLabel = L10n('Device name', 'උපාංගයේ නම', 'சாதனப் பெயர்');
  static const devNameHint = L10n('1 to 40 characters, for example “Mum’s phone”.', 'අක්ෂර 1ත් 40ත් අතර, උදා: “අම්මාගේ දුරකථනය”.', '1 முதல் 40 எழுத்துகள், எ.கா. “அம்மாவின் தொலைபேசி”.');
  static const devNameErr = L10n('Use 1 to 40 characters.', 'අක්ෂර 1ත් 40ත් අතර භාවිතා කරන්න.', '1 முதல் 40 எழுத்துகளைப் பயன்படுத்துங்கள்.');
  static const devRenamed = L10n('Device renamed', 'උපාංගයේ නම වෙනස් කළා', 'சாதனப் பெயர் மாற்றப்பட்டது');
  static const devRemoveTitle = L10n('Remove this device?', 'මෙම උපාංගය ඉවත් කරනවාද?', 'இந்தச் சாதனத்தை நீக்கவா?');
  static const devRemoveBody = L10n('It will be signed out at once and cannot open your accounts again until you sign in on it with your password and an SMS code.', 'එය වහාම පිටවන අතර, මුරපදය සහ SMS කේතයෙන් නැවත පිවිසෙන තුරු ඔබගේ ගිණුම් විවෘත කළ නොහැක.', 'அது உடனே வெளியேற்றப்படும்; கடவுச்சொல்லும் SMS குறியீடும் கொண்டு மீண்டும் உள்நுழையும் வரை உங்கள் கணக்குகளைத் திறக்க முடியாது.');
  static const devRemovedToast = L10n('Device removed', 'උපාංගය ඉවත් කළා', 'சாதனம் நீக்கப்பட்டது');
  static const devRemovedOn = L10n('Removed on', 'ඉවත් කළ දිනය', 'நீக்கிய நாள்');
  static const devLost = L10n('Think someone else has it?', 'වෙනත් කෙනෙකු සතුයැයි සිතනවාද?', 'வேறொருவரிடம் உள்ளது என நினைக்கிறீர்களா?');

  // ---- limits
  static const limLead = L10n('A daily limit for each way of paying, set by you, never above the bank’s maximum.', 'ගෙවීම් ක්‍රමයකට දෛනික සීමාවක්, ඔබ විසින් සකසන, බැංකුවේ උපරිමයට වඩා වැඩි නොවන.', 'ஒவ்வொரு கட்டண முறைக்கும் நீங்களே அமைக்கும் தினசரி வரம்பு; வங்கியின் உச்சத்தைத் தாண்டாது.');
  static const limOwn = L10n('Between your accounts', 'ඔබගේ ගිණුම් අතර', 'உங்கள் கணக்குகளுக்கிடையே');
  static const limAmana = L10n('To other Amãna customers', 'වෙනත් Amãna ගනුදෙනුකරුවන්ට', 'பிற Amãna வாடிக்கையாளர்களுக்கு');
  static const limOther = L10n('To other banks', 'වෙනත් බැංකුවලට', 'பிற வங்கிகளுக்கு');
  static const limBills = L10n('Bills', 'බිල්පත්', 'பில்கள்');
  static const limQr = L10n('LANKAQR at shops', 'වෙළඳසැල්වල LANKAQR', 'கடைகளில் LANKAQR');
  static const limUsed = L10n('used today', 'අද භාවිතා කළ', 'இன்று பயன்படுத்தியது');
  static const limLeft = L10n('left today', 'අද ඉතිරි', 'இன்று மீதம்');
  static const limBankMax = L10n('Bank maximum', 'බැංකුවේ උපරිමය', 'வங்கியின் உச்சம்');
  static const limPerPayment = L10n('Per payment', 'එක් ගෙවීමකට', 'ஒரு கட்டணத்திற்கு');
  static const limDaily = L10n('Your daily limit', 'ඔබගේ දෛනික සීමාව', 'உங்கள் தினசரி வரம்பு');
  static const limChange = L10n('Change limit', 'සීමාව වෙනස් කරන්න', 'வரம்பை மாற்று');
  static const limNew = L10n('New daily limit', 'නව දෛනික සීමාව', 'புதிய தினசரி வரம்பு');
  static const limTemp = L10n('Raise for today only', 'අද දිනට පමණක් වැඩි කරන්න', 'இன்றைக்கு மட்டும் உயர்த்து');
  static const limTempHint = L10n('Lapses tonight. Needs an SMS code.', 'අද රාත්‍රියේ අවසන් වේ. SMS කේතයක් අවශ්‍යයි.', 'இன்றிரவு காலாவதியாகும். SMS குறியீடு தேவை.');
  static const limTempActive = L10n('Raised for today', 'අද සඳහා වැඩි කර ඇත', 'இன்றைக்கு உயர்த்தப்பட்டது');
  static const limTempEnd = L10n('End now', 'දැන් අවසන් කරන්න', 'இப்போதே முடி');
  static const limTempLapses = L10n('Back to', 'නැවත', 'மீண்டும்');
  static const limTempTonight = L10n('tonight', 'රාත්‍රියේ', 'இன்றிரவு');
  static const limSaved = L10n('Limit saved', 'සීමාව සුරකින ලදී', 'வரம்பு சேமிக்கப்பட்டது');
  static const limEmpty = L10n('Enter an amount. Use 0.00 to stop this kind of payment.', 'මුදලක් ඇතුළත් කරන්න. මෙම ගෙවීම් වර්ගය නැවැත්වීමට 0.00 භාවිතා කරන්න.', 'தொகையை உள்ளிடுங்கள். இந்த வகைக் கட்டணத்தை நிறுத்த 0.00 எனக் கொடுங்கள்.');
  static const limNegative = L10n('Enter an amount of zero or more.', 'බිංදුව හෝ ඊට වැඩි මුදලක් ඇතුළත් කරන්න.', 'பூஜ்யம் அல்லது அதற்கு மேல் உள்ளிடுங்கள்.');
  static const limOverMax = L10n('This is above the bank maximum. Choose the maximum or less.', 'මෙය බැංකුවේ උපරිමයට වඩා වැඩියි. උපරිමය හෝ ඊට අඩු අගයක් තෝරන්න.', 'இது வங்கியின் உச்சத்தை விட அதிகம். உச்சம் அல்லது அதற்குக் குறைவாகத் தேர்ந்தெடுங்கள்.');
  static const limNotAbove = L10n('Choose more than your current limit, or change the limit itself instead.', 'වත්මන් සීමාවට වඩා වැඩි අගයක් තෝරන්න, නැතහොත් සීමාවම වෙනස් කරන්න.', 'தற்போதைய வரம்பை விட அதிகமாகத் தேர்ந்தெடுங்கள், அல்லது வரம்பையே மாற்றுங்கள்.');
  static const limAlreadyUsed = L10n('You have already used more than this today, so nothing more can be sent this way until tomorrow.', 'අද ඔබ දැනටමත් මෙයට වඩා භාවිතා කර ඇත; එබැවින් හෙට දක්වා මෙම ක්‍රමයෙන් තවත් යැවිය නොහැක.', 'இன்று இதை விட அதிகமாக ஏற்கனவே பயன்படுத்திவிட்டீர்கள்; நாளை வரை இந்த வழியில் அனுப்ப முடியாது.');
  static const limOtpTitle = L10n('Enter the SMS code', 'SMS කේතය ඇතුළත් කරන්න', 'SMS குறியீட்டை உள்ளிடுங்கள்');
  static const limOtpBody = L10n('We sent a 6-digit code to your registered mobile. Demo code: 123456.', 'ලියාපදිංචි ජංගම අංකයට ඉලක්කම් 6 කේතයක් යැව්වා. Demo කේතය: 123456.', 'பதிவு செய்த மொபைலுக்கு 6 இலக்கக் குறியீடு அனுப்பினோம். Demo குறியீடு: 123456.');
  static const limOtpLabel = L10n('6-digit code', 'ඉලක්කම් 6 කේතය', '6 இலக்கக் குறியீடு');
  static const limConfirm = L10n('Confirm', 'තහවුරු කරන්න', 'உறுதிசெய்');
  static const limCardNote = L10n('Card limits (ATM and shop) are on the Cards screen.', 'කාඩ්පත් සීමා (ATM සහ වෙළඳසැල) කාඩ්පත් තිරයේ ඇත.', 'அட்டை வரம்புகள் (ATM, கடை) அட்டைகள் திரையில் உள்ளன.');
  static const limDemo = L10n('Demo limits', 'Demo සීමා', 'Demo வரம்புகள்');

  // ---- help
  static const helpSearch = L10n('Search answers', 'පිළිතුරු සොයන්න', 'பதில்களைத் தேடுங்கள்');
  static const helpSearchHint = L10n('Try “profit” or “card”', '“ලාභ” හෝ “කාඩ්පත”', '“இலாபம்” அல்லது “அட்டை”');
  static const helpAnswers = L10n('Answers', 'පිළිතුරු', 'பதில்கள்');
  static const helpNoMatch = L10n('No answer matches that', 'ඊට ගැළපෙන පිළිතුරක් නැත', 'அதற்குப் பொருந்தும் பதில் இல்லை');
  static const helpNoMatchBody = L10n('Try a shorter word, or contact the bank below.', 'කෙටි වචනයක් උත්සාහ කරන්න, නැතහොත් පහතින් බැංකුව අමතන්න.', 'சிறிய சொல்லை முயலுங்கள், அல்லது கீழே வங்கியைத் தொடர்பு கொள்ளுங்கள்.');
  static const helpContact = L10n('Contact the bank', 'බැංකුව අමතන්න', 'வங்கியைத் தொடர்பு கொள்ளுங்கள்');
  static const helpCallCentre = L10n('Call centre', 'ඇමතුම් මධ්‍යස්ථානය', 'அழைப்பு மையம்');
  static const helpWhatsapp = L10n('WhatsApp banking', 'WhatsApp බැංකුකරණය', 'WhatsApp வங்கிச் சேவை');
  static const helpCardHotline = L10n('Card hotline', 'කාඩ්පත් ඇමතුම් අංකය', 'அட்டை அவசர எண்');
  static const helpCopy = L10n('Copy number', 'අංකය පිටපත් කරන්න', 'எண்ணை நகலெடு');
  static const helpCopied = L10n('Number copied', 'අංකය පිටපත් කළා', 'எண் நகலெடுக்கப்பட்டது');
  static const helpConceptNote = L10n('Real public numbers of the bank, shown for realism. This concept app does not connect to them.', 'බැංකුවේ සත්‍ය පොදු අංක, යථාර්ථයට පෙන්වයි. මෙම සංකල්ප යෙදුම ඒවාට සම්බන්ධ නොවේ.', 'வங்கியின் உண்மையான பொது எண்கள், யதார்த்தத்திற்காகக் காட்டப்படுகின்றன. இந்தக் கருத்துச் செயலி அவற்றுடன் இணையாது.');
  static const helpOmbudsman = L10n('Still unresolved?', 'තවමත් විසඳී නැද්ද?', 'இன்னும் தீரவில்லையா?');
  static const helpFraudCta = L10n('Think this is fraud? Act now', 'මෙය වංචාවක්ද? දැන්ම ක්‍රියා කරන්න', 'மோசடி என நினைக்கிறீர்களா? உடனே செயல்படுங்கள்');

  // ---- fraud
  static const fraudTitle = L10n('Suspected fraud', 'සැක සහිත වංචාව', 'சந்தேக மோசடி');
  static const fraudLead = L10n('Do these in order. Most take under a minute. You do not need to be certain first.', 'මේවා පිළිවෙළට කරන්න. බොහොමයක් විනාඩියකට අඩුයි. මුලින්ම සහතික විය යුතු නැත.', 'இவற்றை வரிசையாகச் செய்யுங்கள். பெரும்பாலானவை ஒரு நிமிடத்திற்குள். முதலில் உறுதியாக இருக்க வேண்டியதில்லை.');
  static const fraud1 = L10n('Freeze your card', 'ඔබගේ කාඩ්පත අත්හිටුවන්න', 'உங்கள் அட்டையை முடக்குங்கள்');
  static const fraud1b = L10n('One tap. You can unfreeze it later.', 'එක් ස්පර්ශයක්. පසුව නැවත සක්‍රිය කළ හැක.', 'ஒரு தொடுதல். பின்னர் முடக்கத்தை நீக்கலாம்.');
  static const fraud2 = L10n('Remove devices you do not know', 'ඔබ නොදන්නා උපාංග ඉවත් කරන්න', 'தெரியாத சாதனங்களை நீக்குங்கள்');
  static const fraud2b = L10n('They are signed out at once.', 'ඒවා වහාම පිටවේ.', 'அவை உடனே வெளியேற்றப்படும்.');
  static const fraud3 = L10n('Change your password', 'ඔබගේ මුරපදය වෙනස් කරන්න', 'உங்கள் கடவுச்சொல்லை மாற்றுங்கள்');
  static const fraud3b = L10n('Pick one you have never used elsewhere.', 'වෙනත් තැනක කිසිදා භාවිතා නොකළ එකක් තෝරන්න.', 'வேறெங்கும் பயன்படுத்தாத ஒன்றைத் தேர்ந்தெடுங்கள்.');
  static const fraud4 = L10n('Call the card hotline', 'කාඩ්පත් ඇමතුම් අංකය අමතන්න', 'அட்டை அவசர எண்ணை அழையுங்கள்');
  static const fraud4b = L10n('Tell them what happened. Write down the time and the amount first.', 'සිදුවූ දේ පවසන්න. පළමුව වේලාව සහ මුදල ලියා ගන්න.', 'என்ன நடந்தது எனச் சொல்லுங்கள். முதலில் நேரத்தையும் தொகையையும் எழுதிக் கொள்ளுங்கள்.');
  static const fraudNever = L10n('Never share your OTP, PIN or password with anyone, including a caller who says they are from the bank.', 'OTP, PIN හෝ මුරපදය කිසිවෙකුට, බැංකුවෙන් යැයි කියන ඇමතුම්කරුවෙකුට පවා, නොදෙන්න.', 'OTP, PIN அல்லது கடவுச்சொல்லை யாருடனும், வங்கியிலிருந்து எனக் கூறும் அழைப்பாளருடனும் கூட, பகிர வேண்டாம்.');
  static const fraudGo = L10n('Open', 'විවෘත කරන්න', 'திற');
  static const fraudCall = L10n('Copy hotline number', 'ඇමතුම් අංකය පිටපත් කරන්න', 'எண்ணை நகலெடு');

  // ---- branches
  static const brAll = L10n('All', 'සියල්ල', 'அனைத்தும்');
  static const brBranch = L10n('Branches', 'ශාඛා', 'கிளைகள்');
  static const brAtm = L10n('ATMs', 'ATM', 'ATM-கள்');
  static const brCdm = L10n('Deposit machines', 'තැන්පතු යන්ත්‍ර', 'வைப்பு இயந்திரங்கள்');
  static const brOpenNow = L10n('Open now', 'දැන් විවෘතයි', 'இப்போது திறந்துள்ளது');
  static const brMapNote = L10n('Schematic map, not to scale. Positions are demo values except the head office address.', 'ප්‍රමාණානුකූල නොවන සටහන් සිතියමකි. ප්‍රධාන කාර්යාල ලිපිනය හැර ස්ථාන demo අගයන් වේ.', 'அளவுக்குட்படாத வரைபடம். தலைமை அலுவலக முகவரியைத் தவிர இடங்கள் demo மதிப்புகள்.');
  static const brPublic = L10n('Public address', 'පොදු ලිපිනය', 'பொது முகவரி');
  static const brDemoPlace = L10n('Demo location', 'Demo ස්ථානය', 'Demo இடம்');
  static const brCopy = L10n('Copy address', 'ලිපිනය පිටපත් කරන්න', 'முகவரியை நகலெடு');
  static const brCopied = L10n('Address copied', 'ලිපිනය පිටපත් කළා', 'முகவரி நகலெடுக்கப்பட்டது');
  static const brNone = L10n('Nothing open right now', 'දැන් විවෘත කිසිවක් නැත', 'இப்போது எதுவும் திறக்கவில்லை');
  static const brNoneBody = L10n('Switch off “Open now” to see everything.', 'සියල්ල බැලීමට “දැන් විවෘතයි” අක්‍රිය කරන්න.', 'அனைத்தையும் காண “இப்போது திறந்துள்ளது” என்பதை அணையுங்கள்.');
  static const brOpen24 = L10n('Open 24 hours', 'පැය 24 පුරා විවෘතයි', '24 மணி நேரமும் திறந்திருக்கும்');
  static const brOpenUntil = L10n('Open until', 'දක්වා විවෘතයි', 'வரை திறந்திருக்கும்');
  static const brClosedOpens = L10n('Closed, opens', 'වසා ඇත, විවෘත වන්නේ', 'மூடப்பட்டது, திறப்பது');
  static const brTomorrow = L10n('tomorrow', 'හෙට', 'நாளை');
  static const brUnknownHours = L10n('Hours not known', 'වේලාවන් නොදනී', 'நேரம் தெரியவில்லை');
  static const brClosed = L10n('Closed', 'වසා ඇත', 'மூடப்பட்டது');
  static const brServices = L10n('Services', 'සේවා', 'சேவைகள்');
  static const brHours = L10n('Hours', 'වේලාවන්', 'நேரம்');
  static const brMap = L10n('Map', 'සිතියම', 'வரைபடம்');
  static const brSea = L10n('Indian Ocean', 'ඉන්දියන් සාගරය', 'இந்தியப் பெருங்கடல்');
  static const brSelected = L10n('selected', 'තෝරා ඇත', 'தேர்ந்தெடுக்கப்பட்டது');

  // ---- about
  static const aboutNoticeTitle = L10n('An unofficial concept', 'නිල නොවන සංකල්පයක්', 'அதிகாரப்பூர்வமற்ற கருத்து');
  static const aboutNoticeBody = L10n('This is a redesign concept made without the bank’s involvement. It is not affiliated with, endorsed by or connected to Amãna Bank PLC. Every account, name and number in it is demo data.', 'මෙය බැංකුවේ සහභාගීත්වයකින් තොරව නිර්මාණය කළ නව නිර්මාණ සංකල්පයකි. Amãna Bank PLC සමඟ සම්බන්ධයක්, අනුමැතියක් නැත. ඇති සියලු ගිණුම්, නම්, අංක demo දත්ත වේ.', 'இது வங்கியின் பங்கேற்பின்றி உருவாக்கிய மறுவடிவமைப்புக் கருத்து. Amãna Bank PLC உடன் தொடர்போ ஒப்புதலோ இல்லை. இதிலுள்ள அனைத்துக் கணக்குகள், பெயர்கள், எண்கள் demo தரவு.');
  static const aboutWhat = L10n('What this is for', 'මෙය කුමක් සඳහාද', 'இது எதற்காக');
  static const aboutWhatBody = L10n('A study of how an Islamic bank’s app could show what money is held as, how profit is shared and how every figure was worked out. Nothing here can move real money.', 'මුදල් තබා ඇත්තේ කුමන ගිවිසුමකින්ද, ලාභය බෙදෙන ආකාරය සහ සෑම අගයක්ම ගණනය වූ ආකාරය ඉස්ලාමීය බැංකුවක යෙදුමකට පෙන්විය හැකි ආකාරය පිළිබඳ අධ්‍යයනයකි. මෙයින් සැබෑ මුදල් මාරු කළ නොහැක.', 'இஸ்லாமிய வங்கிச் செயலி பணம் எந்த ஒப்பந்தத்தில் உள்ளது, இலாபம் எப்படிப் பகிரப்படுகிறது, ஒவ்வொரு தொகையும் எப்படிக் கணக்கிடப்பட்டது என்பதைக் காட்டுவது குறித்த ஆய்வு. இதனால் உண்மையான பணத்தை நகர்த்த முடியாது.');
  static const aboutDisclaimers = L10n('Disclaimers', 'වියාචන', 'மறுப்புகள்');
  static const aboutD1 = L10n('Islamic-finance screens are illustrative and are not a Shariah ruling.', 'ඉස්ලාමීය මූල්‍ය තිර නිදර්ශන පමණි; ෂරියා තීන්දුවක් නොවේ.', 'இஸ்லாமிய நிதித் திரைகள் விளக்கத்திற்கே; ஷரீஆ தீர்ப்பு அல்ல.');
  static const aboutD2 = L10n('Profit rates, ratios, fees, nisab prices and prayer times are demo values. Profit is announced, never promised.', 'ලාභ අනුපාත, අනුපාත, ගාස්තු, නිසාබ් මිල සහ සලාත් වේලාවන් demo අගයන්ය. ලාභය නිවේදනය කරයි, පොරොන්දු වන්නේ නැත.', 'இலாப விகிதங்கள், விகிதங்கள், கட்டணங்கள், நிசாப் விலைகள், தொழுகை நேரங்கள் demo மதிப்புகள். இலாபம் அறிவிக்கப்படும், உறுதியளிக்கப்படாது.');
  static const aboutD3 = L10n('Branch positions, device lists and sign-in history are made up, except the head office address and public phone numbers.', 'ශාඛා ස්ථාන, උපාංග ලැයිස්තු සහ පිවිසුම් ඉතිහාසය ප්‍රධාන කාර්යාල ලිපිනය සහ පොදු දුරකථන අංක හැර ප්‍රබන්ධිතයි.', 'தலைமை அலுவலக முகவரி, பொது தொலைபேசி எண்களைத் தவிர கிளை இடங்கள், சாதனப் பட்டியல், உள்நுழைவு வரலாறு கற்பனை.');
  static const aboutD4 = L10n('The Amãna name, logo and marks belong to Amãna Bank PLC and are shown only to present the concept.', 'Amãna නම, ලාංඡනය සහ සලකුණු Amãna Bank PLC සතුය; සංකල්පය ඉදිරිපත් කිරීමට පමණක් පෙන්වයි.', 'Amãna பெயர், சின்னம், குறிகள் Amãna Bank PLC-க்குச் சொந்தம்; கருத்தை விளக்க மட்டும் காட்டப்படுகின்றன.');
  static const aboutVersion = L10n('Version', 'අනුවාදය', 'பதிப்பு');
  static const aboutBuild = L10n('Build', 'ගොඩනැගීම', 'கட்டமைப்பு');
  static const aboutData = L10n('Data', 'දත්ත', 'தரவு');
  static const aboutDataBody = L10n('Bundled demo data. No network, no analytics.', 'ඇතුළත් demo දත්ත. ජාලයක් නැත, විශ්ලේෂණ නැත.', 'உள்ளடக்கிய demo தரவு. வலையமைப்பு இல்லை, பகுப்பாய்வு இல்லை.');
  static const aboutLangs = L10n('Languages', 'භාෂා', 'மொழிகள்');
  static const aboutLicences = L10n('Third-party licences', 'තුන්වන පාර්ශ්ව බලපත්‍ර', 'மூன்றாம் தரப்பு உரிமங்கள்');
  static const aboutLicencesBody = L10n('Open-source packages and fonts this app is built with.', 'මෙම යෙදුම ගොඩනැගූ විවෘත-මූලාශ්‍ර පැකේජ සහ අකුරු.', 'இச்செயலி உருவாக்கப் பயன்படுத்திய திறந்த மூலத் தொகுப்புகளும் எழுத்துருக்களும்.');
  static const aboutDemoControls = L10n('Demo controls', 'Demo පාලන', 'Demo கட்டுப்பாடுகள்');
  static const aboutDemoControlsBody = L10n('Switch on a failure to see how the app behaves. They apply to the next action.', 'යෙදුම හැසිරෙන ආකාරය බැලීමට අසාර්ථකත්වයක් සක්‍රිය කරන්න. ඊළඟ ක්‍රියාවට බලපායි.', 'செயலி எப்படி நடந்துகொள்கிறது எனப் பார்க்க தோல்வியை இயக்குங்கள். அடுத்த செயலுக்குப் பொருந்தும்.');
  static const simOffline = L10n('Pretend to be offline', 'සබැඳිව නැතැයි ආකාරය', 'இணைப்பின்றி இருப்பது போல்');
  static const simFail = L10n('Fail the next payment', 'ඊළඟ ගෙවීම අසාර්ථක කරන්න', 'அடுத்த கட்டணத்தைத் தோற்கடி');
  static const simUnknown = L10n('Next payment: result unknown', 'ඊළඟ ගෙවීම: ප්‍රතිඵලය නොදනී', 'அடுத்த கட்டணம்: முடிவு தெரியாது');
  static const simSlow = L10n('Slow network', 'මන්දගාමී ජාලය', 'மெதுவான வலையமைப்பு');
  static const licFonts = L10n('Fonts', 'අකුරු', 'எழுத்துருக்கள்');
  static const licPackages = L10n('Packages', 'පැකේජ', 'தொகுப்புகள்');
  static const licFull = L10n('Full licence texts', 'සම්පූර්ණ බලපත්‍ර පෙළ', 'முழு உரிம உரைகள்');
  static const licTitle = L10n('Licences', 'බලපත්‍ර', 'உரிமங்கள்');
  static const licLead = L10n('Permissive licences only. This is an engineering summary, not legal advice.', 'අවසර දෙන බලපත්‍ර පමණි. මෙය ඉංජිනේරු සාරාංශයකි, නීති උපදෙසක් නොවේ.', 'அனுமதி தரும் உரிமங்கள் மட்டும். இது பொறியியல் சுருக்கம், சட்ட ஆலோசனை அல்ல.');
  static const developedBy = L10n('developed by novusian', 'developed by novusian', 'developed by novusian');

  // ---- settings additions
  static const setPreview = L10n('How numbers and dates look', 'අංක සහ දිනයන් පෙනෙන ආකාරය', 'எண்களும் தேதிகளும் எப்படித் தெரியும்');
  static const setPreviewMoney = L10n('Amount', 'මුදල', 'தொகை');
  static const setPreviewDate = L10n('Date', 'දිනය', 'தேதி');
  static const setPreviewHijri = L10n('Hijri', 'හිජ්රි', 'ஹிஜ்ரி');
  static const setHijriNote = L10n('Hijri dates are worked out on the device and can differ by a day from moon-sighting.', 'හිජ්රි දින උපාංගයේම ගණනය කරයි; සඳ දැකීම අනුව දිනකින් වෙනස් විය හැක.', 'ஹிஜ்ரி தேதிகள் சாதனத்திலேயே கணக்கிடப்படுகின்றன; பிறை பார்ப்பதைப் பொறுத்து ஒரு நாள் வேறுபடலாம்.');
  static const setSession = L10n('Session', 'සැසිය', 'அமர்வு');
  static const setPrivacy = L10n('Data and privacy', 'දත්ත සහ පෞද්ගලිකත්වය', 'தரவும் தனியுரிமையும்');
  static const setPrivacyBody = L10n('Only your preferences are stored on this device: theme, language, text size, motion, hidden balances and notification choices. No account data is saved here, nothing is sent anywhere, and there are no trackers.', 'ඔබගේ මනාපයන් පමණක් මෙම උපාංගයේ ගබඩා වේ: තේමාව, භාෂාව, අකුරු ප්‍රමාණය, චලනය, සඟවන ලද ශේෂ සහ දැනුම්දීම් තේරීම්. ගිණුම් දත්ත මෙහි සුරකින්නේ නැත, කිසිවක් කොතැනකටවත් යවන්නේ නැත, ට්‍රැකර් නැත.', 'உங்கள் விருப்பங்கள் மட்டுமே இந்தச் சாதனத்தில் சேமிக்கப்படும்: தோற்றம், மொழி, எழுத்து அளவு, அசைவு, மறைத்த இருப்புகள், அறிவிப்புத் தேர்வுகள். கணக்குத் தரவு இங்கே சேமிக்கப்படாது, எதுவும் எங்கும் அனுப்பப்படாது, டிராக்கர்கள் இல்லை.');
  static const setReset = L10n('Reset demo data', 'Demo දත්ත යළි පිහිටුවන්න', 'Demo தரவை மீட்டமை');
  static const setResetHint = L10n('Puts accounts, devices, limits and notifications back to how they started.', 'ගිණුම්, උපාංග, සීමා සහ දැනුම්දීම් ආරම්භක තත්ත්වයට පත් කරයි.', 'கணக்குகள், சாதனங்கள், வரம்புகள், அறிவிப்புகளை தொடக்க நிலைக்குத் திருப்பும்.');
  static const setResetTitle = L10n('Reset demo data?', 'Demo දත්ත යළි පිහිටුවනවාද?', 'Demo தரவை மீட்டமைக்கவா?');
  static const setResetBody = L10n('Everything you changed in this demo goes back to its first state. Your theme and language stay.', 'මෙම demo හි ඔබ වෙනස් කළ සියල්ල මුල් තත්ත්වයට පත් වේ. ඔබගේ තේමාව සහ භාෂාව රැඳේ.', 'இந்த demo-வில் நீங்கள் மாற்றிய அனைத்தும் தொடக்க நிலைக்குத் திரும்பும். உங்கள் தோற்றமும் மொழியும் அப்படியே இருக்கும்.');
  static const setResetDone = L10n('Demo data reset', 'Demo දත්ත යළි පිහිටුවා ඇත', 'Demo தரவு மீட்டமைக்கப்பட்டது');
  static const setTextPreview = L10n('The quick brown fox: Rs 1,250.00 profit announced', 'සාම්පල පෙළ: Rs 1,250.00 ලාභය නිවේදනය කළා', 'மாதிரி உரை: Rs 1,250.00 இலாபம் அறிவிக்கப்பட்டது');
  static const setNotifications = L10n('Notification settings', 'දැනුම්දීම් සැකසුම්', 'அறிவிப்பு அமைப்புகள்');

  // ---- polish / states
  static const offlineTitle = L10n('You are offline', 'ඔබ සබැඳිව නැත', 'நீங்கள் இணைப்பில் இல்லை');
  static const offlineBody = L10n('Nothing was sent and nothing was lost. Check your connection and try again. You can still read what we last had.', 'කිසිවක් යැවුවේ නැත, කිසිවක් නැති වුණේ නැත. සම්බන්ධතාව පරීක්ෂා කර නැවත උත්සාහ කරන්න. අවසන් දත්ත තවමත් කියවිය හැක.', 'எதுவும் அனுப்பப்படவில்லை, எதுவும் இழக்கப்படவில்லை. இணைப்பைச் சரிபார்த்து மீண்டும் முயலுங்கள். கடைசியாக இருந்த தரவைப் படிக்கலாம்.');
  static const expiredTitle = L10n('You were signed out', 'ඔබව පිටවීමට සලස්වා ඇත', 'நீங்கள் வெளியேற்றப்பட்டீர்கள்');
  static const expiredBody = L10n('We signed you out after a few quiet minutes to keep your accounts safe. Nothing was lost. Sign in to carry on.', 'ඔබගේ ගිණුම් ආරක්ෂා කිරීමට මඳ වේලාවක් නිශ්ශබ්ද වූ පසු ඔබව පිටකළා. කිසිවක් නැති වුණේ නැත. ඉදිරියට යාමට පිවිසෙන්න.', 'உங்கள் கணக்குகளைப் பாதுகாக்க சில நிமிடங்கள் செயலற்றிருந்ததால் வெளியேற்றினோம். எதுவும் இழக்கப்படவில்லை. தொடர உள்நுழையுங்கள்.');
  static const notFoundTitle = L10n('That page is not here', 'එම පිටුව මෙහි නැත', 'அந்தப் பக்கம் இங்கே இல்லை');
  static const notFoundBody = L10n('The link may be old. Go back, or open Home.', 'සබැඳිය පැරණි විය හැක. ආපසු යන්න, නැතහොත් මුල විවෘත කරන්න.', 'இணைப்பு பழையதாக இருக்கலாம். திரும்பிச் செல்லுங்கள், அல்லது முகப்பைத் திறவுங்கள்.');
  static const goHome = L10n('Go to Home', 'මුලට යන්න', 'முகப்புக்குச் செல்');
  static const signInAgain = L10n('Sign in again', 'නැවත පිවිසෙන්න', 'மீண்டும் உள்நுழை');
}
