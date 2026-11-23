/// Static long-form content of the Me section (shadow work, love test).
/// Azerbaijani + English; Russian and Turkish fall back to English unless
/// a translation is given.
class LocalizedText {
  const LocalizedText(this.az, this.en, {this.ru, this.tr});

  final String az;
  final String en;
  final String? ru;
  final String? tr;

  String of(String languageCode) => switch (languageCode) {
    'az' => az,
    'ru' => ru ?? en,
    'tr' => tr ?? en,
    _ => en,
  };
}

class ShadowPrompt {
  const ShadowPrompt(this.question, this.hint);

  final LocalizedText question;
  final LocalizedText hint;
}

class ShadowTopic {
  const ShadowTopic(this.id, this.title, this.prompts);

  final String id;
  final LocalizedText title;

  /// Always 3 prompts, from gentle to deeper.
  final List<ShadowPrompt> prompts;
}

const shadowTopics = <ShadowTopic>[
  ShadowTopic(
    'fears',
    LocalizedText('Qorxular', 'Fears', ru: 'Страхи', tr: 'Korkular'),
    [
      ShadowPrompt(
        LocalizedText(
          'Səni ən çox nə qorxudur, amma bunu heç kimə demirsən?',
          'What scares you most that you never tell anyone?',
        ),
        LocalizedText(
          'Bu qorxu ilk dəfə nə vaxt yarandı? Bədənində harada hiss edirsən?',
          'When did this fear first appear? Where do you feel it in your body?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Bu qorxu səni nədən qoruyur?',
          'What is this fear protecting you from?',
        ),
        LocalizedText(
          'Bəzən qorxu köhnə bir yaranın keşikçisidir.',
          'Sometimes fear is the guard of an old wound.',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Qorxmasaydın, sabah nəyi fərqli edərdin?',
          'If you weren\'t afraid, what would you do differently tomorrow?',
        ),
        LocalizedText(
          'Kiçik bir addım belə kifayətdir.',
          'Even one small step is enough.',
        ),
      ),
    ],
  ),
  ShadowTopic(
    'jealousy',
    LocalizedText('Qısqanclıq', 'Jealousy', ru: 'Ревность', tr: 'Kıskançlık'),
    [
      ShadowPrompt(
        LocalizedText(
          'Son dəfə kimə qısqanclıq hiss etdin?',
          'Who did you last feel jealous of?',
        ),
        LocalizedText(
          'Onda səndə olmayan nə var idi?',
          'What did they have that you felt you lacked?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Bu qısqanclıq sənə hansı arzunu göstərir?',
          'What desire is this jealousy pointing to?',
        ),
        LocalizedText(
          'Qısqanclıq çox vaxt gizli bir istəyin xəritəsidir.',
          'Jealousy is often a map of a hidden wish.',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Özünə bu arzunu yaşamağa necə icazə verə bilərsən?',
          'How could you allow yourself to live that wish?',
        ),
        LocalizedText(
          'Başqasının işığı səninkini azaltmır.',
          'Someone else\'s light doesn\'t dim yours.',
        ),
      ),
    ],
  ),
  ShadowTopic(
    'boundaries',
    LocalizedText('Sərhədlər', 'Boundaries', ru: 'Границы', tr: 'Sınırlar'),
    [
      ShadowPrompt(
        LocalizedText(
          'Kimə “xeyr” demək sənin üçün ən çətindir?',
          'Who is it hardest for you to say “no” to?',
        ),
        LocalizedText(
          'O anda bədənində nə hiss edirsən? Hansı qorxu səsləndirir?',
          'What do you feel in your body in that moment? Which fear speaks up?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          '“Bəli” deyəndə əslində nəyi qorumağa çalışırsan?',
          'When you say “yes”, what are you really trying to protect?',
        ),
        LocalizedText(
          'Sevgini, qəbul olunmağı, yoxsa münaqişədən qaçmağı?',
          'Love, being accepted, or avoiding conflict?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Uşaqlıqda sərhəd qoyanda nə baş verirdi?',
          'What happened when you set boundaries as a child?',
        ),
        LocalizedText(
          'Bu gün o uşağa nə deyərdin?',
          'What would you tell that child today?',
        ),
      ),
    ],
  ),
  ShadowTopic(
    'anger',
    LocalizedText('Qəzəb', 'Anger', ru: 'Гнев', tr: 'Öfke'),
    [
      ShadowPrompt(
        LocalizedText(
          'Səni son dəfə nə qəzəbləndirdi?',
          'What made you angry most recently?',
        ),
        LocalizedText(
          'Qəzəbin altında hansı hiss gizlənir — incik, qorxu, yorğunluq?',
          'What feeling hides under the anger — hurt, fear, exhaustion?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Qəzəbini ifadə etməyə özünə icazə verirsənmi?',
          'Do you allow yourself to express your anger?',
        ),
        LocalizedText(
          'Evdə qəzəb necə qarşılanırdı?',
          'How was anger met in your home growing up?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Qəzəbin sənə hansı sərhədin pozulduğunu deyir?',
          'Which crossed boundary is your anger telling you about?',
        ),
        LocalizedText(
          'Qəzəb də bir mesajdır, düşmən deyil.',
          'Anger is a message too, not an enemy.',
        ),
      ),
    ],
  ),
  ShadowTopic(
    'shame',
    LocalizedText('Utanc', 'Shame', ru: 'Стыд', tr: 'Utanç'),
    [
      ShadowPrompt(
        LocalizedText(
          'Özündə nəyi gizlətməyə çalışırsan?',
          'What part of yourself do you try to hide?',
        ),
        LocalizedText(
          'Kimsə bunu görsəydi, nə olacağından qorxursan?',
          'What do you fear would happen if someone saw it?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Bu utancı ilk dəfə kimin baxışında hiss etdin?',
          'In whose eyes did you first feel this shame?',
        ),
        LocalizedText(
          'O səs sənin səsindir, yoxsa başqasının?',
          'Is that voice yours, or someone else\'s?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Ən yaxın dostuna bu barədə nə deyərdin?',
          'What would you tell your closest friend about this?',
        ),
        LocalizedText(
          'İndi eyni mərhəməti özünə göstər.',
          'Now offer yourself the same kindness.',
        ),
      ),
    ],
  ),
  ShadowTopic(
    'perfectionism',
    LocalizedText(
      'Mükəmməllik',
      'Perfectionism',
      ru: 'Перфекционизм',
      tr: 'Mükemmeliyetçilik',
    ),
    [
      ShadowPrompt(
        LocalizedText(
          'Harada “kifayət qədər yaxşı” olmadığını düşünürsən?',
          'Where do you feel you are not “good enough”?',
        ),
        LocalizedText('Bu ölçünü kim qoyub?', 'Who set that standard?'),
      ),
      ShadowPrompt(
        LocalizedText(
          'Səhv etsən, nə itirəcəyindən qorxursan?',
          'What are you afraid of losing if you make a mistake?',
        ),
        LocalizedText('Sevgi, hörmət, nəzarət?', 'Love, respect, control?'),
      ),
      ShadowPrompt(
        LocalizedText(
          'Bu həftə nəyi yarımçıq buraxmağa icazə verə bilərsən?',
          'What could you allow to stay unfinished this week?',
        ),
        LocalizedText(
          'Natamamlıq da gözəldir.',
          'Imperfection is beautiful too.',
        ),
      ),
    ],
  ),
  ShadowTopic(
    'family',
    LocalizedText('Ailə', 'Family', ru: 'Семья', tr: 'Aile'),
    [
      ShadowPrompt(
        LocalizedText(
          'Ailəndən hansı inancı hələ də daşıyırsan?',
          'Which belief from your family do you still carry?',
        ),
        LocalizedText(
          'Bu inanc sənə hələ də xidmət edirmi?',
          'Does this belief still serve you?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Valideynlərinin hansı xüsusiyyətini özündə görüb narahat olursan?',
          'Which trait of your parents do you notice in yourself and dislike?',
        ),
        LocalizedText(
          'O xüsusiyyətin arxasında hansı ehtiyac var?',
          'What need lies behind that trait?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Ailənə heç vaxt demədiyin nəyi demək istərdin?',
          'What would you like to tell your family that you never have?',
        ),
        LocalizedText(
          'Göndərmək lazım deyil — sadəcə yaz.',
          'You don\'t have to send it — just write it.',
        ),
      ),
    ],
  ),
  ShadowTopic(
    'forgiveness',
    LocalizedText('Bağışlama', 'Forgiveness', ru: 'Прощение', tr: 'Affetmek'),
    [
      ShadowPrompt(
        LocalizedText(
          'Kimi hələ də bağışlaya bilmirsən?',
          'Who are you still unable to forgive?',
        ),
        LocalizedText(
          'Bu yükü daşımaq sənə nəyə başa gəlir?',
          'What does carrying this weight cost you?',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Özünü nəyə görə bağışlamamısan?',
          'What have you not forgiven yourself for?',
        ),
        LocalizedText(
          'O vaxt bildiklərinlə əlindən gələni edirdin.',
          'You did your best with what you knew back then.',
        ),
      ),
      ShadowPrompt(
        LocalizedText(
          'Bağışlasaydın, həyatında nə üçün yer açılardı?',
          'If you forgave, what would there be room for in your life?',
        ),
        LocalizedText(
          'Bağışlamaq unutmaq deyil, buraxmaqdır.',
          'Forgiving is not forgetting — it is letting go.',
        ),
      ),
    ],
  ),
];

