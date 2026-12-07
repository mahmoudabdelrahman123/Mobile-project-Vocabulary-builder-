/// One example sentence that shows a word in use.
class WordExample {
  final int? id;
  final int wordId;
  final String sentence;

  /// A translation of the sentence, shown only when the user asks for it.
  /// Optional.
  final String? translation;

  WordExample({
    this.id,
    required this.wordId,
    required this.sentence,
    this.translation,
  });

  /// Builds a WordExample from a row returned by SQLite.
  factory WordExample.fromMap(Map<String, Object?> map) {
    return WordExample(
      id: map['id'] as int?,
      wordId: map['word_id'] as int,
      sentence: map['sentence'] as String,
      translation: map['translation'] as String?,
    );
  }

  /// Columns written to the database. The id is left out on purpose: SQLite
  /// fills it in on insert, and on update it is used in the WHERE clause.
  Map<String, Object?> toMap() {
    return <String, Object?>{
      'word_id': wordId,
      'sentence': sentence,
      'translation': translation,
    };
  }
}
