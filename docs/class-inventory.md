# Class Inventory — The Locker Heist
**Binding architecture contract. Names, visibilities, and relationships here govern every commit.**  
Last updated: Commit 12 (Samreen Kousar, 25F-0091).

---

## 1. Enums and Structs

### Scoped Enums (`heist.h`)

| Enum Name | Underlying Type | Enumerators & Values | Architectural Role |
|-----------|-----------------|----------------------|-------------------|
| `WordRow` | `int` | `Word1 = 0`<br>`Word2 = 1` | Distinguishes Word 1 (7-letter culprit role) from Word 2 (8-letter trait). Numeric values serve directly as 0-based array indices for racks and Scrabble board rows. |
| `GameState` | `int` | `Menu`<br>`Playing`<br>`Won`<br>`Lost`<br>`Exit` | State-machine enum controlling top-level game flow transitions in `GameEngine::run()` and `GameEngine::runInGameLoop()`. |
| `MenuChoice` | `int` | `NewGame = 1`<br>`ViewLeaderBoard = 2`<br>`About = 3`<br>`Rules = 4`<br>`Exit = 5` | Explicit integer mapping for player main menu input parsed via `ConsoleUtils::readIntInRange()`. |

---

### Foundation & Data Record Structs (`heist.h`)

#### `Tile` (`struct`)
*One cell on a TileRack or Scrabble crossword board.*
- Attributes:
  - `+ tileLetter: char = ' '` (character stored on tile; `' '` if empty)
  - `+ filled: bool = false` (true when a valid letter has been placed)
- Methods & Operators:
  - `+ operator==(const Tile& other) const: bool` (compares `tileLetter` only per manual Section 5.1 / Module 11)
  - `+ operator!=(const Tile& other) const: bool`
  - `+ friend operator<<(std::ostream& out, const Tile& tile): std::ostream&` (renders `[L]` or `[ ]`)
  - `+ friend operator>>(std::istream& in, Tile& tile): std::istream&` (extracts char into `tileLetter`, marks `filled = true`)

#### `Clue` (`struct`)
*Letter hint discovered during investigation.*
- Attributes:
  - `+ clueLetter: char = ' '` (letter revealed)
  - `+ cluePosition: int = 0` (1-based target word position)
  - `+ clueRow: WordRow = WordRow::Word1` (target row: `Word1` or `Word2`)
- Methods & Operators:
  - `+ operator==(const Clue& other) const: bool` (compares letter, position, and row)
  - `+ operator!=(const Clue& other) const: bool`

#### `Location` (`struct`)
*One searchable room in the cottage.*
- Attributes:
  - `+ locName: std::string = ""` (room display name)
  - `+ letterClueLoc: char = ' '` (clue letter present here)
  - `+ boardPosLoc: int = 0` (1-based position in Word 1)
  - `+ locRow: WordRow = WordRow::Word1` (always Word 1 for cottage locations)
  - `+ locSearchFlag: bool = false` (true if room has already been searched)
- Methods & Operators:
  - `+ friend operator<<(std::ostream& out, const Location& loc): std::ostream&` (renders room name and search status)
  - `+ friend operator>>(std::istream& in, Location& loc): std::istream&` (extracts name, letter, position)

#### `RulesConfig` (`struct`)
*Game rule parameters parsed from rules.txt.*
- Attributes:
  - `+ maxTurns: int = 25`
  - `+ startingCredibility: int = 100`
  - `+ wrongTurnPenalty: int = -5` (signed negative)
  - `+ wrongWordPenalty: int = -10` (signed negative)
  - `+ winCondition: std::string = "Accuse_Correct_Culprit"`
  - `+ loseCondition: std::string = "Credibility_Zero_Or_Turns_Exhausted"`
- Methods:
  - `+ static defaultRules(): RulesConfig` (safe fallback on missing or corrupt rules.txt)

#### `ClueProfile` (`struct`)
*One row of clue.txt.*
- Attributes:
  - `+ culpritRole: std::string = ""` (e.g., "Cook", "Guard")
  - `+ word1: std::string = ""` (7-letter secret word)
  - `+ word2: std::string = ""` (8-letter secret word)

#### `LocationRecord` (`struct`)
*One row of locations.txt.*
- Attributes:
  - `+ placeName: std::string = ""`
  - `+ word1Pos: int = 0` (1-based index 1-7)
  - `+ letters: char[7]` (clue letters for Cook[0]...Child[6])

