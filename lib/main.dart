import 'package:flutter/material.dart';

import 'screens/flashcards_screen.dart';
import 'screens/home_screen.dart';
import 'screens/quiz_screen.dart';
import 'screens/settings_screen.dart';
import 'strings.dart';
import 'screens/topics_screen.dart';

/// One place for every colour in the app: navy surfaces, violet accent.
const Color _background = Color(0xFF0B1220);
const Color _card = Color(0xFF1A2437);
const Color _navBar = Color(0xFF131C2B);
const Color _dialog = Color(0xFF1E2A40);
const Color _raised = Color(0xFF243149);
const Color _primary = Color(0xFF7C4DFF);
const Color _secondary = Color(0xFFB388FF);
const Color _border = Color(0xFF2A3550);
const Color _borderSoft = Color(0xFF1F2940);
const Color _ink = Color(0xFFE8EBF5);
const Color _inkSoft = Color(0xFFA9B4CC);
const Color _danger = Color(0xFFFF5252);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read the saved language before the first frame, so the app opens in the
  // language the user picked last time.
  await LanguageController.instance.load();
  runApp(const VocabularyApp());
}

/// Root widget: sets the dark theme and opens the main screen.
class VocabularyApp extends StatelessWidget {
  const VocabularyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return LanguageScope(
      controller: LanguageController.instance,
      child: MaterialApp(
        title: 'Vocabulary Builder',
        debugShowCheckedModeBanner: false,
        theme: _buildDarkTheme(),
        // The whole interface follows the chosen language: Arabic reads right
        // to left, English left to right, including the app bar and the
        // bottom navigation bar.
        builder: (BuildContext context, Widget? child) {
          return Directionality(
            textDirection: stringsOf(context).direction,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const MainScreen(),
      ),
    );
  }
}

/// Builds the single dark theme used by every screen, so no component falls
/// back to a light default.
ThemeData _buildDarkTheme() {
  const ColorScheme scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: _primary,
    onPrimary: Colors.white,
    primaryContainer: Color(0xFF2E2352),
    onPrimaryContainer: Color(0xFFEDE7FF),
    secondary: _secondary,
    onSecondary: Color(0xFF1A1030),
    secondaryContainer: Color(0xFF2E2352),
    onSecondaryContainer: Color(0xFFEDE7FF),
    tertiary: Color(0xFF22D3EE),
    onTertiary: Color(0xFF00202A),
    tertiaryContainer: Color(0xFF123A42),
    onTertiaryContainer: Color(0xFFD6F1FF),
    error: _danger,
    onError: Colors.white,
    errorContainer: Color(0xFF5C1A16),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: _background,
    onSurface: _ink,
    onSurfaceVariant: _inkSoft,
    surfaceContainerLowest: _background,
    surfaceContainerLow: _card,
    surfaceContainer: _navBar,
    surfaceContainerHigh: _dialog,
    surfaceContainerHighest: _raised,
    outline: _border,
    outlineVariant: _borderSoft,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: _ink,
    onInverseSurface: _background,
    inversePrimary: _primary,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: _background,
    appBarTheme: const AppBarTheme(
      backgroundColor: _background,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 64,
      titleTextStyle: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: _ink,
      ),
    ),
    // Cards are real surfaces: lighter navy, soft border, generous corners.
    cardTheme: const CardThemeData(
      color: _card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: _border),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: _dialog,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        side: BorderSide(color: _border),
      ),
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
      contentTextStyle: TextStyle(fontSize: 15, height: 1.4, color: _inkSoft),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: _navBar,
      surfaceTintColor: Colors.transparent,
      indicatorColor: _primary.withValues(alpha: 0.28),
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected) ? _ink : _inkSoft,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? _secondary : _inkSoft,
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: _primary,
      foregroundColor: Colors.white,
      elevation: 8,
      focusElevation: 8,
      hoverElevation: 10,
      highlightElevation: 6,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: _card,
      hintStyle: TextStyle(color: _inkSoft),
      labelStyle: TextStyle(color: _inkSoft),
      floatingLabelStyle: TextStyle(color: _secondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: _secondary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: _danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: _danger, width: 1.6),
      ),
    ),
    // Chips are outlined by default; the selected one is filled violet and
    // sets its own white label where it is built.
    chipTheme: const ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: _primary,
      side: BorderSide(color: _border),
      labelStyle: TextStyle(color: _inkSoft, fontSize: 13),
      iconTheme: IconThemeData(color: _secondary, size: 18),
      shape: StadiumBorder(),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: _raised,
      contentTextStyle: TextStyle(color: _ink, fontSize: 14),
      actionTextColor: _secondary,
      behavior: SnackBarBehavior.floating,
      elevation: 6,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: _secondary),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _secondary,
        side: const BorderSide(color: _border),
      ),
    ),
    iconTheme: const IconThemeData(color: _inkSoft),
    dividerColor: _borderSoft,
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: _secondary),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: _secondary,
      selectionColor: Color(0x553A2B7A),
      selectionHandleColor: _secondary,
    ),
  );
}

/// Holds the bottom navigation bar and shows the selected tab.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  void _onTabSelected(int index) {
    setState(() => _selectedIndex = index);
  }

  /// Only the selected tab is built, so every tab reads fresh data from the
  /// database when the user switches to it.
  Widget _buildSelectedTab() {
    if (_selectedIndex == 0) {
      return const HomeScreen();
    }
    if (_selectedIndex == 1) {
      return const TopicsScreen();
    }
    if (_selectedIndex == 2) {
      return const FlashcardsScreen();
    }
    if (_selectedIndex == 3) {
      return const QuizScreen();
    }
    return const SettingsScreen();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = stringsOf(context);
    return PopScope(
      // On any tab except the first, the system back button goes back to the
      // Words tab instead of closing the app. On the Words tab it closes the
      // app, which is the normal behaviour.
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        setState(() => _selectedIndex = 0);
      },
      child: Scaffold(
        body: _buildSelectedTab(),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onTabSelected,
          destinations: <NavigationDestination>[
            NavigationDestination(
              icon: const Icon(Icons.list_alt_outlined),
              selectedIcon: const Icon(Icons.list_alt),
              label: s.t('tabWords'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.folder_outlined),
              selectedIcon: const Icon(Icons.folder),
              label: s.t('tabTopics'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.style_outlined),
              selectedIcon: const Icon(Icons.style),
              label: s.t('tabFlashcards'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.quiz_outlined),
              selectedIcon: const Icon(Icons.quiz),
              label: s.t('tabQuiz'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: s.t('tabSettings'),
            ),
          ],
        ),
      ),
    );
  }
}
