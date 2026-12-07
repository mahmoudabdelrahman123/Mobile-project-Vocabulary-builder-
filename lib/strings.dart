import 'package:flutter/widgets.dart';

import 'database/db_helper.dart';

/// Every piece of text the app itself shows, in English and in Arabic.
///
/// The keys are plain strings and the two maps sit side by side, so it is easy
/// to check that a language is not missing a line. Text the user typed is never
/// in here: words, meanings and examples are always shown exactly as typed.
class AppStrings {
  const AppStrings(this.code);

  /// 'en' or 'ar'.
  final String code;

  bool get isArabic => code == 'ar';

  TextDirection get direction =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  /// The line for [key] in the current language, with {name} placeholders
  /// replaced by [values].
  String t(String key, [Map<String, String> values = const <String, String>{}]) {
    String text = (isArabic ? _ar : _en)[key] ?? _en[key] ?? key;
    values.forEach((String name, String value) {
      text = text.replaceAll('{$name}', value);
    });
    return number(text);
  }

  /// Arabic writes its numbers with ٠١٢٣٤٥٦٧٨٩, so any number shown in the
  /// Arabic interface is converted. English keeps the usual digits.
  String number(String text) {
    if (!isArabic) {
      return text;
    }
    const List<String> arabicDigits = <String>[
      '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
    ];
    String result = text;
    for (int digit = 0; digit < 10; digit++) {
      result = result.replaceAll('$digit', arabicDigits[digit]);
    }
    return result;
  }

  /// "1 word", "3 words", "11 words": Arabic uses a plural up to ten and a
  /// singular after that, so the count picks the right word.
  String wordCountText(int count) {
    if (isArabic) {
      if (count >= 3 && count <= 10) {
        return t('wordMany', <String, String>{'count': '$count'});
      }
      return t('wordFew', <String, String>{'count': '$count'});
    }
    return count == 1
        ? t('wordOne')
        : t('wordMany', <String, String>{'count': '$count'});
  }

  /// The same agreement rule for the number of questions.
  String questionCountText(int count) {
    if (isArabic && count > 10) {
      return t('questionCountMany', <String, String>{'count': '$count'});
    }
    return t('questionCount', <String, String>{'count': '$count'});
  }

