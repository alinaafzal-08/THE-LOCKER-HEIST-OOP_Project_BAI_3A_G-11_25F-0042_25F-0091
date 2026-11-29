# The Locker Heist

A console-based detective game written in C++ for the CL1004 Object Oriented Programming course, Fall 2026, FAST-NUCES Faisalabad-Chiniot Campus.

## Team

| Name | Roll Number | GitHub |
|------|-------------|--------|
| Alina Afzal | 25F-0042 | [alinaafzal-08](https://github.com/alinaafzal-08) |
| Samreen Kousar | 25F-0091 | [samreenkousar578](https://github.com/samreenkousar578) |

## About the Game

You play as a detective investigating a theft at a mansion. Visit locations, interview suspects, collect clue tiles, form the culprit's name from the tiles, and accuse the right person before you run out of turns or credibility. Every new game picks a random culprit so the story is different each time.

## Repository

`THE-LOCKER-HEIST-OOP_Project_BAI_3A_G-11_25F-0042_25F-0091`

## How to Build and Run

1. Open `TheLockerHeist.sln` in Visual Studio 2022.
2. Set the configuration to **x64 Debug**.
3. Press **F5** (Build and Run).
4. Make sure the **working directory** is set to `TheLockerHeist\` (this is where the data files live).  
   In Visual Studio: Project Properties → Debugging → Working Directory → `$(ProjectDir)`.

### Build with g++ (MinGW)

```
D:\mingw64\bin\g++.exe -std=c++17 -Wall TheLockerHeist\heist.cpp TheLockerHeist\main.cpp -o x64\Debug\heist.exe
```

Then run from the `TheLockerHeist\` folder:

```
cd TheLockerHeist
..\x64\Debug\heist.exe
```

## Project Files

| File | Purpose |
|------|---------|
| `TheLockerHeist/heist.h` | All class and struct declarations, enums, template |
| `TheLockerHeist/heist.cpp` | All class and function definitions |
| `TheLockerHeist/main.cpp` | Program entry point |
| `TheLockerHeist/clue.txt` | Clue tile data (culprit roles and word tiles) |
| `TheLockerHeist/locations.txt` | Location and clue-index mapping |
| `TheLockerHeist/characters.txt` | Character names and roles |
| `TheLockerHeist/rules.txt` | Game rule values (turns, credibility, penalties) |
| `TheLockerHeist/about.txt` | Story text shown at game start |
| `TheLockerHeist/leader/scoreBoard.txt` | Persistent leaderboard |
| `TheLockerHeist.sln` | Visual Studio solution file |
| `TheLockerHeist.vcxproj` | Visual Studio project file |

## Known Limitations

1. The game compiles with MSVC (Visual Studio) and MinGW g++. Clang has not been tested.
2. The random culprit selection is seeded from the system clock; two games started within the same second may occasionally pick the same culprit.
3. Screen-clearing uses `system("cls")` which works on Windows only.
4. The leaderboard sorts entries by most recent game first (append order); there is no alphabetical sort.
5. All input is read from `std::cin`; redirecting a file via `< input.txt` works for scripted play.

## AI Use Statement

This project was developed with the assistance of Google Antigravity (AI), as permitted by the course manual (CL1004 OOP Fall-26, page 1 instruction 9, section 5.2). All team members have reviewed, understood, and can explain every part of the code.
