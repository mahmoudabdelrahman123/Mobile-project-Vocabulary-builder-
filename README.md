# Vocabulary Builder

A Flutter app for keeping a personal vocabulary list on the phone. Words are
grouped into topics, and every word can carry example sentences, an optional
Arabic meaning and an optional note. Everything is stored in a local SQLite
database, so the app works without an internet connection and needs no account.

## Team members

1. Mahmoud Abdelrahman Mahmoud 202300804 (Leader)
2. Karim Abd-el Nasser 202100528

## What the app does

**Topics**

- Add, rename and delete topics. Each topic shows how many words it holds.
- Deleting a topic asks for confirmation and says how many words go with it.

**Words**

- Add, edit and delete words. A word has a term, a meaning and a topic, plus an
  optional Arabic meaning and an optional note.
- The list can be searched by word or by meaning while typing, and filtered by
  topic.
- Deleting a word asks for confirmation.

**Example sentences**

- Examples are added and removed on the word details screen. Each one can carry
  a translation that is hidden until the user asks for it.
- Deleting an example asks for confirmation.

**Flashcards**

- One word at a time, from a chosen topic or from all topics. Tapping the card
  reveals the meaning and the Arabic meaning; Previous and Next move through the
  words and a counter shows the position, for example `3 / 12`.

**Quiz**

- Three question types: meaning to word, word to meaning, and sentence to word,
  where the word is blanked out of one of its own example sentences.
- Scope: all words or a single topic. Length: 5, 10 or 15 questions, never more
  than the words available in the scope.
- Difficulty: easy shows 3 options, medium 4 options, and hard 4 options drawn
  from the same topic as the answer and closest to it in length.
- An answer is locked as soon as it is tapped and marked right or wrong. The
  last screen shows the score, with Try again and New quiz.

**Language**

- The interface switches between English and Arabic from the Settings tab.
  Arabic flips the whole app to right to left, including the app bar and the
  bottom navigation bar, and the choice is saved so the app reopens in the same
  language.

**Input and navigation**

- Every form checks for empty or whitespace-only input and shows the error under
  the field it belongs to.
- Every delete asks for confirmation first.
- The system back button returns to the Words tab from any other tab, and closes
  the app from the Words tab.

## Screens and navigation

The app has five tabs in a Material 3 bottom navigation bar, plus a details
screen that opens on top of the Words tab.

| Screen | File | What it shows |
| --- | --- | --- |
| Words | `lib/screens/home_screen.dart` | Every word with its meaning, an optional note and the name of its topic. A search field, topic filter chips, a delete button on each row, and a button that opens the new word form. Tapping a row opens the details screen. |
| Topics | `lib/screens/topics_screen.dart` | The topics with the number of words in each one, and buttons to rename or delete a topic. The floating button adds a new one. |
| Flashcards | `lib/screens/flashcards_screen.dart` | A topic filter, one card for the current word, and Previous / Next buttons with a counter. |
| Quiz | `lib/screens/quiz_screen.dart` | A setup card (type, scope, difficulty, number of questions), then the questions one by one with a progress bar and a live score, then the result. |
| Settings | `lib/screens/settings_screen.dart` | The language of the interface. |
| Word details | `lib/screens/word_details_screen.dart` | The word, its Arabic meaning, its topic, its meaning, its note and its examples. Edit and delete in the app bar, and add or delete an example from the examples card. |

```
Words ──(tap a word)──> Word details ──(back)──> Words
  │
  └── bottom navigation bar ──> Topics / Flashcards / Quiz / Settings
```

Only the selected tab is built, so switching to a tab reads its data from the
database again and the list is never out of date.

## Database

The database is created in `lib/database/db_helper.dart` with `sqflite` and is
called `vocabulary.db`. It has four tables: three for the vocabulary and one for
the app settings.

### topics

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER | Primary key, autoincrement |
| `name` | TEXT | Not null |

### words

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER | Primary key, autoincrement |
| `topic_id` | INTEGER | Not null, foreign key to `topics.id` |
| `term` | TEXT | Not null |
| `meaning` | TEXT | Not null |
| `meaning_ar` | TEXT | Optional, the meaning written in Arabic |
| `note` | TEXT | Optional, a free note about the word |
| `created_at` | TEXT | Not null, ISO-8601 date of when the word was added |

### examples

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER | Primary key, autoincrement |
| `word_id` | INTEGER | Not null, foreign key to `words.id` |
| `sentence` | TEXT | Not null |
| `translation` | TEXT | Optional translation of the sentence |

### settings

| Column | Type | Notes |
| --- | --- | --- |
| `key` | TEXT | Primary key, for example `language` |
| `value` | TEXT | Not null |

### Relationships

```
topics 1 ──── * words 1 ──── * examples

settings            (standalone, no relation to the other three tables)
```

- One topic has many words: `words.topic_id` references `topics.id`.
- One word has many examples: `examples.word_id` references `words.id`.
- Both foreign keys use `ON DELETE CASCADE`, and `PRAGMA foreign_keys = ON` is
  run in `onConfigure`, so deleting a topic deletes its words and their
  examples, and deleting a word deletes its examples. The confirmation dialog
  before each delete tells the user what will go with it.
- `settings` stores one row per setting. Today it holds only the chosen
  language.

### Schema versions

| Version | Change |
| --- | --- |
| 1 | `topics`, `words`, `examples` |
| 2 | `settings` added, to remember the language |
| 3 | `words.meaning_ar`, `words.note` and `examples.translation` added in `onUpgrade` with `ALTER TABLE`, so words saved by an earlier version stay as they are |

### First launch

A brand new database is filled once with three topics (Travel, Science,
Business) and twelve words with example sentences, so the app is not empty on
first launch. The seed runs only from `onCreate`, so a word the user deletes
never comes back.

### Queries

All SQL lives in `lib/database/db_helper.dart`, reached through the singleton
`DbHelper.instance`, so the database is opened once and every screen uses the
same connection. The Words tab builds one query whose `WHERE` clause carries the
search text and the topic filter; the Topics tab counts words with a
`LEFT JOIN ... GROUP BY`; the Flashcards and Quiz tabs reuse the same word
query.

## Project structure

```
lib/
  main.dart                     entry point, theme and the bottom navigation bar
  strings.dart                  every label in English and Arabic, and the
                                language controller
  models/
    topic_model.dart            a topic, plus its accent colour
    word_model.dart             a word and its optional Arabic meaning and note
    example_model.dart          an example sentence and its optional translation
  database/
    db_helper.dart              opens the database, creates the tables, seeds
                                the first data and holds every query
  screens/
    home_screen.dart            Words tab
    topics_screen.dart          Topics tab
    flashcards_screen.dart      Flashcards tab
    quiz_screen.dart            Quiz tab
    settings_screen.dart        Settings tab
    word_details_screen.dart    word details, its examples and the word form
```

The app is built from `StatefulWidget` and `setState`. Apart from `sqflite` and
`path` it uses no packages.

## How to run

Flutter 3 with Dart 3 is required (`sdk: >=3.6.0 <4.0.0`).

```
flutter pub get
flutter run
```

The database is created the first time the app starts, so there is nothing to
set up and no server to run.

If the `android/` and `ios/` folders are missing from the copy you are running,
generate them once from inside the project folder:

```
flutter create .
```