  static const Map<String, String> _en = <String, String>{
    // Tabs and shared words.
    'tabWords': 'Words',
    'tabTopics': 'Topics',
    'tabFlashcards': 'Flashcards',
    'tabQuiz': 'Quiz',
    'tabSettings': 'Settings',
    'cancel': 'Cancel',
    'delete': 'Delete',
    'save': 'Save',
    'add': 'Add',
    // Words tab.
    'wordsTitle': 'My Words',
    'searchHint': 'Search by word or meaning',
    'clearSearch': 'Clear search',
    'all': 'All',
    'newWord': 'New word',
    'deleteWordTooltip': 'Delete word',
    'deleteWordTitle': 'Delete word?',
    'deleteWordBody':
        '"{term}" and all of its examples will be deleted. This cannot be undone.',
    'createTopicFirst': 'Create a topic first, then add words to it.',
    'noMatchTitle': 'No words match your search',
    'noMatchBody': 'Try another word, another meaning or another topic.',
    'clearFilters': 'Clear filters',
    'noWordsTitle': 'No words yet',
    'noWordsBody': 'Add your first word and it will show up here.',
    // Topics tab.
    'topicsTitle': 'Topics',
    'newTopic': 'New topic',
    'renameTopic': 'Rename topic',
    'renameTopicTooltip': 'Rename topic',
    'deleteTopicTooltip': 'Delete topic',
    'deleteTopicTitle': 'Delete topic?',
    'deleteTopicEmpty': '"{name}" will be deleted. It has no words yet.',
    'deleteTopicWords':
        '"{name}" will be deleted together with {count} and all of their examples. This cannot be undone.',
    'wordOne': '1 word',
    'wordMany': '{count} words',
    'wordFew': '{count} words',
    'questionCountMany': '{count} questions',
    'wordSaved': 'Word saved.',
    'wordDeleted': 'Word deleted.',
    'topicSaved': 'Topic saved.',
    'topicDeleted': 'Topic deleted.',
    'exampleAdded': 'Example added.',
    'exampleDeleted': 'Example deleted.',
    'topicName': 'Topic name',
    'enterTopicName': 'Enter a topic name',
    'noTopicsTitle': 'No topics yet',
    'noTopicsBody': 'Create a topic to group your words together.',
    // Flashcards tab.
    'flashcardsTitle': 'Flashcards',
    'flashcardMeaning': 'MEANING',
    'tapToReveal': 'Tap to reveal the meaning',
    'previous': 'Previous',
    'next': 'Next',
    'noWordsToPractise': 'No words to practise',
    'flashcardsEmptyAll': 'Add some words on the Words tab and come back here.',
    'flashcardsEmptyTopic': 'This topic has no words yet.',
    // Quiz tab.
    'quizTitle': 'Quiz',
    'quizIntro': 'Choose how you want to be tested, then start.',
    'quizType': 'Quiz type',
    'typeMeaningToWord': 'Meaning to word',
    'typeWordToMeaning': 'Word to meaning',
    'typeSentenceToWord': 'Sentence to word',
    'sentenceUnavailable':
        'Sentence to word needs at least 3 words with an example sentence.',
    'scope': 'Scope',
    'allWords': 'All words',
    'difficulty': 'Difficulty',
    'easy': 'Easy - 3 options',
    'medium': 'Medium - 4 options',
    'hard': 'Hard - 4 options, same topic',
    'numberOfQuestions': 'Number of questions',
    'wordsAvailable': '{count} words available in this scope',
    'questionCount': '{count} questions',
    'startQuiz': 'Start quiz',
    'startHint':
        'Questions are picked at random, so Try again gives you a fresh set.',
    'questionOf': 'Question {current} of {total}',
    'score': 'Score {score}',
    'promptMeaningToWord': 'WHICH WORD MEANS',
    'promptWordToMeaning': 'WHAT DOES THIS WORD MEAN',
    'promptSentenceToWord': 'WHICH WORD FITS THE SENTENCE',
    'nextQuestion': 'Next question',
    'seeResult': 'See result',
    'quizComplete': 'Quiz complete',
    'resultBody': 'You answered {score} of {total} questions correctly.',
    'tryAgain': 'Try again',
    'newQuiz': 'New quiz',
    'notEnoughWords': 'Not enough words yet',
    'quizEmptyAll':
        'A quiz needs at least 3 words. Add more on the Words tab first.',
    'quizEmptyTopic':
        'This topic needs at least 3 words. Add more words to it first.',
    // Word details.
    'wordDetails': 'Word details',
    'editWord': 'Edit word',
    'wordGone': 'This word no longer exists.',
    'noTopic': 'No topic',
    'meaning': 'Meaning',
    'examples': 'Examples',
    'addExample': 'Add example',
    'noExamples': 'No examples yet. Add the first one below.',
    'deleteExampleTooltip': 'Delete example',
    'newExample': 'New example',
    'exampleSentence': 'Example sentence',
    'enterExample': 'Write an example sentence',
    'exampleFormHint':
        'Type a sentence and tap Add. The field stays empty for the next one.',
    'exampleSentenceOptional': 'Example sentence (optional)',
    'translationField': 'Translation (optional)',
    'translationSentence': 'Translation',
    'showTranslation': 'Show translation',
    'hideTranslation': 'Hide translation',
    'meaningArField': 'Arabic meaning (optional)',
    'meaningArLabel': 'Arabic meaning',
    'noteField': 'Note (optional)',
    'noteLabel': 'Note',
    'noExamplesNew': 'No examples yet. A word can be saved without any.',
    'deleteExampleTitle': 'Delete example?',
    'deleteExampleBody': '"{sentence}" will be deleted.',
    'wordField': 'Word',
    'meaningField': 'Meaning',
    'topicField': 'Topic',
    'enterWord': 'Enter the word',
    'enterMeaning': 'Enter the meaning',
    // Settings.
    'settingsTitle': 'Settings',
    'language': 'Language',
    'english': 'الإنجليزية',
    'arabic': 'العربية',
    'languageHint':
        'The interface changes right away, and the app remembers your choice next time you open it.',
  };

