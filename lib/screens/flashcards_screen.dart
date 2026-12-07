import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../models/topic_model.dart';
import '../models/word_model.dart';
import '../strings.dart';

/// Flashcards tab: one word at a time, tap the card to flip it over.
class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  List<Word> _words = <Word>[];
  List<Topic> _topics = <Topic>[];
  int? _selectedTopicId;
  int _currentIndex = 0;
  bool _showMeaning = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final List<Topic> topics = await DbHelper.instance.getTopics();
    final List<Word> words = await DbHelper.instance.getWords(
      topicId: _selectedTopicId,
    );
    if (!mounted) return;
    setState(() {
      _topics = topics;
      _words = words;
      if (_currentIndex >= words.length) {
        _currentIndex = 0;
      }
      _isLoading = false;
    });
  }

  Future<void> _loadWords() async {
    final List<Word> words = await DbHelper.instance.getWords(
      topicId: _selectedTopicId,
    );
    if (!mounted) return;
    setState(() => _words = words);
  }

  void _selectTopic(int? topicId) {
    setState(() {
      _selectedTopicId = topicId;
      _currentIndex = 0;
      _showMeaning = false;
    });
    _loadWords();
  }

  void _nextWord() {
    setState(() {
      _currentIndex = _currentIndex + 1;
      _showMeaning = false;
    });
  }

  void _previousWord() {
    setState(() {
      _currentIndex = _currentIndex - 1;
      _showMeaning = false;
    });
  }

  void _flipCard() {
    setState(() => _showMeaning = !_showMeaning);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(stringsOf(context).t('flashcardsTitle'))),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: <Widget>[
                const SizedBox(height: 8),
                _buildTopicFilter(),
                Expanded(child: _buildCard()),
                if (_words.isNotEmpty) _buildControls(),
                const SizedBox(height: 16),
              ],
            ),
    );
  }

  Widget _buildTopicFilter() {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: <Widget>[
          _buildTopicChip(
            label: stringsOf(context).t('all'),
            selected: _selectedTopicId == null,
            onTap: () => _selectTopic(null),
          ),
          for (final Topic topic in _topics) ...<Widget>[
            const SizedBox(width: 8),
            _buildTopicChip(
              label: topic.name,
              selected: _selectedTopicId == topic.id,
              onTap: () => _selectTopic(topic.id),
            ),
          ],
        ],
      ),
    );
  }

  /// One filter chip. The selected one is filled violet with a white label,
  /// the others stay outlined with muted text.
  Widget _buildTopicChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: scheme.primary,
      backgroundColor: Colors.transparent,
      side: BorderSide(color: selected ? scheme.primary : scheme.outline),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : scheme.onSurfaceVariant,
      ),
      onSelected: (_) => onTap(),
    );
  }

  Widget _buildCard() {
    if (_words.isEmpty) {
      return _emptyState();
    }

    final Word word = _words[_currentIndex];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // The card keeps a card-like size instead of stretching to fill the
        // page, and stays centred in the space that is left.
        final double maxCardHeight = constraints.maxHeight * 0.58;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: 240,
                maxHeight: maxCardHeight,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                // The new face swings in from 90 degrees, which reads as a flip.
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return AnimatedBuilder(
                    animation: animation,
                    builder: (BuildContext context, Widget? animatedChild) {
                      final double angle = (1 - animation.value) * (math.pi / 2);
                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateY(angle),
                        child: animatedChild,
                      );
                    },
                    child: child,
                  );
                },
                child: _buildCardFace(word),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCardFace(Word word) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    final List<Widget> face = _showMeaning
        ? <Widget>[
            Text(
              stringsOf(context).t('flashcardMeaning'),
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
                color: scheme.secondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              word.meaning,
              textAlign: TextAlign.center,
              textDirection: directionOf(word.meaning),
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(height: 1.35, fontWeight: FontWeight.w600),
            ),
            // The Arabic meaning is the second half of the same pair: same
            // label style and the same text size, so the two read as one
            // answer instead of two loose lines.
            if ((word.meaningAr ?? '').trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 22),
              Text(
                stringsOf(context).t('meaningArLabel').toUpperCase(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                word.meaningAr!,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ]
        : <Widget>[
            Text(
              word.term,
              textAlign: TextAlign.center,
              textDirection: directionOf(word.term),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
            ),
            const SizedBox(height: 18),
            Text(
              stringsOf(context).t('tapToReveal'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ];

    return Card(
      key: ValueKey<bool>(_showMeaning),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _flipCard,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ...face,
                  const SizedBox(height: 28),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Topic.accentFor(word.topicId),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        word.topicName ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
                Icons.style_outlined,
                size: 40,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              s.t('noWordsToPractise'),
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              _selectedTopicId == null
                  ? s.t('flashcardsEmptyAll')
                  : s.t('flashcardsEmptyTopic'),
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

  Widget _buildControls() {
    final bool isFirst = _currentIndex == 0;
    final bool isLast = _currentIndex == _words.length - 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          OutlinedButton.icon(
            onPressed: isFirst ? null : _previousWord,
            icon: const Icon(Icons.chevron_left),
            label: Text(stringsOf(context).t('previous')),
          ),
          Text(
            '${stringsOf(context).number('${_currentIndex + 1}')} / '
            '${stringsOf(context).number('${_words.length}')}',
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          FilledButton.icon(
            onPressed: isLast ? null : _nextWord,
            icon: const Icon(Icons.chevron_right),
            label: Text(stringsOf(context).t('next')),
          ),
        ],
      ),
    );
  }
}
