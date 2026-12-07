import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../models/example_model.dart';
import '../models/topic_model.dart';
import '../models/word_model.dart';
import '../strings.dart';

/// The three ways a question can be asked.
enum QuizType { meaningToWord, wordToMeaning, sentenceToWord }

/// How many options a question shows, and where the wrong ones come from.
enum QuizDifficulty { easy, medium, hard }

/// One prepared question: the word being asked about, the text shown as the
/// prompt, and the options to choose from.
class _QuizQuestion {
  final Word answer;
  final String prompt;
  final List<Word> options;

  _QuizQuestion({
    required this.answer,
    required this.prompt,
    required this.options,
  });
}

/// Quiz tab: first a setup screen (type, scope, difficulty, length), then the
/// questions, then the score.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  /// Green used for a correct answer.
  static const Color _correct = Color(0xFF34D399);

  final math.Random _random = math.Random();

  List<Topic> _topics = <Topic>[];
  List<Word> _allWords = <Word>[];

  /// Every usable example sentence per word, with the word itself replaced by
  /// a blank. Only sentences that really contain the word are kept, so the
  /// question never gives the answer away.
  Map<int, List<String>> _sentencesByWord = <int, List<String>>{};

  bool _isLoading = true;

  // Setup choices.
  QuizType _type = QuizType.meaningToWord;
  int? _scopeTopicId;
  QuizDifficulty _difficulty = QuizDifficulty.easy;
  int _questionCount = 5;

  // The quiz in progress.
  bool _isStarted = false;
  bool _isFinished = false;
  List<_QuizQuestion> _questions = <_QuizQuestion>[];
  int _questionIndex = 0;
  int _score = 0;
  int? _selectedOptionIndex;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final List<Topic> topics = await DbHelper.instance.getTopics();
    final List<Word> words = await DbHelper.instance.getWords();

    final Map<int, List<String>> sentences = <int, List<String>>{};
    for (final Word word in words) {
      final List<WordExample> examples =
          await DbHelper.instance.getExamplesForWord(word.id!);
      final List<String> blanked = <String>[];
      for (final WordExample example in examples) {
        final String? sentence = _blankOut(example.sentence, word.term);
        if (sentence != null) {
          blanked.add(sentence);
        }
      }
      if (blanked.isNotEmpty) {
        sentences[word.id!] = blanked;
      }
    }

    if (!mounted) return;
    setState(() {
      _topics = topics;
      _allWords = words;
      _sentencesByWord = sentences;
      _isLoading = false;
    });
  }

  /// Replaces every whole-word match of [term] in [sentence] with a blank.
  /// Returns null when the sentence does not contain the word at all, so the
  /// question would give the answer away.
  String? _blankOut(String sentence, String term) {
    final String target = term.toLowerCase().trim();
    final List<String> parts = sentence.split(' ');
    bool found = false;
    for (int i = 0; i < parts.length; i++) {
      // \p{L} keeps any letter, so an Arabic word blanks out exactly like a
      // Latin one. Punctuation around the word is dropped before comparing.
      final String cleaned = parts[i]
          .toLowerCase()
          .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');
      if (cleaned == target) {
        parts[i] = '_____';
        found = true;
      }
    }
    return found ? parts.join(' ') : null;
  }

  /// Every word in the chosen scope, before the quiz type is applied.
  List<Word> _wordsInScope() {
    return _allWords
        .where((Word word) =>
            _scopeTopicId == null || word.topicId == _scopeTopicId)
        .toList();
  }

  /// Words in scope that can actually be asked with the current type.
  List<Word> _wordsForType(List<Word> scope) {
    if (_type == QuizType.sentenceToWord) {
      return scope
          .where((Word word) => _sentencesByWord.containsKey(word.id))
          .toList();
    }
    return scope;
  }

  /// The lengths offered for this pool: 5, 10 or 15, never more than the pool.
  List<int> _countOptions(int poolSize) {
    final List<int> options = <int>[];
    for (final int value in <int>[5, 10, 15]) {
      if (value <= poolSize) {
        options.add(value);
      }
    }
    if (options.isEmpty && poolSize > 0) {
      options.add(poolSize);
    }
    return options;
  }

  /// The length that will really be used, so the dropdown always shows a
  /// number that exists for the current scope.
  int _effectiveCount(List<Word> scope) {
    final List<int> options = _countOptions(_wordsForType(scope).length);
    if (options.contains(_questionCount)) {
      return _questionCount;
    }
    return options.isEmpty ? 0 : options.last;
  }

  /// Builds a fresh round from the current setup choices.
  void _beginQuiz() {
    final List<Word> scope = _wordsInScope();
    final List<Word> pool = _wordsForType(scope);
    final int count = _effectiveCount(scope);

    _score = 0;
    _questionIndex = 0;
    _selectedOptionIndex = null;
    _isFinished = false;
    _isStarted = true;

    final List<Word> shuffled = List<Word>.from(pool)..shuffle(_random);
    final List<Word> chosen =
        shuffled.take(math.min(count, shuffled.length)).toList();

    final int optionCount = _difficulty == QuizDifficulty.easy ? 3 : 4;

    final List<_QuizQuestion> questions = <_QuizQuestion>[];
    for (final Word answer in chosen) {
      final List<Word> options = <Word>[answer];
      options.addAll(_pickWrongOptions(answer, scope, optionCount - 1));
      options.shuffle(_random);

      questions.add(_QuizQuestion(
        answer: answer,
        prompt: _promptFor(answer),
        options: options,
      ));
    }

    _questions = questions;
  }

  /// Picks the wrong answers for one question.
  ///
  /// Two rules apply to every type and every difficulty.
  ///
  /// 1. A wrong option is always written in the same script as the correct
  ///    option, so one question never mixes Arabic and Latin words. If the
  ///    chosen topic has too few words of that script, the whole word list is
  ///    used instead, and if even that is too small the question shows fewer
  ///    options rather than an option in the other script.
  /// 2. Hard makes the wrong answers harder to rule out: the answer's own topic
  ///    comes first, and among those words the option text closest in length to
  ///    the correct option is used. Easy and medium only shuffle.
  List<Word> _pickWrongOptions(Word answer, List<Word> scope, int count) {
    final String correctLabel = _optionLabel(answer);
    final TextDirection script = directionOf(correctLabel);

    final List<Word> candidates = scope
        .where((Word word) =>
            word.term != answer.term &&
            directionOf(_optionLabel(word)) == script)
        .toList();

    if (candidates.length < count) {
      // Widen to the whole word list before showing fewer options.
      for (final Word word in _allWords) {
        if (candidates.length >= count) {
          break;
        }
        final bool alreadyThere =
            candidates.any((Word other) => other.id == word.id);
        if (word.term == answer.term || alreadyThere) {
          continue;
        }
        if (directionOf(_optionLabel(word)) == script) {
          candidates.add(word);
        }
      }
    }

    if (_difficulty == QuizDifficulty.hard) {
      final int correctLength = correctLabel.length;
      candidates.sort((Word a, Word b) {
        final bool aSameTopic = a.topicId == answer.topicId;
        final bool bSameTopic = b.topicId == answer.topicId;
        if (aSameTopic != bSameTopic) {
          return aSameTopic ? -1 : 1;
        }
        final int aGap = (_optionLabel(a).length - correctLength).abs();
        final int bGap = (_optionLabel(b).length - correctLength).abs();
        return aGap.compareTo(bGap);
      });
    } else {
      candidates.shuffle(_random);
    }

    return candidates.take(count).toList();
  }

  /// What the question card shows for this word. At hard difficulty a sentence
  /// question uses the longest example sentence available, which leaves less
  /// of the sentence around the blank to guess from.
  String _promptFor(Word word) {
    if (_type == QuizType.meaningToWord) {
      return word.meaning;
    }
    if (_type == QuizType.wordToMeaning) {
      return word.term;
    }
    final List<String> sentences = _sentencesByWord[word.id] ?? <String>[];
    if (sentences.isEmpty) {
      return word.meaning;
    }
    if (_difficulty == QuizDifficulty.hard) {
      String longest = sentences.first;
      for (final String sentence in sentences) {
        if (sentence.length > longest.length) {
          longest = sentence;
        }
      }
      return longest;
    }
    return sentences.first;
  }

  /// The label above the prompt, which changes with the quiz type.
  String _promptLabel() {
    final AppStrings s = stringsOf(context);
    if (_type == QuizType.meaningToWord) {
      return s.t('promptMeaningToWord');
    }
    if (_type == QuizType.wordToMeaning) {
      return s.t('promptWordToMeaning');
    }
    return s.t('promptSentenceToWord');
  }

  /// Options show the term, except in word-to-meaning where they show meanings.
  String _optionLabel(Word word) {
    return _type == QuizType.wordToMeaning ? word.meaning : word.term;
  }

  List<Word> _options() => _questions[_questionIndex].options;

  void _answer(int optionIndex) {
    if (_selectedOptionIndex != null) {
      return;
    }
    setState(() {
      _selectedOptionIndex = optionIndex;
      if (_options()[optionIndex].term ==
          _questions[_questionIndex].answer.term) {
        _score = _score + 1;
      }
    });
  }

  void _nextQuestion() {
    if (_questionIndex + 1 >= _questions.length) {
      setState(() => _isFinished = true);
      return;
    }
    setState(() {
      _questionIndex = _questionIndex + 1;
      _selectedOptionIndex = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(stringsOf(context).t('quizTitle'))),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(),
    );
  }

  Widget _buildBody() {
    final List<Word> scope = _wordsInScope();
    if (scope.length < 3) {
      return _emptyState();
    }
    if (!_isStarted) {
      return _buildSetup(scope);
    }
    if (_isFinished) {
      return _buildResult();
    }
    return _buildQuestion();
  }

  // ---------------------------------------------------------------- setup

  /// Shared decoration for the four setup fields: a floating label, roomy
  /// padding so the rows are comfortable to tap, and the theme's colours.
  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    );
  }

  Widget _buildSetup(List<Word> scope) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppStrings s = stringsOf(context);
    final int usable = _wordsForType(scope).length;
    final bool sentenceAvailable =
        _type == QuizType.sentenceToWord || usable >= 3;
    final List<int> counts = _countOptions(usable);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 36),
            ),
            // Centred inside the page, so the leftover space is split above and
            // below the card instead of piling up at the bottom.
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  s.t('quizIntro'),
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        DropdownButtonFormField<QuizType>(
                          value: _type,
                          isExpanded: true,
                          decoration: _fieldDecoration(s.t('quizType')),
                          items: <DropdownMenuItem<QuizType>>[
                            DropdownMenuItem<QuizType>(
                              value: QuizType.meaningToWord,
                              child: Text(s.t('typeMeaningToWord')),
                            ),
                            DropdownMenuItem<QuizType>(
                              value: QuizType.wordToMeaning,
                              child: Text(s.t('typeWordToMeaning')),
                            ),
                            DropdownMenuItem<QuizType>(
                              value: QuizType.sentenceToWord,
                              enabled: sentenceAvailable,
                              child: Text(s.t('typeSentenceToWord')),
                            ),
                          ],
                          onChanged: (QuizType? type) {
                            if (type == null) return;
                            setState(() => _type = type);
                          },
                        ),
                        if (!sentenceAvailable) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            s.t('sentenceUnavailable'),
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        DropdownButtonFormField<int?>(
                          value: _scopeTopicId,
                          isExpanded: true,
                          decoration: _fieldDecoration(s.t('scope')),
                          items: <DropdownMenuItem<int?>>[
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text(s.t('allWords')),
                            ),
                            for (final Topic topic in _topics)
                              DropdownMenuItem<int?>(
                                value: topic.id,
                                child: Text(topic.name),
                              ),
                          ],
                          onChanged: (int? topicId) {
                            setState(() {
                              _scopeTopicId = topicId;
                              // The sentence type may not survive a smaller scope.
                              if (_type == QuizType.sentenceToWord) {
                                final List<Word> scoped = _allWords
                                    .where((Word word) =>
                                        topicId == null ||
                                        word.topicId == topicId)
                                    .toList();
                                final int sentences = scoped
                                    .where((Word word) => _sentencesByWord
                                        .containsKey(word.id))
                                    .length;
                                if (sentences < 3) {
                                  _type = QuizType.meaningToWord;
                                }
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 18),
                        DropdownButtonFormField<QuizDifficulty>(
                          value: _difficulty,
                          isExpanded: true,
                          decoration: _fieldDecoration(s.t('difficulty')),
                          items: <DropdownMenuItem<QuizDifficulty>>[
                            DropdownMenuItem<QuizDifficulty>(
                              value: QuizDifficulty.easy,
                              child: Text(s.t('easy')),
                            ),
                            DropdownMenuItem<QuizDifficulty>(
                              value: QuizDifficulty.medium,
                              child: Text(s.t('medium')),
                            ),
                            DropdownMenuItem<QuizDifficulty>(
                              value: QuizDifficulty.hard,
                              child: Text(s.t('hard')),
                            ),
                          ],
                          onChanged: (QuizDifficulty? difficulty) {
                            if (difficulty == null) return;
                            setState(() => _difficulty = difficulty);
                          },
                        ),
                        const SizedBox(height: 18),
                        DropdownButtonFormField<int>(
                          value: _effectiveCount(scope),
                          isExpanded: true,
                          decoration:
                              _fieldDecoration(s.t('numberOfQuestions'))
                                  .copyWith(
                            helperText: s.t('wordsAvailable',
                                <String, String>{'count': '$usable'}),
                            helperStyle:
                                TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          items: <DropdownMenuItem<int>>[
                            for (final int count in counts)
                              DropdownMenuItem<int>(
                                value: count,
                                child: Text(s.questionCountText(count)),
                              ),
                          ],
                          onChanged: (int? count) {
                            if (count == null) return;
                            setState(() => _questionCount = count);
                          },
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            onPressed: () => setState(_beginQuiz),
                            child: Text(
                              s.t('startQuiz'),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.t('startHint'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------- questions

  Widget _buildQuestion() {
    final _QuizQuestion question = _questions[_questionIndex];
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppStrings s = stringsOf(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              s.t('questionOf', <String, String>{
                'current': '${_questionIndex + 1}',
                'total': '${_questions.length}',
              }),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            Text(
              s.t('score', <String, String>{'score': '$_score'}),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: scheme.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (_questionIndex + 1) / _questions.length,
            minHeight: 6,
            backgroundColor: scheme.surfaceContainerHighest,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _promptLabel(),
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                    color: scheme.secondary,
                  ),
                ),
                const SizedBox(height: 14),
                // The prompt itself takes its direction from the text, so an
                // Arabic meaning is right-aligned and joined up correctly.
                Text(
                  question.prompt,
                  textAlign: TextAlign.start,
                  textDirection: directionOf(question.prompt),
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(height: 1.35, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < question.options.length; i++) ...<Widget>[
          _buildOption(i),
          const SizedBox(height: 10),
        ],
        if (_selectedOptionIndex != null) ...<Widget>[
          const SizedBox(height: 6),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _nextQuestion,
              child: Text(
                _questionIndex + 1 >= _questions.length
                    ? s.t('seeResult')
                    : s.t('nextQuestion'),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// One answer row. Before answering it is outlined; after answering the
  /// correct row turns green and a wrong pick turns red. The row follows the
  /// direction of its text, so Arabic options start from the right.
  Widget _buildOption(int index) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool answered = _selectedOptionIndex != null;
    final bool isCorrect =
        _options()[index].term == _questions[_questionIndex].answer.term;
    final bool isPicked = _selectedOptionIndex == index;
    final String label = _optionLabel(_options()[index]);
    final TextDirection direction = directionOf(label);

    Color borderColor = scheme.outline;
    Color background = scheme.surfaceContainerLow;
    Color textColor = scheme.onSurface;

    if (answered && isCorrect) {
      borderColor = _correct;
      background = _correct.withValues(alpha: 0.16);
      textColor = _correct;
    } else if (answered && isPicked) {
      borderColor = scheme.error;
      background = scheme.error.withValues(alpha: 0.16);
      textColor = scheme.error;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: answered ? null : () => _answer(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          textDirection: direction,
          children: <Widget>[
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                String.fromCharCode(65 + index),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.start,
                textDirection: direction,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            if (answered && isCorrect)
              const Icon(Icons.check_circle, size: 20, color: _correct),
            if (answered && isPicked && !isCorrect)
              Icon(Icons.cancel, size: 20, color: scheme.error),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- result

  Widget _buildResult() {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppStrings s = stringsOf(context);
    final int total = _questions.length;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.emoji_events_outlined,
                    size: 34,
                    color: scheme.secondary,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  s.t('quizComplete'),
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                // Kept left to right, so "3 / 5" never reads as "5 / 3" in
                // an Arabic interface.
                Text(
                  '${s.number('$_score')} / ${s.number('$total')}',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.t('resultBody', <String, String>{
                    'score': '$_score',
                    'total': '$total',
                  }),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () => setState(_beginQuiz),
                    icon: const Icon(Icons.refresh),
                    label: Text(s.t('tryAgain')),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      _isStarted = false;
                      _isFinished = false;
                    }),
                    child: Text(s.t('newQuiz')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppStrings s = stringsOf(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.quiz_outlined,
                size: 40,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              s.t('notEnoughWords'),
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              _scopeTopicId == null
                  ? s.t('quizEmptyAll')
                  : s.t('quizEmptyTopic'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
