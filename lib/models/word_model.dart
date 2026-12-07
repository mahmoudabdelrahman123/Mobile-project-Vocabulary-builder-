/// One vocabulary word. Every word belongs to exactly one topic.
class Word {
  final int? id;
  final int topicId;
  final String term;
  final String meaning;

  /// The meaning written in Arabic, when the user adds one. Optional.
  final String? meaningAr;

  /// A free note about the word. Optional.
  final String? note;
  final String createdAt;

  /// Name of the topic. Only filled in by queries that join the topics table.
  final String? topicName;

  Word({
    this.id,
    required this.topicId,
    required this.term,
    required this.meaning,
    this.meaningAr,
    this.note,
    required this.createdAt,
    this.topicName,
  });

  /// Builds a Word from a row returned by SQLite.
  factory Word.fromMap(Map<String, Object?> map) {
    return Word(
      id: map['id'] as int?,
      topicId: map['topic_id'] as int,
      term: map['term'] as String,
      meaning: map['meaning'] as String,
      meaningAr: map['meaning_ar'] as String?,
      note: map['note'] as String?,
      createdAt: map['created_at'] as String,
      topicName: map['topic_name'] as String?,
    );
  }

  /// Columns written to the database. The id is left out on purpose: SQLite
  /// fills it in on insert, and on update it is used in the WHERE clause.
  Map<String, Object?> toMap() {
    return <String, Object?>{
      'topic_id': topicId,
      'term': term,
      'meaning': meaning,
      'meaning_ar': meaningAr,
      'note': note,
      'created_at': createdAt,
    };
  }
}
