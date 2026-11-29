# Comment Review & Personalization Checklist — The Locker Heist
**CL1004 Object Oriented Programming | Fall 2026 | FAST-NUCES Faisalabad-Chiniot Campus**  
**Team:** Alina Afzal (25F-0042) & Samreen Kousar (25F-0091)

Instruction 1 of the official project manual requires each contributor to understand, verify, and personalize the explanatory comments of their assigned codebase components in their own human words prior to the viva evaluation. Use this checklist to review, verify, and personalize the functions and classes for each contributor.

---

## 1. Alina Afzal (25F-0042) Review Checklist

Alina was the primary contributor for odd-numbered commits:
- **Commit 1 (`b595cc0`)**: Three-file project architecture, enums (`WordRow`, `GameState`, `MenuChoice`), foundation structs (`Tile`, `Clue`, `Location`).
- **Commit 3 (`0f3dc4e`)**: Abstract `Character` hierarchy, `Victim`, `Suspect`, `BusinessRelations`, `CloseRelations`, `PA` diamond inheritance, and `CharacterFactory`.
- **Commit 5 (`25e5bed`)**: `Cottage` room management, raw pointer arrays (`Location**`), `Detective` composed racks, and clue collection mechanics.
- **Commit 7 (`d2ac5e9`)**: `ScoreBoard` persistence class, equality operator overloads, `TileRack::operator+` selection sort, and friend stream operators.
- **Commit 9 (`cbc1205`)**: Active exploration game loop, location visits, suspect interviews, polymorphic credibility restrictions, and turn/credibility arithmetic.
- **Commit 11 (`6bf5bfc`)**: Hardened error handling, fatal exception propagation to `main()`, non-fatal fallbacks, and complete end-to-end regression test suite.

### Key Functions for Alina to Personalize:

| Class / Component | Function / Method | File & Line Range | Key Concepts to Explain in Your Own Words | Reviewed & Personalised |
|-------------------|-------------------|-------------------|-------------------------------------------|:-----------------------:|
| `Character` | `Character::Character`, `~Character`, `display` | `heist.cpp:1115-1150` | Abstract base class, initialization of private members, virtual destructor decrements `liveCount`. | [ ] |
| `Victim` | `Victim::getMinimumCredibility`, `getClue` | `heist.cpp:1180-1250` | Overriding virtual methods to return Victim-specific clue and interview threshold (80). | [ ] |
| `PA` | `PA::PA`, `getMinimumCredibility` | `heist.cpp:1775-1840` | Resolving diamond inheritance from `BusinessRelations` and `CloseRelations` via virtual base `Suspect`. | [ ] |
| `Cottage` | `Cottage::searchLocation`, `allSearched` | `heist.cpp:2950-3020` | Dynamic array indexing, 1-based room number bounds checking, returning discovered `Clue`. | [ ] |
| `ScoreBoard` | `ScoreBoard::addScore`, `displayAll` | `heist.cpp:1068-1240` | Appending match rows, parsing pipe-delimited format, ASCII table rendering, file exception handling. | [ ] |
| `TileRack` | `TileRack::operator+` | `heist.cpp:2118-2165` | Selection sort algorithm ordering tiles by board position, inserting space separator tile at position 0. | [ ] |
| `GameEngine` | `GameEngine::doVisit`, `doInterview` | `heist.cpp:4170-4280` | Turn deduction, credibility penalty (-5) on repeated visits or failed credibility threshold. | [ ] |
| `GameEngine` | `GameEngine::run` | `heist.cpp:4072-4153` | Rethrowing fatal `FileNotFoundException` and `FileCorruptException` to `main()`, handling non-fatal errors. | [ ] |
| `main.cpp` | `main` | `main.cpp:2520-2588` | Catching `const GameException&`, reporting `Fatal data error: <message>`, releasing Singleton, exit 1. | [ ] |

---

## 2. Samreen Kousar (25F-0091) Review Checklist