/// One question of the love language test: 4 options, each scoring one
/// language.
class LoveQuestion {
  const LoveQuestion(this.text, this.options);

  final LocalizedText text;
  final List<LoveOption> options;
}

class LoveOption {
  const LoveOption(this.language, this.text);

  /// `LoveLanguage.name`.
  final String language;
  final LocalizedText text;
}

const loveQuestions = <LoveQuestion>[
  LoveQuestion(
    LocalizedText(
      'Çətin gündən sonra səni ən çox nə rahatladır?',
      'After a hard day, what comforts you most?',
    ),
    [
      LoveOption(
        'words',
        LocalizedText(
          'Sevdiyimin “səninlə fəxr edirəm” deməsi',
          'Hearing my loved one say “I\'m proud of you”',
        ),
      ),
      LoveOption(
        'time',
        LocalizedText(
          'Bir neçə saat yalnız mənə ayrılan vaxt',
          'A few hours of time devoted only to me',
        ),
      ),
      LoveOption(
        'gifts',
        LocalizedText(
          'Gözlənilməz kiçik bir hədiyyə',
          'An unexpected little gift',
        ),
      ),
      LoveOption(
        'touch',
        LocalizedText('Uzun, isti bir qucaqlaşma', 'A long, warm hug'),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'Sevgini ən çox necə göstərirsən?',
      'How do you show love most often?',
    ),
    [
      LoveOption(
        'words',
        LocalizedText('Gözəl sözlər yazaraq', 'By writing kind words'),
      ),
      LoveOption(
        'time',
        LocalizedText('Birlikdə vaxt keçirərək', 'By spending time together'),
      ),
      LoveOption(
        'gifts',
        LocalizedText('Diqqətli hədiyyələrlə', 'With thoughtful gifts'),
      ),
      LoveOption(
        'service',
        LocalizedText(
          'Kömək edərək, iş görərək',
          'By helping and doing things',
        ),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'Ad günündə səni ən çox nə sevindirər?',
      'What would delight you most on your birthday?',
    ),
    [
      LoveOption(
        'time',
        LocalizedText(
          'Telefonsuz, yalnız ikimiz üçün bir gün',
          'A phone-free day just for the two of us',
        ),
      ),
      LoveOption(
        'gifts',
        LocalizedText(
          'Uzun müddət istədiyim bir şey',
          'Something I have wanted for a long time',
        ),
      ),
      LoveOption(
        'service',
        LocalizedText(
          'Bütün işlərimi kiminsə öz üzərinə götürməsi',
          'Someone taking all my chores off my hands',
        ),
      ),
      LoveOption(
        'touch',
        LocalizedText(
          'Səhərdən axşama qədər yaxınlıq və qucaqlar',
          'Closeness and hugs from morning to night',
        ),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText('Səni ən çox nə incidər?', 'What would hurt you most?'),
    [
      LoveOption(
        'words',
        LocalizedText('Sərt, soyuq sözlər', 'Harsh, cold words'),
      ),
      LoveOption(
        'gifts',
        LocalizedText(
          'Xüsusi günün unudulması',
          'A special day being forgotten',
        ),
      ),
      LoveOption(
        'service',
        LocalizedText(
          'Kömək istəyəndə laqeydlik',
          'Indifference when I ask for help',
        ),
      ),
      LoveOption(
        'touch',
        LocalizedText(
          'Uzun müddət toxunuşsuz qalmaq',
          'Going a long time without touch',
        ),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'İdeal axşamın necədir?',
      'What does your ideal evening look like?',
    ),
    [
      LoveOption(
        'words',
        LocalizedText(
          'Bir-birimizə ürəkdən sözlər dediyimiz söhbət',
          'A heartfelt talk full of kind words',
        ),
      ),
      LoveOption(
        'time',
        LocalizedText(
          'Birlikdə bişirib, uzun-uzun oturmaq',
          'Cooking together and lingering at the table',
        ),
      ),
      LoveOption(
        'service',
        LocalizedText(
          'Kiminsə mənim üçün şam yeməyi hazırlaması',
          'Someone preparing dinner for me',
        ),
      ),
      LoveOption(
        'touch',
        LocalizedText(
          'Divanda qucaqlaşıb film izləmək',
          'Cuddling on the couch with a film',
        ),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'Dostun səni necə daha çox sevindirər?',
      'How could a friend make you happiest?',
    ),
    [
      LoveOption(
        'words',
        LocalizedText(
          'Mənə nə qədər dəyərli olduğumu yazsa',
          'Writing to tell me how much I matter',
        ),
      ),
      LoveOption(
        'time',
        LocalizedText(
          'Planlarını ləğv edib mənimlə vaxt keçirsə',
          'Cancelling plans to spend time with me',
        ),
      ),
      LoveOption(
        'gifts',
        LocalizedText(
          'Səfərdən mənə xatirə gətirsə',
          'Bringing me a souvenir from a trip',
        ),
      ),
      LoveOption(
        'service',
        LocalizedText(
          'Köçəndə əşyalarımı daşımağa kömək etsə',
          'Helping me carry boxes when I move',
        ),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'Hansı an sənə “sevilirəm” hissi verir?',
      'Which moment makes you feel “I am loved”?',
    ),
    [
      LoveOption(
        'gifts',
        LocalizedText(
          'Kiçik, amma diqqətlə seçilmiş hədiyyə',
          'A small but carefully chosen gift',
        ),
      ),
      LoveOption(
        'service',
        LocalizedText(
          'Xahiş etmədən problemimin həll olunması',
          'My problem solved without me asking',
        ),
      ),
      LoveOption(
        'touch',
        LocalizedText(
          'Yolda əlimin tutulması',
          'Someone holding my hand as we walk',
        ),
      ),
      LoveOption(
        'words',
        LocalizedText(
          'Gözlənilmədən gələn şirin mesaj',
          'A sweet, unexpected message',
        ),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'Mübahisədən sonra barışmağa nə kömək edir?',
      'What helps you make up after an argument?',
    ),
    [
      LoveOption(
        'service',
        LocalizedText(
          'Sözdən çox, əməllə düzəltmək',
          'Making it right with actions, not words',
        ),
      ),
      LoveOption('touch', LocalizedText('Səssiz bir qucaq', 'A silent hug')),
      LoveOption(
        'words',
        LocalizedText(
          'Səmimi “bağışla” və izah',
          'A sincere “I\'m sorry” and an explanation',
        ),
      ),
      LoveOption(
        'time',
        LocalizedText(
          'Oturub sakitcə danışmaq üçün vaxt',
          'Time to sit and talk calmly',
        ),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'Uzaqda olanda nə üçün darıxırsan?',
      'When apart, what do you miss most?',
    ),
    [
      LoveOption(
        'touch',
        LocalizedText('Fiziki yaxınlıq', 'Physical closeness'),
      ),
      LoveOption(
        'words',
        LocalizedText(
          'Onun mənə dediyi xoş sözlər',
          'The kind things they tell me',
        ),
      ),
      LoveOption(
        'time',
        LocalizedText(
          'Birlikdə keçirdiyimiz adi anlar',
          'The ordinary moments we share',
        ),
      ),
      LoveOption(
        'gifts',
        LocalizedText(
          'Mənə gətirdiyi kiçik sürprizlər',
          'The little surprises they bring me',
        ),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'Hansı iltifat səni daha çox təsirləndirir?',
      'Which gesture touches you most?',
    ),
    [
      LoveOption(
        'time',
        LocalizedText(
          'Məni diqqətlə, telefonsuz dinləməsi',
          'Listening to me fully, phone aside',
        ),
      ),
      LoveOption(
        'gifts',
        LocalizedText(
          'Sevdiyim çiçəyi xatırlayıb gətirməsi',
          'Remembering and bringing my favourite flower',
        ),
      ),
      LoveOption(
        'service',
        LocalizedText(
          'Yorğun olanda maşınımı yuması',
          'Washing my car when I\'m exhausted',
        ),
      ),
      LoveOption(
        'words',
        LocalizedText(
          'Başqalarının yanında məni tərifləməsi',
          'Praising me in front of others',
        ),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'Stresli həftədə nəyə ehtiyacın olur?',
      'What do you need during a stressful week?',
    ),
    [
      LoveOption(
        'gifts',
        LocalizedText(
          'Əhvalımı qaldıracaq kiçik bir sürpriz',
          'A little surprise to lift my mood',
        ),
      ),
      LoveOption(
        'service',
        LocalizedText(
          'Gündəlik işlərdə real kömək',
          'Real help with everyday tasks',
        ),
      ),
      LoveOption(
        'touch',
        LocalizedText(
          'Çiyin masajı və ya sakit bir qucaq',
          'A shoulder rub or a calm embrace',
        ),
      ),
      LoveOption(
        'time',
        LocalizedText('Birlikdə gəzintiyə çıxmaq', 'Going for a walk together'),
      ),
    ],
  ),
  LoveQuestion(
    LocalizedText(
      'Sevgini hansı cümlə ən yaxşı təsvir edir?',
      'Which sentence describes love best for you?',
    ),
    [
      LoveOption(
        'service',
        LocalizedText(
          'Sevgi — bir-birinin yükünü yüngülləşdirməkdir',
          'Love is lightening each other\'s load',
        ),
      ),
      LoveOption(
        'touch',
        LocalizedText(
          'Sevgi — yanında olanda hiss etməkdir',
          'Love is feeling them close beside you',
        ),
      ),
      LoveOption(
        'words',
        LocalizedText(
          'Sevgi — onu hər gün söyləməkdir',
          'Love is saying it every day',
        ),
      ),
      LoveOption(
        'gifts',
        LocalizedText(
          'Sevgi — kiçik şeylərdə xatırlanmaqdır',
          'Love is being remembered in little things',
        ),
      ),
    ],
  ),
];

/// Result descriptions per love language.
const loveDescriptions = <String, LocalizedText>{
  'words': LocalizedText(
    'Sənin üçün sözlər sehrlidir. Səmimi təriflər, “səni sevirəm” və dəstək mesajları ürəyini doldurur, sərt sözlər isə daha dərin iz qoyur. Hisslərini də sözlə ifadə etməkdən çəkinmə.',
    'For you, words are magic. Sincere praise, “I love you” and supportive messages fill your heart, while harsh words cut deeper. Don\'t hold back from putting your own feelings into words.',
  ),
  'time': LocalizedText(
    'Sənin üçün sevgi — bölünməmiş diqqətdir. Telefonsuz söhbətlər, birgə gəzintilər və paylaşılan anlar səni dəyərli hiss etdirir. Vaxtını kimə verdiyini seç.',
    'For you, love is undivided attention. Phone-free talks, shared walks and moments together make you feel valued. Choose carefully who you give your time to.',
  ),
  'gifts': LocalizedText(
    'Sənin üçün hədiyyə — “səni düşündüm” deməyin yoludur. Qiyməti yox, arxasındakı diqqət önəmlidir. Kiçik sürprizlər sənə görünmək hissi verir.',
    'For you, a gift is a way of saying “I thought of you”. It\'s not the price but the thought behind it. Little surprises make you feel seen.',
  ),
  'service': LocalizedText(
    'Sənin üçün sevgi — əməldir. Kiminsə yükünü paylaşması, xahiş etmədən kömək etməsi sənə dəstək hissi verir. Ehtiyacını açıq demək də sevginin bir formasıdır.',
    'For you, love is action. Someone sharing your load or helping without being asked makes you feel supported. Saying what you need out loud is a form of love too.',
  ),
  'touch': LocalizedText(
    'Sənin üçün sevgi — yaxınlıqdır. Qucaqlaşma, əl tutmaq və isti toxunuş səni təhlükəsiz hiss etdirir. Bədənin sevgini sözlərdən tez anlayır.',
    'For you, love is closeness. Hugs, holding hands and warm touch make you feel safe. Your body understands love faster than words.',
  ),
};
