/// App Store スクリーンショットのキャッチコピー定義。
///
/// タイトル・サブタイトルを言語（arb 言語コード）×ページ番号で引く。
/// コピー案は競合調査（tmp/research/report.md 5-A）の 5 枚構成 + 機能訴求 2 枚 +
/// 服用の仕方が違う利用者への対応 2 枚（8 1日2回服用 / 9 ヤーズフレックス）に対応する。
/// ja / en と ASC 対象の全言語を定義し、未定義の言語は en にフォールバックする。
/// 言語を追加するときは [_copies] に 1 言語分の Map を追記するだけで済む。
class ScreenshotCopy {
  const ScreenshotCopy({
    required this.title,
    required this.subtitle,
    this.titleAccentWord,
  });

  /// 太字・大きく表示するタイトル。明示改行（\n）を含めてよい。
  final String title;

  /// タイトル下に表示する補足文。
  final String subtitle;

  /// タイトル内でアクセント色にする単語。[title] に含まれる場合のみ着色する。
  /// null の場合はタイトル全体を白で表示する。
  final String? titleAccentWord;

  /// 指定言語・ページのコピーを返す。
  ///
  /// 対象言語に定義が無ければ en、en にも無ければ p1 のコピーへフォールバックする。
  /// コピーを定義済みの言語コードの一覧。
  static List<String> get definedLanguages => _copies.keys.toList();

  /// [lang] に定義済みのページ番号の一覧。未定義の言語は空。
  static List<int> definedPages({required String lang}) => _copies[lang]?.keys.toList() ?? [];

  static ScreenshotCopy of({required String lang, required int page}) {
    return _copies[lang]?[page] ?? _copies['en']?[page] ?? _copies['en']![1]!;
  }