#### `CharacterRecord` (`struct`)
*One row of characters.txt.*
- Attributes:
  - `+ name: std::string = ""`
  - `+ role: std::string = ""`
  - `+ nationality: std::string = ""`
  - `+ word2Pos: int = 0` (1-based index 1-8)
  - `+ letters: char[7]` (clue letters for Cook[0]...Child[6])
  - `+ isCulprit: bool = false`

---

## 2. Exception Hierarchy (Module 7)

All exceptions derive from `GameException` (built from scratch; zero dependency on `<stdexcept>` or `std::exception`). Thrown by value, caught polymorphically by `const GameException&`.

```
GameException
├── InvalidInputException
├── FileNotFoundException
├── FileCorruptException
├── InvalidPositionException
├── SlotFilledException
├── InvalidLetterException
├── WordIncompleteException
├── InvalidWordException
├── RackFullException
├── RackEmptyException
└── InterviewRestrictedException
```

### Exception Class Specifications
- `GameException`:
  - `# message: std::string`
  - `# errorCode: int`
  - `+ GameException(msg: const std::string&, code: int)`
  - `+ virtual ~GameException()`
  - `+ virtual getMessage() const: std::string`
  - `+ getErrorCode() const: int`
  - `+ virtual getCategory() const: std::string` ("Game Exception")
- `InvalidInputException` (code 101): `+ explicit InvalidInputException(msg); + getCategory() const override` ("Invalid Input")
- `FileNotFoundException` (code 102): `+ explicit FileNotFoundException(fileName); + getCategory() const override` ("File Not Found")
- `FileCorruptException` (code 103): `+ FileCorruptException(fileName, lineNum, detail); + getCategory() const override` ("File Corrupt")
- `InvalidPositionException` (code 104): `+ InvalidPositionException(pos, maxPos); + getCategory() const override` ("Invalid Position")
- `SlotFilledException` (code 105): `+ explicit SlotFilledException(pos); + getCategory() const override` ("Slot Filled")
- `InvalidLetterException` (code 106): `+ InvalidLetterException(letter, pos); + getCategory() const override` ("Invalid Letter")
- `WordIncompleteException` (code 107): `+ explicit WordIncompleteException(rowName); + getCategory() const override` ("Word Incomplete")
- `InvalidWordException` (code 108): `+ explicit InvalidWordException(word); + getCategory() const override` ("Invalid Word")
- `RackFullException` (code 109): `+ explicit RackFullException(capacity); + getCategory() const override` ("Rack Full")
- `RackEmptyException` (code 110): `+ RackEmptyException(); + getCategory() const override` ("Rack Empty")
- `InterviewRestrictedException` (code 111): `+ InterviewRestrictedException(name, reqCred, curCred); + getCategory() const override` ("Interview Restricted")

---

## 3. Utility & Infrastructure Classes

### `StringUtils` (`class`, pure static)
- Methods:
  - `+ static trim(str: const std::string&): std::string`
  - `+ static splitByDelimiter(line: const std::string&, delim: char, parts: std::string[], maxParts: int): int`
  - `+ static toUpperCase(str: const std::string&): std::string`
  - `+ static isAllLetters(str: const std::string&): bool`
  - `+ static isSingleLetter(c: char): bool`
  - `+ static parseInt(str: const std::string&): int`
  - `+ static intToString(val: int): std::string`
  - `+ static padWithZeros(val: int, width: int): std::string`
  - `+ static equalsIgnoreCase(a: const std::string&, b: const std::string&): bool`
  - `+ static replaceChar(str: const std::string&, oldC: char, newC: char): std::string`
  - `+ static underscoreToSpace(str: const std::string&): std::string`
  - `+ static spaceToUnderscore(str: const std::string&): std::string`
  - `+ static currentDateDDMMYY(): std::string`
  - `+ static formatPersonName(name: const std::string&): std::string`
  - `+ static formatPlaceName(name: const std::string&): std::string`

### `DataLoader` (`class`, pure static)
- Constants:
  - `+ static const char* const FILE_RULES` ("rules.txt")
  - `+ static const char* const FILE_CLUE` ("clue.txt")
  - `+ static const char* const FILE_LOCATIONS` ("locations.txt")
  - `+ static const char* const FILE_CHARACTERS` ("characters.txt")
  - `+ static const char* const FILE_ABOUT` ("about.txt")
  - `+ static const char* const FILE_SCOREBOARD` ("leader/scoreBoard.txt")
  - `+ static const int ROLE_COUNT = 7`
  - `+ static const int LOCATION_COUNT = 7`
  - `+ static const int CHARACTER_COUNT = 8`
  - `+ static const int WORD1_LENGTH = 7`
  - `+ static const int WORD2_LENGTH = 8`
