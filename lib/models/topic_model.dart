import 'package:flutter/material.dart';

/// The five accent colours a topic can use. A topic's id picks one, so the
/// same topic always shows the same colour everywhere in the app.
const List<Color> _topicAccents = <Color>[
  Color(0xFF7C4DFF), // violet
  Color(0xFF22D3EE), // cyan
  Color(0xFFFFB300), // amber
  Color(0xFF4ADE80), // green
  Color(0xFFF472B6), // pink
];

/// A topic groups words together, for example "Travel" or "Biology".
class Topic {
  final int? id;
  final String name;

  /// How many words the topic has. Only filled in by queries that count them.
  final int? wordCount;

  Topic({this.id, required this.name, this.wordCount});

  /// Builds a Topic from a row returned by SQLite.
  factory Topic.fromMap(Map<String, Object?> map) {
    return Topic(
      id: map['id'] as int?,
      name: map['name'] as String,
      wordCount: map['word_count'] as int?,
    );
  }

  /// Columns written to the database. The id is left out on purpose: SQLite
  /// fills it in on insert, and on update it is used in the WHERE clause.
  Map<String, Object?> toMap() {
    return <String, Object?>{'name': name};
  }

  /// The accent colour of a topic id.
  static Color accentFor(int? topicId) {
    return _topicAccents[(topicId ?? 0) % _topicAccents.length];
  }

  /// The accent colour of this topic.
  Color get accent => accentFor(id);
}