  /// 言語コード→ページ番号→コピーの対応表。
  ///
  /// ページ番号と内容の対応は screenshot_page.dart の screenshotPage のコメントが SSOT。
  static const Map<String, Map<int, ScreenshotCopy>> _copies = {
    'ja': {
      1: ScreenshotCopy(
        title: '14万人が使う\n飲み忘れ防止アプリ',
        subtitle: '毎日の服用時刻に通知。App Store ★4.7 の安心。',
        titleAccentWord: '14万人',
      ),
      2: ScreenshotCopy(
        title: 'もう、飲んだか\n不安にならない',
        subtitle: 'ピルシートをそのまま画面に再現。',
        titleAccentWord: '不安にならない',
      ),
      3: ScreenshotCopy(
        title: '伏せた通知だから、\n誰にも気づかれない',
        subtitle: 'ロック画面に出ても、中身はわからない。',
        titleAccentWord: '伏せた通知',
      ),
      4: ScreenshotCopy(
        title: '飲み忘れても大丈夫。\n通知は何度も届く',
        subtitle: '服用するまで、くり返しお知らせします。',
        titleAccentWord: '何度も',
      ),
      5: ScreenshotCopy(
        title: 'ピルも生理も、\nこれひとつで管理',
        subtitle: '生理を記録すると、次の予定を自動で予測。',
        titleAccentWord: 'これひとつ',
      ),
      6: ScreenshotCopy(
        title: '生理も次のシートも、\n予定はカレンダーで',
        subtitle: '生理予定日と次のシート開始日を自動で表示。',
        titleAccentWord: 'カレンダー',
      ),
      7: ScreenshotCopy(
        title: '服用履歴が残るから、\n見返して安心',
        subtitle: 'いつ飲んだかをさかのぼって確認。飲み忘れチェックも簡単。',
        titleAccentWord: '服用履歴',
      ),
      8: ScreenshotCopy(
        title: '1日2回飲むピルも\nこれで管理できる',
        subtitle: '服用回数を設定すると残りの回数がピルごとにわかる',
        titleAccentWord: '1日2回',
      ),
      9: ScreenshotCopy(
        title: 'ヤーズフレックスの\n連続服用にも対応',
        subtitle: '休薬明けから何日目かをひと目で確認',
        titleAccentWord: 'ヤーズフレックス',
      ),
    },
    'en': {
      1: ScreenshotCopy(
        title: 'Trusted by 140K+ users\nNever miss your pill',
        subtitle: 'A reminder at every dose time. Rated 4.7★ on the App Store.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'Never wonder if you\nalready took it',
        subtitle: 'Your pill pack on screen. See your progress at a glance.',
        titleAccentWord: 'Never wonder',
      ),
      3: ScreenshotCopy(
        title: 'Discreet reminders,\nno one sees what it\'s for',
        subtitle: 'Even on the lock screen, it stays private.',
        titleAccentWord: 'Discreet',
      ),
      4: ScreenshotCopy(
        title: 'Missed it?\nWe\'ll remind you again',
        subtitle: 'Reminders repeat until you take your pill.',
        titleAccentWord: 'again',
      ),
      5: ScreenshotCopy(
        title: 'Your pill and your period,\nall in one',
        subtitle: 'Log your period and the next date is predicted.',
        titleAccentWord: 'all in one',
      ),
      6: ScreenshotCopy(
        title: 'Your month ahead,\nall on the calendar',
        subtitle: 'Period forecasts and your next pack start, marked automatically.',
        titleAccentWord: 'calendar',
      ),
      7: ScreenshotCopy(
        title: 'Every pill you took,\nlogged for peace of mind',
        subtitle: 'Look back anytime to check you haven\'t missed a dose.',
        titleAccentWord: 'peace of mind',
      ),
      8: ScreenshotCopy(
        title: 'Take your pill\ntwice a day? Covered',
        subtitle: 'Set your daily doses and see what\'s left for today',
        titleAccentWord: 'twice a day',
      ),
      9: ScreenshotCopy(
        title: 'Made for Yaz Flex and\nextended-cycle pills',
        subtitle: 'Always know which day you\'re on since your last break',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'ar': {
      1: ScreenshotCopy(
        title: '+140 ألف مستخدمة\nلن تفوّتي حبتك مجدداً',
        subtitle: 'تذكير عند كل موعد جرعة، وتقييم 4.7★ في App Store',
        titleAccentWord: '140 ألف',
      ),
      2: ScreenshotCopy(
        title: 'لن تتساءلي بعد اليوم\nهل تناولتِ حبتك؟',
        subtitle: 'شريط حبوبك يظهر كما هو على الشاشة',
        titleAccentWord: 'لن تتساءلي',
      ),
      3: ScreenshotCopy(
        title: 'إشعارات سرّية تماماً\nلن يلاحظها أحد',
        subtitle: 'حتى في شاشة القفل، يبقى المحتوى خاصاً',
        titleAccentWord: 'سرّية',
      ),
      4: ScreenshotCopy(
        title: 'نسيتِ حبتك؟ لا مشكلة\nسنذكّرك مراراً وتكراراً',
        subtitle: 'سيتكرر التذكير حتى تتناولي حبتك',
        titleAccentWord: 'مراراً وتكراراً',
      ),
      5: ScreenshotCopy(
        title: 'حبوبك ودورتك الشهرية\nكلاهما في تطبيق واحد',
        subtitle: 'سجّلي دورتك، ويُتوقَّع موعدها القادم تلقائياً',
        titleAccentWord: 'تطبيق واحد',
      ),
      6: ScreenshotCopy(
        title: 'دورتك وشريطك القادم\nكلاهما في التقويم',
        subtitle: 'موعد الدورة المتوقع وبداية الشريط القادم يظهران تلقائياً',
        titleAccentWord: 'التقويم',
      ),
      7: ScreenshotCopy(
        title: 'كل حبة تناولتها\nمسجّلة لتطمئني',
        subtitle: 'راجعي سجلّك متى شئتِ للتأكد من عدم نسيان أي جرعة',
        titleAccentWord: 'لتطمئني',
      ),
      8: ScreenshotCopy(
        title: 'حبوب تؤخذ مرتين يوميًا؟\nندعمها أيضًا',
        subtitle: 'حددي عدد مرات التناول في اليوم وتابعي ما تبقّى لليوم.',
        titleAccentWord: 'مرتين يوميًا',
      ),
      9: ScreenshotCopy(
        title: 'يدعم Yaz Flex\nوالاستخدام المتواصل',
        subtitle: 'اعرفي دائمًا في أي يوم أنتِ منذ آخر فترة توقف.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'ca': {
      1: ScreenshotCopy(
        title: '140K+ usuàries\nno obliden la píndola',
        subtitle: 'Recordatori a cada presa. 4,7★ a l\'App Store.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'No et preguntis mai\nsi ja l\'has presa',
        subtitle: 'El teu blister, tal com és, a la pantalla.',
        titleAccentWord: 'No et preguntis mai',
      ),
      3: ScreenshotCopy(
        title: 'Avisos discrets,\nningú sap de què són',
        subtitle: 'Encara que surti a la pantalla de bloqueig, és privat.',
        titleAccentWord: 'Avisos discrets',
      ),
      4: ScreenshotCopy(
        title: 'T\'has oblidat?\nT\'ho recordarem de nou',
        subtitle: 'Els avisos es repeteixen fins que prens la píndola.',
        titleAccentWord: 'de nou',
      ),
      5: ScreenshotCopy(
        title: 'La píndola i el període,\ntot en un',
        subtitle: 'Registra el període i predim la propera data.',
        titleAccentWord: 'tot en un',
      ),
      6: ScreenshotCopy(
        title: 'El teu mes d\'un cop d\'ull\nal calendari',
        subtitle: 'La regla prevista i l\'inici del següent blister, marcats automàticament.',
        titleAccentWord: 'calendari',
      ),
      7: ScreenshotCopy(
        title: 'Cada presa registrada,\nper a la teva tranquil·litat',
        subtitle: 'Repassa quan vulguis que no t\'has saltat cap píndola.',
        titleAccentWord: 'tranquil·litat',
      ),
      8: ScreenshotCopy(
        title: 'Prens la píndola\ndues vegades al dia?',
        subtitle: 'Defineix quantes preses fas al dia i mira les que et queden avui.',
        titleAccentWord: 'dues vegades al dia',
      ),
      9: ScreenshotCopy(
        title: 'També per a Yaz Flex\ni la presa contínua',
        subtitle: 'Sàpigues sempre quin dia portes des de l’última pausa.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'cs': {
      1: ScreenshotCopy(
        title: 'Důvěřuje jí 140K+ lidí\nUž nikdy nezapomenete',
        subtitle: 'Upozornění na každou dávku. Hodnocení ★4,7 na App Store.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'Už nemusíte řešit,\njestli jste ji vzala',
        subtitle: 'Váš blistr pilulek přesně na obrazovce telefonu.',
        titleAccentWord: 'Už nemusíte řešit',
      ),
      3: ScreenshotCopy(
        title: 'Diskrétní upozornění,\nnikdo nic nepozná',
        subtitle: 'I na uzamčené obrazovce zůstává obsah skrytý.',
        titleAccentWord: 'Diskrétní',
      ),
      4: ScreenshotCopy(
        title: 'Zapomněli jste?\nPřipomeneme to znovu',
        subtitle: 'Upomínky se opakují, dokud dávku nevezmete.',
        titleAccentWord: 'znovu',
      ),
      5: ScreenshotCopy(
        title: 'Pilulky i menstruace,\nvše na jednom místě',
        subtitle: 'Zaznamenejte menstruaci, další termín odhadneme sami.',
        titleAccentWord: 'vše na jednom místě',
      ),
      6: ScreenshotCopy(
        title: 'Co vás čeká, vidíte\nv kalendáři',
        subtitle: 'Očekávaná menstruace i začátek dalšího blistru se zobrazí samy.',
        titleAccentWord: 'v kalendáři',
      ),
      7: ScreenshotCopy(
        title: 'Každá tabletka\nzůstává v historii',
        subtitle: 'Kdykoli se podíváte zpět a ověříte, že žádná dávka nechybí.',
        titleAccentWord: 'v historii',
      ),
      8: ScreenshotCopy(
        title: 'Pilulka dvakrát denně?\nPilll to zvládne',
        subtitle: 'Nastavte počet užití za den a sledujte, kolik dnes zbývá.',
        titleAccentWord: 'dvakrát denně',
      ),
      9: ScreenshotCopy(
        title: 'Vhodné i pro Yaz Flex\na nepřetržité užívání',
        subtitle: 'Vždy víte, kolikátý den od poslední pauzy užíváte.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'da': {
      1: ScreenshotCopy(
        title: '140.000+ brugere\nGlem aldrig din pille',
        subtitle: 'Påmindelse ved hver dosis. 4,7★ på App Store.',
        titleAccentWord: '140.000+',
      ),
      2: ScreenshotCopy(
        title: 'Vær aldrig i tvivl\nom du har taget den',
        subtitle: 'Din pilleplade genskabt på skærmen – se fremskridt med et blik.',
        titleAccentWord: 'aldrig i tvivl',
      ),
      3: ScreenshotCopy(
        title: 'Diskrete påmindelser,\ningen ser hvad det er',
        subtitle: 'Selv på låseskærmen forbliver det privat.',
        titleAccentWord: 'Diskrete påmindelser',
      ),
      4: ScreenshotCopy(
        title: 'Glemte du den?\nVi minder dig igen',
        subtitle: 'Påmindelser gentages, indtil du tager pillen.',
        titleAccentWord: 'igen',
      ),
      5: ScreenshotCopy(
        title: 'Pille og menstruation,\nsamlet ét sted',
        subtitle: 'Registrer din menstruation – næste dato forudsiges automatisk.',
        titleAccentWord: 'samlet ét sted',
      ),
      6: ScreenshotCopy(
        title: 'Se hele måneden\ni kalenderen',
        subtitle: 'Forventet menstruation og næste pilleplade vises automatisk.',
        titleAccentWord: 'kalenderen',
      ),
      7: ScreenshotCopy(
        title: 'Hver pille du tager,\ngemmes i historikken',
        subtitle: 'Se tilbage når som helst, og tjek at du ikke har misset en dosis.',
        titleAccentWord: 'historikken',
      ),
      8: ScreenshotCopy(
        title: 'P-piller to gange\nom dagen? Intet problem',
        subtitle: 'Vælg antal doser pr. dag, og se hvor mange du mangler i dag.',
        titleAccentWord: 'to gange',
      ),
      9: ScreenshotCopy(
        title: 'Også til Yaz Flex\nog forlænget brug',
        subtitle: 'Se altid, hvilken dag du er på siden din sidste pause.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'de': {
      1: ScreenshotCopy(
        title: '140.000+ Nutzerinnen\nvergessen nie wieder',
        subtitle: 'Erinnerung zu jeder Einnahmezeit. 4,7★ im App Store.',
        titleAccentWord: '140.000+',
      ),
      2: ScreenshotCopy(
        title: 'Nie mehr unsicher,\nob du sie genommen hast',
        subtitle: 'Dein Pillenblister, originalgetreu auf dem Bildschirm.',
        titleAccentWord: 'Nie mehr unsicher',
      ),
      3: ScreenshotCopy(
        title: 'Diskrete Erinnerungen,\nniemand merkt etwas',
        subtitle: 'Auch auf dem Sperrbildschirm bleibt es privat.',
        titleAccentWord: 'Diskrete Erinnerungen',
      ),
      4: ScreenshotCopy(
        title: 'Verpasst? Kein Problem.\nWir erinnern dich erneut',
        subtitle: 'Erinnerungen wiederholen sich, bis du sie nimmst.',
        titleAccentWord: 'erneut',
      ),
      5: ScreenshotCopy(
        title: 'Pille und Periode,\nalles in einer App',
        subtitle: 'Periode erfassen – nächster Termin automatisch vorhergesagt.',
        titleAccentWord: 'alles in einer App',
      ),
      6: ScreenshotCopy(
        title: 'Dein Monat auf einen Blick\nim Kalender',
        subtitle: 'Erwartete Periode und Start des nächsten Blisters, automatisch markiert.',
        titleAccentWord: 'Kalender',
      ),
      7: ScreenshotCopy(
        title: 'Jede Einnahme im Verlauf,\nfür dein gutes Gefühl',
        subtitle: 'Schau jederzeit nach, ob du eine Dosis verpasst hast.',
        titleAccentWord: 'Verlauf',
      ),
      8: ScreenshotCopy(
        title: 'Pille zweimal täglich?\nKein Problem',
        subtitle: 'Lege fest, wie oft du täglich einnimmst, und sieh, was heute noch fehlt.',
        titleAccentWord: 'zweimal täglich',
      ),
      9: ScreenshotCopy(
        title: 'Auch für Yaz Flex und\nden Langzyklus',
        subtitle: 'Sieh jederzeit, an welchem Tag seit der letzten Pause du bist.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'el': {
      1: ScreenshotCopy(
        title: '140.000+ χρήστες\nμας εμπιστεύονται',
        subtitle: 'Υπενθύμιση σε κάθε ώρα λήψης. 4.7★ στο App Store.',
        titleAccentWord: '140.000+',
      ),
      2: ScreenshotCopy(
        title: 'Μην αγωνιάς\nαν το πήρες ήδη',
        subtitle: 'Η κάρτα χαπιών σου, στην οθόνη. Δες την πρόοδό σου με μια ματιά.',
        titleAccentWord: 'Μην αγωνιάς',
      ),
      3: ScreenshotCopy(
        title: 'Διακριτικές ειδοποιήσεις\nκανείς δεν καταλαβαίνει',
        subtitle: 'Ακόμα και στην οθόνη κλειδώματος, παραμένει ιδιωτικό.',
        titleAccentWord: 'Διακριτικές',
      ),
      4: ScreenshotCopy(
        title: 'Το ξέχασες;\nΘα σου το θυμίζουμε ξανά',
        subtitle: 'Οι υπενθυμίσεις επαναλαμβάνονται μέχρι να πάρεις το χάπι σου.',
        titleAccentWord: 'ξανά',
      ),
      5: ScreenshotCopy(
        title: 'Χάπι και περίοδος,\nόλα σε μία εφαρμογή',
        subtitle: 'Κατέγραψε την περίοδό σου και μάθε πότε θα έρθει η επόμενη.',
        titleAccentWord: 'όλα σε μία εφαρμογή',
      ),
      6: ScreenshotCopy(
        title: 'Όλος ο μήνας σου\nστο ημερολόγιο',
        subtitle: 'Η αναμενόμενη περίοδος και η επόμενη καρτέλα εμφανίζονται αυτόματα.',
        titleAccentWord: 'ημερολόγιο',
      ),
      7: ScreenshotCopy(
        title: 'Κάθε λήψη καταγράφεται\nγια να είσαι ήσυχη',
        subtitle: 'Δες όποτε θες αν έχεις παραλείψει κάποιο χάπι.',
        titleAccentWord: 'καταγράφεται',
      ),
      8: ScreenshotCopy(
        title: 'Χάπι δύο φορές\nτην ημέρα; Κανένα πρόβλημα',
        subtitle: 'Ορίστε πόσες λήψεις κάνετε την ημέρα και δείτε πόσες απομένουν σήμερα.',
        titleAccentWord: 'δύο φορές',
      ),
      9: ScreenshotCopy(
        title: 'Και για Yaz Flex\nκαι συνεχή λήψη',
        subtitle: 'Δείτε ανά πάσα στιγμή ποια ημέρα διανύετε από την τελευταία διακοπή.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'es': {
      1: ScreenshotCopy(
        title: '140K+ usuarias\nnunca olvidan su píldora',
        subtitle: 'Recordatorio en cada toma. 4.7★ en App Store.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'Nunca más te preguntes\nsi ya la tomaste',
        subtitle: 'Tu blíster de píldoras, en la pantalla.',
        titleAccentWord: 'Nunca más',
      ),
      3: ScreenshotCopy(
        title: 'Avisos discretos,\nnadie se entera',
        subtitle: 'Incluso en la pantalla de bloqueo, sigue siendo privado.',
        titleAccentWord: 'discretos',
      ),
      4: ScreenshotCopy(
        title: '¿Se te olvidó?\nTe avisamos otra vez',
        subtitle: 'El aviso se repite hasta que tomes tu píldora.',
        titleAccentWord: 'otra vez',
      ),
      5: ScreenshotCopy(
        title: 'Tu píldora y tu período,\ntodo en una app',
        subtitle: 'Registra tu período y te predecimos la próxima fecha.',
        titleAccentWord: 'todo en una app',
      ),
      6: ScreenshotCopy(
        title: 'Tu mes de un vistazo\nen el calendario',
        subtitle: 'La regla prevista y el inicio del próximo blíster, marcados automáticamente.',
        titleAccentWord: 'calendario',
      ),
      7: ScreenshotCopy(
        title: 'Cada toma registrada,\npara tu tranquilidad',
        subtitle: 'Repasa cuando quieras que no se te escapó ninguna píldora.',
        titleAccentWord: 'tranquilidad',
      ),
      8: ScreenshotCopy(
        title: '¿Píldora dos veces\nal día? También',
        subtitle: 'Indica cuántas tomas haces al día y mira las que te quedan hoy.',
        titleAccentWord: 'dos veces',
      ),
      9: ScreenshotCopy(
        title: 'También para Yaz Flex\ny la toma continua',
        subtitle: 'Sabe siempre en qué día vas desde tu último descanso.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'fi': {
      1: ScreenshotCopy(
        title: 'Yli 140 000 käyttäjää\nei unohda pilleriä',
        subtitle: 'Muistutus jokaisella annosajalla. App Store ★4,7.',
        titleAccentWord: '140 000',
      ),
      2: ScreenshotCopy(
        title: 'Älä enää mieti,\notitko pillerin',
        subtitle: 'Pilleriliuska suoraan näytölläsi.',
        titleAccentWord: 'Älä enää mieti',
      ),
      3: ScreenshotCopy(
        title: 'Huomaamaton muistutus,\nkukaan ei arvaa syytä',
        subtitle: 'Jopa lukitusnäytöllä sisältö pysyy yksityisenä.',
        titleAccentWord: 'Huomaamaton muistutus',
      ),
      4: ScreenshotCopy(
        title: 'Unohditko pillerin?\nMuistutamme uudelleen',
        subtitle: 'Muistutukset toistuvat, kunnes otat pillerin.',
        titleAccentWord: 'uudelleen',
      ),
      5: ScreenshotCopy(
        title: 'Pillerit ja kuukautiset\nyhdessä paikassa',
        subtitle: 'Kirjaa kuukautiset, seuraava ennustetaan automaattisesti.',
        titleAccentWord: 'yhdessä paikassa',
      ),
      6: ScreenshotCopy(
        title: 'Koko kuukausi\nyhdellä silmäyksellä',
        subtitle: 'Ennustetut kuukautiset ja seuraavan liuskan aloitus näkyvät kalenterissa.',
        titleAccentWord: 'yhdellä silmäyksellä',
      ),
      7: ScreenshotCopy(
        title: 'Jokainen otettu pilleri\njää historiaan',
        subtitle: 'Tarkista milloin vain, ettei yksikään annos jäänyt väliin.',
        titleAccentWord: 'historiaan',
      ),
      8: ScreenshotCopy(
        title: 'Pilleri kahdesti\npäivässä? Onnistuu',
        subtitle: 'Aseta päivittäinen ottokertojen määrä ja näe, montako on tänään jäljellä.',
        titleAccentWord: 'kahdesti',
      ),
      9: ScreenshotCopy(
        title: 'Sopii myös Yaz Flexille\nja jatkuvaan käyttöön',
        subtitle: 'Näet aina, monesko päivä edellisestä tauosta on menossa.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'he': {
      1: ScreenshotCopy(
        title: '140,000+ משתמשות\nלא שוכחות לקחת גלולה',
        subtitle: 'תזכורת בכל שעת נטילה. דירוג 4.7★ ב-App Store.',
        titleAccentWord: '140,000+',
      ),
      2: ScreenshotCopy(
        title: 'תפסיקו לדאוג\nאם כבר לקחתן גלולה',
        subtitle: 'לוח הגלולות שלכן מוצג בדיוק על המסך.',
        titleAccentWord: 'תפסיקו לדאוג',
      ),
      3: ScreenshotCopy(
        title: 'תזכורות דיסקרטיות,\nבלי שאף אחד יבין למה',
        subtitle: 'גם במסך הנעילה, התוכן נשאר פרטי.',
        titleAccentWord: 'דיסקרטיות',
      ),
      4: ScreenshotCopy(
        title: 'שכחתן? זה בסדר.\nנזכיר לכן שוב ושוב',
        subtitle: 'התזכורות חוזרות עד לנטילת הגלולה.',
        titleAccentWord: 'שוב ושוב',
      ),
      5: ScreenshotCopy(
        title: 'גלולה ומחזור\nהכל באפליקציה אחת',
        subtitle: 'תעדו מחזור וקבלו תחזית אוטומטית לתאריך הבא.',
        titleAccentWord: 'אפליקציה אחת',
      ),
      6: ScreenshotCopy(
        title: 'כל החודש שלך\nבלוח שנה אחד',
        subtitle: 'המחזור הצפוי ותחילת הלוח הבא מסומנים אוטומטית.',
        titleAccentWord: 'בלוח שנה',
      ),
      7: ScreenshotCopy(
        title: 'כל גלולה שנטלת\nנשמרת בהיסטוריה',
        subtitle: 'בדקו בכל רגע שלא פספסתן אף נטילה.',
        titleAccentWord: 'בהיסטוריה',
      ),
      8: ScreenshotCopy(
        title: 'גלולה פעמיים ביום?\nגם זה נתמך',
        subtitle: 'הגדירי כמה פעמים ביום את נוטלת וראי כמה נשארו להיום.',
        titleAccentWord: 'פעמיים ביום',
      ),
      9: ScreenshotCopy(
        title: 'מתאים גם ל-Yaz Flex\nולנטילה רציפה',
        subtitle: 'תמיד תדעי באיזה יום את מאז ההפסקה האחרונה.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'hi': {
      1: ScreenshotCopy(
        title: '1.4 लाख+ का भरोसा\nकभी न छूटे गोली लेना',
        subtitle: 'हर खुराक के समय रिमाइंडर। App Store पर ★4.7 रेटिंग।',
        titleAccentWord: '1.4 लाख+',
      ),
      2: ScreenshotCopy(
        title: 'अब यह चिंता नहीं\nकि गोली ली या नहीं',
        subtitle: 'स्क्रीन पर आपकी गोली पैक। एक नज़र में प्रोग्रेस देखें।',
        titleAccentWord: 'चिंता नहीं',
      ),
      3: ScreenshotCopy(
        title: 'गोपनीय नोटिफिकेशन,\nकिसी को पता नहीं चलेगा',
        subtitle: 'लॉक स्क्रीन पर भी प्राइवेट रहता है।',
        titleAccentWord: 'गोपनीय',
      ),
      4: ScreenshotCopy(
        title: 'भूल गए? कोई बात नहीं।\nरिमाइंडर बार-बार आएगा',
        subtitle: 'गोली लेने तक रिमाइंडर आते रहेंगे।',
        titleAccentWord: 'बार-बार',
      ),
      5: ScreenshotCopy(
        title: 'गोली और पीरियड दोनों,\nबस एक ऐप में मैनेज करें',
        subtitle: 'पीरियड लॉग करें, अगली तारीख अपने आप पता चलेगी।',
        titleAccentWord: 'एक ऐप में',
      ),
      6: ScreenshotCopy(
        title: 'पूरा महीना एक नज़र में\nकैलेंडर पर',
        subtitle: 'अगली पीरियड डेट और अगले पैक की शुरुआत अपने आप दिखती है।',
        titleAccentWord: 'कैलेंडर',
      ),
      7: ScreenshotCopy(
        title: 'हर ली गई गोली का\nरिकॉर्ड सुरक्षित',
        subtitle: 'कभी भी देखें कि कोई खुराक छूटी तो नहीं।',
        titleAccentWord: 'रिकॉर्ड',
      ),
      8: ScreenshotCopy(
        title: 'दिन में दो बार गोली?\nवह भी संभव',
        subtitle: 'दिन में कितनी बार लेनी है, सेट करें और आज की बची खुराक देखें।',
        titleAccentWord: 'दिन में दो बार',
      ),
      9: ScreenshotCopy(
        title: 'Yaz Flex और लगातार\nसेवन के लिए भी',
        subtitle: 'पिछले ब्रेक के बाद आज कौन सा दिन है, हमेशा देखें।',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'hr': {
      1: ScreenshotCopy(
        title: '140.000+ korisnika\nNe zaboravi tabletu',
        subtitle: 'Podsjetnik za svaku dozu. Ocjena 4,7★ na App Storeu.',
        titleAccentWord: '140.000+',
      ),
      2: ScreenshotCopy(
        title: 'Nikad se nećeš brinuti\njesi li popila tabletu',
        subtitle: 'Blister na ekranu. Vidi napredak jednim pogledom.',
        titleAccentWord: 'Nikad se nećeš brinuti',
      ),
      3: ScreenshotCopy(
        title: 'Diskretne obavijesti,\nnitko ne zna za što su',
        subtitle: 'Čak i na zaključanom ekranu ostaje privatno.',
        titleAccentWord: 'Diskretne',
      ),
      4: ScreenshotCopy(
        title: 'Zaboravila si?\nJavit ćemo ti ponovno',
        subtitle: 'Podsjeća te dok ne uzmeš tabletu.',
        titleAccentWord: 'ponovno',
      ),
      5: ScreenshotCopy(
        title: 'Tabletu i menstruaciju\nprati na jednom mjestu',
        subtitle: 'Bilježi menstruaciju, a sljedeći termin predviđamo automatski.',
        titleAccentWord: 'na jednom mjestu',
      ),
      6: ScreenshotCopy(
        title: 'Cijeli mjesec na dlanu\nu kalendaru',
        subtitle: 'Očekivana menstruacija i početak sljedećeg blistera označeni automatski.',
        titleAccentWord: 'u kalendaru',
      ),
      7: ScreenshotCopy(
        title: 'Svaka uzeta tableta\nostaje u povijesti',
        subtitle: 'U svakom trenutku provjeri da nijedna doza nije preskočena.',
        titleAccentWord: 'u povijesti',
      ),
      8: ScreenshotCopy(
        title: 'Pilula dvaput dnevno?\nBez problema',
        subtitle: 'Odredite koliko puta dnevno uzimate pilulu i vidite koliko je danas preostalo.',
        titleAccentWord: 'dvaput dnevno',
      ),
      9: ScreenshotCopy(
        title: 'I za Yaz Flex te\nneprekidno uzimanje',
        subtitle: 'Uvijek znate koji je dan od zadnje pauze.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'hu': {
      1: ScreenshotCopy(
        title: '140 000+ felhasználó\nSosem felejti a tablettát',
        subtitle: 'Emlékeztető minden szedési időpontban. 4,7★ az App Store-on.',
        titleAccentWord: '140 000+',
      ),
      2: ScreenshotCopy(
        title: 'Soha többé ne aggódj\nhogy bevetted-e',
        subtitle: 'A tablettacsíkod a képernyőn. Láss mindent egy pillantással.',
        titleAccentWord: 'ne aggódj',
      ),
      3: ScreenshotCopy(
        title: 'Diszkrét emlékeztetők,\nsenki sem veszi észre',
        subtitle: 'Még a zárolt képernyőn is titokban marad.',
        titleAccentWord: 'Diszkrét',
      ),
      4: ScreenshotCopy(
        title: 'Kihagytad?\nÚjra és újra emlékeztetünk',
        subtitle: 'A bevételig folyamatosan emlékeztetünk.',
        titleAccentWord: 'Újra és újra',
      ),
      5: ScreenshotCopy(
        title: 'Tabletta és menstruáció,\nmind egy helyen',
        subtitle: 'Rögzítsd a menstruációt, mi megjósoljuk a következőt.',
        titleAccentWord: 'mind egy helyen',
      ),
      6: ScreenshotCopy(
        title: 'Az egész hónap\negy naptárban',
        subtitle: 'A várható menstruáció és a következő levél kezdete automatikusan megjelenik.',
        titleAccentWord: 'naptárban',
      ),
      7: ScreenshotCopy(
        title: 'Minden bevett tabletta\nmegmarad az előzményekben',
        subtitle: 'Bármikor visszanézheted, hogy nem maradt-e ki adag.',
        titleAccentWord: 'előzményekben',
      ),
      8: ScreenshotCopy(
        title: 'Napi két tabletta?\nEzt is kezeli',
        subtitle: 'Állítsd be, naponta hányszor szeded, és lásd, mennyi van hátra mára.',
        titleAccentWord: 'Napi két',
      ),
      9: ScreenshotCopy(
        title: 'Yaz Flexhez és folyamatos\nszedéshez is',
        subtitle: 'Mindig látod, hányadik napnál tartasz az utolsó szünet óta.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'id': {
      1: ScreenshotCopy(
        title: 'Dipercaya 140K+ Pengguna\nAnti Lupa Minum Pil',
        subtitle: 'Pengingat di setiap jadwal minum. Rating ★4.7 di App Store.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'Tenang, Tak Perlu Cemas\nSudah Minum atau Belum',
        subtitle: 'Kemasan pil kamu, tampil persis di layar.',
        titleAccentWord: 'Tak Perlu Cemas',
      ),
      3: ScreenshotCopy(
        title: 'Notifikasi Rahasia,\nTak Ada yang Tahu',
        subtitle: 'Muncul di layar kunci, tapi isinya tetap rahasia.',
        titleAccentWord: 'Notifikasi Rahasia',
      ),
      4: ScreenshotCopy(
        title: 'Lupa Minum? Tenang Saja\nKami Ingatkan Lagi',
        subtitle: 'Pengingat berulang sampai kamu minum pil.',
        titleAccentWord: 'Lagi',
      ),
      5: ScreenshotCopy(
        title: 'Pil dan Haid Kamu\ndalam Satu Aplikasi',
        subtitle: 'Catat haidmu, tanggal berikutnya diprediksi otomatis.',
        titleAccentWord: 'Satu Aplikasi',
      ),
      6: ScreenshotCopy(
        title: 'Sebulan ke Depan Terlihat\ndi Kalender',
        subtitle: 'Prediksi haid dan awal strip berikutnya tampil otomatis.',
        titleAccentWord: 'Kalender',
      ),
      7: ScreenshotCopy(
        title: 'Riwayat Minum Tersimpan,\nBikin Hati Tenang',
        subtitle: 'Cek kapan saja untuk memastikan tak ada dosis terlewat.',
        titleAccentWord: 'Riwayat',
      ),
      8: ScreenshotCopy(
        title: 'Minum pil dua kali\nsehari? Bisa juga',
        subtitle: 'Atur berapa kali minum per hari dan lihat sisa untuk hari ini.',
        titleAccentWord: 'dua kali',
      ),
      9: ScreenshotCopy(
        title: 'Juga untuk Yaz Flex\ndan pemakaian berkelanjutan',
        subtitle: 'Selalu tahu hari ke berapa sejak jeda terakhir.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'it': {
      1: ScreenshotCopy(
        title: '140.000+ ci scelgono\nNon dimenticarla mai più',
        subtitle: 'Un promemoria a ogni dose. 4,7★ su App Store.',
        titleAccentWord: '140.000+',
      ),
      2: ScreenshotCopy(
        title: 'Mai più dubbi\nse l\'hai già presa',
        subtitle: 'Il blister ricreato fedelmente sullo schermo.',
        titleAccentWord: 'Mai più dubbi',
      ),
      3: ScreenshotCopy(
        title: 'Notifiche discrete,\nnessuno se ne accorge',
        subtitle: 'Anche sulla schermata di blocco, resta privato.',
        titleAccentWord: 'discrete',
      ),
      4: ScreenshotCopy(
        title: 'L\'hai dimenticata?\nTe la ricordiamo ancora',
        subtitle: 'Ti avvisiamo più volte, finché non la prendi.',
        titleAccentWord: 'ancora',
      ),
      5: ScreenshotCopy(
        title: 'Pillola e ciclo,\ntutto in un\'app sola',
        subtitle: 'Registra il ciclo e prevediamo la prossima data.',
        titleAccentWord: 'tutto in un\'app sola',
      ),
      6: ScreenshotCopy(
        title: 'Il tuo mese a colpo d\'occhio\nsul calendario',
        subtitle: 'Ciclo previsto e inizio del prossimo blister, segnati in automatico.',
        titleAccentWord: 'calendario',
      ),
      7: ScreenshotCopy(
        title: 'Ogni pillola presa\nresta nello storico',
        subtitle: 'Controlla quando vuoi di non aver saltato nessuna dose.',
        titleAccentWord: 'storico',
      ),
      8: ScreenshotCopy(
        title: 'Pillola due volte\nal giorno? Nessun problema',
        subtitle: 'Imposta quante volte al giorno la prendi e vedi quante ne mancano oggi.',
        titleAccentWord: 'due volte',
      ),
      9: ScreenshotCopy(
        title: 'Anche per Yaz Flex\ne l’assunzione continua',
        subtitle: 'Sai sempre a che giorno sei dall’ultima pausa.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'ko': {
      1: ScreenshotCopy(
        title: '14만 명이 사용하는\n복용 알림 앱',
        subtitle: '매일 복용 시간에 알림. App Store ★4.7의 신뢰.',
        titleAccentWord: '14만 명',
      ),
      2: ScreenshotCopy(
        title: '이제 먹었는지\n불안해하지 않아요',
        subtitle: '필 시트를 화면에 그대로 재현.',
        titleAccentWord: '불안해하지 않아요',
      ),
      3: ScreenshotCopy(
        title: '숨긴 알림이라\n아무도 눈치 못 채요',
        subtitle: '잠금 화면에 떠도 내용은 알 수 없어요.',
        titleAccentWord: '숨긴 알림',
      ),
      4: ScreenshotCopy(
        title: '깜빡해도 괜찮아요.\n알림이 계속 와요',
        subtitle: '복용할 때까지 반복해서 알려드려요.',
        titleAccentWord: '계속',
      ),
      5: ScreenshotCopy(
        title: '피임약도 생리도\n이 앱 하나로 관리',
        subtitle: '생리를 기록하면 다음 일정을 자동으로 예측해요.',
        titleAccentWord: '이 앱 하나로',
      ),
      6: ScreenshotCopy(
        title: '생리도 다음 시트도\n캘린더에서 한눈에',
        subtitle: '생리 예정일과 다음 시트 시작일을 자동으로 표시해요.',
        titleAccentWord: '캘린더',
      ),
      7: ScreenshotCopy(
        title: '복용 기록이 남아서\n돌아보면 안심',
        subtitle: '언제 먹었는지 확인하고 놓친 약이 없는지 체크해요.',
        titleAccentWord: '복용 기록',
      ),
      8: ScreenshotCopy(
        title: '하루 두 번 복용하는\n약도 관리할 수 있어요',
        subtitle: '하루 복용 횟수를 설정하고 오늘 남은 횟수를 확인하세요.',
        titleAccentWord: '하루 두 번',
      ),
      9: ScreenshotCopy(
        title: '야즈 플렉스 같은\n연속 복용에도 대응',
        subtitle: '휴약 후 며칠째인지 한눈에 확인할 수 있어요.',
        titleAccentWord: '야즈 플렉스',
      ),
    },
    'ms': {
      1: ScreenshotCopy(
        title: '140K+ pengguna percaya\nJangan lupa minum pil',
        subtitle: 'Peringatan setiap waktu minum ubat. Dinilai 4.7★ di App Store.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'Tak perlu risau sama ada\nanda dah minum pil',
        subtitle: 'Helaian pil dipaparkan terus pada skrin.',
        titleAccentWord: 'Tak perlu risau',
      ),
      3: ScreenshotCopy(
        title: 'Peringatan sulit,\ntiada siapa perasan',
        subtitle: 'Walaupun pada skrin kunci, isinya kekal peribadi.',
        titleAccentWord: 'Peringatan sulit',
      ),
      4: ScreenshotCopy(
        title: 'Terlepas masa?\nKami ingatkan lagi',
        subtitle: 'Peringatan berulang sehingga anda minum pil.',
        titleAccentWord: 'lagi',
      ),
      5: ScreenshotCopy(
        title: 'Pil dan haid anda,\nsemua dalam satu apl',
        subtitle: 'Rekod haid anda, tarikh seterusnya diramal automatik.',
        titleAccentWord: 'semua dalam satu',
      ),
      6: ScreenshotCopy(
        title: 'Sebulan di hadapan\ndalam kalendar',
        subtitle: 'Haid dijangka dan permulaan helaian seterusnya ditanda automatik.',
        titleAccentWord: 'kalendar',
      ),
      7: ScreenshotCopy(
        title: 'Setiap pil yang diambil\nkekal dalam sejarah',
        subtitle: 'Semak bila-bila masa untuk pastikan tiada dos tertinggal.',
        titleAccentWord: 'sejarah',
      ),
      8: ScreenshotCopy(
        title: 'Pil dua kali sehari?\nBoleh juga',
        subtitle: 'Tetapkan bilangan pengambilan sehari dan lihat baki untuk hari ini.',
        titleAccentWord: 'dua kali sehari',
      ),
      9: ScreenshotCopy(
        title: 'Juga untuk Yaz Flex\ndan pengambilan berterusan',
        subtitle: 'Sentiasa tahu hari ke berapa sejak rehat terakhir.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'nl': {
      1: ScreenshotCopy(
        title: '140K+ gebruikers\nvertrouwen op Pilll',
        subtitle: 'Herinnering bij elke innametijd. 4,7★ in de App Store.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'Nooit meer twijfelen\nof je al hebt geslikt',
        subtitle: 'Je pilstrip op het scherm. Zie in één oogopslag je voortgang.',
        titleAccentWord: 'Nooit meer twijfelen',
      ),
      3: ScreenshotCopy(
        title: 'Discrete meldingen,\nniemand ziet waarvoor',
        subtitle: 'Zelfs op het vergrendelscherm blijft het privé.',
        titleAccentWord: 'Discrete meldingen',
      ),
      4: ScreenshotCopy(
        title: 'Toch vergeten?\nWe herinneren je weer',
        subtitle: 'Herinneringen herhalen zich totdat je je pil hebt ingenomen.',
        titleAccentWord: 'weer',
      ),
      5: ScreenshotCopy(
        title: 'Je pil en menstruatie,\nalles in één app',
        subtitle: 'Registreer je menstruatie, de volgende datum wordt automatisch voorspeld.',
        titleAccentWord: 'in één app',
      ),
      6: ScreenshotCopy(
        title: 'Je hele maand in beeld\nop de kalender',
        subtitle: 'Verwachte menstruatie en start van je volgende strip, automatisch gemarkeerd.',
        titleAccentWord: 'kalender',
      ),
      7: ScreenshotCopy(
        title: 'Elke ingenomen pil\nblijft in je historie',
        subtitle: 'Kijk altijd terug of je geen dosis hebt gemist.',
        titleAccentWord: 'historie',
      ),
      8: ScreenshotCopy(
        title: 'Twee keer per dag\nde pil? Kan ook',
        subtitle: 'Stel in hoe vaak per dag je de pil neemt en zie wat er vandaag nog rest.',
        titleAccentWord: 'Twee keer per dag',
      ),
      9: ScreenshotCopy(
        title: 'Ook voor Yaz Flex\nen doorslikken',
        subtitle: 'Zie altijd op welke dag je zit sinds je laatste pauze.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'no': {
      1: ScreenshotCopy(
        title: 'Brukt av 140K+\nGlem aldri pillen',
        subtitle: 'Påminnelse ved hver dose. 4,7★ på App Store.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'Aldri i tvil om\ndu har tatt pillen',
        subtitle: 'Pilleplaten din vises rett på skjermen.',
        titleAccentWord: 'Aldri i tvil',
      ),
      3: ScreenshotCopy(
        title: 'Diskrete varsler,\ningen ser innholdet',
        subtitle: 'Selv på låseskjermen forblir det privat.',
        titleAccentWord: 'Diskrete varsler',
      ),
      4: ScreenshotCopy(
        title: 'Glemte du den?\nVi minner deg igjen',
        subtitle: 'Påminnelser gjentas til du tar pillen.',
        titleAccentWord: 'igjen',
      ),
      5: ScreenshotCopy(
        title: 'Pillen og mensen,\nalt på ett sted',
        subtitle: 'Registrer mensen, og neste dato beregnes automatisk.',
        titleAccentWord: 'alt på ett sted',
      ),
      6: ScreenshotCopy(
        title: 'Hele måneden din\ni kalenderen',
        subtitle: 'Forventet mens og start på neste brett vises automatisk.',
        titleAccentWord: 'kalenderen',
      ),
      7: ScreenshotCopy(
        title: 'Hver pille du tar,\nlagres i historikken',
        subtitle: 'Se tilbake når som helst og sjekk at ingen dose mangler.',
        titleAccentWord: 'historikken',
      ),
      8: ScreenshotCopy(
        title: 'P-pille to ganger\nom dagen? Ikke noe problem',
        subtitle: 'Velg antall doser per dag, og se hvor mange som gjenstår i dag.',
        titleAccentWord: 'to ganger',
      ),
      9: ScreenshotCopy(
        title: 'Også for Yaz Flex\nog sammenhengende bruk',
        subtitle: 'Se alltid hvilken dag du er på siden siste pause.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'pl': {
      1: ScreenshotCopy(
        title: '140 tys. użytkowników\nNie zapomnisz tabletki',
        subtitle: 'Przypomnienie o każdej porze przyjęcia. 4,7★ w App Store.',
        titleAccentWord: '140 tys.',
      ),
      2: ScreenshotCopy(
        title: 'Nie zastanawiaj się już,\nczy wzięłaś tabletkę',
        subtitle: 'Blister tabletek dokładnie odwzorowany na ekranie.',
        titleAccentWord: 'Nie zastanawiaj się',
      ),
      3: ScreenshotCopy(
        title: 'Dyskretne przypomnienia,\nnikt się nie domyśli',
        subtitle: 'Nawet na ekranie blokady treść pozostaje prywatna.',
        titleAccentWord: 'Dyskretne przypomnienia',
      ),
      4: ScreenshotCopy(
        title: 'Zapomniałaś?\nPrzypomnimy Ci ponownie',
        subtitle: 'Przypomnienia powtarzają się, aż weźmiesz tabletkę.',
        titleAccentWord: 'ponownie',
      ),
      5: ScreenshotCopy(
        title: 'Tabletki i okres\nw jednej aplikacji',
        subtitle: 'Zapisz swój okres, a kolejny termin przewidzimy automatycznie.',
        titleAccentWord: 'w jednej aplikacji',
      ),
      6: ScreenshotCopy(
        title: 'Cały miesiąc widoczny\nw kalendarzu',
        subtitle: 'Przewidywany okres i początek kolejnego blistra oznaczane automatycznie.',
        titleAccentWord: 'w kalendarzu',
      ),
      7: ScreenshotCopy(
        title: 'Każda tabletka zapisana\nw historii przyjęć',
        subtitle: 'W każdej chwili sprawdzisz, czy żadna dawka nie przepadła.',
        titleAccentWord: 'w historii',
      ),
      8: ScreenshotCopy(
        title: 'Tabletka dwa razy\ndziennie? To też działa',
        subtitle: 'Ustaw liczbę dawek dziennie i sprawdzaj, ile zostało na dziś.',
        titleAccentWord: 'dwa razy',
      ),
      9: ScreenshotCopy(
        title: 'Także dla Yaz Flex\ni przyjmowania ciągłego',
        subtitle: 'Zawsze wiesz, który to dzień od ostatniej przerwy.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'pt': {
      1: ScreenshotCopy(
        title: 'Mais de 140 mil usuárias\nnunca esquecem a pílula',
        subtitle: 'Notificação em cada horário. Nota 4,7★ na App Store.',
        titleAccentWord: '140 mil',
      ),
      2: ScreenshotCopy(
        title: 'Chega de dúvida\nse já tomou a pílula',
        subtitle: 'Sua cartela de pílulas, recriada na tela.',
        titleAccentWord: 'Chega de dúvida',
      ),
      3: ScreenshotCopy(
        title: 'Notificação discreta,\nninguém desconfia',
        subtitle: 'Mesmo na tela de bloqueio, o conteúdo não aparece.',
        titleAccentWord: 'Notificação discreta',
      ),
      4: ScreenshotCopy(
        title: 'Esqueceu? Sem problema.\nAvisamos várias vezes',
        subtitle: 'Repetimos o aviso até você tomar a pílula.',
        titleAccentWord: 'várias vezes',
      ),
      5: ScreenshotCopy(
        title: 'Pílula e menstruação,\ntudo em um só app',
        subtitle: 'Registre sua menstruação e preveja a próxima data.',
        titleAccentWord: 'tudo em um só app',
      ),
      6: ScreenshotCopy(
        title: 'Seu mês inteiro\nno calendário',
        subtitle: 'Menstruação prevista e início da próxima cartela, marcados automaticamente.',
        titleAccentWord: 'calendário',
      ),
      7: ScreenshotCopy(
        title: 'Cada pílula tomada\nfica no histórico',
        subtitle: 'Confira quando quiser se nenhuma dose ficou para trás.',
        titleAccentWord: 'histórico',
      ),
      8: ScreenshotCopy(
        title: 'Pílula duas vezes\npor dia? Também dá',
        subtitle: 'Defina quantas vezes por dia você toma e veja quantas faltam hoje.',
        titleAccentWord: 'duas vezes',
      ),
      9: ScreenshotCopy(
        title: 'Também para Yaz Flex\ne uso contínuo',
        subtitle: 'Saiba sempre em que dia você está desde a última pausa.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'ro': {
      1: ScreenshotCopy(
        title: '140K+ utilizatoare\nnu uită pastila',
        subtitle: 'Notificare la fiecare doză. Rating 4,7★ pe App Store.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'Nu te mai întreba\ndacă ai luat pastila',
        subtitle: 'Vezi blisterul de pastile direct pe ecran.',
        titleAccentWord: 'Nu te mai întreba',
      ),
      3: ScreenshotCopy(
        title: 'Notificări discrete,\nnimeni nu bănuiește',
        subtitle: 'Chiar și pe ecranul de blocare, rămâne privat.',
        titleAccentWord: 'discrete',
      ),
      4: ScreenshotCopy(
        title: 'Ai uitat o doză?\nÎți reamintim din nou',
        subtitle: 'Notificările se repetă până iei pastila.',
        titleAccentWord: 'din nou',
      ),
      5: ScreenshotCopy(
        title: 'Pastila și ciclul,\ntotul într-un loc',
        subtitle: 'Notează ciclul, iar următoarea dată e prezisă automat.',
        titleAccentWord: 'totul într-un loc',
      ),
      6: ScreenshotCopy(
        title: 'Toată luna ta,\nîn calendar',
        subtitle: 'Menstruația estimată și începutul următorului blister apar automat.',
        titleAccentWord: 'în calendar',
      ),
      7: ScreenshotCopy(
        title: 'Fiecare pastilă luată\nrămâne în istoric',
        subtitle: 'Verifică oricând că nu ai sărit nicio doză.',
        titleAccentWord: 'în istoric',
      ),
      8: ScreenshotCopy(
        title: 'Pilula de două ori\npe zi? Se poate',
        subtitle: 'Setează de câte ori pe zi o iei și vezi câte au rămas azi.',
        titleAccentWord: 'două ori',
      ),
      9: ScreenshotCopy(
        title: 'Și pentru Yaz Flex\nși administrarea continuă',
        subtitle: 'Știi mereu în ce zi ești de la ultima pauză.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'ru': {
      1: ScreenshotCopy(
        title: '140 000+ пользователей\nуже не пропускают приём',
        subtitle: 'Напоминание точно в момент приёма. Рейтинг 4.7★ в App Store.',
        titleAccentWord: '140 000+',
      ),
      2: ScreenshotCopy(
        title: 'Никогда не сомневайтесь\nприняли ли вы таблетку',
        subtitle: 'Блистер с таблетками — точно как в жизни, на экране.',
        titleAccentWord: 'не сомневайтесь',
      ),
      3: ScreenshotCopy(
        title: 'Скрытые уведомления —\nникто не догадается',
        subtitle: 'Даже на экране блокировки никто ничего не узнает.',
        titleAccentWord: 'Скрытые уведомления',
      ),
      4: ScreenshotCopy(
        title: 'Забыли выпить?\nНапомним снова и снова',
        subtitle: 'Напоминания повторяются, пока вы не примете таблетку.',
        titleAccentWord: 'снова и снова',
      ),
      5: ScreenshotCopy(
        title: 'Таблетки и цикл —\nвсё в одном приложении',
        subtitle: 'Запишите цикл — и мы предскажем следующую дату.',
        titleAccentWord: 'всё в одном',
      ),
      6: ScreenshotCopy(
        title: 'Весь месяц как на ладони —\nв календаре',
        subtitle: 'Ожидаемые месячные и начало следующего блистера отмечаются автоматически.',
        titleAccentWord: 'в календаре',
      ),
      7: ScreenshotCopy(
        title: 'Каждая таблетка\nостаётся в истории',
        subtitle: 'В любой момент проверьте, что ни одна доза не пропущена.',
        titleAccentWord: 'в истории',
      ),
      8: ScreenshotCopy(
        title: 'Таблетка два раза\nв день? Тоже можно',
        subtitle: 'Укажите число приёмов в день и смотрите, сколько осталось на сегодня.',
        titleAccentWord: 'два раза',
      ),
      9: ScreenshotCopy(
        title: 'Подходит для Yaz Flex\nи непрерывного приёма',
        subtitle: 'Всегда видно, какой сегодня день после последнего перерыва.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'sk': {
      1: ScreenshotCopy(
        title: '140 000+ ľudí\nnikdy nezabudnú',
        subtitle: 'Pripomienka pri každom užití. Hodnotenie 4,7★ na App Store.',
        titleAccentWord: '140 000+',
      ),
      2: ScreenshotCopy(
        title: 'Nikdy sa netráp,\nči si ju vzala',
        subtitle: 'Presná kópia tvojho blistra na obrazovke.',
        titleAccentWord: 'Nikdy sa netráp',
      ),
      3: ScreenshotCopy(
        title: 'Diskrétne upozornenia,\nnikto nič netuší',
        subtitle: 'Aj na zamknutej obrazovke zostáva súkromné.',
        titleAccentWord: 'Diskrétne',
      ),
      4: ScreenshotCopy(
        title: 'Zabudla si?\nPripomenieme ti znova',
        subtitle: 'Pripomienky sa opakujú, kým si tabletku nevezmeš.',
        titleAccentWord: 'znova',
      ),
      5: ScreenshotCopy(
        title: 'Pilulky aj menštruácia\nvšetko na jednom mieste',
        subtitle: 'Zaznamenaj menštruáciu, ďalší termín predpovieme automaticky.',
        titleAccentWord: 'na jednom mieste',
      ),
      6: ScreenshotCopy(
        title: 'Celý mesiac prehľadne\nv kalendári',
        subtitle: 'Očakávaná menštruácia aj začiatok ďalšieho blistra sa zobrazia samy.',
        titleAccentWord: 'v kalendári',
      ),
      7: ScreenshotCopy(
        title: 'Každá tabletka\nostáva v histórii',
        subtitle: 'Kedykoľvek si overíte, že žiadna dávka nechýba.',
        titleAccentWord: 'v histórii',
      ),
      8: ScreenshotCopy(
        title: 'Tabletka dvakrát denne?\nPilll to zvládne',
        subtitle: 'Nastavte počet užití za deň a sledujte, koľko dnes zostáva.',
        titleAccentWord: 'dvakrát denne',
      ),
      9: ScreenshotCopy(
        title: 'Vhodné aj pre Yaz Flex\na nepretržité užívanie',
        subtitle: 'Vždy viete, koľký deň od poslednej pauzy užívate.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'sv': {
      1: ScreenshotCopy(
        title: '140 000+ litar på oss\nMissa aldrig en tablett',
        subtitle: 'En påminnelse varje dag. 4.7★ på App Store.',
        titleAccentWord: '140 000+',
      ),
      2: ScreenshotCopy(
        title: 'Undra aldrig\nom du redan tagit den',
        subtitle: 'Din p-pillerkarta, direkt på skärmen.',
        titleAccentWord: 'Undra aldrig',
      ),
      3: ScreenshotCopy(
        title: 'Diskreta påminnelser,\ningen anar vad det är',
        subtitle: 'Även på låsskärmen förblir det privat.',
        titleAccentWord: 'Diskreta',
      ),
      4: ScreenshotCopy(
        title: 'Missade du den?\nVi påminner dig igen',
        subtitle: 'Påminnelser upprepas tills du tar pillret.',
        titleAccentWord: 'igen',
      ),
      5: ScreenshotCopy(
        title: 'P-piller och mens,\nallt på ett ställe',
        subtitle: 'Logga mensen, så förutspår vi nästa datum.',
        titleAccentWord: 'allt på ett ställe',
      ),
      6: ScreenshotCopy(
        title: 'Hela din månad\ni kalendern',
        subtitle: 'Väntad mens och nästa kartas start markeras automatiskt.',
        titleAccentWord: 'kalendern',
      ),
      7: ScreenshotCopy(
        title: 'Varje piller du tar\nsparas i historiken',
        subtitle: 'Titta tillbaka när du vill och se att ingen dos missats.',
        titleAccentWord: 'historiken',
      ),
      8: ScreenshotCopy(
        title: 'P-piller två gånger\nom dagen? Inga problem',
        subtitle: 'Ställ in antal doser per dag och se hur många som återstår i dag.',
        titleAccentWord: 'två gånger',
      ),
      9: ScreenshotCopy(
        title: 'Även för Yaz Flex\noch kontinuerlig användning',
        subtitle: 'Se alltid vilken dag du är på sedan senaste uppehållet.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'th': {
      1: ScreenshotCopy(
        title: 'ผู้ใช้กว่า 140,000+ คน\nแอปเตือนกินยาคุม',
        subtitle: 'แจ้งเตือนตรงเวลาทุกวัน มั่นใจด้วยคะแนน 4.7★ บน App Store',
        titleAccentWord: '140,000+',
      ),
      2: ScreenshotCopy(
        title: 'หมดกังวลว่า\nกินยาไปหรือยัง',
        subtitle: 'จำลองแผงยาคุมได้เหมือนจริงบนหน้าจอ',
        titleAccentWord: 'หมดกังวล',
      ),
      3: ScreenshotCopy(
        title: 'แจ้งเตือนแบบส่วนตัว\nไม่มีใครล่วงรู้',
        subtitle: 'แม้ขึ้นหน้าจอล็อก ก็ไม่มีใครรู้เนื้อหาข้างใน',
        titleAccentWord: 'แบบส่วนตัว',
      ),
      4: ScreenshotCopy(
        title: 'ลืมกินยาก็ไม่เป็นไร\nแจ้งเตือนซ้ำได้หลายครั้ง',
        subtitle: 'เตือนซ้ำไปเรื่อยๆ จนกว่าคุณจะกินยา',
        titleAccentWord: 'หลายครั้ง',
      ),
      5: ScreenshotCopy(
        title: 'ยาคุมและประจำเดือน\nจัดการได้ในแอปเดียว',
        subtitle: 'บันทึกประจำเดือน แล้วแอปจะคาดการณ์รอบถัดไปให้อัตโนมัติ',
        titleAccentWord: 'แอปเดียว',
      ),
      6: ScreenshotCopy(
        title: 'เห็นทั้งเดือนล่วงหน้า\nในปฏิทินเดียว',
        subtitle: 'วันที่คาดว่าประจำเดือนจะมาและวันเริ่มแผงถัดไป แสดงให้อัตโนมัติ',
        titleAccentWord: 'ปฏิทิน',
      ),
      7: ScreenshotCopy(
        title: 'ทุกเม็ดที่กิน\nถูกบันทึกไว้ให้อุ่นใจ',
        subtitle: 'ย้อนดูได้ทุกเมื่อ เช็กว่าไม่มีมื้อไหนตกหล่น',
        titleAccentWord: 'อุ่นใจ',
      ),
      8: ScreenshotCopy(
        title: 'ยาที่ต้องทานวันละ 2 ครั้ง\nก็จัดการได้',
        subtitle: 'ตั้งจำนวนครั้งที่ทานต่อวัน แล้วดูจำนวนที่เหลือของวันนี้',
        titleAccentWord: 'วันละ 2 ครั้ง',
      ),
      9: ScreenshotCopy(
        title: 'รองรับ Yaz Flex\nและการทานต่อเนื่อง',
        subtitle: 'รู้ได้ทันทีว่าวันนี้เป็นวันที่เท่าไรหลังหยุดยาครั้งล่าสุด',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'tr': {
      1: ScreenshotCopy(
        title: '140K+ kişinin tercihi\nHapını asla unutma',
        subtitle: 'Her hap saatinde hatırlatma. App Store\'da 4,7 yıldız.',
        titleAccentWord: '140K+',
      ),
      2: ScreenshotCopy(
        title: 'Aldın mı diye\nartık endişelenme',
        subtitle: 'Hap şeridini olduğu gibi ekranında gör.',
        titleAccentWord: 'endişelenme',
      ),
      3: ScreenshotCopy(
        title: 'Gizli bildirimler,\nkimse fark etmez',
        subtitle: 'Kilit ekranında görünse bile içeriği gizli kalır.',
        titleAccentWord: 'Gizli bildirimler',
      ),
      4: ScreenshotCopy(
        title: 'Unutsan da sorun yok,\ntekrar tekrar hatırlatır',
        subtitle: 'Hapını alana kadar durmadan hatırlatırız.',
        titleAccentWord: 'tekrar tekrar',
      ),
      5: ScreenshotCopy(
        title: 'Hap ve regl takibi,\nhepsi tek uygulamada',
        subtitle: 'Regl döngünü kaydet, sıradaki tarih otomatik tahmin edilir.',
        titleAccentWord: 'hepsi tek uygulamada',
      ),
      6: ScreenshotCopy(
        title: 'Tüm ayın planı\ntakvimde hazır',
        subtitle: 'Beklenen regl ve sıradaki şeridin başlangıcı otomatik işaretlenir.',
        titleAccentWord: 'takvimde',
      ),
      7: ScreenshotCopy(
        title: 'Aldığın her hap\ngeçmişinde saklı',
        subtitle: 'Dilediğin an dönüp bak, atlanan doz var mı kontrol et.',
        titleAccentWord: 'geçmişinde',
      ),
      8: ScreenshotCopy(
        title: 'Günde iki kez hap mı?\nO da olur',
        subtitle: 'Günde kaç kez aldığınızı ayarlayın, bugün kalanı görün.',
        titleAccentWord: 'Günde iki kez',
      ),
      9: ScreenshotCopy(
        title: 'Yaz Flex ve kesintisiz\nkullanım için de uygun',
        subtitle: 'Son aradan beri kaçıncı günde olduğunuzu her zaman görün.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'uk': {
      1: ScreenshotCopy(
        title: '140 000+ користувачів\nне забувають пігулку',
        subtitle: 'Нагадування щоразу в час прийому. Рейтинг 4,7★ в App Store.',
        titleAccentWord: '140 000+',
      ),
      2: ScreenshotCopy(
        title: 'Більше не хвилюйтеся,\nчи прийняли таблетку',
        subtitle: 'Ваш блістер таблеток — просто на екрані.',
        titleAccentWord: 'не хвилюйтеся',
      ),
      3: ScreenshotCopy(
        title: 'Непомітні нагадування,\nніхто не здогадається',
        subtitle: 'На екрані блокування вміст залишається прихованим.',
        titleAccentWord: 'Непомітні нагадування',
      ),
      4: ScreenshotCopy(
        title: 'Забули випити?\nМи нагадаємо знову',
        subtitle: 'Нагадування повторюються, доки ви не приймете пігулку.',
        titleAccentWord: 'знову',
      ),
      5: ScreenshotCopy(
        title: 'Пігулки й місячні —\nусе в одному місці',
        subtitle: 'Занотуйте місячні — додаток передбачить наступну дату.',
        titleAccentWord: 'усе в одному',
      ),
      6: ScreenshotCopy(
        title: 'Увесь місяць наперед —\nу календарі',
        subtitle: 'Очікувані місячні й початок наступного блістера позначаються автоматично.',
        titleAccentWord: 'у календарі',
      ),
      7: ScreenshotCopy(
        title: 'Кожна прийнята пігулка\nзалишається в історії',
        subtitle: 'Будь-коли перевірте, що жодну дозу не пропущено.',
        titleAccentWord: 'в історії',
      ),
      8: ScreenshotCopy(
        title: 'Пігулка двічі на день?\nТеж можна',
        subtitle: 'Вкажіть кількість прийомів на день і дивіться, скільки лишилося на сьогодні.',
        titleAccentWord: 'двічі на день',
      ),
      9: ScreenshotCopy(
        title: 'Підходить для Yaz Flex\nі безперервного прийому',
        subtitle: 'Завжди видно, який сьогодні день після останньої перерви.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'vi': {
      1: ScreenshotCopy(
        title: '140.000+ người tin dùng\nỨng dụng nhắc uống thuốc',
        subtitle: 'Nhắc đúng giờ mỗi ngày. 4,7★ trên App Store.',
        titleAccentWord: '140.000+',
      ),
      2: ScreenshotCopy(
        title: 'Không còn lo lắng\nđã uống thuốc chưa',
        subtitle: 'Vỉ thuốc được tái hiện y hệt trên màn hình.',
        titleAccentWord: 'Không còn lo lắng',
      ),
      3: ScreenshotCopy(
        title: 'Thông báo kín đáo,\nkhông ai biết được',
        subtitle: 'Trên màn hình khóa vẫn giữ kín riêng tư.',
        titleAccentWord: 'Thông báo kín đáo',
      ),
      4: ScreenshotCopy(
        title: 'Quên uống cũng không sao\nNhắc lại nhiều lần',
        subtitle: 'Thông báo lặp lại đến khi bạn uống thuốc.',
        titleAccentWord: 'nhiều lần',
      ),
      5: ScreenshotCopy(
        title: 'Thuốc và kỳ kinh nguyệt\nchỉ trong một ứng dụng',
        subtitle: 'Ghi lại kỳ kinh, ứng dụng tự dự đoán ngày tiếp theo.',
        titleAccentWord: 'một ứng dụng',
      ),
      6: ScreenshotCopy(
        title: 'Cả tháng của bạn\ntrên một cuốn lịch',
        subtitle: 'Kỳ kinh dự kiến và ngày bắt đầu vỉ mới hiển thị tự động.',
        titleAccentWord: 'cuốn lịch',
      ),
      7: ScreenshotCopy(
        title: 'Mỗi viên đã uống\nđều được lưu lại',
        subtitle: 'Xem lại bất cứ lúc nào để chắc chắn không sót liều.',
        titleAccentWord: 'lưu lại',
      ),
      8: ScreenshotCopy(
        title: 'Uống thuốc hai lần\nmỗi ngày? Vẫn được',
        subtitle: 'Đặt số lần uống mỗi ngày và xem hôm nay còn lại bao nhiêu.',
        titleAccentWord: 'hai lần',
      ),
      9: ScreenshotCopy(
        title: 'Hỗ trợ cả Yaz Flex\nvà uống liên tục',
        subtitle: 'Luôn biết bạn đang ở ngày thứ mấy kể từ lần nghỉ gần nhất.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'zh': {
      1: ScreenshotCopy(
        title: '14万人的选择\n防止忘记吃药',
        subtitle: '每日服药时间提醒，App Store评分4.7★。',
        titleAccentWord: '14万人',
      ),
      2: ScreenshotCopy(
        title: '再也不用担心\n是否已经吃药',
        subtitle: '药板原样呈现在屏幕上，进度一目了然。',
        titleAccentWord: '不用担心',
      ),
      3: ScreenshotCopy(
        title: '悄悄提醒，\n没人看得出内容',
        subtitle: '即使出现在锁屏，也看不出内容。',
        titleAccentWord: '悄悄提醒',
      ),
      4: ScreenshotCopy(
        title: '忘记吃药也没关系，\n通知会反复提醒你',
        subtitle: '直到你服药为止，会反复提醒。',
        titleAccentWord: '反复',
      ),
      5: ScreenshotCopy(
        title: '服药与生理，\n一个App全搞定',
        subtitle: '记录生理周期，自动预测下次日期。',
        titleAccentWord: '一个App',
      ),
      6: ScreenshotCopy(
        title: '整月安排，\n日历上一目了然',
        subtitle: '预计经期和下一板开始日自动标注。',
        titleAccentWord: '日历',
      ),
      7: ScreenshotCopy(
        title: '每次服药都有记录，\n回看更安心',
        subtitle: '随时回看服药记录，检查有没有漏服。',
        titleAccentWord: '安心',
      ),
      8: ScreenshotCopy(
        title: '每天服用两次的药，\n也能轻松管理',
        subtitle: '设置每天的服用次数，随时查看今天还剩几次。',
        titleAccentWord: '每天服用两次',
      ),
      9: ScreenshotCopy(
        title: '支持 Yaz Flex\n等连续服用方式',
        subtitle: '停药结束后的第几天，一目了然。',
        titleAccentWord: 'Yaz Flex',
      ),
    },
    'fr': {
      1: ScreenshotCopy(
        title: 'Déjà 140 000+ utilisatrices\nN’oubliez plus votre pilule',
        subtitle: 'Un rappel à chaque prise. Note de 4,7★ sur l’App Store.',
        titleAccentWord: '140 000+',
      ),
      2: ScreenshotCopy(
        title: 'Ne vous demandez plus\nsi vous l’avez prise',
        subtitle: 'Votre plaquette à l’écran, avec votre progression en un coup d’œil.',
        titleAccentWord: 'Ne vous demandez plus',
      ),
      3: ScreenshotCopy(
        title: 'Des rappels discrets,\nsans dévoiler leur objet',
        subtitle: 'Même sur l’écran verrouillé, votre vie privée reste protégée.',
        titleAccentWord: 'rappels discrets',
      ),
      4: ScreenshotCopy(
        title: 'Vous avez oublié ?\nNous vous le rappellerons',
        subtitle: 'Les rappels se répètent jusqu’à la prise de votre pilule.',
        titleAccentWord: 'rappellerons',
      ),
      5: ScreenshotCopy(
        title: 'Pilule et règles,\ntout au même endroit',
        subtitle: 'Notez vos règles et suivez votre cycle automatiquement.',
        titleAccentWord: 'au même endroit',
      ),
      6: ScreenshotCopy(
        title: 'Vos prochaines dates,\nvisibles sur le calendrier',
        subtitle: 'Règles prévues et début de la prochaine plaquette, affichés automatiquement.',
        titleAccentWord: 'calendrier',
      ),
      7: ScreenshotCopy(
        title: 'Chaque prise enregistrée,\npour votre tranquillité',
        subtitle: 'Vérifiez à tout moment qu’aucune prise ne manque.',
        titleAccentWord: 'tranquillité',
      ),
      8: ScreenshotCopy(
        title: 'Pilule deux fois\npar jour ? C’est prévu',
        subtitle: 'Indiquez le nombre de prises par jour et voyez celles qu’il reste aujourd’hui.',
        titleAccentWord: 'deux fois',
      ),
      9: ScreenshotCopy(
        title: 'Aussi pour Yaz Flex\net la prise en continu',
        subtitle: 'Sachez toujours à quel jour vous en êtes depuis la dernière pause.',
        titleAccentWord: 'Yaz Flex',
      ),
    },
  };
}