- Methods:
  - `+ static loadRules(path: const std::string&): RulesConfig`
  - `+ static loadClueProfiles(path: const std::string&, out: ClueProfile[], cap: int): int`
  - `+ static loadLocations(path: const std::string&, out: LocationRecord[], cap: int): int`
  - `+ static loadCharacters(path: const std::string&, out: CharacterRecord[], cap: int): int`
  - `+ static loadAboutText(path: const std::string&): std::string`
  - `+ static validateConsistency(profiles: const ClueProfile[], locs: const LocationRecord[], chars: const CharacterRecord[]): void`
  - `+ static roleToColumn(role: const std::string&): int`

### `ConsoleUtils` (`class`, pure static)
- Attributes:
  - `- static inputClosed: bool`
  - `- static selfTestMode: bool`
- Methods:
  - `+ static clearScreen(): void`
  - `+ static readLine(prompt: const std::string&): std::string`
  - `+ static readIntInRange(prompt: const std::string&, minVal: int, maxVal: int): int`
  - `+ static readYesNo(prompt: const std::string&): bool`
  - `+ static isInputClosed(): bool`
  - `+ static setSelfTestMode(enabled: bool): void`
  - `+ static isSelfTestMode(): bool`

### `ScoreBoard` (`class`)
*Persistent match storage manager for leader/scoreBoard.txt.*
- Attributes:
  - `- filePath: std::string`
- Methods:
  - `+ explicit ScoreBoard(path: const std::string& = DataLoader::FILE_SCOREBOARD)`
  - `+ addScore(name: const std::string&, won: bool, cred: int, turnsLeft: int, culprit: const std::string&, date: const std::string&): void`
  - `+ displayAll(out: std::ostream& = std::cout) const: void`
  - `+ getEntryCount() const: int`
  - `+ getFilePath() const: std::string`

---

## 4. Generic Container Template (`DynamicArray<T>`)

### `DynamicArray<T>` (`template <typename T> class`)
*Type-safe generic dynamically resizing contiguous heap array adhering to RAII and the Rule of Three.*
- Attributes:
  - `- data: T*` (heap-allocated buffer)
  - `- capacity: int` (allocated capacity)
  - `- size: int` (number of active elements)
- Methods:
  - `+ explicit DynamicArray(initialCapacity: int = 4)`
  - `+ DynamicArray(const DynamicArray& other)` (deep copy constructor)
  - `+ operator=(const DynamicArray& other): DynamicArray&` (deep copy assignment, self-assignment safe)
  - `+ ~DynamicArray()` (releases `data` heap buffer)
  - `+ push(item: const T&): void` (appends element; auto-doubles capacity when full)
  - `+ operator[](index: int): T&` (validates `0 <= index < size`; throws `InvalidPositionException`)
  - `+ operator[](index: int) const: const T&`
  - `+ removeAt(index: int): void` (removes element at index, shifts remainder left)
  - `+ clear(): void` (resets size to 0)
  - `+ resize(newSize: int): void` (resizes buffer; initializes new elements to `T()`)
  - `+ getSize() const: int`
  - `+ getCapacity() const: int`
  - `+ isEmpty() const: bool`
- Bound Template Uses:
  - `DynamicArray<Tile>` (used in `TileRack` and `Scrabble`)
  - `DynamicArray<int>` (used in `TileRack` for parallel position tracking)
  - `DynamicArray<Location>` (used in `Cottage`)

---

## 5. Board Models

### `TileRack` (`class`)
*Linear inventory of collected letter tiles.*
- Attributes:
  - `- tiles: DynamicArray<Tile>` (dynamic array of `Tile` instances)
  - `- positions: DynamicArray<int>` (parallel dynamic array of 1-based board positions)
  - `- capacity: int` (maximum capacity: 7 for Word 1, 8 for Word 2, 16 for combined)
- Friends:
  - `<<friend>> class GameEngine`
  - `<<friend>> operator<<(std::ostream& out, const TileRack& rack): std::ostream&`
