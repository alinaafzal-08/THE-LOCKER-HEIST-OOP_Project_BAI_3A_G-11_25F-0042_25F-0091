# Comprehensive Viva Defense Guide — The Locker Heist
**CL1004 Object Oriented Programming | Fall 2026 | FAST-NUCES Faisalabad-Chiniot Campus**  
**Team:** Alina Afzal (25F-0042) & Samreen Kousar (25F-0091)

This guide covers all core Object-Oriented Programming (OOP) concepts implemented in *The Locker Heist*. For each concept, the exact source code location, an architectural 3-line explanation, and a probable examiner viva question with its concise model answer are provided.

---

## 1. Three-File Structure
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L1-L25), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L1-L30), [TheLockerHeist/main.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/main.cpp#L1-L25)
- **3-Line Explanation**:
  1. `heist.h` declares all enums, structs, exception classes, templates, and domain classes in a single header without circular dependency.
  2. `heist.cpp` provides all method definitions, member initializations, and file-parsing routines, including implementation-only headers.
  3. `main.cpp` acts as the execution entry point, driving interactive play, deterministic `--culprit` execution, and the `--selftest` harness.
- **Examiner Question**: *"Why did you place all declarations in one header instead of creating a separate `.h` for each class?"*
- **Model Answer**: *"The official project manual strictly forbids adding extra `.h` or `.cpp` files to the Visual Studio project. A consolidated header maintains full visibility of our class relationships, eliminates complex circular include guards, and guarantees fast, reproducible compilation across MSVC and GCC."*

---

## 2. Struct vs. Class and Scoped Enums
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L33-L119) (`WordRow`, `GameState`, `MenuChoice`, `Tile`, `Clue`, `Location`)
- **3-Line Explanation**:
  1. Scoped `enum class` types (`WordRow`, `GameState`, `MenuChoice`) prevent implicit integer conversion and avoid polluting the global namespace.
  2. Foundation structs (`Tile`, `Clue`, `Location`) are Plain-Old-Data structures whose default public visibility is idiomatic for passive data holders.
  3. In-class member initializers (e.g., `tileLetter = ' '`, `filled = false`) guarantee deterministic construction without uninitialized memory.
- **Examiner Question**: *"What is the semantic difference between `enum class` and standard C-style `enum`, and why use structs for `Tile`?"*
- **Model Answer**: *"Standard enums leak their identifiers into the enclosing scope and convert implicitly to integers, risking bugs. `enum class` enforces strong type safety. `Tile` has public fields because it is a passive data packet whose state is manipulated directly by container methods rather than enforcing complex business invariants."*

---

## 3. Inheritance, Virtual Inheritance, and the Diamond Problem
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L901-L1025), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L1775-L1840) (`Suspect`, `BusinessRelations`, `CloseRelations`, `PA`)
- **3-Line Explanation**:
  1. The Personal Assistant (`PA`, Mr. Jad) is simultaneously a business associate and a close personal confidant of the victim.
  2. `BusinessRelations` and `CloseRelations` both inherit using `virtual public Suspect`, sharing a single common `Suspect` base subobject.
  3. Without `virtual`, `PA` would contain two separate copies of `Suspect` (and `Character`), causing compiler ambiguity and redundant data.
- **Examiner Question**: *"How does C++ resolve the diamond problem in your `PA` class at the memory layout level?"*
- **Model Answer**: *"By declaring `virtual public Suspect` in both intermediate classes, the compiler generates a virtual base pointer (vptr) in each branch that points to a single shared `Suspect` subobject placed at the end of the `PA` memory layout, eliminating duplicate data members and ambiguous member calls."*

---

## 4. Abstract Class and Pure Virtual Function
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L785-L826), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L1115-L1150) (`Character::display`)
- **3-Line Explanation**:
  1. `Character` defines `virtual void display(std::ostream& out) const = 0;`, making it an abstract base class that cannot be instantiated.
  2. `Suspect` also remains abstract by inheriting `display()` without implementing it, allowing common suspect logic to be shared.
  3. Concrete subclasses (`Victim`, `Detective`, `Cook`, `Guard`, `Servant`, `Partner`, `PA`, `Child`) override `display()` with role-specific formats.
