import '../models/clarity_models.dart';

/// Rich Deep-Study lesson material for the 11-chapter, 51-lesson
/// Canada-Ready Developer Curriculum (Flutter + AWS + 1 AI Feature).
/// Lesson 1 mirrors the imported PC `curriculum.json` verbatim;
/// Lesson 2 ("Files, folders, and where code lives") and subsequent lessons
/// provide complete mobile-first lessons + 3-question Quick Checks.
class LessonContentCatalog {
  LessonContentCatalog._();

  static CurriculumLesson enrichFromSeed({
    required int chapterNumber,
    required Map<String, dynamic> raw,
  }) {
    final number = (raw['number'] as num?)?.toInt() ?? 1;
    final rawTitle = raw['title'] as String? ?? 'Lesson $number';
    final status = raw['status'] as String? ?? 'locked';
    final completed = raw['completed'] as bool? ?? false;
    final quizPassed = raw['quiz_passed'] as bool? ?? (number == 1 && completed);

    final authored = _authoredLessons[number];
    if (authored != null && number != 1) {
      return CurriculumLesson(
        number: number,
        chapterNumber: chapterNumber,
        title: authored.title,
        status: status,
        completed: completed,
        quizPassed: quizPassed,
        goal: authored.goal,
        ladder: authored.ladder,
        whyExists: authored.whyExists,
        codeLanguage: authored.codeLanguage,
        codeSnippet: authored.codeSnippet,
        codeExplanation: authored.codeExplanation,
        fourThings: authored.fourThings,
        trap: authored.trap,
        newWords: authored.newWords,
        practicePrompts: authored.practicePrompts,
        quickCheck: authored.quickCheck,
      );
    }

    if (number == 1) {
      final trace = Map<String, dynamic>.from(raw['trace'] as Map? ?? {});
      final fourThingsRaw = (raw['four_things'] as List<dynamic>? ?? []);
      final wordsRaw = (raw['new_words'] as List<dynamic>? ?? []);
      final pqRaw = (raw['practice_questions'] as List<dynamic>? ?? []);

      return CurriculumLesson(
        number: 1,
        chapterNumber: chapterNumber,
        title: rawTitle,
        status: status,
        completed: completed,
        quizPassed: quizPassed,
        goal: raw['goal'] as String? ?? '',
        ladder: raw['ladder'] as String? ?? '',
        whyExists: raw['why_programs_exist'] as String? ?? '',
        codeLanguage: trace['language'] as String? ?? 'Dart',
        codeSnippet: trace['code'] as String? ?? "void main() {\n  print('ሰላም');\n}",
        codeExplanation: trace['explanation'] as String? ?? '',
        fourThings: fourThingsRaw
            .map((e) => {
                  'name': (e as Map)['name']?.toString() ?? '',
                  'desc': e['desc']?.toString() ?? '',
                })
            .toList(),
        trap: raw['the_trap'] as String? ?? '',
        newWords: wordsRaw
            .map((e) => LessonWord.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        practicePrompts: pqRaw
            .map((e) => (e as Map)['question']?.toString() ?? '')
            .where((q) => q.isNotEmpty)
            .toList(),
        quickCheck: _lesson1QuickCheck,
      );
    }

    // Fallback blueprint for later chapters so every node 1..51 is a real short lesson.
    final blueprint = _syllabusTitleAndGoal(number, chapterNumber);
    return CurriculumLesson(
      number: number,
      chapterNumber: chapterNumber,
      title: rawTitle == 'Lesson $number' ? blueprint.title : rawTitle,
      status: status,
      completed: completed,
      quizPassed: quizPassed,
      goal: blueprint.goal,
      ladder: blueprint.ladder,
      whyExists: blueprint.whyExists,
      codeLanguage: chapterNumber >= 6 && chapterNumber <= 8 ? 'Python / AWS' : 'Dart',
      codeSnippet: blueprint.codeSnippet,
      codeExplanation: blueprint.codeExplanation,
      trap: blueprint.trap,
      newWords: blueprint.newWords,
      quickCheck: blueprint.quickCheck,
    );
  }

  static const List<QuickCheckQuestion> _lesson1QuickCheck = [
    QuickCheckQuestion(
      prompt: 'What is a program in plain words?',
      options: [
        'A list of exact written instructions a computer follows in order',
        'A physical wire inside the phone screen',
        'An AI that guesses what you meant to say',
      ],
      correctIndex: 0,
      explanation: 'Code is the written list of instructions; running means following them step by step.',
    ),
    QuickCheckQuestion(
      prompt: "In Dart, what happens when an instruction is unclear (like 'add salt' without an amount)?",
      options: [
        'The computer politely guesses a pinch',
        'It fails to run or produces a bug',
        'It automatically rewrites the app',
      ],
      correctIndex: 1,
      explanation: 'Computers never guess. An unclear or missing instruction creates a bug.',
    ),
    QuickCheckQuestion(
      prompt: "What are the four things every program does?",
      options: [
        'Do, Remember, Decide, Repeat',
        'Type, Save, Upload, Delete',
        'Prompt, Copy, Paste, Ship',
      ],
      correctIndex: 0,
      explanation: 'Every app—from Ge\'ez Wordle to banking—is built from Do, Remember, Decide, and Repeat.',
    ),
  ];

  static final Map<int, _AuthoredLesson> _authoredLessons = {
    2: _AuthoredLesson(
      title: 'Files, folders, and where code lives',
      goal: 'Navigate a real Flutter project folder (like Ge\'ez Wordle or Clarity) and know what each file is for without guessing.',
      ladder:
          'Think of a spice shop in Asmara: salt, berbere, shiro, and coffee beans are never dumped into one sack. They sit in labeled jars on labeled shelves. A software project works the exact same way. A file is one jar of text (for example, `main.dart`). A folder (directory) is a shelf holding related files (`lib/`, `assets/`, `test/`).',
      whyExists:
          'When an app has 40+ screens and rules, putting everything in one giant file turns debugging into hunting for a needle in a haystack. Splitting code into named files and folders lets you open `stats_service.dart` directly when XP breaks.',
      codeLanguage: 'Project Tree',
      codeSnippet: '''clarity/
  pubspec.yaml        # Ingredients & packages list
  assets/seed/        # Saved JSON data bundled inside app
  lib/
    main.dart         # Front door: starts the app
    models/           # Shapes of data (Lane, Lesson, XP)
    services/         # Rules, storage, notifications
    ui/               # Screens & widgets you tap
  test/               # Automated checks that verify rules''',
      codeExplanation:
          'Every Flutter project follows this same map. `pubspec.yaml` lists packages and assets; `lib/main.dart` is where execution begins; `models/`, `services/`, and `ui/` keep data, logic, and pixels cleanly separated.',
      fourThings: const [
        {'name': 'pubspec.yaml', 'desc': 'The recipe card: app name, version, packages, and assets'},
        {'name': 'lib/main.dart', 'desc': 'The front door where void main() starts running'},
        {'name': 'models/ & services/', 'desc': 'The back kitchen: shapes of data and business rules'},
        {'name': 'test/', 'desc': 'The inspector: automated scripts proving nothing broke'},
      ],
      trap:
          'Beginners edit a file with the right name in the wrong folder (for example editing a backup copy instead of `lib/`), or forget to list a new asset in `pubspec.yaml` and wonder why the file cannot be found at runtime.',
      newWords: const [
        LessonWord(word: 'File', definition: 'One named document on disk holding code or data (e.g., `main.dart`).'),
        LessonWord(word: 'Folder / Directory', definition: 'A container that groups related files and sub-folders.'),
        LessonWord(word: 'Path', definition: 'The exact address to a file, like `lib/ui/today_tab.dart`.'),
        LessonWord(word: 'Entry point', definition: 'The starting file (`lib/main.dart`) where `main()` runs first.'),
      ],
      practicePrompts: const [
        'Explain in 2 sentences why Flutter projects separate `models/`, `services/`, and `ui/`.',
        'If a new JSON file is saved in `assets/seed/`, which config file must list it before Flutter loads it?',
        'In Ge\'ez Wordle, which folder holds the winding map widget?',
      ],
      quickCheck: const [
        QuickCheckQuestion(
          prompt: 'Which file is the front door where a Flutter app starts running?',
          options: ['pubspec.yaml', 'lib/main.dart', 'test/widget_test.dart'],
          correctIndex: 1,
          explanation: 'Flutter always starts execution inside `void main()` in `lib/main.dart`.',
        ),
        QuickCheckQuestion(
          prompt: 'You add `assets/seed/clarity_seed.json`, but the app says "Unable to load asset". What is missing?',
          options: [
            'Declaring the asset path in pubspec.yaml',
            'Putting it inside the test/ folder',
            'Renaming it to main.dart',
          ],
          correctIndex: 0,
          explanation: 'Flutter only bundles assets explicitly listed under `flutter: assets:` in `pubspec.yaml`.',
        ),
        QuickCheckQuestion(
          prompt: 'Why do developers separate `services/` from `ui/`?',
          options: [
            'To make the app icon look sharper',
            'So rules & storage can be tested and changed without breaking screens',
            'Because Dart forbids more than 50 lines per file',
          ],
          correctIndex: 1,
          explanation: 'Separating rules from screens keeps bugs small and makes logic easy to unit test.',
        ),
      ],
    ),
    3: _AuthoredLesson(
      title: 'How code runs — from text to phone screen',
      goal: 'Trace what happens between writing a `.dart` text file and tapping a real button on your iPhone.',
      ladder:
          'Writing a recipe in Tigrinya on paper does not cook dinner. A cook has to read the recipe and turn heat into food. Your `.dart` files are plain text. A special translator program called a **compiler** turns your human-readable Dart instructions into machine instructions your iPhone chip can execute.',
      whyExists:
          'Humans read words like `if (xp >= 400)`; phone processors only understand tiny electrical 0s and 1s. Knowing the build pipeline explains why syntax errors stop the build BEFORE the app ever touches your phone.',
      codeLanguage: 'Pipeline',
      codeSnippet: '''1. You write Dart text    -> lib/main.dart
2. Analyzer checks rules  -> flutter analyze (catches typos)
3. Compiler builds binary -> Runner.app / clarity.ipa
4. Phone runs machine code -> Pixels + Haptics on iPhone''',
      codeExplanation:
          'Notice how Codemagic works for your iPhone: Mac hardware runs Xcode + the Flutter compiler to turn your Dart text into `Runner.app`, zips it into an `.ipa`, and AltStore signs it onto your phone.',
      trap:
          'Confusing a **compile-time error** (a typo caught before the app can even build) with a **runtime bug** (the app builds and opens, but tapping a button calculates the wrong number).',
      newWords: const [
        LessonWord(word: 'Compiler', definition: 'Translator that turns Dart source text into fast machine code.'),
        LessonWord(word: 'Compile error', definition: 'A mistake caught before the app can build (like a missing semicolon).'),
        LessonWord(word: 'Runtime bug', definition: 'A logic mistake that only shows up while using the app.'),
      ],
      quickCheck: const [
        QuickCheckQuestion(
          prompt: 'What job does the Dart compiler perform?',
          options: [
            'It translates readable Dart code into machine code the phone runs',
            'It uploads your data to the cloud',
            'It designs UI colors automatically',
          ],
          correctIndex: 0,
          explanation: 'The compiler translates human-readable `.dart` files into native ARM machine code.',
        ),
        QuickCheckQuestion(
          prompt: 'You forgot a closing `)` in `main.dart`. When is this caught?',
          options: [
            'Compile time (before the app even runs)',
            'Only after uploading to the App Store',
            'Never — Dart ignores parentheses',
          ],
          correctIndex: 0,
          explanation: 'Syntax mistakes are compile-time errors caught immediately by `flutter analyze` and the compiler.',
        ),
        QuickCheckQuestion(
          prompt: 'The app opens fine, but checking off a task adds 0 XP instead of 10. What kind of issue is that?',
          options: ['A hardware failure', 'A runtime logic bug', 'A folder path typo'],
          correctIndex: 1,
          explanation: 'The syntax is valid, so it builds, but the logic running in memory has a bug.',
        ),
      ],
    ),
    4: _AuthoredLesson(
      title: 'Reading Dart: Do — Statements & Functions',
      goal: 'Read any Dart function call and spot inputs, actions, and return values.',
      ladder:
          'Saying "Make tea" is one named action made of smaller steps (boil water, steep leaves, pour). In Dart, a **function** is a named bundle of steps you can trigger by name.',
      whyExists:
          'Without functions, you would copy-paste the same 20 lines every time a user taps a checkbox.',
      codeLanguage: 'Dart',
      codeSnippet: '''int addXp(int current, int earned) {
  return current + earned;
}

void main() {
  print(addXp(20, 10)); // prints 30
}''',
      codeExplanation:
          '`int` before `addXp` promises it hands back a whole number. `(int current, int earned)` are the two ingredients it needs. `void` means "does an action, returns nothing".',
      trap: 'Forgetting `return` inside a function that promises an `int` or `String` — Dart will refuse to compile.',
      newWords: const [
        LessonWord(word: 'Function', definition: 'A named, reusable block of instructions.'),
        LessonWord(word: 'Parameter', definition: 'An input slot a function accepts, like `int earned`.'),
        LessonWord(word: 'Return value', definition: 'The result handed back when the function finishes.'),
      ],
      quickCheck: const [
        QuickCheckQuestion(
          prompt: 'What does `void` before a function name mean?',
          options: [
            'The function returns no value',
            'The function is deleted',
            'The function runs forever',
          ],
          correctIndex: 0,
          explanation: '`void` means the function performs work (like `print`) without handing back a value.',
        ),
        QuickCheckQuestion(
          prompt: 'In `int addXp(int current, int earned)`, what is `earned`?',
          options: ['A folder', 'A parameter (input)', 'A UI widget'],
          correctIndex: 1,
          explanation: 'Parameters inside `(...)` define the inputs passed into the function.',
        ),
        QuickCheckQuestion(
          prompt: 'What does `addXp(20, 10)` return?',
          options: ['2010', '30', 'null'],
          correctIndex: 1,
          explanation: '20 + 10 = 30.',
        ),
      ],
    ),
    5: _AuthoredLesson(
      title: 'Reading Dart: Remember — Variables & Types',
      goal: 'Read `final`, `var`, `int`, `double`, `String`, `bool`, and nullable `?` types in real Dart code.',
      ladder:
          'A labeled jar in the kitchen: a jar labeled `weightKg` holds `52.0` (a decimal number), while a jar labeled `tier` holds `"Gasha"` (text). Dart asks you to know what kind of thing each jar holds so you never accidentally try to divide `"Gasha"` by `2`.',
      whyExists:
          'Strong types catch mismatched data bugs before the app runs, and `final` guarantees a value cannot be accidentally overwritten.',
      codeLanguage: 'Dart',
      codeSnippet: '''final String tier = 'Gasha';
int xp = 20;
double weightKg = 52.0;
bool isDone = false;
String? completedAt = null; // "?" means "might be empty"''',
      codeExplanation:
          '`final` locks the label to one value. `String?` with a question mark explicitly tells Dart: this field might be `null` (not completed yet).',
      trap: 'Assuming a `String?` always has text. Trying `.length` on `null` crashes unless you handle `null` safely with `??` or `if (x != null)`.',
      newWords: const [
        LessonWord(word: 'Variable', definition: 'A named box in memory holding a value.'),
        LessonWord(word: 'final', definition: 'A variable set once that cannot be reassigned.'),
        LessonWord(word: 'Nullable (?)', definition: 'A type allowed to hold `null` (nothing yet).'),
      ],
      quickCheck: const [
        QuickCheckQuestion(
          prompt: 'Which Dart type holds true or false?',
          options: ['String', 'bool', 'int'],
          correctIndex: 1,
          explanation: '`bool` stores `true` or `false` (like whether a habit is ticked).',
        ),
        QuickCheckQuestion(
          prompt: 'What does `String? completedAt` tell Dart?',
          options: [
            'It is a secret password',
            'It can hold either a String or null',
            'It is a list of strings',
          ],
          correctIndex: 1,
          explanation: 'The `?` marks a type as nullable in Dart.',
        ),
        QuickCheckQuestion(
          prompt: 'Why prefer `final` when a variable does not need to change?',
          options: [
            'It prevents accidental reassignment bugs',
            'It makes text bold',
            'It disables notifications',
          ],
          correctIndex: 0,
          explanation: '`final` communicates intent and stops accidental rewrites.',
        ),
      ],
    ),
    6: _AuthoredLesson(
      title: 'Reading Dart: Decide — if / else & switch',
      goal: 'Trace conditional branches like XP tier checks (`Gasha`, `Maekelay`, `Kebid`, `Shimagile`).',
      ladder:
          'At a fork in the road: if it is Monday 08:00, remind to weigh in; else if it is Mon/Wed/Fri 17:00, remind to work out.',
      whyExists:
          'Apps feel smart because of deterministic `if / else` rules — no AI needed.',
      codeLanguage: 'Dart',
      codeSnippet: '''String tierForXp(int xp) {
  if (xp >= 2500) return 'Shimagile';
  if (xp >= 1000) return 'Kebid';
  if (xp >= 400) return 'Maekelay';
  return 'Gasha';
}''',
      codeExplanation:
          'Dart checks top to bottom and stops at the first matching `return`. Order matters: checking `>= 400` first would swallow `2500`!',
      trap: 'Checking the smallest threshold first without `else if` or wrong ordering.',
      newWords: const [
        LessonWord(word: 'Branch', definition: 'One path chosen when a condition is true.'),
        LessonWord(word: 'Boolean expression', definition: 'Any test that evaluates to true or false (e.g., `xp >= 400`).'),
      ],
      quickCheck: const [
        QuickCheckQuestion(
          prompt: 'In `tierForXp(1200)`, what does the function return?',
          options: ['Gasha', 'Maekelay', 'Kebid'],
          correctIndex: 2,
          explanation: '1200 is not >= 2500, but it IS >= 1000, so it returns `Kebid`.',
        ),
        QuickCheckQuestion(
          prompt: 'Why must `xp >= 2500` be checked BEFORE `xp >= 400`?',
          options: [
            'Because 2500 is also >= 400, so checking 400 first would stop too early',
            'Because Dart reads bottom to top',
            'Because numbers over 1000 require switch',
          ],
          correctIndex: 0,
          explanation: 'Guard clauses must go from most specific (highest) to least specific.',
        ),
        QuickCheckQuestion(
          prompt: 'What does `&&` mean in `isMonday && !doneToday`?',
          options: ['Either one is true', 'BOTH must be true', 'Repeat forever'],
          correctIndex: 1,
          explanation: '`&&` is logical AND — both conditions must be true.',
        ),
      ],
    ),
    7: _AuthoredLesson(
      title: 'Reading Dart: Repeat — Lists, Maps & Loops',
      goal: 'Read `List<LaneItem>`, `.where()`, `.map()`, and `for` loops over collections.',
      ladder:
          'A basket of 7 lanes, each holding a list of steps. Instead of writing 7 identical blocks, you loop over the list once.',
      whyExists:
          'Every scrollable list in Flutter (`ListView`, habit grid, winding path) comes from looping or mapping over a `List`.',
      codeLanguage: 'Dart',
      codeSnippet: '''final nextItems = lane.items
    .where((item) => item.status == ItemStatus.next)
    .toList();''',
      codeExplanation:
          '`.where(...)` inspects every `item` in `lane.items` and keeps only the ones whose status is `next`.',
      trap: 'Mutating a list while looping over it directly with `for (var x in list)` — creates a concurrent modification crash.',
      newWords: const [
        LessonWord(word: 'List', definition: 'An ordered sequence of items `[a, b, c]`.'),
        LessonWord(word: 'Map', definition: 'Key-value dictionary `{"meals": true}`.'),
        LessonWord(word: '.where()', definition: 'Filter a list to items matching a test.'),
      ],
      quickCheck: const [
        QuickCheckQuestion(
          prompt: 'What does `items.where((i) => i.status == ItemStatus.done).length` compute?',
          options: [
            'The count of completed items',
            'Deletes all done items',
            'Sorts items alphabetically',
          ],
          correctIndex: 0,
          explanation: '`.where` filters to done items, and `.length` counts them.',
        ),
        QuickCheckQuestion(
          prompt: 'Which structure maps a habit key like `"meals"` to `true/false`?',
          options: ['int', 'Map<String, bool>', 'double'],
          correctIndex: 1,
          explanation: 'A `Map<String, bool>` pairs string keys with boolean values.',
        ),
        QuickCheckQuestion(
          prompt: 'What does `.map((item) => Text(item.text))` produce?',
          options: [
            'A Text widget for each item in the list',
            'A geographic map',
            'A single boolean',
          ],
          correctIndex: 0,
          explanation: '`.map()` transforms each element into a new value (like a Widget).',
        ),
      ],
    ),
    8: _AuthoredLesson(
      title: 'Classes & Models — Shaping Real Things',
      goal: 'Read a Dart `class` with fields, constructor, `fromJson`, and `copyWith`.',
      ladder:
          'A blank passport form is a `class`. Your filled-in passport with your name and date is an **object** (instance) built from that template.',
      whyExists:
          'Grouping `id`, `text`, `status`, and `completedAt` inside `class LaneItem` stops loose typos in map keys.',
      codeLanguage: 'Dart',
      codeSnippet: '''class LaneItem {
  final String id;
  final String text;
  final ItemStatus status;
  const LaneItem({required this.id, required this.text, required this.status});
}''',
      codeExplanation:
          '`const` lets Flutter reuse immutable objects efficiently at 60/120 fps.',
      trap: 'Mutating fields on a `StatelessWidget` or expecting UI to update without calling `notifyListeners()` / `setState()`.',
      newWords: const [
        LessonWord(word: 'Class', definition: 'Blueprint describing fields and behavior of a concept.'),
        LessonWord(word: 'Constructor', definition: 'Function that builds a new instance of a class.'),
        LessonWord(word: 'fromJson', definition: 'Factory that converts raw saved JSON into a typed Dart object.'),
      ],
      quickCheck: const [
        QuickCheckQuestion(
          prompt: 'What is the difference between a `class` and an object?',
          options: [
            'A class is the blueprint; an object is one real instance built from it',
            'They are unrelated',
            'Objects only exist in Python',
          ],
          correctIndex: 0,
          explanation: 'One `LaneItem` class can produce dozens of `LaneItem` objects.',
        ),
        QuickCheckQuestion(
          prompt: 'What does `required this.text` mean in a constructor?',
          options: [
            'Callers must pass `text:` when creating the object',
            'It prints `text` to the screen',
            'It saves to disk automatically',
          ],
          correctIndex: 0,
          explanation: '`required` forces the caller to supply that field at compile time.',
        ),
        QuickCheckQuestion(
          prompt: 'Why write `fromJson` on models?',
          options: [
            'To turn raw JSON maps from storage into safe, typed Dart objects',
            'To encrypt passwords',
            'To draw shadows',
          ],
          correctIndex: 0,
          explanation: '`fromJson` parses persisted JSON cleanly with type safety and defaults.',
        ),
      ],
    ),
    9: _AuthoredLesson(
      title: 'Reading a Real Flutter Screen',
      goal: 'Open any screen in Ge\'ez Wordle or Clarity and trace `Widget build(BuildContext context)`.',
      ladder:
          'A Lego instruction booklet: `Column` stacks bricks vertically, `Row` places them side by side, `Padding` adds breathing room around a brick.',
      whyExists:
          'Once you recognize the Widget tree pattern, you can read ANY Flutter file you or an AI writes.',
      codeLanguage: 'Dart (Flutter)',
      codeSnippet: '''@override
Widget build(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text('Today'), Text(oneThing.text)],
    ),
  );
}''',
      codeExplanation:
          'Every Flutter UI is just nested Widgets returned from `build()`. Data flows down; tap callbacks flow up.',
      trap: 'Putting a `ListView` inside a `Column` without `Expanded` — causes "unbounded height" layout errors.',
      newWords: const [
        LessonWord(word: 'Widget', definition: 'One building block of a Flutter screen, like one brick in a wall.'),
        LessonWord(word: 'State', definition: 'The data a screen remembers right now, like current XP or timer seconds.'),
        LessonWord(word: 'build()', definition: 'Method Flutter calls to turn current state into Widgets.'),
      ],
      quickCheck: const [
        QuickCheckQuestion(
          prompt: 'Which widget arranges its children top-to-bottom?',
          options: ['Row', 'Column', 'Stack'],
          correctIndex: 1,
          explanation: '`Column` lays out children vertically; `Row` horizontally; `Stack` overlaps them.',
        ),
        QuickCheckQuestion(
          prompt: 'What causes "Vertical viewport was given unbounded height"?',
          options: [
            'A scrollable ListView placed inside a Column without Expanded/shrinkWrap',
            'Using warm-paper colors',
            'Missing `void main()`',
          ],
          correctIndex: 0,
          explanation: 'A `Column` asks children how tall they want to be; `ListView` wants infinite height unless bounded by `Expanded`.',
        ),
        QuickCheckQuestion(
          prompt: 'When state changes in a `StatefulWidget`, how do you tell Flutter to re-run `build()`?',
          options: ['Restart the phone', 'Call `setState(() { ... })`', 'Edit `pubspec.yaml`'],
          correctIndex: 1,
          explanation: '`setState` marks the widget dirty so Flutter updates the screen on the next frame.',
        ),
      ],
    ),
  };

  static _SyllabusBlueprint _syllabusTitleAndGoal(int number, int chapterNumber) {
    final map = <int, _SyllabusBlueprint>{
      10: _blueprint('Null safety & debugging error messages', 'Read stack traces and fix red-screen errors without guessing.', "String? note;\nprint(note ?? 'No note yet');"),
      11: _blueprint('Writing clean functions & early returns', 'Shrink deeply nested `if` blocks into flat, readable guards.', "if (text.trim().isEmpty) return;\nsaveItem(text);"),
      12: _blueprint('Async, Future & await', 'Understand why reading disk/network data returns a Future.', "final raw = await rootBundle.loadString('assets/seed/clarity_seed.json');"),
      13: _blueprint('JSON encoding & local persistence', 'Save and restore app state cleanly using SharedPreferences.', "final jsonStr = jsonEncode(state.toJson());\nawait prefs.setString('clarity_v1', jsonStr);"),
      14: _blueprint('Writing your first unit tests', 'Verify logic in milliseconds with `flutter test` and `expect()`.', "test('Maekelay tier starts at 400 XP', () {\n  expect(XpTierInfo.forXp(400).name, 'Maekelay');\n});"),
      15: _blueprint('Layout essentials: Row, Column, Expanded', 'Build responsive mobile layouts that never overflow on any iPhone.', "Row(children: [Expanded(child: Text(title)), Text('25m')])"),
      16: _blueprint('Navigation & iOS modal sheets', 'Push detail routes and slide up Cupertino sheets cleanly.', "showCupertinoModalPopup(context: context, builder: (_) => PickerSheet());"),
      17: _blueprint('CustomPainter & animations', 'Draw winding paths, flame icons, and progress rings at 60fps.', "canvas.drawPath(windingPath, strokePaint);"),
      18: _blueprint('Gestures: swipe-to-complete & haptics', 'Add tactile Dismissible swipes and HapticFeedback.', "HapticFeedback.mediumImpact();"),
      19: _blueprint('State management with ChangeNotifier', 'Keep screens thin while ClarityStore owns all mutations.', "class ClarityStore extends ChangeNotifier { ... }"),
      20: _blueprint('App architecture & folder boundaries', 'Structure models, services, and widgets for real shipping apps.', "lib/models/ + lib/services/ + lib/ui/"),
      21: _blueprint('Local notifications & timezones', 'Schedule reliable daily and weekly iOS alerts offline.', "await plugin.zonedSchedule(id: 101, ...);"),
      22: _blueprint('Pomodoro timers & app lifecycle', 'Keep countdown accuracy using wall-clock timestamps (`DateTime`).', "final remaining = endsAt.difference(DateTime.now());"),
      23: _blueprint('Testing widgets end-to-end', 'Simulate taps, swipes, and text input in `flutter_test`.', "await tester.tap(find.byKey(Key('one_thing_check')));"),
      24: _blueprint('iOS release builds & IPA packaging', 'Ship unsigned/signed iOS builds via Xcode / Codemagic.', "flutter build ios --release --no-codesign"),
      25: _blueprint('Git fundamentals: commits & history', 'Snapshot working code before every risky change.', "git add -A && git commit -m 'Add Today tab'"),
      26: _blueprint('Branches, diffs & safe experiments', 'Build features on a branch and inspect diffs cleanly.', "git checkout -b feat/pomodoro && git diff"),
      27: _blueprint('GitHub remotes & CI workflows', 'Trigger automated tests and builds on every push.', "git push origin main"),
      28: _blueprint('Code review & refactoring habits', 'Spot duplicated logic, huge functions, and silent failures.', "// Extract one shared helper instead of copying logic"),
      29: _blueprint('Python basics for cloud scripts', 'Read and write Python dicts, lists, and functions for AWS.', "def handler(event, context):\n    return {'statusCode': 200}"),
      30: _blueprint('Virtual environments & dependencies', 'Isolate Python packages with venv and requirements.txt.', "python -m venv .venv && pip install boto3"),
      31: _blueprint('HTTP, JSON & REST APIs', 'Understand GET/POST requests, status codes, and JSON payloads.', "GET /items -> 200 OK { 'items': [...] }"),
      32: _blueprint('Calling APIs from Dart & Python', 'Handle timeouts, non-200 errors, and retries safely.', "if (res.statusCode != 200) throw ApiException();"),
      33: _blueprint('Testing Python backends with pytest', 'Test handler functions locally before deploying to AWS.', "assert handler(sample_event, None)['statusCode'] == 200"),
      34: _blueprint('IAM: Users, Roles & Least Privilege', 'Control who can call what on AWS without leaking root keys.', "Effect: Allow, Action: dynamodb:GetItem"),
      35: _blueprint('AWS Lambda: Serverless functions', 'Run Python code on demand and pay only per millisecond.', "def lambda_handler(event, context): ..."),
      36: _blueprint('API Gateway: Your cloud front door', 'Expose Lambda safely over HTTPS with validation.', "POST https://api.example.com/v1/score"),
      37: _blueprint('DynamoDB: Fast NoSQL tables', 'Design partition keys and sort keys for single-digit ms reads.', "table.put_item(Item={'pk': 'USER#1', 'xp': 400})"),
      38: _blueprint('S3: Durable object storage', 'Store images, backups, and static assets securely.', "s3.put_object(Bucket='my-app', Key='backup.json')"),
      39: _blueprint('CloudWatch logs & alarms', 'Debug live cloud errors and set billing alarms at \$5.', "print('Processed request', request_id)"),
      40: _blueprint('DVA-C03: Serverless & Event-Driven patterns', 'Master SQS, SNS, EventBridge, and Step Functions.', "SQS decouples fast API responses from slow jobs."),
      41: _blueprint('DVA-C03: Security, KMS & Cognito', 'Understand encryption at rest, KMS keys, and JWT tokens.', "Authorization: Bearer <id_token>"),
      42: _blueprint('DVA-C03: CI/CD with CodePipeline & SAM', 'Deploy infrastructure as code using `template.yaml`.', "sam build && sam deploy"),
      43: _blueprint('DVA-C03: Caching, X-Ray & performance', 'Trace latency bottlenecks and use DynamoDB DAX / API caching.', "Enable X-Ray active tracing on Lambda + API Gateway."),
      44: _blueprint('DVA-C03: 70% Gate Timed Practice Exam', 'Score 70%+ on a timed practice exam before paying the \$150 fee.', "// Gate rule: >= 70% timed score before booking exam"),
      45: _blueprint('Picking one high-value AI feature', 'Choose a feature users actually pay for, not a gimmick.', "Pick 1 narrow workflow with measurable time saved."),
      46: _blueprint('Prompt contracts & structured JSON outputs', 'Force reliable JSON responses and validate every field.', "response_mime_type='application/json'"),
      47: _blueprint('Cost per user, rate limits & caching', 'Calculate token cost per 1,000 users before shipping.', "cost = (input_tokens * p_in + output_tokens * p_out)"),
      48: _blueprint('AI fallbacks & offline graceful mode', 'Ensure your app never crashes when the API is slow or offline.', "try { return await aiCall(); } catch (_) { return localFallback(); }"),
      49: _blueprint('Capstone 1: Architecture & Data Model', 'Design your 3rd live app + AWS backend on paper first.', "Screens -> Store -> API -> Lambda -> DynamoDB"),
      50: _blueprint('Capstone 2: Build, Test & Ship Update', 'Write tests, build the backend, and ship to real users.', "flutter test && sam deploy"),
      51: _blueprint('Capstone 3: Interview & Canada Portfolio', 'Explain every file, trade-off, and AWS cost without AI help.', "3 live apps + 1 cloud-backed AI feature = interview ready."),
    };
    return map[number] ??
        _blueprint(
          'Chapter $chapterNumber Lesson $number',
          'Master this step in the Canada-Ready Developer path.',
          "void main() {\n  print('Lesson $number');\n}",
        );
  }

  static _SyllabusBlueprint _blueprint(String title, String goal, String code) {
    return _SyllabusBlueprint(
      title: title,
      goal: goal,
      ladder:
          'Start from what you already know in daily life, name the exact problem this tool solves, trace a small working snippet, and test your understanding with 3 quick checks.',
      whyExists: goal,
      codeSnippet: code,
      codeExplanation:
          'Read this line by line: spot what enters, what changes, and what comes out.',
      trap: 'Prompting AI to generate code you cannot trace or debug line by line.',
      newWords: [
        LessonWord(word: title.split(':').first.trim(), definition: goal),
      ],
      quickCheck: [
        QuickCheckQuestion(
          prompt: 'What is the main goal of "$title"?',
          options: [
            goal,
            'Skip testing and ship blindly',
            'Rely only on copy-pasting without reading',
          ],
          correctIndex: 0,
          explanation: goal,
        ),
        const QuickCheckQuestion(
          prompt: 'Before paying \$150 for the AWS Developer exam, what rule must pass?',
          options: [
            'Score 70%+ on a free timed practice exam',
            'Watch 1 hour of videos',
            'Pay immediately on day 1',
          ],
          correctIndex: 0,
          explanation: 'The 70% gate protects your \$150 until timed practice proves readiness.',
        ),
        const QuickCheckQuestion(
          prompt: 'What turns an AI prompter into a Canadian-interview-ready developer?',
          options: [
            'Reading, tracing, and debugging code independently',
            'Hiding error messages',
            'Using longer prompts',
          ],
          correctIndex: 0,
          explanation: 'Canadian interviews test reading, writing, and debugging without AI.',
        ),
      ],
    );
  }
}

class _AuthoredLesson {
  final String title;
  final String goal;
  final String ladder;
  final String whyExists;
  final String codeLanguage;
  final String codeSnippet;
  final String codeExplanation;
  final List<Map<String, String>> fourThings;
  final String trap;
  final List<LessonWord> newWords;
  final List<String> practicePrompts;
  final List<QuickCheckQuestion> quickCheck;

  const _AuthoredLesson({
    required this.title,
    required this.goal,
    required this.ladder,
    required this.whyExists,
    required this.codeLanguage,
    required this.codeSnippet,
    required this.codeExplanation,
    this.fourThings = const [],
    required this.trap,
    required this.newWords,
    this.practicePrompts = const [],
    required this.quickCheck,
  });
}

class _SyllabusBlueprint {
  final String title;
  final String goal;
  final String ladder;
  final String whyExists;
  final String codeSnippet;
  final String codeExplanation;
  final String trap;
  final List<LessonWord> newWords;
  final List<QuickCheckQuestion> quickCheck;

  const _SyllabusBlueprint({
    required this.title,
    required this.goal,
    required this.ladder,
    required this.whyExists,
    required this.codeSnippet,
    required this.codeExplanation,
    required this.trap,
    required this.newWords,
    required this.quickCheck,
  });
}
