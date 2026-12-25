// Static copy used by generate-mock.mjs. UNOFFICIAL concept, demo content, not a Shariah ruling.
// TRANSLATION NOTE: the Sinhala (si) and Tamil (ta) text below was drafted without a native-speaker review.
// It must be reviewed and corrected by a native Sinhala and a native Tamil speaker (ideally one who knows
// Islamic-finance vocabulary) before any real use. Contract names keep the Latin term in brackets on purpose.

export const TRANSLATION_REVIEW_NOTE =
  'DRAFT translations. Sinhala and Tamil text needs native-speaker review (language and Islamic-finance terminology) before real use. English is the source.';

export const SHARIAH_DISCLAIMER = {
  en: 'Illustrative. Not a Shariah ruling.',
  si: 'නිදර්ශනාත්මකයි. ෂරීආ තීන්දුවක් නොවේ.',
  ta: 'விளக்கத்திற்காக மட்டும். ஷரீஆ தீர்ப்பு அல்ல.',
};

export const contracts = {
  wadiah: {
    id: 'wadiah',
    name: { en: 'Wadiah', si: 'වදීආ', ta: 'வதீஆ' },
    meaning: { en: 'Safekeeping', si: 'භාරයට තැබීම', ta: 'பாதுகாப்பாக ஒப்படைத்தல்' },
    appliesTo: ['current-account'],
    explainer: {
      en: 'Wadiah means safekeeping. You leave your money with Amãna to hold for you and you can take it back whenever you like; Amãna may use it in permitted ways but must return the full amount on demand, and no profit is promised.',
      si: 'වදීආ (Wadiah) යනු භාරයට තැබීමයි. ඔබේ මුදල් ආරක්ෂිතව තබා ගැනීමට අමාන බැංකුවට භාර දෙන අතර, ඔබට අවශ්‍ය ඕනෑම වේලාවක ඒවා ආපසු ලබා ගත හැකිය; බැංකුවට ඒවා අවසර ලත් ක්‍රමවලින් භාවිත කළ හැකි වුවද, ඉල්ලූ විට මුළු මුදලම ආපසු ගෙවිය යුතු අතර කිසිදු ලාභයක් පොරොන්දු නොවේ.',
      ta: 'வதீஆ (Wadiah) என்றால் பாதுகாப்பாக ஒப்படைத்தல். உங்கள் பணத்தை அமானா வங்கியிடம் பாதுகாப்புக்காக விட்டுவிடுகிறீர்கள், நீங்கள் விரும்பும்போது அதைத் திரும்பப் பெறலாம்; வங்கி அதை அனுமதிக்கப்பட்ட வழிகளில் பயன்படுத்தலாம், ஆனால் கேட்கும்போது முழுத் தொகையையும் திருப்பித் தர வேண்டும்; இலாபம் எதுவும் உறுதியளிக்கப்படுவதில்லை.',
    },
  },
  qard: {
    id: 'qard',
    name: { en: 'Qard', si: 'කර්ද්', ta: 'கர்ள்' },
    meaning: { en: 'Loan with nothing added', si: 'කිසිවක් එකතු නොකරන ණය', ta: 'எதுவும் சேர்க்காத கடன்' },
    appliesTo: ['current-account'],
    explainer: {
      en: 'Qard is a loan with nothing added: you get back exactly the amount you put in, no more and no less. Amãna uses it for funds that are repayable in full on demand, which is why a current account earns no profit.',
      si: 'කර්ද් (Qard) යනු කිසිවක් එකතු නොකරන ණයකි: ඔබ තැබූ මුදල හරියටම, වැඩියෙන් හෝ අඩුවෙන් නොව, ආපසු ලැබේ. ඉල්ලූ විට සම්පූර්ණයෙන් ආපසු ගෙවිය යුතු මුදල් සඳහා මෙය භාවිත වන බැවින් ජංගම ගිණුමකින් ලාභයක් නොලැබේ.',
      ta: 'கர்ள் (Qard) என்பது எதுவும் சேர்க்காத கடன்: நீங்கள் வைத்த தொகையே, கூடுதலோ குறைவோ இன்றி, திரும்பக் கிடைக்கும். கேட்கும்போது முழுமையாகத் திருப்பிச் செலுத்த வேண்டிய நிதிகளுக்கு இது பயன்படுவதால், நடப்புக் கணக்கு இலாபம் ஈட்டாது.',
    },
  },
  mudaraba: {
    id: 'mudaraba',
    name: { en: 'Mudaraba', si: 'මුදරබා', ta: 'முதாரபா' },
    meaning: { en: 'Profit-sharing partnership', si: 'ලාභය බෙදා ගන්නා හවුල්කාරිත්වය', ta: 'இலாபம் பகிரும் கூட்டு' },
    appliesTo: ['savings', 'term-investment', 'pot'],
    explainer: {
      en: 'Mudaraba is a partnership in profit: you provide the money and Amãna invests it, and any profit is shared in a ratio agreed in advance. Profit is announced after each period and is not guaranteed.',
      si: 'මුදරබා (Mudaraba) යනු ලාභයේ හවුල්කාරිත්වයකි: මුදල් ඔබ ලබා දෙන අතර අමාන බැංකුව ඒවා ආයෝජනය කරයි, ලැබෙන ලාභය කලින් එකඟ වූ අනුපාතයකට බෙදා ගනී. ලාභය එක් එක් කාල සීමාව අවසානයේ ප්‍රකාශයට පත් කරන අතර එය සහතික කර නැත.',
      ta: 'முதாரபா (Mudaraba) என்பது இலாபத்தில் கூட்டுப் பங்கு: பணத்தை நீங்கள் வழங்குகிறீர்கள், அமானா வங்கி அதை முதலீடு செய்கிறது; கிடைக்கும் இலாபம் முன்கூட்டியே ஒப்புக்கொண்ட விகிதத்தில் பகிரப்படும். இலாபம் ஒவ்வொரு காலத்தின் முடிவிலும் அறிவிக்கப்படும், அது உத்தரவாதம் செய்யப்படுவதில்லை.',
    },
  },
  murabaha: {
    id: 'murabaha',
    name: { en: 'Murabaha', si: 'මුරාබහා', ta: 'முராபஹா' },
    meaning: { en: 'Sale at a disclosed profit', si: 'හෙළි කළ ලාභයක් සහිත විකිණීම', ta: 'வெளிப்படுத்தப்பட்ட இலாபத்துடன் விற்பனை' },
    appliesTo: ['financing'],
    explainer: {
      en: 'Murabaha is a sale at a disclosed profit: Amãna buys the item, tells you its cost and its profit margin, then sells it to you at that fixed total. The price is set at the start and does not rise if you pay late.',
      si: 'මුරාබහා (Murabaha) යනු හෙළි කළ ලාභයක් සහිත විකිණීමකි: අමාන බැංකුව භාණ්ඩය මිල දී ගෙන, එහි පිරිවැය සහ ලාභ ආන්තිකය ඔබට දන්වා, ඒ සඳහා නියම කළ මුළු මිලට ඔබට විකුණයි. මිල ආරම්භයේදීම ස්ථාවර වන අතර ඔබ ගෙවීම ප්‍රමාද කළත් එය ඉහළ නොයයි.',
      ta: 'முராபஹா (Murabaha) என்பது வெளிப்படுத்தப்பட்ட இலாபத்துடன் கூடிய விற்பனை: அமானா வங்கி பொருளை வாங்கி, அதன் அடக்க விலையையும் இலாப விளிம்பையும் உங்களிடம் தெரிவித்து, அந்த நிர்ணயித்த மொத்த விலைக்கு உங்களுக்கு விற்கிறது. விலை தொடக்கத்திலேயே நிலையாகிவிடும், நீங்கள் தாமதமாகச் செலுத்தினாலும் அது உயராது.',
    },
  },
  ijara: {
    id: 'ijara',
    name: { en: 'Ijara', si: 'ඉජාරා', ta: 'இஜாரா' },
    meaning: { en: 'Lease', si: 'කුලී ගිවිසුම', ta: 'குத்தகை' },
    appliesTo: ['financing'],
    explainer: {
      en: 'Ijara is a lease: Amãna owns the asset, such as a vehicle, and lets you use it in return for a rental. At the end of the term ownership passes to you as agreed in the contract.',
      si: 'ඉජාරා (Ijara) යනු කුලී ගිවිසුමකි: වාහනයක් වැනි වත්කමේ අයිතිය අමාන බැංකුව සතුව පවතින අතර, කුලියක් වෙනුවට එය භාවිත කිරීමට ඔබට ඉඩ දෙයි. ගිවිසුම් කාලය අවසානයේ, ගිවිසුමේ එකඟ වූ පරිදි අයිතිය ඔබට මාරු වේ.',
      ta: 'இஜாரா (Ijara) என்பது குத்தகை: வாகனம் போன்ற சொத்தின் உரிமை அமானா வங்கியிடம் இருக்கும், வாடகைக்குப் பதிலாக அதைப் பயன்படுத்த உங்களை அனுமதிக்கிறது. ஒப்பந்தக் காலம் முடிந்ததும், ஒப்பந்தத்தில் ஒப்புக்கொண்டபடி உரிமை உங்களுக்கு மாற்றப்படும்.',
    },
  },
  diminishingMusharaka: {
    id: 'diminishingMusharaka',
    name: { en: 'Diminishing Musharaka', si: 'අඩුවන මුශාරකා', ta: 'குறைந்துசெல்லும் முசாரகா' },
    meaning: { en: 'Shared ownership that moves to you', si: 'ඔබ වෙත මාරු වන හවුල් අයිතිය', ta: 'உங்களிடம் மாறும் பகிர்ந்த உரிமை' },
    appliesTo: ['financing'],
    explainer: {
      en: 'Diminishing Musharaka means you and Amãna own the property together. Each month you pay rent for the part Amãna still owns and also buy some of its units, so your share grows and Amãna\'s share shrinks until you own it all.',
      si: 'අඩුවන මුශාරකා (Diminishing Musharaka) යනු ඔබත් අමාන බැංකුවත් දේපළට එකට හිමිකම් කීමයි. සෑම මාසයකම බැංකුව සතු කොටසට කුලිය ගෙවන අතර එහි ඒකක කිහිපයක් මිල දී ගන්නා බැවින්, ඔබේ කොටස වැඩි වී බැංකුවේ කොටස අඩු වෙමින් අවසානයේ සම්පූර්ණ දේපළම ඔබ සතු වේ.',
      ta: 'குறைந்துசெல்லும் முசாரகா (Diminishing Musharaka) என்பது நீங்களும் அமானா வங்கியும் சேர்ந்து சொத்தை உடைமையாக வைத்திருப்பதாகும். ஒவ்வொரு மாதமும் வங்கியிடம் இன்னும் உள்ள பங்குக்கு வாடகை செலுத்துவதுடன் அதன் சில அலகுகளையும் வாங்குகிறீர்கள்; இதனால் உங்கள் பங்கு வளர்ந்து வங்கியின் பங்கு குறைந்து, இறுதியில் முழுச் சொத்தும் உங்களுடையதாகிறது.',
    },
  },
  wakala: {
    id: 'wakala',
    name: { en: 'Wakala', si: 'වකාලා', ta: 'வகாலா' },
    meaning: { en: 'Agency', si: 'නියෝජිතභාවය', ta: 'முகவர் ஏற்பாடு' },
    appliesTo: ['services'],
    explainer: {
      en: 'Wakala is agency: you appoint Amãna to act on your behalf, for example to invest or to collect a payment, and it is paid an agreed fee for that work. Amãna acts only within the instructions agreed in the contract.',
      si: 'වකාලා (Wakala) යනු නියෝජිතභාවයයි: ඔබ වෙනුවෙන් ආයෝජනය කිරීම හෝ ගෙවීමක් එකතු කිරීම වැනි කාර්යයක් කිරීමට ඔබ අමාන බැංකුව පත් කරන අතර, එම සේවය සඳහා එකඟ වූ ගාස්තුවක් එයට ගෙවනු ලැබේ. බැංකුව ක්‍රියා කරන්නේ ගිවිසුමේ එකඟ වූ උපදෙස් තුළ පමණි.',
      ta: 'வகாலா (Wakala) என்பது முகவர் ஏற்பாடு: முதலீடு செய்தல் அல்லது ஒரு தொகையை வசூலித்தல் போன்ற பணிக்காக உங்கள் சார்பில் செயல்பட அமானா வங்கியை நியமிக்கிறீர்கள், அந்தச் சேவைக்கு ஒப்புக்கொண்ட கட்டணம் வழங்கப்படும். வங்கி ஒப்பந்தத்தில் ஒப்புக்கொண்ட அறிவுறுத்தல்களுக்குள் மட்டுமே செயல்படும்.',
    },
  },
  tijara: {
    id: 'tijara',
    name: { en: 'Tijara', si: 'තිජාරා', ta: 'தஜாரா' },
    meaning: { en: 'Trade', si: 'වෙළඳාම', ta: 'வணிகம்' },
    appliesTo: ['business-financing'],
    explainer: {
      en: 'Tijara means trade: the bank buys goods and they are sold on, with the profit coming from the sale itself rather than from lending money. It is mostly used for business financing, where the customer may act as the bank\'s agent in selling the goods.',
      si: 'තිජාරා (Tijara) යනු වෙළඳාමයි: බැංකුව භාණ්ඩ මිල දී ගන්නා අතර ඒවා නැවත විකුණනු ලබන අතර, ලාභය ලැබෙන්නේ මුදල් ණයට දීමෙන් නොව විකිණීමෙනි. මෙය බොහෝ විට ව්‍යාපාර මූල්‍යකරණය සඳහා යොදා ගන්නා අතර, භාණ්ඩ විකිණීමේදී පාරිභෝගිකයා බැංකුවේ නියෝජිතයා ලෙස ක්‍රියා කළ හැකිය.',
      ta: 'தஜாரா (Tijara) என்றால் வணிகம்: வங்கி பொருட்களை வாங்குகிறது, அவை மறுவிற்பனை செய்யப்படுகின்றன; இலாபம் பணம் கடன் கொடுப்பதால் அல்ல, விற்பனையிலிருந்தே கிடைக்கிறது. இது பெரும்பாலும் வணிக நிதியளிப்புக்குப் பயன்படுகிறது, அங்கு பொருட்களை விற்பதில் வாடிக்கையாளர் வங்கியின் முகவராகச் செயல்படலாம்.',
    },
  },
};