- **Examiner Question**: *"What happens if a derived class does not provide an implementation for a pure virtual function?"*
- **Model Answer**: *"If a derived class fails to implement all inherited pure virtual functions, that derived class itself becomes an abstract class, and any attempt to directly instantiate an object of that type results in a compile-time error."*

---

## 5. Polymorphism and Dynamic Binding
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L816-L820), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L4210-L4250) (`GameEngine::doInterview`, `Character::getMinimumCredibility`)
- **3-Line Explanation**:
  1. The game engine stores all suspects polymorphically in an array of base pointers: `Character* cast[8]`.
  2. When interviewing person $i$, the engine invokes `cast[i]->getMinimumCredibility()`, dynamically dispatched via the virtual method table (vtable).
  3. This enforces minimum interview credibility thresholds (Victim 80, Partner 50, PA 35, Child 75, House Help 0) with zero role-string `if-else` branching.
- **Examiner Question**: *"How does the program know at runtime which `getMinimumCredibility()` method to execute when calling through a `Character*` pointer?"*
- **Model Answer**: *"Each polymorphic object contains an invisible virtual pointer (`_vptr`) pointing to the class's `vtable`. When the virtual method is called through `Character*`, the program indexes into the vtable at runtime to resolve the exact function address of the concrete derived class."*

---

## 6. Dynamic Memory Allocation (DMA) and Pointer Arrays
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L430-L505), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L1975-L2015) (`DynamicArray<T>`, raw DMA in `TileRack`, `Scrabble`, `Cottage`)
- **3-Line Explanation**:
  1. Initial development in Modules 4 and 5 implemented raw DMA using `new[]` and `delete[]` for `TileRack` arrays, `Scrabble` jagged rows, and `Cottage` pointers.
  2. Module 8 refactored these into generic `DynamicArray<T>`, encapsulating the heap buffer with an auto-doubling capacity algorithm.
  3. Original raw DMA implementations are preserved in single-line comments in `heist.h` and `heist.cpp` to demonstrate manual DMA competence per manual rules.
- **Examiner Question**: *"What is the difference between `delete` and `delete[]`, and what happens if you use `delete` on an array allocated with `new[]`?"*
- **Model Answer**: *"Using `delete` on an array allocated with `new[]` invokes undefined behavior: it only calls the destructor for the first element and corrupts the heap allocator's book-keeping metadata, causing memory leaks or runtime crashes."*

---

## 7. Destructors and Virtual Destructors
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L805), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L1130-L1135) (`Character::~Character()`)
- **3-Line Explanation**:
  1. Base class `Character` declares a virtual destructor: `virtual ~Character();`.
  2. When `GameEngine` deletes derived characters via base pointers (`delete cast[i];`), the virtual table ensures derived destructors run first.
  3. The base destructor decrements the static `liveCount` counter, mathematically verifying zero memory leaks in automated self-tests.
- **Examiner Question**: *"Why MUST a base class destructor be declared virtual when derived objects are deleted through base pointers?"*
- **Model Answer**: *"If the base destructor is non-virtual, the compiler performs static binding and calls only the base class destructor, skipping the derived destructor entirely. Any resources, dynamic memory, or buffers owned by the derived class would leak."*

---

## 8. Deep Copy vs. Shallow Copy and the Rule of Three
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L451-L477), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L1310-L1345) (`DynamicArray<T>`, `Detective`)
- **3-Line Explanation**:
  1. A shallow copy copies pointer values, causing two objects to share the same heap buffer and triggering a fatal double-free upon destruction.
  2. `DynamicArray<T>` implements the Rule of Three: destructor, deep copy constructor (allocates new buffer and copies elements), and copy assignment.
  3. Copy assignment includes a self-assignment guard (`if (this != &other)`), deallocates old memory, and clones the source buffer.
- **Examiner Question**: *"Why is the self-assignment check `if (this != &other)` critical in copy assignment operators?"*
- **Model Answer**: *"Without the check, assigning an object to itself (`a = a;`) would delete its own internal dynamic memory before trying to read from it, leaving the object holding a dangling pointer to deallocated memory."*