- Methods:
  - `- addRawTile(letter: char, position: int, isFilled: bool = true): void`
  - `+ explicit TileRack(capacity: int = 8)`
  - `+ TileRack(const TileRack& other)` (deep copy constructor)
  - `+ operator=(const TileRack& other): TileRack&` (deep copy assignment)
  - `+ ~TileRack()`
  - `+ operator+(const TileRack& other) const: TileRack` (concatenates two racks, sorts by position using custom selection sort, inserts separator tile at pos 0)
  - `+ getClueText() const: std::string` (space-separated letter sequence)
  - `+ addTile(clue: const Clue&): void`
  - `+ removeTile(index: int): void`
  - `+ removeLast(): void`
  - `+ clear(): void`
  - `+ getCount() const: int`
  - `+ getCapacity() const: int`
  - `+ isFull() const: bool`
  - `+ isEmpty() const: bool`
  - `+ getLetterAt(index: int) const: char`
  - `+ getPositionAt(index: int) const: int`
  - `+ hasPosition(position: int) const: bool`
  - `+ markPlaced(position: int): void`
  - `+ isPlaced(position: int) const: bool`
  - `+ display(out: std::ostream&) const: void`

### `Scrabble` (`class`)
*Crossword board managing 2 jagged word rows.*
- Attributes:
  - `- rows: DynamicArray<Tile>[2]` (`rows[0]` length 7, `rows[1]` length 8)
  - `- rowLength: int[2]` (`{7, 8}`)
  - `- targetWord: std::string[2]` (solution words)
  - `- targetsLoaded: bool`
- Friends:
  - `<<friend>> class GameEngine`
  - `<<friend>> operator<<(std::ostream& out, const Scrabble& scrabble): std::ostream&`
  - `<<friend>> operator>>(std::istream& in, Scrabble& scrabble): std::istream&`
- Methods:
  - `+ Scrabble()`
  - `+ Scrabble(word1: const std::string&, word2: const std::string&)`
  - `+ Scrabble(const Scrabble& other)` (deep copy constructor)
  - `+ operator=(const Scrabble& other): Scrabble&` (deep copy assignment)
  - `+ ~Scrabble()`
  - `+ loadTargetWords(word1: const std::string&, word2: const std::string&): void`
  - `+ placeLetter(clue: const Clue&): void`
  - `+ revealLetter(row: WordRow, position: int) const: char`
  - `+ isRowComplete(row: WordRow) const: bool`
  - `+ isComplete() const: bool`
  - `+ getRowLength(row: WordRow) const: int`
  - `+ getFilledCount(row: WordRow) const: int`
  - `+ getRowString(row: WordRow) const: std::string`
  - `+ getTargetWord(row: WordRow) const: std::string`
  - `+ verifyWord(row: WordRow, typedWord: const std::string&) const: void`
  - `+ display(out: std::ostream&) const: void`

### `Cottage` (`class`)
*Container of 7 searchable rooms.*
- Attributes:
  - `- locations: DynamicArray<Location>`
- Friends:
  - `<<friend>> class GameEngine`
  - `<<friend>> operator<<(std::ostream& out, const Cottage& cottage): std::ostream&`
- Methods:
  - `+ Cottage()`
  - `+ Cottage(records: const LocationRecord[], count: int, culpritColumn: int)`
  - `+ Cottage(const Cottage& other)` (deep copy constructor)
  - `+ operator=(const Cottage& other): Cottage&` (deep copy assignment)
  - `+ ~Cottage()`
  - `+ getLocationCount() const: int`
  - `+ isLocationSearched(number: int) const: bool`
  - `+ searchLocation(number: int): Clue`
  - `+ getLocationClue(number: int) const: Clue`
  - `+ getLocationName(number: int) const: std::string`
  - `+ getSearchedCount() const: int`
  - `+ allSearched() const: bool`
  - `+ displayLocations(out: std::ostream& = std::cout) const: void`

---

## 6. Character Polymorphic Hierarchy (Modules 3 & 9)

```
                     Character [Abstract]
                    /          |         \
                   /           |          \
             Victim       Detective        Suspect [Abstract]
                                         /   |    \
                      +-----------------+    |     +----------------+
                      |                      |                      |
            BusinessRelations (virtual)      |            CloseRelations (virtual)
                      |                      |                      |
                      |                  HouseHelp                  |
                      |                 /    |    \                 |
                   Partner           Cook  Guard  Servant         Child
                      |                      |                      |
                      +------------------>  PA  <-------------------+
                                    (Diamond Inheritance)
```