Samreen was the primary contributor for even-numbered commits:
- **Commit 2 (`c4f6c7d`)**: Custom `GameException` hierarchy (10 derived classes), `StringUtils` static utilities, and `DataLoader` authentic file parsers.
- **Commit 4 (`b49a90d`)**: `TileRack` and `Scrabble` board models with manual raw dynamic memory allocation (`new[]`/`delete[]`).
- **Commit 6 (`7e54e8f`)**: `DynamicArray<T>` generic class template, auto-doubling heap buffer, and refactoring `TileRack`, `Scrabble`, and `Cottage`.
- **Commit 8 (`70b8c0e`)**: Singleton `GameEngine`, `ConsoleUtils` terminal I/O helpers, main menu loop, and New Game initialization with random culprit.
- **Commit 10 (`d312db8`)**: Word formation (`doFormWord`), suspect accusation (`doAccuse`), combined clue reveal across all 7 culprits, and WIN on turn 25 precedence.
- **Commit 12 (Current)**: Final integration, clean-clone verification, AddressSanitizer memory safety audit, requirements checklist, and viva defense guide.

### Key Functions for Samreen to Personalize:

| Class / Component | Function / Method | File & Line Range | Key Concepts to Explain in Your Own Words | Reviewed & Personalised |
|-------------------|-------------------|-------------------|-------------------------------------------|:-----------------------:|
| `GameException` | `GameException::getMessage`, `getCategory` | `heist.cpp:305-325` | Custom polymorphic exception hierarchy without `std::exception`; category and code storage. | [ ] |
| `StringUtils` | `StringUtils::trim`, `splitByDelimiter` | `heist.cpp:335-430` | Manual whitespace/CRLF stripping and delimiter parsing without `<sstream>` or `<cctype>`. | [ ] |
| `DataLoader` | `DataLoader::validateConsistency` | `heist.cpp:940-990` | Cross-checking clue profiles against location letters and character traits; throwing on mismatch. | [ ] |
| `DynamicArray<T>` | `push`, `operator[]`, `resize` | `heist.h:488-577` | Automatic capacity doubling (`capacity * 2`), deep-copy re-allocation, 0-based bounds checking. | [ ] |
| `Scrabble` | `Scrabble::placeLetter`, `verifyWord` | `heist.cpp:2610-2720` | Matching letter to solution word, checking case-insensitive equality, row completion check. | [ ] |
| `ConsoleUtils` | `ConsoleUtils::readIntInRange`, `readYesNo` | `heist.cpp:3496-3555` | Safe input loop consuming invalid lines and non-numeric characters without throwing or crashing. | [ ] |
| `GameEngine` | `GameEngine::getInstance`, `destroyInstance` | `heist.cpp:3560-3620` | Thread-safe Meyers-style or dynamic pointer Singleton implementation with controlled teardown. | [ ] |
| `GameEngine` | `GameEngine::doFormWord` | `heist.cpp:4370-4470` | Incomplete row validation, wrong word penalty (-10 cred, 1 turn), solving row, and rack merging. | [ ] |
| `GameEngine` | `GameEngine::doAccuse` | `heist.cpp:4475-4520` | Validating suspect index (1-7), comparing culprit role, setting `GameState::Won`, wrong turn penalty. | [ ] |
| `GameEngine` | `GameEngine::GameEngine()` (constructor) | `heist.cpp:3570-3586` | Seeding `srand()` combining `time(nullptr)` with process ASLR stack address and clock ticks. | [ ] |

---

## 3. Pre-Viva Joint Verification Steps

1. **Verify No Forbidden Keywords**: Confirm zero occurrences of `TODO`, `FIXME`, or placeholder text (`git grep -i "todo"`).
2. **Verify Library Limitations**: Confirm only permitted standard headers are included (`<iostream>`, `<fstream>`, `<string>`, `<cstdlib>`, `<ctime>`, `<cstdio>`).
3. **Trace One Full Gameplay Flow Together**:
   - Starting from `main.cpp`: creation of stack `ScoreBoard`, `GameEngine::getInstance()`, and `engine.run()`.
   - Starting a New Game: `askDetectiveName()` -> `beginRound()` -> culprit selection -> character factory creation.
   - Investigation: `doVisit()` collects clue -> `placeLetter()` updates Scrabble -> `doFormWord()` solves word -> `doAccuse()` wins game.
   - Game Over: `finishGame(true)` -> records match row in `scoreBoard` -> displays ASCII summary table -> cleans up heap memory.