---

## 9. Class Templates and Generic Programming
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L429-L584) (`template <typename T> class DynamicArray`)
- **3-Line Explanation**:
  1. `DynamicArray<T>` provides generic, type-safe array storage for arbitrary types without code duplication or relying on forbidden STL `<vector>`.
  2. The template implementation is placed entirely within `heist.h` because the C++ compiler requires definition access at point of template instantiation.
  3. Bound template instances in the project include `DynamicArray<Tile>`, `DynamicArray<int>`, and `DynamicArray<Location>`.
- **Examiner Question**: *"Why did you define template member functions in the header file rather than in `heist.cpp`?"*
- **Model Answer**: *"Templates are blueprints rather than compiled code. The compiler generates specialized machine code only when a template is instantiated with a concrete type, requiring the full definition to be available in the translation unit during compilation."*

---

## 10. File Handling and Text Parsing
- **File, Class & Line Range**: [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L502-L905) (`DataLoader`), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L1068-L1240) (`ScoreBoard`)
- **3-Line Explanation**:
  1. Input file streams (`std::ifstream`) read authentic configuration and clue data files with strict line-by-line format validation.
  2. Output file streams (`std::ofstream`) append match records to `leader/scoreBoard.txt` in `std::ios::app` mode.
  3. `StringUtils::trim()` explicitly strips Windows carriage returns (`\r`), line feeds (`\n`), and spaces to ensure platform-independent CRLF parsing.
- **Examiner Question**: *"How does your file loader handle corrupt files or missing files without crashing the program?"*
- **Model Answer**: *"If an input stream fails to open, it throws a custom `FileNotFoundException`. If a line possesses invalid headings, missing delimiters, or out-of-range fields, it throws `FileCorruptException` detailing the exact line number and violation, which propagates to `main()`."*

---

## 11. Custom Exception Handling Hierarchy
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L180-L283), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L305-L330) (`GameException` family)
- **3-Line Explanation**:
  1. All 10 project exceptions derive from a common base class `GameException` carrying a detailed message and integer error code.
  2. Exceptions are thrown by value and caught polymorphically by reference (`catch (const GameException& ex)`), preventing object slicing.
  3. Fatal data exceptions propagate through `GameEngine::run()` into `main()`, which logs `Fatal data error: <message>` and exits with code 1.
- **Examiner Question**: *"Why should exceptions be caught by reference (`const GameException&`) rather than by value (`GameException`)?"*
- **Model Answer**: *"Catching by value slices off the derived class attributes, losing polymorphic behavior and calling only base class methods. Catching by reference preserves the original derived object and avoids an unnecessary copy."*

---

## 12. Operator Overloading
- **File, Class & Line Range**: [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L32-L75) (`Tile::operator==`), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L2118-L2165) (`TileRack::operator+`)
- **3-Line Explanation**:
  1. `Tile::operator==` compares `tileLetter` case-insensitively per manual specification; `Clue::operator==` compares letter, position, and row.
  2. `TileRack::operator+` concatenates two racks into a new combined rack, sorting tiles by board position using an in-place selection sort.
  3. An intermediate separator tile (space character, position 0) is placed between Word 1 and Word 2 tiles to represent word separation.
- **Examiner Question**: *"Why did you make `operator+` a const member function that returns by value rather than by reference?"*
- **Model Answer**: *"Binary addition should not modify either operand (`this` or `other`). It must construct and return a brand-new `TileRack` object; returning a reference to a local stack variable would produce a fatal dangling reference."*

---

## 13. Friend Functions and Friend Classes
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L78-L79), [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L609), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L50-L75) (`operator<<`, `operator>>`, `friend class GameEngine`)
- **3-Line Explanation**:
  1. Stream insertion (`<<`) and extraction (`>>`) operators are declared as `friend` functions so they can access private members while preserving canonical `std::cout << obj` syntax.
  2. `friend class GameEngine;` is granted in domain classes (`Character`, `TileRack`, `Scrabble`, `Cottage`, `Detective`) so the orchestrator can inspect internal state.
  3. Friend access is deliberate and strictly limited to game engine orchestration, maintaining encapsulation against external client code.
