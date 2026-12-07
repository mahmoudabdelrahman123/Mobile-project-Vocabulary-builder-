import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../models/example_model.dart';
import '../models/topic_model.dart';
import '../models/word_model.dart';
import '../strings.dart';

/// Shows one word with its examples and lets the user edit or delete it.
class WordDetailsScreen extends StatefulWidget {
  const WordDetailsScreen({super.key, required this.wordId});

  final int wordId;

  @override
  State<WordDetailsScreen> createState() => _WordDetailsScreenState();
}

class _WordDetailsScreenState extends State<WordDetailsScreen> {
  Word? _word;
  List<WordExample> _examples = <WordExample>[];
  List<Topic> _topics = <Topic>[];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final Word? word = await DbHelper.instance.getWord(widget.wordId);
    final List<WordExample> examples =
        await DbHelper.instance.getExamplesForWord(widget.wordId);
    final List<Topic> topics = await DbHelper.instance.getTopics();
    if (!mounted) return;
    setState(() {
      _word = word;
      _examples = examples;
      _topics = topics;
      _isLoading = false;
    });
  }

  Future<void> _editWord() async {
    final Word? word = _word;
    if (word == null) return;
    final bool saved = await showWordFormDialog(
      context,
      topics: _topics,
      word: word,
    );
    if (saved) {
      await _loadData();
    }
  }

  Future<void> _deleteWord() async {
    final Word? word = _word;
    if (word == null) return;

    final AppStrings s = stringsOf(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(s.t('deleteWordTitle')),
          content: Text(s.t('deleteWordBody', <String, String>{
            'term': word.term,
          })),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(s.t('cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(s.t('delete')),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;

    await DbHelper.instance.deleteWord(word.id!);
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _addExample() async {
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    String draft = '';

    final String? sentence = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(stringsOf(context).t('newExample')),
          content: Form(
            key: formKey,
            child: TextFormField(
              autofocus: true,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: stringsOf(context).t('exampleSentence'),
                border: const OutlineInputBorder(),
              ),
              onChanged: (String value) => draft = value,
              validator: (String? value) {
                if (value == null || value.trim().isEmpty) {
                  return stringsOf(context).t('enterExample');
                }
                return null;
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(stringsOf(context).t('cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, draft.trim());
                }
              },
              child: Text(stringsOf(context).t('add')),
            ),
          ],
        );
      },
    );

    if (sentence == null) return;
    await DbHelper.instance.insertExample(
      WordExample(wordId: widget.wordId, sentence: sentence),
    );
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(stringsOf(context).t('exampleAdded'))),
    );
  }

  Future<void> _deleteExample(WordExample example) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(stringsOf(context).t('deleteExampleTitle')),
          content: Text(stringsOf(context)
              .t('deleteExampleBody', <String, String>{
            'sentence': example.sentence,
          })),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(stringsOf(context).t('cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(stringsOf(context).t('delete')),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;

    await DbHelper.instance.deleteExample(example.id!);
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(stringsOf(context).t('exampleDeleted'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Word? word = _word;
    return Scaffold(
      appBar: AppBar(
        title: Text(word?.term ?? stringsOf(context).t('wordDetails')),
        actions: <Widget>[
          if (word != null)
            IconButton(
              tooltip: stringsOf(context).t('editWord'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: _editWord,
            ),
          if (word != null)
            IconButton(
              tooltip: stringsOf(context).t('deleteWordTooltip'),
              icon: const Icon(Icons.delete_outline),
              color: Theme.of(context).colorScheme.error,
              onPressed: _deleteWord,
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final Word? word = _word;
    if (word == null) {
      return Center(child: Text(stringsOf(context).t('wordGone')));
    }

    final Color accent = Topic.accentFor(word.topicId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        // The word and its Arabic meaning share one line. They sit on the
        // same alphabetic baseline and use the same size, so the pair reads as
        // deliberate rather than as two pieces dropped next to each other.
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Flexible(
              child: Text(
                word.term,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            if ((word.meaningAr ?? '').trim().isNotEmpty) ...<Widget>[
              const SizedBox(width: 14),
              Flexible(
                child: Text(
                  word.meaningAr!,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Chip(
            avatar: Icon(Icons.folder_outlined, size: 18, color: accent),
            label: Text(word.topicName ?? stringsOf(context).t('noTopic')),
            backgroundColor: accent.withValues(alpha: 0.16),
            side: BorderSide(color: accent.withValues(alpha: 0.45)),
            labelStyle: TextStyle(color: accent, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          stringsOf(context).t('meaning'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(word.meaning, style: Theme.of(context).textTheme.bodyLarge),
        // The note is a quiet line under the meaning, not a second card: one
        // surface per screen is calmer than a stack of boxes.
        if ((word.note ?? '').trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          Text(
            stringsOf(context).t('noteLabel'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            word.note!,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 24),
        Text(
          stringsOf(context).t('examples'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        // Every example for this word lives on one card: numbered, with its
        // own delete button, and the add button at the bottom of the same card.
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (_examples.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    stringsOf(context).t('noExamples'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (int i = 0; i < _examples.length; i++)
                  _ExampleRow(
                    number: i + 1,
                    example: _examples[i],
                    onDelete: () => _deleteExample(_examples[i]),
                  ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _addExample,
                    icon: const Icon(Icons.add),
                    label: Text(stringsOf(context).t('addExample')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The form used to create a new word and to edit an existing one.
///
/// Returns true when the word was saved to the database.
Future<bool> showWordFormDialog(
  BuildContext context, {
  required List<Topic> topics,
  Word? word,
}) async {
  if (topics.isEmpty) {
    return false;
  }

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController exampleController = TextEditingController();
  final TextEditingController translationController = TextEditingController();
  String term = word?.term ?? '';
  String meaning = word?.meaning ?? '';
  String meaningAr = word?.meaningAr ?? '';
  String note = word?.note ?? '';
  int? topicId = word?.topicId ?? topics.first.id;

  // Examples already stored for this word, and the ones typed in the form
  // during this visit. Removing a saved one only marks it here; the database
  // is touched after the user saves the word.
  final List<WordExample> savedExamples = word == null
      ? <WordExample>[]
      : await DbHelper.instance.getExamplesForWord(word.id!);
  final List<WordExample> newExamples = <WordExample>[];
  final Set<int> removedExampleIds = <int>{};

  if (!context.mounted) {
    return false;
  }

  final bool? saved = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(
        builder: (BuildContext dialogContext, StateSetter setDialogState) {
          // Keeps what was typed and clears the field, so the next example can
          // be written straight away instead of replacing the last one.
          void addTypedExample() {
            final String text = exampleController.text.trim();
            if (text.isEmpty) {
              return;
            }
            final String translation = translationController.text.trim();
            setDialogState(() {
              newExamples.add(
                WordExample(
                  wordId: word?.id ?? 0,
                  sentence: text,
                  translation: translation.isEmpty ? null : translation,
                ),
              );
              exampleController.clear();
              translationController.clear();
            });
          }

          return AlertDialog(
            title: Text(
              stringsOf(context).t(word == null ? 'newWord' : 'editWord'),
            ),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextFormField(
                      initialValue: term,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: stringsOf(context).t('wordField'),
                        border: const OutlineInputBorder(),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                      onChanged: (String value) => term = value,
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return stringsOf(context).t('enterWord');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: meaning,
                      decoration: InputDecoration(
                        labelText: stringsOf(context).t('meaningField'),
                        border: const OutlineInputBorder(),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                      onChanged: (String value) => meaning = value,
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return stringsOf(context).t('enterMeaning');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: meaningAr,
                      textDirection: TextDirection.rtl,
                      decoration: InputDecoration(
                        labelText: stringsOf(context).t('meaningArField'),
                        border: const OutlineInputBorder(),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                      onChanged: (String value) => meaningAr = value,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: note,
                      decoration: InputDecoration(
                        labelText: stringsOf(context).t('noteField'),
                        border: const OutlineInputBorder(),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                      onChanged: (String value) => note = value,
                    ),
                    const SizedBox(height: 12),
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: stringsOf(context).t('topicField'),
                        border: const OutlineInputBorder(),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          isExpanded: true,
                          value: topicId,
                          items: topics
                              .map(
                                (Topic topic) => DropdownMenuItem<int>(
                                  value: topic.id,
                                  child: Text(topic.name),
                                ),
                              )
                              .toList(),
                          onChanged: (int? value) => topicId = value,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        stringsOf(context).t('examples'),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        stringsOf(context).t('exampleFormHint'),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: exampleController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText:
                            stringsOf(context).t('exampleSentenceOptional'),
                        border: const OutlineInputBorder(),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: translationController,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (String _) => addTypedExample(),
                      decoration: InputDecoration(
                        labelText: stringsOf(context).t('translationField'),
                        border: const OutlineInputBorder(),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FilledButton.tonal(
                        onPressed: addTypedExample,
                        child: Text(stringsOf(context).t('add')),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (savedExamples
                            .where((WordExample example) =>
                                !removedExampleIds.contains(example.id))
                            .isEmpty &&
                        newExamples.isEmpty)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          stringsOf(context).t('noExamplesNew'),
                          style: TextStyle(
                            fontSize: 13,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (final WordExample example in savedExamples)
                            if (!removedExampleIds.contains(example.id))
                              _FormExampleRow(
                                sentence: example.sentence,
                                onRemove: () => setDialogState(
                                  () => removedExampleIds.add(example.id!),
                                ),
                              ),
                          for (int i = 0; i < newExamples.length; i++)
                            _FormExampleRow(
                              sentence: newExamples[i].sentence,
                              onRemove: () => setDialogState(
                                () => newExamples.removeAt(i),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(stringsOf(context).t('cancel')),
              ),
              FilledButton(
                onPressed: () {
                  // A sentence typed but not added with the button is still
                  // saved, so nothing the user wrote is lost on Save.
                  if (exampleController.text.trim().isNotEmpty) {
                    addTypedExample();
                  }
                  if (formKey.currentState!.validate()) {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: Text(stringsOf(context).t('save')),
              ),
            ],
          );
        },
      );
    },
  );

  if (saved != true) {
    return false;
  }

  final int selectedTopicId = topicId ?? topics.first.id!;
  final String trimmedTerm = term.trim();
  final String trimmedMeaning = meaning.trim();

  // The two optional fields are stored as NULL when the user leaves them
  // empty, so the app can tell "no Arabic meaning" from "an empty one".
  final String trimmedMeaningAr = meaningAr.trim();
  final String trimmedNote = note.trim();

  final int wordId;
  if (word == null) {
    wordId = await DbHelper.instance.insertWord(
      Word(
        topicId: selectedTopicId,
        term: trimmedTerm,
        meaning: trimmedMeaning,
        meaningAr: trimmedMeaningAr.isEmpty ? null : trimmedMeaningAr,
        note: trimmedNote.isEmpty ? null : trimmedNote,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
  } else {
    wordId = word.id!;
    await DbHelper.instance.updateWord(
      Word(
        id: word.id,
        topicId: selectedTopicId,
        term: trimmedTerm,
        meaning: trimmedMeaning,
        meaningAr: trimmedMeaningAr.isEmpty ? null : trimmedMeaningAr,
        note: trimmedNote.isEmpty ? null : trimmedNote,
        createdAt: word.createdAt,
      ),
    );
  }

  for (final int exampleId in removedExampleIds) {
    await DbHelper.instance.deleteExample(exampleId);
  }
  for (final WordExample example in newExamples) {
    await DbHelper.instance.insertExample(
      WordExample(
        wordId: wordId,
        sentence: example.sentence,
        translation: example.translation,
      ),
    );
  }

  return true;
}

/// One example inside the word form: its sentence and a button to drop it.
class _FormExampleRow extends StatelessWidget {
  const _FormExampleRow({required this.sentence, required this.onRemove});

  final String sentence;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.format_quote,
          size: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(sentence, style: const TextStyle(fontSize: 13)),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: stringsOf(context).t('deleteExampleTooltip'),
          icon: const Icon(Icons.close, size: 18),
          color: Theme.of(context).colorScheme.error,
          onPressed: onRemove,
        ),
      ],
    );
  }
}

/// One example on the details card: the sentence, its delete button, and a
/// button that reveals the translation when the example has one.
class _ExampleRow extends StatefulWidget {
  const _ExampleRow({
    required this.number,
    required this.example,
    required this.onDelete,
  });

  final int number;
  final WordExample example;
  final VoidCallback onDelete;

  @override
  State<_ExampleRow> createState() => _ExampleRowState();
}

class _ExampleRowState extends State<_ExampleRow> {
  bool _showTranslation = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String translation = (widget.example.translation ?? '').trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _ExampleNumber(number: widget.number),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  widget.example.sentence,
                  style: const TextStyle(fontSize: 15, height: 1.35),
                ),
                if (translation.isNotEmpty) ...<Widget>[
                  if (_showTranslation) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      translation,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(0, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => setState(
                        () => _showTranslation = !_showTranslation,
                      ),
                      icon: Icon(
                        _showTranslation
                            ? Icons.visibility_off_outlined
                            : Icons.translate,
                        size: 16,
                      ),
                      label: Text(
                        stringsOf(context).t(
                          _showTranslation ? 'hideTranslation' : 'showTranslation',
                        ),
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: stringsOf(context).t('deleteExampleTooltip'),
            icon: const Icon(Icons.delete_outline),
            color: scheme.error,
            onPressed: widget.onDelete,
          ),
        ],
      ),
    );
  }
}

/// The small round number in front of each example on the details card.
class _ExampleNumber extends StatelessWidget {
  const _ExampleNumber({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: 13,
      backgroundColor: scheme.surfaceContainerHighest,
      child: Text(
        stringsOf(context).number('$number'),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