### Hierarchy Class Specifications

#### `Character` (`class`, abstract)
- Attributes:
  - `- characterName: std::string`
  - `- characterRole: std::string`
  - `- nationality: std::string`
  - `- isCulprit: bool`
  - `- static liveCount: int` (active heap object tracker)
- Friends:
  - `<<friend>> class GameEngine`
  - `<<friend>> operator<<(std::ostream& out, const Character& character): std::ostream&`
  - `<<friend>> operator>>(std::istream& in, Character& character): std::istream&`
- Methods:
  - `+ Character(name: const std::string&, role: const std::string&, nat: const std::string&)`
  - `+ Character(const Character& other)`
  - `+ operator=(const Character& other): Character&`
  - `+ virtual ~Character()` (virtual destructor ensures clean polymorphic deletion)
  - `+ getName() const: std::string`
  - `+ getRole() const: std::string`
  - `+ getNationality() const: std::string`
  - `+ getIsCulprit() const: bool`
  - `+ virtual display(out: std::ostream&) const = 0: void` (pure virtual)
  - `+ virtual getMinimumCredibility() const: int` (returns 0)
  - `+ virtual hasClue() const: bool` (returns false)
  - `+ virtual getClue() const: Clue` (returns empty Clue)
  - `+ virtual isSuspect() const: bool` (returns false)
  - `+ static getLiveCount(): int`

#### `Victim` (`class`, extends `Character`)
- Attributes:
  - `- letterClueChar: char`
  - `- boardPosChar: int`
  - `- clueRowChar: WordRow`
- Constants:
  - `+ static const int MIN_CREDIBILITY_INTERVIEW = 80`
- Methods:
  - `+ Victim(name: const std::string&, nat: const std::string&, letter: char, pos: int)`
  - `+ virtual ~Victim() override`
  - `+ getLetterClue() const: char`
  - `+ getBoardPos() const: int`
  - `+ getClueRow() const: WordRow`
  - `+ display(out: std::ostream&) const override: void`
  - `+ hasClue() const override: bool` (returns true)
  - `+ getClue() const override: Clue`
  - `+ getMinimumCredibility() const override: int` (returns 80)

#### `Detective` (`class`, extends `Character`)
- Attributes:
  - `- credibility: int`
  - `- turns: int`
  - `- solvedWords: std::string*` (dynamic array of 2 strings: `[Word1, Word2]`)
  - `- locationRack: TileRack` (capacity 7, COMPOSITION)
  - `- characterRack: TileRack` (capacity 8, COMPOSITION)
- Constants:
  - `+ static const std::string DEFAULT_NATIONALITY` ("British")
- Friends:
  - `<<friend>> class GameEngine`
- Methods:
  - `+ explicit Detective(name: const std::string& = "Sherlock", startingCred: int = 100)`
  - `+ Detective(const Detective& other)` (deep copy constructor)
  - `+ operator=(const Detective& other): Detective&` (deep copy assignment)
  - `+ virtual ~Detective() override`
  - `+ getCredibility() const: int`
  - `+ reduceCredibility(amount: int): void`
  - `+ addTurn(): void`
  - `+ getTurnsUsed() const: int`
  - `+ setSolvedWord(row: WordRow, word: const std::string&): void`
  - `+ getSolvedWord(row: WordRow) const: std::string`
  - `+ isRowSolved(row: WordRow) const: bool`
  - `+ areBothSolved() const: bool`
  - `+ collectClue(clue: const Clue&): void`
  - `+ getRack(row: WordRow) const: const TileRack&`
  - `+ getRack(row: WordRow): TileRack&`
  - `+ displayRacks(out: std::ostream& = std::cout) const: void`
  - `+ display(out: std::ostream&) const override: void`

#### `Suspect` (`class`, abstract, extends `Character`)
- Attributes:
  - `- letterClueChar: char`
  - `- boardPosChar: int`
  - `- clueRowChar: WordRow`
- Methods:
  - `+ Suspect(name: const std::string&, role: const std::string&, nat: const std::string&, letter: char = ' ', pos: int = 0)`
  - `+ virtual ~Suspect() override`
  - `+ getLetterClue() const: char`
  - `+ setLetterClue(c: char): void`
  - `+ getBoardPos() const: int`
  - `+ setBoardPos(p: int): void`
  - `+ getClueRow() const: WordRow`
  - `+ setClueRow(r: WordRow): void`
  - `+ hasClue() const override: bool`
  - `+ getClue() const override: Clue`
  - `+ isSuspect() const override: bool` (returns true)
  - `+ display(out: std::ostream&) const override = 0: void` (pure virtual)

