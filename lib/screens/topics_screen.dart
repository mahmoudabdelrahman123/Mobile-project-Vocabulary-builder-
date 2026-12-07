import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../models/topic_model.dart';
import '../strings.dart';

/// Topics tab: add, rename and delete topics, with the number of words in each.
class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key});

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  List<Topic> _topics = <Topic>[];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  Future<void> _loadTopics() async {
    final List<Topic> topics = await DbHelper.instance.getTopicsWithWordCount();
    if (!mounted) return;
    setState(() {
      _topics = topics;
      _isLoading = false;
    });
  }

  Future<void> _addTopic() async {
    final String? name =
        await _askForTopicName(title: stringsOf(context).t('newTopic'));
    if (name == null) return;
    await DbHelper.instance.insertTopic(Topic(name: name));
    await _loadTopics();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(stringsOf(context).t('topicSaved'))),
    );
  }

  Future<void> _renameTopic(Topic topic) async {
    final String? name = await _askForTopicName(
      title: stringsOf(context).t('renameTopic'),
      initialName: topic.name,
    );
    if (name == null) return;
    await DbHelper.instance.updateTopic(Topic(id: topic.id, name: name));
    await _loadTopics();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(stringsOf(context).t('topicSaved'))),
    );
  }

  Future<void> _deleteTopic(Topic topic) async {
    final AppStrings s = stringsOf(context);
    final int wordCount = topic.wordCount ?? 0;
    final String countText = s.wordCountText(wordCount);
    final String message = wordCount == 0
        ? s.t('deleteTopicEmpty', <String, String>{'name': topic.name})
        : s.t('deleteTopicWords', <String, String>{
            'name': topic.name,
            'count': countText,
          });

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(s.t('deleteTopicTitle')),
          content: Text(message),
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
    await DbHelper.instance.deleteTopic(topic.id!);
    await _loadTopics();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(stringsOf(context).t('topicDeleted'))),
    );
  }

  /// Asks for a topic name and returns it trimmed, or null if the user cancels.
  Future<String?> _askForTopicName({
    required String title,
    String initialName = '',
  }) async {
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    String draft = initialName;

    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Form(
            key: formKey,
            child: TextFormField(
              initialValue: initialName,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: stringsOf(context).t('topicName'),
                floatingLabelBehavior: FloatingLabelBehavior.always,
              ),
              onChanged: (String value) => draft = value,
              validator: (String? value) {
                if (value == null || value.trim().isEmpty) {
                  return stringsOf(context).t('enterTopicName');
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
              child: Text(stringsOf(context).t('save')),
            ),
          ],
        );
      },
    );

    return name;
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = stringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('topicsTitle'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTopic,
        icon: const Icon(Icons.add),
        label: Text(s.t('newTopic')),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_topics.isEmpty) {
      return _emptyState();
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: _topics.length,
      itemBuilder: (BuildContext context, int index) {
        final Topic topic = _topics[index];
        final int wordCount = topic.wordCount ?? 0;
        final Color accent = topic.accent;

        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            leading: CircleAvatar(
              backgroundColor: accent.withValues(alpha: 0.22),
              child: Icon(Icons.folder, color: accent),
            ),
            title: Text(
              topic.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              stringsOf(context).wordCountText(wordCount),
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  tooltip: stringsOf(context).t('renameTopicTooltip'),
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _renameTopic(topic),
                ),
                IconButton(
                  tooltip: stringsOf(context).t('deleteTopicTooltip'),
                  icon: const Icon(Icons.delete_outline),
                  color: Theme.of(context).colorScheme.error,
                  onPressed: () => _deleteTopic(topic),
                ),
              ],
            ),
          ),
        );
      },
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
                Icons.folder_outlined,
                size: 40,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              s.t('noTopicsTitle'),
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              s.t('noTopicsBody'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _addTopic, child: Text(s.t('newTopic'))),
          ],
        ),
      ),
    );
  }
}
