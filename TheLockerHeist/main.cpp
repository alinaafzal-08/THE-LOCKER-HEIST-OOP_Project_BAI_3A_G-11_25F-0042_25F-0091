// ============================================================
// main.cpp  --  THE LOCKER HEIST
// Program entry point. Creates the ScoreBoard, starts the
// GameEngine singleton, runs the game, and cleans up on exit.
// All game logic lives in heist.h / heist.cpp.
// ============================================================

// Enable ANSI escape colours (\033) on the Windows Console window
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#ifndef ENABLE_VIRTUAL_TERMINAL_PROCESSING
#define ENABLE_VIRTUAL_TERMINAL_PROCESSING 0x0004
#endif

#include "heist.h"

// main() is the only entry point. It owns the ScoreBoard lifetime
// and catches any fatal GameException that the engine cannot recover from.
int main()
{
    // Turn on ANSI colour support for Windows Console (cmd / VS Console)
    HANDLE hConsole = GetStdHandle(STD_OUTPUT_HANDLE);
    if (hConsole != INVALID_HANDLE_VALUE)
    {
        DWORD consoleMode = 0;
        if (GetConsoleMode(hConsole, &consoleMode))
        {
            SetConsoleMode(hConsole, consoleMode | ENABLE_VIRTUAL_TERMINAL_PROCESSING);
        }
    }

    // ScoreBoard lives on the stack in main() so its destructor runs
    // automatically when main() returns. The engine holds a pointer to it
    // but never deletes it (association, not composition).
    ScoreBoard scoreBoard(DataLoader::FILE_SCOREBOARD);

    try
    {
        // Get (or create) the single GameEngine instance, attach the
        // scoreboard, and start the interactive game loop.
        GameEngine& engine = GameEngine::getInstance();
        engine.attachScoreBoard(&scoreBoard);
        engine.run();
    }
    catch (const GameException& ex)
    {
        // Fatal data error: a required file is missing or corrupt.
        // Print the message and exit with code 1 so the caller knows
        // something went wrong.
        cout << COL_RED << "Fatal error: " << ex.getMessage() << COL_RESET << "\n";
        GameEngine::destroyInstance();
        return 1;
    }
    catch (...)
    {
        // Safety net for any unexpected exception type.
        cout << COL_RED << "Unexpected error. Please restart the game." << COL_RESET << "\n";
        GameEngine::destroyInstance();
        return 1;
    }

    // Release the singleton before the ScoreBoard local variable goes
    // out of scope; order matters because the engine uses the scoreboard.
    GameEngine::destroyInstance();
    return 0;
}