#### `BusinessRelations` (`class`, extends `virtual public Suspect`)
- Methods:
  - `+ BusinessRelations(name, role, nat, letter, pos)`
  - `+ virtual ~BusinessRelations() override`
  - `+ display(out: std::ostream&) const override: void`

#### `CloseRelations` (`class`, extends `virtual public Suspect`)
- Methods:
  - `+ CloseRelations(name, role, nat, letter, pos)`
  - `+ virtual ~CloseRelations() override`
  - `+ display(out: std::ostream&) const override: void`

#### `HouseHelp` (`class`, extends `public Suspect`)
- Methods:
  - `+ HouseHelp(name, role, nat, letter, pos)`
  - `+ virtual ~HouseHelp() override`
  - `+ getMinimumCredibility() const override: int` (returns 0)
  - `+ display(out: std::ostream&) const override: void`

#### `Cook` (`class`, extends `public HouseHelp`)
- Methods:
  - `+ Cook(name: const std::string&, nat: const std::string&, letter: char, pos: int)`
  - `+ virtual ~Cook() override`
  - `+ display(out: std::ostream&) const override: void`

#### `Guard` (`class`, extends `public HouseHelp`)
- Methods:
  - `+ Guard(name: const std::string&, nat: const std::string&, letter: char, pos: int)`
  - `+ virtual ~Guard() override`
  - `+ display(out: std::ostream&) const override: void`

#### `Servant` (`class`, extends `public HouseHelp`)
- Methods:
  - `+ Servant(name: const std::string&, nat: const std::string&, letter: char, pos: int)`
  - `+ virtual ~Servant() override`
  - `+ display(out: std::ostream&) const override: void`

#### `Partner` (`class`, extends `public BusinessRelations`)
- Attributes:
  - `- partnerNumber: int` (1 or 2)
- Constants:
  - `+ static const int MIN_CREDIBILITY_INTERVIEW = 50`
- Methods:
  - `+ Partner(name: const std::string&, nat: const std::string&, number: int, letter: char, pos: int)`
  - `+ virtual ~Partner() override`
  - `+ getPartnerNumber() const: int`
  - `+ getMinimumCredibility() const override: int` (returns 50)
  - `+ display(out: std::ostream&) const override: void`

#### `PA` (`class`, extends `public BusinessRelations`, `public CloseRelations`)
*Resolves Diamond Inheritance over virtual base class `Suspect`.*
- Constants:
  - `+ static const int MIN_CREDIBILITY_INTERVIEW = 35`
- Methods:
  - `+ PA(name: const std::string&, nat: const std::string&, letter: char, pos: int)`
  - `+ virtual ~PA() override`
  - `+ getMinimumCredibility() const override: int` (returns 35)
  - `+ display(out: std::ostream&) const override: void`

#### `Child` (`class`, extends `public CloseRelations`)
- Attributes:
  - `- age: int`
- Constants:
  - `+ static const int DEFAULT_AGE = 17`
  - `+ static const int MIN_CREDIBILITY_INTERVIEW = 75`
- Methods:
  - `+ Child(name: const std::string&, nat: const std::string&, letter: char, pos: int, age: int = DEFAULT_AGE)`
  - `+ virtual ~Child() override`
  - `+ getAge() const: int`
  - `+ getMinimumCredibility() const override: int` (returns 75)
  - `+ display(out: std::ostream&) const override: void`

#### `CharacterFactory` (`class`, pure static)
- Methods:
  - `+ static create(record: const CharacterRecord&, culpritColumn: int): Character*`

---

## 7. Game Engine Singleton (Modules 2 & 12)

### `GameEngine` (`class`, Singleton)
- Attributes:
  - `- static instance: GameEngine*`
  - `- detective: Detective` (COMPOSITION)
  - `- cottage: Cottage` (COMPOSITION)
  - `- scrabble: Scrabble` (COMPOSITION)
  - `- combinedClue: TileRack` (capacity 16, COMPOSITION)
  - `- cast: Character*[8]` (COMPOSITION; array of 8 owned heap pointers)
  - `- scoreBoard: ScoreBoard*` (ASSOCIATION; owned externally by `main()`)
  - `- rules: RulesConfig`
  - `- state: GameState`
  - `- culpritColumn: int` (0-based: 0=Cook...6=Child)
  - `- forcedCulpritColumn: int` (-1 = random, 0-6 = forced)
  - `- profiles: ClueProfile[7]`
  - `- locationRecords: LocationRecord[7]`
  - `- characterRecords: CharacterRecord[8]`
  - `- interviewed: bool[8]`