export const faqs = [
  {
    id: 'faq-profit-calc', category: 'profit',
    q: { en: 'How is my savings profit worked out?', si: 'මගේ ඉතිරි කිරීම් ලාභය ගණනය වන්නේ කෙසේද?', ta: 'என் சேமிப்பு இலாபம் எப்படிக் கணக்கிடப்படுகிறது?' },
    a: {
      en: 'Amãna invests the savings pool and announces a profit rate each month. Your profit is your average daily balance, times the announced rate, times your share of the profit (your ratio), for the days in that month. Open "How this was worked out" on any profit statement to see every step.',
      si: 'අමාන බැංකුව ඉතිරි කිරීම් අරමුදල ආයෝජනය කර සෑම මාසයකම ලාභ අනුපාතයක් ප්‍රකාශයට පත් කරයි. ඔබට හිමි ලාභය යනු එම මාසයේ දින සඳහා ඔබේ සාමාන්‍ය දෛනික ශේෂය, ප්‍රකාශිත අනුපාතය සහ ලාභයේ ඔබට හිමි කොටස (ඔබේ අනුපාතය) ගුණ කිරීමෙන් ලැබෙන අගයයි. සෑම පියවරක්ම බැලීමට ඕනෑම ලාභ ප්‍රකාශයක “මෙය ගණනය කළ ආකාරය” විවෘත කරන්න.',
      ta: 'அமானா வங்கி சேமிப்பு நிதியை முதலீடு செய்து ஒவ்வொரு மாதமும் இலாப விகிதத்தை அறிவிக்கிறது. உங்கள் இலாபம் என்பது அந்த மாதத்தின் நாட்களுக்கான உங்கள் சராசரி தினசரி இருப்பு, அறிவிக்கப்பட்ட விகிதம், இலாபத்தில் உங்கள் பங்கு (உங்கள் விகிதம்) ஆகியவற்றைப் பெருக்கி வரும் தொகையாகும். ஒவ்வொரு படியையும் காண எந்த இலாப அறிக்கையிலும் “இது எப்படிக் கணக்கிடப்பட்டது” என்பதைத் திறக்கவும்.',
    },
  },
  {
    id: 'faq-profit-guaranteed', category: 'profit',
    q: { en: 'Is the profit guaranteed?', si: 'ලාභය සහතික කර තිබේද?', ta: 'இலாபம் உத்தரவாதமா?' },
    a: {
      en: 'No. Profit is announced after each period, so past rates show what was announced and say nothing certain about the future. This app never shows a forward profit figure.',
      si: 'නැත. ලාභය එක් එක් කාල සීමාව අවසානයේ ප්‍රකාශයට පත් කරන බැවින්, පසුගිය අනුපාත පෙන්වන්නේ එකල ප්‍රකාශිත දෙය පමණක් වන අතර අනාගතය ගැන නිශ්චිත කිසිවක් නොකියයි. මෙම යෙදුම අනාගත ලාභ අගයක් කිසිවිටෙක නොපෙන්වයි.',
      ta: 'இல்லை. இலாபம் ஒவ்வொரு காலத்தின் முடிவிலும் அறிவிக்கப்படுகிறது; எனவே கடந்த விகிதங்கள் அப்போது அறிவிக்கப்பட்டதை மட்டுமே காட்டுகின்றன, எதிர்காலம் பற்றி உறுதியாக எதுவும் சொல்வதில்லை. இந்த செயலி எதிர்கால இலாபத் தொகையை ஒருபோதும் காட்டுவதில்லை.',
    },
  },
  {
    id: 'faq-murabaha-late', category: 'financing',
    q: { en: 'What if I pay a Murabaha instalment late?', si: 'මුරාබහා වාරිකයක් ප්‍රමාද වී ගෙවුවහොත් කුමක් වේද?', ta: 'முராபஹா தவணையைத் தாமதமாகச் செலுத்தினால் என்ன ஆகும்?' },
    a: {
      en: 'The selling price was fixed when the contract was made, so it does not rise because a payment is late. Amãna says it charges no late-payment fees; please check your own contract for exactly what applies.',
      si: 'ගිවිසුම සකස් කරන විට විකුණුම් මිල ස්ථාවර කර ඇති බැවින්, ගෙවීමක් ප්‍රමාද වූ පමණින් එය ඉහළ නොයයි. අමාන බැංකුව පවසන්නේ ප්‍රමාද ගෙවීම් ගාස්තු අය නොකරන බවයි; ඔබට අදාළ දේ නිවැරදිව දැනගැනීමට ඔබේ ගිවිසුම පරීක්ෂා කරන්න.',
      ta: 'ஒப்பந்தம் செய்யும்போதே விற்பனை விலை நிர்ணயிக்கப்பட்டுவிடுவதால், ஒரு கட்டணம் தாமதமானதால் அது உயராது. தாமதக் கட்டணம் எதுவும் வசூலிக்கப்படுவதில்லை என்று அமானா வங்கி கூறுகிறது; உங்களுக்கு எது பொருந்தும் என்பதை உங்கள் ஒப்பந்தத்தில் சரிபார்க்கவும்.',
    },
  },
  {
    id: 'faq-early-settlement', category: 'financing',
    q: { en: 'Can I settle a financing early?', si: 'මූල්‍යකරණයක් කලින් නිරවුල් කළ හැකිද?', ta: 'நிதியளிப்பை முன்கூட்டியே முடித்துக்கொள்ளலாமா?' },
    a: {
      en: 'Yes, you can ask to settle early. Amãna may, at its own discretion, give a rebate (ibra\') on part of the unearned profit; this is not a right and is not promised in advance. The exact wording is in your contract.',
      si: 'ඔව්, කලින් නිරවුල් කිරීමට ඉල්ලා සිටිය හැකිය. නොලැබූ ලාභයෙන් කොටසකට බැංකුව තම අභිමතය පරිදි සහනයක් (ඉබ්රා) ලබා දිය හැකි නමුත්, එය අයිතියක් නොවන අතර කලින් පොරොන්දු වන්නේ නැත. නිවැරදි වචන ඔබේ ගිවිසුමේ ඇත.',
      ta: 'ஆம், முன்கூட்டியே முடிக்கக் கோரலாம். ஈட்டப்படாத இலாபத்தின் ஒரு பகுதிக்கு வங்கி தன் விருப்பத்தின்படி தள்ளுபடி (இப்ரா) வழங்கலாம்; இது உரிமை அல்ல, முன்கூட்டியே உறுதியளிக்கப்படுவதும் இல்லை. சரியான வாசகம் உங்கள் ஒப்பந்தத்தில் உள்ளது.',
    },
  },
  {
    id: 'faq-zakat', category: 'zakat',
    q: { en: 'How does the Zakat calculator work?', si: 'සකාත් ගණකය ක්‍රියා කරන්නේ කෙසේද?', ta: 'ஜகாத் கணிப்பான் எப்படி செயல்படுகிறது?' },
    a: {
      en: 'It adds up your zakatable assets, takes away what you owe, and shows 2.5% if the total is above the nisab you choose (gold or silver). It is a helper only: you can change every number, and for questions of ruling please ask a qualified scholar.',
      si: 'එය ඔබේ සකාත් ගෙවිය යුතු වත්කම් එකතු කර, ඔබ ගෙවිය යුතු දේ අඩු කර, එම මුළු අගය ඔබ තෝරන නිසාබ් (රත්තරන් හෝ රිදී) ඉක්මවන්නේ නම් 2.5% පෙන්වයි. මෙය උපකාරකයක් පමණි: සෑම අගයක්ම ඔබට වෙනස් කළ හැකි අතර, තීන්දු පිළිබඳ ප්‍රශ්න සඳහා සුදුසුකම් ලත් විද්වතෙකුගෙන් විමසන්න.',
      ta: 'இது உங்கள் ஜகாத் கடமையுள்ள சொத்துகளைக் கூட்டி, நீங்கள் செலுத்த வேண்டியதைக் கழித்து, மொத்தம் நீங்கள் தேர்ந்தெடுக்கும் நிசாபை (தங்கம் அல்லது வெள்ளி) விட அதிகமாக இருந்தால் 2.5% காட்டுகிறது. இது ஒரு உதவிக் கருவி மட்டுமே: ஒவ்வொரு எண்ணையும் நீங்கள் மாற்றலாம், மார்க்கத் தீர்ப்பு தொடர்பான கேள்விகளுக்குத் தகுதியுள்ள அறிஞரிடம் கேளுங்கள்.',
    },
  },
  {
    id: 'faq-freeze-card', category: 'cards',
    q: { en: 'How do I freeze my debit card?', si: 'මගේ ඩෙබිට් කාඩ්පත අත්හිටුවන්නේ කෙසේද?', ta: 'என் டெபிட் அட்டையை எப்படி முடக்குவது?' },
    a: {
      en: 'Go to Me, then Cards, then switch on Freeze. It takes effect straight away and you can switch it off again at any time. If the card is lost, also call the card hotline.',
      si: '“මම” (Me) තුළ කාඩ්පත් වෙත ගොස් අත්හිටුවීම (Freeze) සක්‍රිය කරන්න. එය වහාම ක්‍රියාත්මක වන අතර ඕනෑම වේලාවක නැවත අක්‍රිය කළ හැකිය. කාඩ්පත නැති වී ඇත්නම් කාඩ්පත් ක්ෂණික ඇමතුම් අංකයටද අමතන්න.',
      ta: '“நான்” (Me) பகுதியில் அட்டைகளுக்குச் சென்று முடக்கு (Freeze) என்பதை இயக்கவும். அது உடனே செயல்படும்; எப்போது வேண்டுமானாலும் மீண்டும் அணைக்கலாம். அட்டை தொலைந்திருந்தால் அட்டை உதவி எண்ணையும் அழைக்கவும்.',
    },
  },
  {
    id: 'faq-cefts-slips', category: 'payments',
    q: { en: 'What is the difference between CEFTS and SLIPS?', si: 'CEFTS සහ SLIPS අතර වෙනස කුමක්ද?', ta: 'CEFTS மற்றும் SLIPS இடையிலான வேறுபாடு என்ன?' },
    a: {
      en: 'CEFTS sends smaller payments to another bank within moments, any day. SLIPS is a batch service, so a payment normally arrives on the next business day; the review screen always shows the fee and expected arrival before you confirm.',
      si: 'CEFTS මඟින් කුඩා ගෙවීම් වෙනත් බැංකුවකට ඕනෑම දිනක ඉතා ඉක්මනින් යවයි. SLIPS යනු කණ්ඩායම් සේවාවක් බැවින් ගෙවීම සාමාන්‍යයෙන් ලැබෙන්නේ ඊළඟ බැංකු වැඩ දිනයේය; තහවුරු කිරීමට පෙර සමාලෝචන තිරයේ ගාස්තුව සහ ලැබෙන කාලය සැමවිටම පෙන්වයි.',
      ta: 'CEFTS சிறிய தொகைகளை வேறு வங்கிக்கு எந்த நாளிலும் சில கணங்களில் அனுப்புகிறது. SLIPS ஒரு தொகுதி சேவை என்பதால் கட்டணம் வழக்கமாக அடுத்த வங்கி வேலை நாளில் சென்றடையும்; உறுதிப்படுத்தும் முன் மதிப்பாய்வுத் திரை எப்போதும் கட்டணத்தையும் எதிர்பார்க்கும் சேர்க்கை நேரத்தையும் காட்டும்.',
    },
  },
  {
    id: 'faq-quiet-window', category: 'settings',
    q: { en: 'What is the prayer quiet window?', si: 'සලාත් නිහඬ කාලය යනු කුමක්ද?', ta: 'தொழுகை அமைதி நேரம் என்றால் என்ன?' },
    a: {
      en: 'If you turn it on, non-urgent notifications pause for about 15 minutes before and after each prayer time. Security and fraud alerts always come through straight away.',
      si: 'ඔබ එය සක්‍රිය කළහොත්, හදිසි නොවන දැනුම්දීම් සෑම සලාත් වේලාවකටම මිනිත්තු 15කට පෙරත් පසුවත් රැඳී සිටී. ආරක්ෂාව සහ වංචා පිළිබඳ අනතුරු ඇඟවීම් සැමවිටම වහාම ලැබේ.',
      ta: 'இதை இயக்கினால், அவசரமில்லாத அறிவிப்புகள் ஒவ்வொரு தொழுகை நேரத்திற்கும் சுமார் 15 நிமிடங்கள் முன்பும் பின்பும் காத்திருக்கும். பாதுகாப்பு மற்றும் மோசடி எச்சரிக்கைகள் எப்போதும் உடனே வந்து சேரும்.',
    },
  },
  {
    id: 'faq-contact', category: 'help',
    q: { en: 'How do I reach Amãna?', si: 'අමාන බැංකුව අමතන්නේ කෙසේද?', ta: 'அமானா வங்கியை எப்படித் தொடர்புகொள்வது?' },
    a: {
      en: 'The call centre is open 24 hours on +94 11 7 756 756, and WhatsApp Banking is on +94 70 775 6756. For a lost card call 011 7 756 777. (These are the bank\'s public numbers; this concept app does not connect to them.)',
      si: 'ඇමතුම් මධ්‍යස්ථානය පැය 24ම විවෘතව +94 11 7 756 756 අංකයෙන් ලබාගත හැකි අතර, WhatsApp බැංකුකරණය +94 70 775 6756 අංකයෙනි. කාඩ්පතක් නැති වුවහොත් 011 7 756 777 අමතන්න. (මේවා බැංකුවේ ප්‍රසිද්ධ අංක වන අතර, මෙම සංකල්ප යෙදුම ඒවාට සම්බන්ධ නොවේ.)',
      ta: 'அழைப்பு மையம் +94 11 7 756 756 என்ற எண்ணில் 24 மணி நேரமும் இயங்குகிறது; WhatsApp வங்கிச் சேவை +94 70 775 6756 என்ற எண்ணில் உள்ளது. அட்டை தொலைந்தால் 011 7 756 777 ஐ அழைக்கவும். (இவை வங்கியின் பொது எண்கள்; இந்தக் கருத்து செயலி அவற்றுடன் இணைக்கப்படவில்லை.)',
    },
  },
];
