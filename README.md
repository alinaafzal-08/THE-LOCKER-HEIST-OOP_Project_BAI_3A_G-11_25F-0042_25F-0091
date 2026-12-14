# The Locker Heist

A console-based detective game written in C++ for the **CL1004 Object Oriented Programming** course at FAST-NUCES Faisalabad-Chiniot Campus.

## Team Details

| Name | Roll Number | Role & Focus | GitHub Account |
|------|-------------|--------------|----------------|
| Alina Afzal | 25F-0042 | Architecture, Character Hierarchy, Diamond Inheritance, Exceptions, TileRack | [@alinaafzal-08](https://github.com/alinaafzal-08) |
| Samreen Kousar | 25F-0091 | DynamicArray Template, GameEngine Singleton, Board Models, File I/O, Scoreboard | [@samreenkousar578](https://github.com/samreenkousar578) |
| Taha Ahmad | 23F3040 | Console ANSI Colours, Screen Management, Presentation Polish | — |

---

## About the Game

You play as a consulting detective summoned to the countryside estate of Mr. Leonardo. A priceless ancestral heirloom has been stolen from the mansion's high-security locker. Seven suspects reside under the same roof: a cook, a guard, a servant, two business partners, a personal assistant, and the owner's child.

To crack the case:
1. Search the mansion's seven locations to discover letter clue tiles.
2. Interrogate the suspects to collect testimonial letter clues (higher-status witnesses demand minimum credibility thresholds).
3. Manage your dual tile racks (locations and characters).
4. Place clues onto the dual-row Scrabble crossword board to decipher two secret words (Word 1: 7-letter culprit role, Word 2: 8-letter suspect trait).
5. Accuse the true culprit before running out of turns (25 max) or credibility (100 starting points). Every match randomly selects a different culprit for endless replayability.

---

## How to Build and Run in Visual Studio 2022

1. Open `TheLockerHeist.sln` in **Visual Studio 2022**.
2. Select the **x64 Debug** or **x64 Release** configuration from the top toolbar.
3. Press **Ctrl + F5** (or **F5** to run with debugging).
4. **Important**: The solution file is pre-configured with `LocalDebuggerWorkingDirectory = $(ProjectDir)` so that `heist.exe` automatically finds all six flat data files (`clue.txt`, `locations.txt`, `characters.txt`, `rules.txt`, `about.txt`, and `leader/scoreBoard.txt`) inside the `TheLockerHeist\` directory.

### Build via MinGW (g++)

```bash
D:\mingw64\bin\g++.exe -std=c++17 -Wall -Wextra -O2 TheLockerHeist\heist.cpp TheLockerHeist\main.cpp -o x64\Release\heist.exe
cd TheLockerHeist
..\x64\Release\heist.exe
```

---

## Folder Structure

```
The-Locker-Heist-OOP-Project/
├── TheLockerHeist.sln              # Visual Studio 2022 solution file
├── TheLockerHeist/
│   ├── TheLockerHeist.vcxproj      # Visual Studio 2022 C++17 project file
│   ├── TheLockerHeist.vcxproj.filters
│   ├── heist.h                     # Header: class, struct, enum declarations and templates
│   ├── heist.cpp                   # Implementation: all member functions and logic
│   ├── main.cpp                    # Driver: entry point, ScoreBoard lifetime, GameEngine run
│   ├── about.txt                   # Story scenario and course credit data
│   ├── characters.txt              # Suspect roles, nationalities, and letter matrices
│   ├── clue.txt                    # Culprit roles and target solution words
│   ├── locations.txt               # Mansion locations and position-indexed clue letters
│   ├── rules.txt                   # Turn limits, credibility rules, and penalty values
│   └── leader/
│       └── scoreBoard.txt          # Persistent match records and leaderboard database
├── Screenshots/
│   ├── ClassDiagram/               # 4-page UML Class Diagram exports + .drawio file
│   ├── Output/                     # 25 verified real console execution screenshots
│   └── TextFiles/                  # 6 verified editor screenshots of all flat data files
├── README.md                       # Repository documentation
└── .gitignore
```

---

## Known Limitations

1. **Windows Console Dependency**: Screen refreshing utilizes the native Win32 call `system("cls")`. Running on POSIX operating systems (Linux/macOS) requires ANSI terminal escape sequence support.
2. **Monolithic Single-Header Translation Unit**: Per project specification S3 strictly forbidding extra `.h` or `.cpp` files, all class declarations, enums, exceptions, and templates are centralized in `heist.h`.
3. **Pseudo-Random Clock Granularity**: The culprit selection randomizer combines `std::time(nullptr)` with process ASLR stack addresses. Rapid automated scripts started within the exact same microsecond could receive identical seeds without hardware entropy.
4. **Append-Only Sequential Leaderboard Records**: Match histories in `leader/scoreBoard.txt` are maintained in chronological order rather than an in-memory priority queue sorted by credibility or turns left.

---

## Course

Developed for **CL1004 Object Oriented Programming** at FAST-NUCES Faisalabad-Chiniot Campus. All contributors have reviewed, tested, and verified the complete C++ codebase.