  static const Map<String, String> _ar = <String, String>{
    'tabWords': 'الكلمات',
    'tabTopics': 'المواضيع',
    'tabFlashcards': 'البطاقات',
    'tabQuiz': 'اختبار',
    'tabSettings': 'الإعدادات',
    'cancel': 'إلغاء',
    'delete': 'حذف',
    'save': 'حفظ',
    'add': 'إضافة',
    'wordsTitle': 'كلماتي',
    'searchHint': 'ابحث بالكلمة أو بالمعنى',
    'clearSearch': 'مسح البحث',
    'all': 'الكل',
    'newWord': 'كلمة جديدة',
    'deleteWordTooltip': 'حذف الكلمة',
    'deleteWordTitle': 'حذف الكلمة؟',
    'deleteWordBody':
        'سيتم حذف "{term}" وكل أمثلتها. لا يمكن التراجع عن هذا.',
    'createTopicFirst': 'أنشئ موضوعًا أولًا، ثم أضف كلمات إليه.',
    'noMatchTitle': 'لا توجد كلمات مطابقة لبحثك',
    'noMatchBody': 'جرّب كلمة أخرى أو معنى آخر أو موضوعًا آخر.',
    'clearFilters': 'مسح عوامل التصفية',
    'noWordsTitle': 'لا توجد كلمات بعد',
    'noWordsBody': 'أضف كلمتك الأولى وستظهر هنا.',
    'topicsTitle': 'المواضيع',
    'newTopic': 'موضوع جديد',
    'renameTopic': 'إعادة تسمية الموضوع',
    'renameTopicTooltip': 'إعادة تسمية الموضوع',
    'deleteTopicTooltip': 'حذف الموضوع',
    'deleteTopicTitle': 'حذف الموضوع؟',
    'deleteTopicEmpty': 'سيتم حذف "{name}". لا يحتوي على كلمات بعد.',
    'deleteTopicWords':
        'سيتم حذف "{name}" مع {count} وكل الأمثلة. لا يمكن التراجع عن هذا.',
    'wordOne': 'كلمة واحدة',
    'wordMany': '{count} كلمات',
    'wordFew': '{count} كلمة',
    'questionCountMany': '{count} سؤالًا',
    'wordSaved': 'تم حفظ الكلمة.',
    'wordDeleted': 'تم حذف الكلمة.',
    'topicSaved': 'تم حفظ الموضوع.',
    'topicDeleted': 'تم حذف الموضوع.',
    'exampleAdded': 'تمت إضافة المثال.',
    'exampleDeleted': 'تم حذف المثال.',
    'topicName': 'اسم الموضوع',
    'enterTopicName': 'أدخل اسم الموضوع',
    'noTopicsTitle': 'لا توجد مواضيع بعد',
    'noTopicsBody': 'أنشئ موضوعًا لتجميع كلماتك فيه.',
    'flashcardsTitle': 'البطاقات',
    'flashcardMeaning': 'المعنى',
    'tapToReveal': 'اضغط على البطاقة لإظهار المعنى',
    'previous': 'السابق',
    'next': 'التالي',
    'noWordsToPractise': 'لا توجد كلمات للمراجعة',
    'flashcardsEmptyAll': 'أضف كلمات من تبويب الكلمات ثم ارجع إلى هنا.',
    'flashcardsEmptyTopic': 'لا يحتوي هذا الموضوع على كلمات بعد.',
    'quizTitle': 'اختبار',
    'quizIntro': 'اختر طريقة الاختبار، ثم ابدأ.',
    'quizType': 'نوع الاختبار',
    'typeMeaningToWord': 'من المعنى إلى الكلمة',
    'typeWordToMeaning': 'من الكلمة إلى المعنى',
    'typeSentenceToWord': 'من الجملة إلى الكلمة',
    'sentenceUnavailable':
        'يحتاج هذا النوع إلى ٣ كلمات على الأقل، ولكل منها جملة مثال.',
    'scope': 'النطاق',
    'allWords': 'كل الكلمات',
    'difficulty': 'الصعوبة',
    'easy': 'سهل - 3 خيارات',
    'medium': 'متوسط - 4 خيارات',
    'hard': 'صعب - ٤ خيارات من الموضوع نفسه',
    'numberOfQuestions': 'عدد الأسئلة',
    'wordsAvailable': 'الكلمات المتاحة في هذا النطاق: {count}',
    'questionCount': '{count} أسئلة',
    'startQuiz': 'ابدأ الاختبار',
    'startHint':
        'الأسئلة تُختار عشوائيًا، وزر المحاولة مرة أخرى يعطيك مجموعة جديدة.',
    'questionOf': 'السؤال {current} من {total}',
    'score': 'النقاط: {score}',
    'promptMeaningToWord': 'أي كلمة تعني',
    'promptWordToMeaning': 'ماذا تعني هذه الكلمة',
    'promptSentenceToWord': 'أي كلمة تناسب الجملة',
    'nextQuestion': 'السؤال التالي',
    'seeResult': 'عرض النتيجة',
    'quizComplete': 'انتهى الاختبار',
    'resultBody': 'أجبت إجابة صحيحة على {score} من {total} أسئلة.',
    'tryAgain': 'حاول مرة أخرى',
    'newQuiz': 'اختبار جديد',
    'notEnoughWords': 'لا توجد كلمات كافية بعد',
    'quizEmptyAll':
        'يحتاج الاختبار إلى ٣ كلمات على الأقل. أضف كلمات من تبويب الكلمات أولًا.',
    'quizEmptyTopic':
        'يحتاج هذا الموضوع إلى ٣ كلمات على الأقل. أضف كلمات إليه أولًا.',
    'wordDetails': 'تفاصيل الكلمة',
    'editWord': 'تعديل الكلمة',
    'wordGone': 'هذه الكلمة لم تعد موجودة.',
    'noTopic': 'بدون موضوع',
    'meaning': 'المعنى',
    'examples': 'الأمثلة',
    'addExample': 'إضافة مثال',
    'noExamples': 'لسه مفيش أمثلة. ضيف أول مثال من تحت.',
    'deleteExampleTooltip': 'حذف المثال',
    'newExample': 'مثال جديد',
    'exampleSentence': 'جملة المثال',
    'enterExample': 'اكتب جملة المثال',
    'exampleFormHint':
        'اكتب جملة واضغط إضافة، والخانة تفضل فاضية للمثال اللي بعده.',
    'exampleSentenceOptional': 'جملة مثال (اختياري)',
    'translationField': 'الترجمة (اختياري)',
    'translationSentence': 'الترجمة',
    'showTranslation': 'إظهار الترجمة',
    'hideTranslation': 'إخفاء الترجمة',
    'meaningArField': 'المعنى بالعربي (اختياري)',
    'meaningArLabel': 'المعنى بالعربي',
    'noteField': 'ملاحظة (اختياري)',
    'noteLabel': 'ملاحظة',
    'noExamplesNew': 'لسه مفيش أمثلة. الكلمة ينفع تتحفظ من غير أمثلة.',
    'deleteExampleTitle': 'حذف المثال؟',
    'deleteExampleBody': 'سيتم حذف "{sentence}".',
    'wordField': 'الكلمة',
    'meaningField': 'المعنى',
    'topicField': 'الموضوع',
    'enterWord': 'أدخل الكلمة',
    'enterMeaning': 'أدخل المعنى',
    'settingsTitle': 'الإعدادات',
    'language': 'اللغة',
    'english': 'English',
    'arabic': 'العربية',
    'languageHint':
        'تتغير الواجهة فورًا، ويتذكر التطبيق اختيارك في المرة القادمة.',
  };
}

