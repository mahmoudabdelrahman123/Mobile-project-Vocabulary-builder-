import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../models/topic_model.dart';
import '../models/word_model.dart';
import '../strings.dart';
import 'word_details_screen.dart';

/// Words tab: every word in the database, with search, topic filter and delete.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Word> _words = <Word>[];
  List<Topic> _topics = <Topic>[];
  String _searchText = '';
  int? _selectedTopicId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Reads the topics and the words that match the current search and filter.
  /// Called again after every change so the list is never out of date.
  Future<void> _loadData() async {
    final List<Topic> topics = await DbHelper.instance.getTopics();
    // The selected topic may have been deleted on the Topics tab.
    final bool topicExists = _selectedTopicId == null ||
        topics.any((Topic topic) => topic.id == _selectedTopicId);
    if (!topicExists) {
      _selectedTopicId = null;
    }

    final List<Word> words = await DbHelper.instance.getWords(
      search: _searchText,
      topicId: _selectedTopicId,
    );

    if (!mounted) return;
    setState(() {
      _topics = topics;
      _words = words;
      _isLoading = false;
    });
  }

  /// Only the words have to be read again when the search or the filter changes.
  Future<void> _loadWords() async {
    final List<Word> words = await DbHelper.instance.getWords(
      search: _searchText,
      topicId: _selectedTopicId,
    );
    if (!mounted) return;
    setState(() => _words = words);
  }

  void _onSearchChanged(String value) {
    setState(() => _searchText = value);
    _loadWords();
  }

  void _selectTopic(int? topicId) {
    setState(() => _selectedTopicId = topicId);
    _loadWords();
  }

  Future<void> _addWord() async {
    // The topics are read again here, so a topic added on the Topics tab is in
    // the list straight away.
    final List<Topic> topics = await DbHelper.instance.getTopics();
    if (!mounted) return;
    if (topics.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(stringsOf(context).t('createTopicFirst'))),
      );
      return;
    }
    final bool saved = await showWordFormDialog(context, topics: topics);
    if (saved) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(stringsOf(context).t('wordSaved'))),
      );
    }
  }

  Future<void> _openWord(Word word) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) => WordDetailsScreen(wordId: word.id!),
      ),
    );
    // The word may have been edited or deleted on the details screen.
    await _loadData();
  }

  Future<void> _deleteWord(Word word) async {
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
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(stringsOf(context).t('wordDeleted'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = stringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('wordsTitle'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addWord,
        icon: const Icon(Icons.add),
        label: Text(s.t('newWord')),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final AppStrings s = stringsOf(context);
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: s.t('searchHint'),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchText.isEmpty
                  ? null
                  : IconButton(
                      tooltip: s.t('clearSearch'),
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    ),
            ),
            onChanged: _onSearchChanged,
          ),
        ),
        _buildTopicFilter(),
        Expanded(child: _buildWordList()),
      ],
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

  Widget _buildWordList() {
    if (_words.isEmpty) {
      return _buildEmptyState();
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: _words.length,
      itemBuilder: (BuildContext context, int index) {
        final Word word = _words[index];
        final Color accent = Topic.accentFor(word.topicId);
        final ColorScheme scheme = Theme.of(context).colorScheme;

        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
            isThreeLine: true,
            // The list card stays plain: the word, its meaning, an optional
            // note and the topic. The Arabic meaning lives on the flashcard and
            // the details screen, where it has room to line up properly.
            title: Text(
              word.term,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 6),
                Text(
                  word.meaning,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if ((word.note ?? '').trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    word.note!,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      fontStyle: FontStyle.italic,
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: accent,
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
            trailing: IconButton(
              tooltip: stringsOf(context).t('deleteWordTooltip'),
              icon: const Icon(Icons.delete_outline),
              color: scheme.error,
              onPressed: () => _deleteWord(word),
            ),
            onTap: () => _openWord(word),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final bool hasFilter =
        _searchText.trim().isNotEmpty || _selectedTopicId != null;

    final AppStrings s = stringsOf(context);
    if (hasFilter) {
      return _emptyState(
        icon: Icons.search_off,
        title: s.t('noMatchTitle'),
        message: s.t('noMatchBody'),
        actionLabel: s.t('clearFilters'),
        onAction: _clearFilters,
      );
    }
    return _emptyState(
      icon: Icons.menu_book_outlined,
      title: s.t('noWordsTitle'),
      message: s.t('noWordsBody'),
      actionLabel: s.t('newWord'),
      onAction: _addWord,
    );
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _searchText = '';
      _selectedTopicId = null;
    });
    _loadWords();
  }

  /// Shared empty state: a soft circle with an icon, one line of explanation
  /// and a button that starts the user off.
  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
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
              child: Icon(icon, size: 40, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
