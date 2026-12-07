# Vocabulary Builder

A small Flutter app for keeping a personal vocabulary list. Words are grouped
into topics, and every word can have example sentences that show how it is used.
Everything is stored on the phone in a local SQLite database, so the app works
without an internet connection.

Team members: (to be filled)

## Screens

The app has five tabs in a bottom navigation bar, plus a details screen that
opens from the first tab.

| Screen | File | What it does |
| --- | --- | --- |
| Words | `lib/screens/home_screen.dart` | Lists every word with its meaning and the name of its topic. A search field filters by word or meaning while the user types, and choice chips filter by topic, with an "All" option. Each row can be deleted after a confirmation dialog, and tapping a row opens the details screen. The floating button adds a new word. |
| Topics | `lib/screens/topics_screen.dart` | Lists the topics with the number of words in each one. Topics can be added, renamed and deleted. Deleting a topic warns that its words will be deleted as well. |
| Flashcards | `lib/screens/flashcards_screen.dart` | Shows one word at a time for a chosen topic or for all topics. Tap the card to reveal the meaning, and use Previous / Next to move through the words. A counter shows the position, for example `3 / 12`. |
| Quiz | `lib/screens/quiz_screen.dart` | A setup screen picks the quiz type (meaning to word, word to meaning, or sentence to word with the word blanked out), the scope (all words or one topic), the difficulty (3 or 4 options, with hard drawing the wrong answers from the same topic) and the length (5, 10 or 15 questions, capped by the words available). Each question shows a prompt and lettered options; tapping one locks the answer and shows it as right or wrong. The last screen shows the score, with Try again and New quiz. Meanings typed in Arabic are shown right to left. |
| Settings | `lib/screens/settings_screen.dart` | Switches the interface between English and Arabic. The choice is saved in the database and read again when the app starts. |
| Word details | `lib/screens/word_details_screen.dart` | Shows the word, its meaning, its topic and its examples. The word can be edited or deleted, and examples can be added or deleted, always with a confirmation before deleting. |

Every form checks for empty or whitespace-only input and shows the error under
the field it belongs to.

## Language

The interface is available in English and Arabic. Every label the app itself
shows lives in `lib/strings.dart`, in two maps, one per language, so a missing
line is easy to spot. The Settings tab switches the language and
`LanguageController` saves the choice with `DbHelper.setSetting`, then tells the
app to rebuild. Choosing Arabic also flips the whole interface to right to left,
including the app bar and the bottom navigation bar.

Words, meanings and examples are never translated: they are shown exactly as
they were typed. Text in Arabic script is laid out right to left inside
whichever interface language is active, so an Arabic meaning reads correctly in
the English interface too.

## Database

The database is created in `lib/database/db_helper.dart` with `sqflite` and is
called `vocabulary.db`. It has four tables: three for the vocabulary and one
small table for the settings.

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
| `created_at` | TEXT | Not null, ISO-8601 date of when the word was added |

### examples

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER | Primary key, autoincrement |
| `word_id` | INTEGER | Not null, foreign key to `words.id` |
| `sentence` | TEXT | Not null |

### settings

| Column | Type | Notes |
| --- | --- | --- |
| `key` | TEXT | Primary key, for example `language` |
| `value` | TEXT | Not null |

This table only stores the chosen language, so the app opens in the same
language next time. It has no relation to the other three tables.

### Relationships

```
topics 1 ---- * words 1 ---- * examples
```

- One topic has many words: `words.topic_id` references `topics.id`.
- One word has many examples: `examples.word_id` references `words.id`.
- Both foreign keys use `ON DELETE CASCADE`, and `PRAGMA foreign_keys = ON` is
  executed in `onConfigure`, so deleting a topic also deletes its words, and
  deleting a word also deletes its examples.

`DbHelper` is a singleton, so the database is opened once and every screen uses
`DbHelper.instance` for inserts, updates, deletes and queries. It also holds the
search and filter query used by the Words tab, and the word queries used by the
Flashcards and Quiz tabs.

## Project structure

```
lib/
  main.dart                     app entry point, theme and bottom navigation
  models/
    topic_model.dart
    word_model.dart
    example_model.dart
  database/
    db_helper.dart              opens the database and holds every query
  strings.dart                  every label in English and Arabic, plus the
                                language controller
  screens/
    home_screen.dart            Words tab
    topics_screen.dart          Topics tab
    flashcards_screen.dart      Flashcards tab
    quiz_screen.dart            Quiz tab
    settings_screen.dart        Settings tab, with the language switch
    word_details_screen.dart    word details, examples and the word form
```

The app is written with plain `StatefulWidget` and `setState`. Apart from
`sqflite` and `path` it uses no extra packages.

## How to run

Flutter 3 with Dart 3 is required.

```
flutter pub get
flutter run
```

If the `android/` and `ios/` folders are missing on your machine, generate them
once from inside the project folder:

```
flutter create .
```