- **Examiner Question**: *"Why can't stream extraction `operator>>` be implemented as an ordinary member function of `Tile`?"*
- **Model Answer**: *"An operator implemented as a member function must take the calling object (`this`) as its left-hand operand. For `cin >> tile;`, the left-hand operand is `std::istream`, which cannot be modified to add member functions, requiring a non-member friend function."*

---

## 14. Singleton Design Pattern
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L1120-L1130), [TheLockerHeist/heist.cpp](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.cpp#L3560-L3620) (`GameEngine`)
- **3-Line Explanation**:
  1. `GameEngine` features a private constructor, private destructor, and deleted copy constructor and assignment operator (`= delete`).
  2. Access is mediated globally via `static GameEngine& getInstance()`, creating the dynamic instance on first invocation.
  3. `destroyInstance()` guarantees explicit heap cleanup before the application exits, releasing all composed containers and characters.
- **Examiner Question**: *"How does the Singleton pattern prevent multiple instances of `GameEngine` from being created?"*
- **Model Answer**: *"The constructor is private, preventing client code from calling `GameEngine e;` or `new GameEngine()`. Copying is disabled by deleting the copy constructor and assignment operator, leaving `getInstance()` as the sole controlled gateway."*

---

## 15. Composition
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L1136-L1150) (`GameEngine` members), [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L869-L870) (`Detective` members)
- **3-Line Explanation**:
  1. Composition represents an exclusive "owns-a" relationship where the child's lifetime is bound directly to the parent's lifetime.
  2. `GameEngine` composes `Detective`, `Cottage`, `Scrabble`, `TileRack combinedClue`, and `Character* cast[8]`.
  3. `Detective` composes `locationRack` (capacity 7) and `characterRack` (capacity 8); when `Detective` is destroyed, its racks are destroyed automatically.
- **Examiner Question**: *"What distinguishes Composition from Aggregation in terms of object lifecycle?"*
- **Model Answer**: *"In Composition, the child cannot exist independently of the parent; when the parent is destroyed, the child is destroyed. In Aggregation, the child exists independently and the parent merely holds a reference or pointer to it."*

---

## 16. Aggregation
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L741) (`Cottage` -> `Location[]`), [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L602) (`TileRack` -> `Tile[]`)
- **3-Line Explanation**:
  1. Aggregation is a "has-a" relationship representing a collection of items where components can logically exist outside the container.
  2. `Cottage` aggregates 7 `Location` objects, populated from external `LocationRecord` data parsed from `locations.txt`.
  3. `TileRack` aggregates `Tile` instances that represent individual letters collected from mansion rooms or suspect interviews.
- **Examiner Question**: *"How is Aggregation represented in UML compared to Composition?"*
- **Model Answer**: *"Aggregation is depicted with a hollow (white) diamond (`◇──`) pointing to the container class, whereas Composition is depicted with a filled (black) diamond (`◆──`)."*

---

## 17. Association and Dependency
- **File, Class & Line Range**: [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L1156) (`GameEngine` -> `ScoreBoard`), [TheLockerHeist/heist.h](file:///d:/VS%20Code/python/The-Locker-Heist-OOP-Project/TheLockerHeist/heist.h#L702) (`Scrabble` -> `Clue`)
- **3-Line Explanation**:
  1. Association represents a structural relationship where one class uses services of another without owning it: `GameEngine` holds a `ScoreBoard*` pointer.
  2. `main()` owns the lifetime of the `ScoreBoard` instance on the stack; `GameEngine` merely interacts with it via `attachScoreBoard()`.
  3. Dependency is a transient "uses-a" relationship where a class receives another as a method parameter, e.g., `Scrabble::placeLetter(const Clue& clue)`.
- **Examiner Question**: *"Why does `GameEngine` associate with `ScoreBoard` via a pointer rather than owning it via Composition?"*
- **Model Answer**: *"Creating `ScoreBoard` in `main()` decouples persistence from engine restarts. If `GameEngine` is re-initialized for a new game, the persistent scoreboard remains alive across engine lifetimes without premature file closes or duplicate heap allocations."*