/// Right to left for Arabic script, left to right for everything else. Used
/// for the text the user typed, so an Arabic meaning is shaped and aligned
/// correctly inside an English interface and the other way round.
TextDirection directionOf(String text) {
  for (final int code in text.runes) {
    if ((code >= 0x0600 && code <= 0x06FF) ||
        (code >= 0x0750 && code <= 0x077F) ||
        (code >= 0xFB50 && code <= 0xFDFF) ||
        (code >= 0xFE70 && code <= 0xFEFF)) {
      return TextDirection.rtl;
    }
  }
  return TextDirection.ltr;
}

/// Holds the chosen language, saves it, and tells the app to rebuild.
class LanguageController extends ChangeNotifier {
  LanguageController._();

  static final LanguageController instance = LanguageController._();

  static const String _settingKey = 'language';

  String _code = 'en';

  String get code => _code;

  AppStrings get strings => AppStrings(_code);

  /// Reads the saved language once, before the first frame.
  Future<void> load() async {
    final String? saved = await DbHelper.instance.getSetting(_settingKey);
    if (saved == 'en' || saved == 'ar') {
      _code = saved!;
      notifyListeners();
    }
  }

  Future<void> setLanguage(String code) async {
    if (code == _code) {
      return;
    }
    _code = code;
    notifyListeners();
    await DbHelper.instance.setSetting(_settingKey, code);
  }
}

/// Makes the chosen language available to every screen and rebuilds them when
/// it changes.
class LanguageScope extends InheritedNotifier<LanguageController> {
  const LanguageScope({
    super.key,
    required LanguageController controller,
    required super.child,
  }) : super(notifier: controller);

  static LanguageController of(BuildContext context) {
    final LanguageScope? scope =
        context.dependOnInheritedWidgetOfExactType<LanguageScope>();
    return scope?.notifier ?? LanguageController.instance;
  }
}

/// Shorthand used at the top of every build method.
AppStrings stringsOf(BuildContext context) => LanguageScope.of(context).strings;