- Constants:
  - `+ static const int MAX_DETECTIVE_NAME_LEN = 20`
  - `+ static const int CAST_SIZE = 8`
- Private Methods:
  - `- GameEngine()`
  - `- ~GameEngine()`
  - `- GameEngine(const GameEngine&) = delete`
  - `- operator=(const GameEngine&) = delete`
  - `- showMainMenu(): void`
  - `- handleNewGame(): void`
  - `- runInGameLoop(): void`
  - `- handleVisitLocation(): void`
  - `- handleInterviewPerson(): void`
  - `- handleFormWord(): void`
  - `- handleAccuse(): void`
  - `- printBothWordsSolvedMessage(): void`
  - `- showRules(): void`
  - `- showAbout(): void`
  - `- showLeaderboard(): void`
  - `- askDetectiveName(): std::string`
- Public Methods:
  - `+ static getInstance(): GameEngine&`
  - `+ static destroyInstance(): void`
  - `+ attachScoreBoard(sb: ScoreBoard*): void`
  - `+ run(): void`
  - `+ beginRound(detectiveName: const std::string&): void`
  - `+ setForcedCulprit(oneToSeven: int): void`
  - `+ doVisit(locationNumber: int): Clue`
  - `+ doInterview(characterNumber: int): Clue`
  - `+ applyWrongStep(): void`
  - `+ evaluateEndConditions(): bool`
  - `+ finishGame(won: bool): void`
  - `+ isCharacterInterviewed(characterNumber: int) const: bool`
  - `+ doFormWord(row: WordRow, typedWord: const std::string&): void`
  - `+ doAccuse(suspectNumber: int): bool`
  - `+ getSuspect(suspectNumber: int) const: Character*`
  - `+ static sanitiseName(raw: const std::string&, spaceReplacement: char): std::string`
  - `+ static loadRulesOrDefaults(path: const std::string&, usedDefaults: bool&): RulesConfig`
  - `+ getCulpritColumn() const: int`
  - `+ getCharacter(i: int) const: const Character*`
  - `+ getScrabble() const: const Scrabble&`
  - `+ getCottage() const: const Cottage&`
  - `+ getDetective() const: const Detective&`
  - `+ getDetective(): Detective&`
  - `+ getRules() const: const RulesConfig&`
  - `+ getCombinedClue() const: const TileRack&`

---

## 8. Complete Relationships Table for UML Diagram

| Source Class | Target Class | UML Relationship Type | Arrow Notation | Multiplicity | Description |
|--------------|--------------|-----------------------|----------------|--------------|-------------|
| `Victim` | `Character` | Inheritance | `──▷` (`<\|--`) | 1 : 1 | Victim is-a Character |
| `Detective` | `Character` | Inheritance | `──▷` (`<\|--`) | 1 : 1 | Detective is-a Character |
| `Suspect` | `Character` | Inheritance | `──▷` (`<\|--`) | 1 : 1 | Suspect is-a Character (abstract) |
| `BusinessRelations` | `Suspect` | Virtual Inheritance | `──▷` (`<\|-- <<virtual>>`) | 1 : 1 | Virtual base class prevents duplicate subobjects |
| `CloseRelations` | `Suspect` | Virtual Inheritance | `──▷` (`<\|-- <<virtual>>`) | 1 : 1 | Virtual base class prevents duplicate subobjects |
| `HouseHelp` | `Suspect` | Inheritance | `──▷` (`<\|--`) | 1 : 1 | HouseHelp is-a Suspect |
| `Cook` | `HouseHelp` | Inheritance | `──▷` (`<\|--`) | 1 : 1 | Cook is-a HouseHelp |
| `Guard` | `HouseHelp` | Inheritance | `──▷` (`<\|--`) | 1 : 1 | Guard is-a HouseHelp |
| `Servant` | `HouseHelp` | Inheritance | `──▷` (`<\|--`) | 1 : 1 | Servant is-a HouseHelp |
| `Partner` | `BusinessRelations` | Inheritance | `──▷` (`<\|--`) | 1 : 1 | Partner is-a BusinessRelations |
| `Child` | `CloseRelations` | Inheritance | `──▷` (`<\|--`) | 1 : 1 | Child is-a CloseRelations |
| `PA` | `BusinessRelations` | Multiple Inheritance | `──▷` (`<\|--`) | 1 : 1 | PA inherits business relationship branch |
| `PA` | `CloseRelations` | Multiple Inheritance | `──▷` (`<\|--`) | 1 : 1 | PA inherits personal relationship branch |
| `GameEngine` | `Detective` | Composition | `◆──` (`*--`) | 1 : 1 | GameEngine owns and manages Detective |
| `GameEngine` | `Cottage` | Composition | `◆──` (`*--`) | 1 : 1 | GameEngine owns and rebuilds Cottage |
| `GameEngine` | `Scrabble` | Composition | `◆──` (`*--`) | 1 : 1 | GameEngine owns and rebuilds Scrabble |
| `GameEngine` | `TileRack` | Composition | `◆──` (`*--`) | 1 : 1 | GameEngine owns `combinedClue` TileRack |
| `GameEngine` | `Character` | Composition | `◆──` (`*--`) | 1 : 8 | GameEngine owns `cast[8]` heap pointers |
| `Detective` | `TileRack` | Composition | `◆──` (`*--`) | 1 : 2 | Detective owns `locationRack` and `characterRack` |
| `TileRack` | `DynamicArray<Tile>` | Composition | `◆──` (`*--`) | 1 : 1 | TileRack contains dynamic array of tiles |
| `TileRack` | `DynamicArray<int>` | Composition | `◆──` (`*--`) | 1 : 1 | TileRack contains dynamic array of positions |
| `Scrabble` | `DynamicArray<Tile>` | Composition | `◆──` (`*--`) | 1 : 2 | Scrabble contains two dynamic array rows |
| `Cottage` | `DynamicArray<Location>` | Composition | `◆──` (`*--`) | 1 : 1 | Cottage contains dynamic array of locations |
| `Cottage` | `Location` | Aggregation | `◇──` (`o--`) | 1 : 7 | Cottage aggregates 7 mansion rooms |
| `TileRack` | `Tile` | Aggregation | `◇──` (`o--`) | 1 : 0..* | TileRack aggregates Tile letter cells |
| `Scrabble` | `Tile` | Aggregation | `◇──` (`o--`) | 1 : 15 | Scrabble aggregates 15 total Tile cells (7+8) |
| `GameEngine` | `ScoreBoard` | Association | `──>` (`-->`) | 1 : 0..1 | `scoreBoard` pointer owned by `main()`, attached to engine |
| `GameEngine` | `GameException` | Dependency | `- - >` (`..>`) | * : * | Catches and propagates exception hierarchy |
| `DataLoader` | `GameException` | Dependency | `- - >` (`..>`) | * : * | Throws FileNotFound, FileCorrupt, InvalidInput |
| `CharacterFactory` | `Character` | Dependency | `- - >` (`..>`) | 1 : 1 | Factory creates concrete Character instances |
| `Scrabble` | `Clue` | Dependency | `- - >` (`..>`) | * : * | `placeLetter(Clue)` method consumes Clue |
| `Cottage` | `Clue` | Dependency | `- - >` (`..>`) | * : * | `searchLocation()` returns Clue |
| `GameEngine` | `Character` | Friend | `- - >` (`..> <<friend>>`) | 1 : 8 | Friend access to Character private attributes |
| `GameEngine` | `TileRack` | Friend | `- - >` (`..> <<friend>>`) | 1 : * | Friend access to `addRawTile` |
| `GameEngine` | `Scrabble` | Friend | `- - >` (`..> <<friend>>`) | 1 : 1 | Friend access to Scrabble internals |
| `GameEngine` | `Cottage` | Friend | `- - >` (`..> <<friend>>`) | 1 : 1 | Friend access to Cottage internals |
| `DynamicArray<T>` | `Tile` | Template Binding | `- - >` (`..> <<bind<Tile>>>`) | 1 : * | Instantiated as `DynamicArray<Tile>` |
| `DynamicArray<T>` | `int` | Template Binding | `- - >` (`..> <<bind<int>>>`) | 1 : * | Instantiated as `DynamicArray<int>` |
| `DynamicArray<T>` | `Location` | Template Binding | `- - >` (`..> <<bind<Location>>>`) | 1 : * | Instantiated as `DynamicArray<Location>` |
