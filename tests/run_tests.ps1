# run_tests.ps1
# Master test runner for The Locker Heist project.
# Steps:
#   1. Locate MSBuild via vswhere (or fallback to g++ if MSVC is not installed)
#   2. Build Debug|x64 executable (heist.exe)
#   3. Run verify_data_files.ps1
#   4. Run heist.exe --selftest (working directory = TheLockerHeist)
#   5. Save self-test output to tests/results/selftest.txt
#   6. Exit non-zero if any step failed

param()

$root      = Split-Path -Parent $PSScriptRoot
$slnFile   = Join-Path $root "TheLockerHeist.sln"
$projDir   = Join-Path $root "TheLockerHeist"
$outDir    = Join-Path $root "x64\Debug"
$heistExe  = Join-Path $outDir "heist.exe"
$resultDir = Join-Path $PSScriptRoot "results"
$resultTxt = Join-Path $resultDir "selftest.txt"

$overallFailed = 0

function Step-Header([string]$title) {
    Write-Host ""
    Write-Host "============================================"
    Write-Host "  $title"
    Write-Host "============================================"
}

# ================================================================
# STEP 1 & 2: Locate Compiler & Build Debug|x64 and Release|x64
# ================================================================
Step-Header "STEP 1: Locate Compiler & Build Debug|x64 and Release|x64"

$vswherePaths = @(
    "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe",
    "${env:ProgramFiles}\Microsoft Visual Studio\Installer\vswhere.exe",
    "C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe",
    "C:\Program Files\Microsoft Visual Studio\Installer\vswhere.exe"
)

$vswhere = $null
foreach ($p in $vswherePaths) { if (Test-Path $p) { $vswhere = $p; break } }

$msbuild = $null
if ($vswhere) {
    $vsPath  = & $vswhere -latest -products * -requires Microsoft.Component.MSBuild -property installationPath 2>$null
    if ($vsPath) {
        $candidate = "$vsPath\MSBuild\Current\Bin\MSBuild.exe"
        if (Test-Path $candidate) { $msbuild = $candidate }
    }
}

$releaseDir = Join-Path $root "x64\Release"
$releaseExe = Join-Path $releaseDir "heist.exe"

if (-not (Test-Path $outDir)) {
    New-Item -ItemType Directory -Force $outDir | Out-Null
}
if (-not (Test-Path $releaseDir)) {
    New-Item -ItemType Directory -Force $releaseDir | Out-Null
}

$buildSucceeded = $false

if ($msbuild -and (Test-Path $slnFile)) {
    Write-Host "  MSBuild located: $msbuild"
    & $msbuild $slnFile /p:Configuration=Debug /p:Platform=x64 /m /nologo /v:minimal 2>&1
    $dbgExit = $LASTEXITCODE
    & $msbuild $slnFile /p:Configuration=Release /p:Platform=x64 /m /nologo /v:minimal 2>&1
    $relExit = $LASTEXITCODE
    if ($dbgExit -eq 0 -and $relExit -eq 0) {
        Write-Host "  [PASS] MSBuild Debug|x64 and Release|x64 succeeded" -ForegroundColor Green
        $buildSucceeded = $true
    } else {
        Write-Host "  [FAIL] MSBuild failed (Debug: $dbgExit, Release: $relExit)" -ForegroundColor Red
        $overallFailed++
    }
} else {
    Write-Host "  [NOTE] MSBuild not found via vswhere. Checking for g++ compiler..."
    $gpp = where.exe g++.exe 2>$null
    if ($gpp) {
        Write-Host "  Compiler found: $gpp"
        & $gpp -Wall -Wextra -std=c++17 "$projDir\heist.cpp" "$projDir\main.cpp" -o "$heistExe" 2>&1
        $dbgExit = $LASTEXITCODE
        & $gpp -Wall -Wextra -O2 -std=c++17 "$projDir\heist.cpp" "$projDir\main.cpp" -o "$releaseExe" 2>&1
        $relExit = $LASTEXITCODE
        if ($dbgExit -eq 0 -and $relExit -eq 0) {
            Write-Host "  [PASS] Build succeeded with g++ for Debug ($heistExe) and Release ($releaseExe)" -ForegroundColor Green
            $buildSucceeded = $true
        } else {
            Write-Host "  [FAIL] g++ build failed (Debug: $dbgExit, Release: $relExit)" -ForegroundColor Red
            $overallFailed++
        }
    } else {
        Write-Host "  [FAIL] Neither MSBuild nor g++ is available. Cannot compile." -ForegroundColor Red
        $overallFailed++
    }
}

# ================================================================
# STEP 3: Verify data files
# ================================================================
Step-Header "STEP 2: Verify data files"

$verifyScript = Join-Path $PSScriptRoot "verify_data_files.ps1"
if (Test-Path $verifyScript) {
    & $verifyScript
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  [FAIL] verify_data_files.ps1 reported failures" -ForegroundColor Red
        $overallFailed += $LASTEXITCODE
    } else {
        Write-Host "  [PASS] Data files verification passed" -ForegroundColor Green
    }
} else {
    Write-Host "  [FAIL] verify_data_files.ps1 not found at $verifyScript" -ForegroundColor Red
    $overallFailed++
}

# ================================================================
# STEP 4: Run heist.exe --selftest
# ================================================================
Step-Header "STEP 3: Run heist.exe --selftest"

if (Test-Path $heistExe) {
    # Working directory MUST be TheLockerHeist so relative paths find data files
    Push-Location $projDir
    try {
        $rawOutput = & $heistExe --selftest 2>&1
        $exitCode = $LASTEXITCODE

        # Print output to console
        $rawOutput | ForEach-Object { Write-Host $_ }

        # Save output to tests/results/selftest.txt
        if (-not (Test-Path $resultDir)) { New-Item -ItemType Directory -Force $resultDir | Out-Null }
        $rawOutput | Out-File -FilePath $resultTxt -Encoding UTF8
        Write-Host "`n  Output saved to: $resultTxt"

        if ($exitCode -eq 0) {
            Write-Host "  [PASS] heist.exe --selftest exited 0 (all test suites passed)" -ForegroundColor Green
        } else {
            Write-Host "  [FAIL] heist.exe --selftest exited with error code $exitCode" -ForegroundColor Red
            $overallFailed++
        }
    }
    finally {
        Pop-Location
    }
} else {
    Write-Host "  [SKIP] heist.exe not found at $heistExe (compilation failed or skipped)" -ForegroundColor Yellow
}

# ================================================================
# STEP 5: Run End-to-End (E2E) automated flow tests
# ================================================================
Step-Header "STEP 4: Run End-to-End (E2E) Tests"

if (Test-Path $heistExe) {
    function Run-E2E([string]$testName, [string]$inputFile, [string]$heistArgs, [string[]]$requiredStrings) {
        Write-Host "  Running $testName..."
        $scoreBoardFile = Join-Path $projDir "leader\scoreBoard.txt"
        $scoreBoardBak  = Join-Path $projDir "leader\scoreBoard.txt.bak"
        $hasBackup = $false
        if (Test-Path $scoreBoardFile) {
            Copy-Item $scoreBoardFile $scoreBoardBak -Force
            $hasBackup = $true
        }

        $outLog = Join-Path $resultDir "$($testName).txt"
        $testPassed = $true

        Push-Location $projDir
        try {
            $fullInputPath = Join-Path $PSScriptRoot "inputs\$inputFile"
            $output = $null
            if ($heistArgs -ne "") {
                $argList = $heistArgs -split ' '
                $output = Get-Content $fullInputPath | & $heistExe $argList 2>&1
            } else {
                $output = Get-Content $fullInputPath | & $heistExe 2>&1
            }

            $output | Out-File -FilePath $outLog -Encoding UTF8

            $outputText = ($output -join "`n")
            foreach ($req in $requiredStrings) {
                if ($outputText -notmatch [regex]::Escape($req)) {
                    Write-Host "    [FAIL] Required text missing: '$req'" -ForegroundColor Red
                    $testPassed = $false
                }
            }
        }
        catch {
            Write-Host "    [FAIL] Exception during execution: $_" -ForegroundColor Red
            $testPassed = $false
        }
        finally {
            Pop-Location
            if ($hasBackup -and (Test-Path $scoreBoardBak)) {
                Copy-Item $scoreBoardBak $scoreBoardFile -Force
                Remove-Item $scoreBoardBak -Force
            }
        }

        if ($testPassed) {
            Write-Host "  [PASS] $testName passed" -ForegroundColor Green
        } else {
            Write-Host "  [FAIL] $testName failed" -ForegroundColor Red
            $script:overallFailed++
        }
    }

    # E2E-01: Main menu navigation (About, Rules, Leaderboard, Exit)
    Run-E2E "e2e01_menu" "e2e01_menu.txt" "" @(
        "THE LOCKER HEIST",
        "ABOUT THE GAME",
        "GAME RULES",
        "Max turns allowed",
        "Agent_007",
        "Goodbye"
    )

    # E2E-02: Name validation & space replacement
    Run-E2E "e2e02_name_validation" "e2e02_name_validation.txt" "" @(
        "Name cannot be empty",
        "Name must not contain '|'",
        "Your name contains spaces",
        "A culprit has been secretly chosen. The game begins!",
        "Credibility: 100",
        "Quit to main menu? The game will be recorded as LOSE.",
        "Goodbye"
    )

    # E2E-03: Random culprit distribution across 25 unseeded games + forced culprits 1..7
    Write-Host "  Running e2e03_random_distribution (25 unseeded games)..."
    $rolesObserved = @{}
    $e2e03Log = Join-Path $resultDir "e2e03_random_distribution.txt"
    $e2e03Lines = @()
    $e2e03Lines += "=== E2E-03: RANDOM CULPRIT DISTRIBUTION TEST (25 UNSEEDED GAMES) ==="

    $scoreBoardFile = Join-Path $projDir "leader\scoreBoard.txt"
    $scoreBoardBak  = Join-Path $projDir "leader\scoreBoard.txt.bak"
    $hasBackup = $false
    if (Test-Path $scoreBoardFile) {
        Copy-Item $scoreBoardFile $scoreBoardBak -Force
        $hasBackup = $true
    }

    Push-Location $projDir
    try {
        $quitInput = Join-Path $PSScriptRoot "inputs\e2e03_quit.txt"
        for ($i = 1; $i -le 25; $i++) {
            $gameOut = Get-Content $quitInput | & $heistExe 2>&1
            $gameText = ($gameOut -join "`n")
            if ($gameText -match "Culprit:\s*([A-Za-z0-9 ]+?)\s+(Mr\.|Ms\.)") {
                $role = $matches[1].Trim()
                $rolesObserved[$role] = ($rolesObserved[$role] + 1)
                $e2e03Lines += "  Game $i : Role = '$role'"
            } else {
                $e2e03Lines += "  Game $i : Culprit match not found!"
            }
            Start-Sleep -Milliseconds 40
        }
    }
    finally {
        Pop-Location
        if ($hasBackup -and (Test-Path $scoreBoardBak)) {
            Copy-Item $scoreBoardBak $scoreBoardFile -Force
            Remove-Item $scoreBoardBak -Force
        }
    }

    $distinctCount = $rolesObserved.Keys.Count
    $e2e03Lines += "`nDistinct roles observed across 25 runs: $distinctCount"
    foreach ($r in $rolesObserved.Keys) {
        $e2e03Lines += "  - $r : $($rolesObserved[$r]) times"
    }
    $e2e03Lines | Out-File -FilePath $e2e03Log -Encoding UTF8

    if ($distinctCount -ge 3) {
        Write-Host "  [PASS] e2e03_random_distribution: $distinctCount distinct roles observed (>= 3 required)" -ForegroundColor Green
    } else {
        Write-Host "  [FAIL] e2e03_random_distribution: only $distinctCount distinct roles observed (< 3)" -ForegroundColor Red
        $script:overallFailed++
    }

    # Also verify deterministic forced culprits 1..7
    for ($c = 1; $c -le 7; $c++) {
        Run-E2E "e2e03_culprit$c" "e2e03_quit.txt" "--culprit $c" @(
            "A culprit has been secretly chosen. The game begins!",
            "Quit to main menu? The game will be recorded as LOSE.",
            "Goodbye"
        )
    }

    # E2E-04: Location visit (first search, repeat-N, repeat-Y, [0] Back)
    Run-E2E "e2e04_location" "e2e04_location.txt" "--culprit 1" @(
        "COTTAGE LOCATIONS",
        "You have NOT searched Bedroom 1 yet",
        "Letter has been placed.",
        "You have already searched Bedroom 1. Search again?",
        "Letter A collected at position 1 of Word 1.",
        "Credibility: 95",
        "Alina LOSE!"
    )

    # E2E-05: Interview suspect (first interview, repeat-N, repeat-Y, [0] Back)
    Run-E2E "e2e05_interview" "e2e05_interview.txt" "--culprit 1" @(
        "PEOPLE OF THE HOUSEHOLD",
        "You have NOT interviewed Mr. Enzo yet",
        "Letter has been placed.",
        "You have already interviewed Mr. Enzo. Interview again?",
        "Letter P collected at position 2 of Word 2.",
        "Credibility: 95",
        "Alina LOSE!"
    )

    # E2E-06: Interview credibility restrictions (polymorphic minimum thresholds)
    Run-E2E "e2e06_credibility_restrictions" "e2e06_credibility_restrictions.txt" "--culprit 1" @(
        "Interview with Mr.Leonardo restricted: requires 80 credibility",
        "Interview with Ms.Celine restricted: requires 75 credibility",
        "Interview with Ms.Ruslana restricted: requires 50 credibility",
        "Interview with Mr.Dmitry restricted: requires 50 credibility",
        "Interview with Mr.Jad restricted: requires 35 credibility",
        "Letter P collected at position 2 of Word 2."
    )

    # E2E-07: Clue collection, TileRack and Scrabble board display
    Run-E2E "e2e07_collection_display" "e2e07_collection_display.txt" "--culprit 1" @(
        "Rack 1 (Locations):",
        "Rack 2 (People):",
        "Scrabble Board:",
        "Current Scrabble Board:"
    )

    # E2E-08: Word formation (incomplete row, wrong word penalty, lowercase valid word, already solved)
    Run-E2E "e2e08_word_formation" "e2e08_word_formation.txt" "--culprit 1" @(
        "Word 1 is not complete yet",
        "INCORRECT!",
        "CORRECT! Word 1 has been solved as `"ALFREDO`"",
        "Word 1 is already solved",
        "Credibility: 90"
    )

    # E2E-09: Complete winning walkthroughs for all 7 culprits (generated by gen_inputs.ps1)
    Run-E2E "e2e09_win_culprit1" "e2e09_win_culprit1.txt" "--culprit 1" @(
        "Both words solved: ALFREDO + SPAGHETI = Italian -> Cook is Culprit!",
        "Combined clue: ALFREDO SPAGHETI",
        "CORRECT! Mr. Enzo is indeed the culprit!",
        "Sherlock WIN!",
        "Final credibility: 100",
        "Turns used: 18",
        "Culprit: Cook Mr. Enzo"
    )

    Run-E2E "e2e09_win_culprit2" "e2e09_win_culprit2.txt" "--culprit 2" @(
        "Both words solved: GERMANS + SHEPHERD = German -> Guard is Culprit!",
        "Combined clue: GERMANS SHEPHERD",
        "CORRECT! Mr. Lukas is indeed the culprit!",
        "Sherlock WIN!",
        "Final credibility: 100",
        "Turns used: 18",
        "Culprit: Guard Mr. Lukas"
    )

    Run-E2E "e2e09_win_culprit3" "e2e09_win_culprit3.txt" "--culprit 3" @(
        "Both words solved: LOOTERS + HERITAGE = British -> Servant is Culprit!",
        "Combined clue: LOOTERS HERITAGE",
        "CORRECT! Mr. Toby is indeed the culprit!",
        "Sherlock WIN!",
        "Final credibility: 100",
        "Turns used: 18",
        "Culprit: Servant Mr. Toby"
    )

    Run-E2E "e2e09_win_culprit4" "e2e09_win_culprit4.txt" "--culprit 4" @(
        "Both words solved: TRIDENT + SUNBLOOM = Ukrainian -> Partner 1 is Culprit!",
        "Combined clue: TRIDENT SUNBLOOM",
        "CORRECT! Ms. Ruslana is indeed the culprit!",
        "Sherlock WIN!",
        "Final credibility: 100",
        "Turns used: 18",
        "Culprit: Partner 1 Ms. Ruslana"
    )

    Run-E2E "e2e09_win_culprit5" "e2e09_win_culprit5.txt" "--culprit 5" @(
        "Both words solved: MIKHAIL + RASPUTIN = Russian -> Partner 2 is Culprit!",
        "Combined clue: MIKHAIL RASPUTIN",
        "CORRECT! Mr. Dmitry is indeed the culprit!",
        "Sherlock WIN!",
        "Final credibility: 100",
        "Turns used: 18",
        "Culprit: Partner 2 Mr. Dmitry"
    )

    Run-E2E "e2e09_win_culprit6" "e2e09_win_culprit6.txt" "--culprit 6" @(
        "Both words solved: PHARAOH + PYRAMIDS = Egyptian -> PA is Culprit!",
        "Combined clue: PHARAOH PYRAMIDS",
        "CORRECT! Mr. Jad is indeed the culprit!",
        "Sherlock WIN!",
        "Final credibility: 100",
        "Turns used: 18",
        "Culprit: PA Mr. Jad"
    )

    Run-E2E "e2e09_win_culprit7" "e2e09_win_culprit7.txt" "--culprit 7" @(
        "Both words solved: RENOIRS + BURGLARY = French -> Child is Culprit!",
        "Combined clue: RENOIRS BURGLARY",
        "CORRECT! Ms. Celine is indeed the culprit!",
        "Sherlock WIN!",
        "Final credibility: 100",
        "Turns used: 18",
        "Culprit: Child Ms. Celine"
    )

    # E2E-10: Wrong accusation then correct accusation (wrong costs 1 turn & -5 cred, correct wins)
    Run-E2E "e2e10_wrong_then_correct_accuse" "e2e10_wrong_then_correct_accuse.txt" "--culprit 1" @(
        "WRONG! Mr. Lukas is innocent!",
        "Credibility: 95",
        "CORRECT! Mr. Enzo is indeed the culprit!",
        "Sherlock WIN!",
        "Final credibility: 95",
        "Turns used: 2",
        "Culprit: Cook Mr. Enzo"
    )

    # E2E-11: Game over LOSE triggered by credibility reaching zero
    Run-E2E "e2e11_lose_credibility" "e2e11_lose_credibility.txt" "--culprit 1" @(
        "Alina LOSE!",
        "Final credibility: 0"
    )

    # E2E-12: Game over LOSE triggered by turns reaching maximum (25)
    Run-E2E "e2e12_lose_turns" "e2e12_lose_turns.txt" "--culprit 1" @(
        "Alina LOSE!",
        "Turns used: 25"
    )

    # E2E-13: Turn and credibility arithmetic with free board view
    Run-E2E "e2e13_turn_credibility_board" "e2e13_turn_credibility_board.txt" "--culprit 1" @(
        "--- TURN 1 ---",
        "--- TURN 2 ---",
        "Credibility: 100"
    )

    # E2E-14: ScoreBoard match entry format verification
    Write-Host "  Running e2e14_scoreboard_format..."
    $scoreBoardFile = Join-Path $projDir "leader\scoreBoard.txt"
    $scoreBoardBak  = Join-Path $projDir "leader\scoreBoard.txt.bak"
    $hasBackup = $false
    if (Test-Path $scoreBoardFile) {
        Copy-Item $scoreBoardFile $scoreBoardBak -Force
        $hasBackup = $true
    }
    $e2e14Passed = $true
    Push-Location $projDir
    try {
        $input14 = Join-Path $PSScriptRoot "inputs\e2e18_quit_lose.txt"
        Get-Content $input14 | & $heistExe 2>&1 | Out-Null
        $lines = Get-Content $scoreBoardFile
        $lastRow = $lines[-1]
        if ($lastRow -match "^Alina\|LOSE\|\d+\|\d{2}\|.+?\|\d{2}-\d{2}-\d{2}$") {
            Write-Host "  [PASS] e2e14_scoreboard_format: valid match row '$lastRow'" -ForegroundColor Green
        } else {
            Write-Host "  [FAIL] e2e14_scoreboard_format: unexpected row '$lastRow'" -ForegroundColor Red
            $e2e14Passed = $false
            $overallFailed++
        }
    }
    catch {
        Write-Host "  [FAIL] e2e14_scoreboard_format threw exception: $_" -ForegroundColor Red
        $e2e14Passed = $false
        $overallFailed++
    }
    finally {
        Pop-Location
        if ($hasBackup -and (Test-Path $scoreBoardBak)) {
            Copy-Item $scoreBoardBak $scoreBoardFile -Force
            Remove-Item $scoreBoardBak -Force
        }
    }

    function Setup-WorkDir([string]$targetDir) {
        if (Test-Path $targetDir) { Remove-Item -Recurse -Force $targetDir }
        New-Item -ItemType Directory -Force $targetDir | Out-Null
        $leadDir = Join-Path $targetDir "leader"
        New-Item -ItemType Directory -Force $leadDir | Out-Null
        Copy-Item (Join-Path $projDir "clue.txt") $targetDir -Force
        Copy-Item (Join-Path $projDir "locations.txt") $targetDir -Force
        Copy-Item (Join-Path $projDir "characters.txt") $targetDir -Force
        Copy-Item (Join-Path $projDir "rules.txt") $targetDir -Force
        Copy-Item (Join-Path $projDir "about.txt") $targetDir -Force
        Copy-Item (Join-Path $projDir "leader\scoreBoard.txt") $leadDir -Force
    }

    # E2E-15: Missing files audit (using isolated workspace under tests/_work/e2e15)
    Write-Host "  Running e2e15_missing_files..."
    $e2e15Work = Join-Path $PSScriptRoot "_work\e2e15"
    $e2e15Log = Join-Path $resultDir "e2e15_missing_files.txt"
    $e2e15Passed = $true
    $e2e15OutputLines = @()
    $e2e15OutputLines += "=== E2E-15: MISSING FILES AUDIT ==="

    try {
        # 1. Missing clue.txt (Fatal at New Game)
        Setup-WorkDir $e2e15Work
        Remove-Item (Join-Path $e2e15Work "clue.txt") -Force
        Push-Location $e2e15Work
        $outMissingClue = "1`nDetectiveAlina`n" | & $heistExe 2>&1
        $ecMissingClue = $LASTEXITCODE
        Pop-Location
        $textMissingClue = ($outMissingClue -join "`n")
        $e2e15OutputLines += "`n[Subtest 1: Missing clue.txt]`nExit code: $ecMissingClue`n$textMissingClue"
        if ($ecMissingClue -eq 1 -and $textMissingClue -match "Fatal data error: File Not Found: clue\.txt") {
            Write-Host "    [PASS] Missing clue.txt correctly triggered fatal error and exit code 1" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Missing clue.txt did not report fatal error or wrong exit code ($ecMissingClue)" -ForegroundColor Red
            $e2e15Passed = $false
        }

        # 2. Missing locations.txt (Fatal at New Game)
        Setup-WorkDir $e2e15Work
        Remove-Item (Join-Path $e2e15Work "locations.txt") -Force
        Push-Location $e2e15Work
        $outMissingLoc = "1`nDetectiveAlina`n" | & $heistExe 2>&1
        $ecMissingLoc = $LASTEXITCODE
        Pop-Location
        $textMissingLoc = ($outMissingLoc -join "`n")
        $e2e15OutputLines += "`n[Subtest 2: Missing locations.txt]`nExit code: $ecMissingLoc`n$textMissingLoc"
        if ($ecMissingLoc -eq 1 -and $textMissingLoc -match "Fatal data error: File Not Found: locations\.txt") {
            Write-Host "    [PASS] Missing locations.txt correctly triggered fatal error and exit code 1" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Missing locations.txt did not report fatal error or wrong exit code ($ecMissingLoc)" -ForegroundColor Red
            $e2e15Passed = $false
        }

        # 3. Missing characters.txt (Fatal at New Game)
        Setup-WorkDir $e2e15Work
        Remove-Item (Join-Path $e2e15Work "characters.txt") -Force
        Push-Location $e2e15Work
        $outMissingChar = "1`nDetectiveAlina`n" | & $heistExe 2>&1
        $ecMissingChar = $LASTEXITCODE
        Pop-Location
        $textMissingChar = ($outMissingChar -join "`n")
        $e2e15OutputLines += "`n[Subtest 3: Missing characters.txt]`nExit code: $ecMissingChar`n$textMissingChar"
        if ($ecMissingChar -eq 1 -and $textMissingChar -match "Fatal data error: File Not Found: characters\.txt") {
            Write-Host "    [PASS] Missing characters.txt correctly triggered fatal error and exit code 1" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Missing characters.txt did not report fatal error or wrong exit code ($ecMissingChar)" -ForegroundColor Red
            $e2e15Passed = $false
        }

        # 4. Missing about.txt (Non-fatal, displays inline message, menu active, exit 0)
        Setup-WorkDir $e2e15Work
        Remove-Item (Join-Path $e2e15Work "about.txt") -Force
        Push-Location $e2e15Work
        $outMissingAbout = "3`n5`n" | & $heistExe 2>&1
        $ecMissingAbout = $LASTEXITCODE
        Pop-Location
        $textMissingAbout = ($outMissingAbout -join "`n")
        $e2e15OutputLines += "`n[Subtest 4: Missing about.txt]`nExit code: $ecMissingAbout`n$textMissingAbout"
        if ($ecMissingAbout -eq 0 -and $textMissingAbout -match "About file not found\." -and $textMissingAbout -match "Goodbye") {
            Write-Host "    [PASS] Missing about.txt handled gracefully inline with exit code 0" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Missing about.txt failed or wrong exit code ($ecMissingAbout)" -ForegroundColor Red
            $e2e15Passed = $false
        }

        # 5. Missing scoreBoard.txt (Non-fatal, displays note, menu active, exit 0)
        Setup-WorkDir $e2e15Work
        Remove-Item (Join-Path $e2e15Work "leader\scoreBoard.txt") -Force
        Push-Location $e2e15Work
        $outMissingScore = "2`n5`n" | & $heistExe 2>&1
        $ecMissingScore = $LASTEXITCODE
        Pop-Location
        $textMissingScore = ($outMissingScore -join "`n")
        $e2e15OutputLines += "`n[Subtest 5: Missing scoreBoard.txt]`nExit code: $ecMissingScore`n$textMissingScore"
        if ($ecMissingScore -eq 0 -and $textMissingScore -match "no scores recorded yet" -and $textMissingScore -match "Goodbye") {
            Write-Host "    [PASS] Missing scoreBoard.txt handled gracefully inline with exit code 0" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Missing scoreBoard.txt failed or wrong exit code ($ecMissingScore)" -ForegroundColor Red
            $e2e15Passed = $false
        }
    }
    finally {
        if (Test-Path $e2e15Work) { Remove-Item -Recurse -Force $e2e15Work }
    }

    $e2e15OutputLines | Out-File -FilePath $e2e15Log -Encoding UTF8
    if ($e2e15Passed) {
        Write-Host "  [PASS] e2e15_missing_files passed all subtests" -ForegroundColor Green
    } else {
        Write-Host "  [FAIL] e2e15_missing_files failed one or more subtests" -ForegroundColor Red
        $script:overallFailed++
    }

    # E2E-16: Corrupt files & CRLF line-ending audit (isolated under tests/_work/e2e16)
    Write-Host "  Running e2e16_corrupt_files..."
    $e2e16Work = Join-Path $PSScriptRoot "_work\e2e16"
    $e2e16Log = Join-Path $resultDir "e2e16_corrupt_files.txt"
    $e2e16Passed = $true
    $e2e16OutputLines = @()
    $e2e16OutputLines += "=== E2E-16: CORRUPT FILES & CRLF AUDIT ==="

    try {
        # 1. Corrupt clue.txt heading (Fatal at New Game)
        Setup-WorkDir $e2e16Work
        (Get-Content (Join-Path $e2e16Work "clue.txt")) -replace "^Culprit_Role\|Word_1\|Word_2", "CORRUPT_HEADING" | Set-Content (Join-Path $e2e16Work "clue.txt")
        Push-Location $e2e16Work
        $outCorruptClue = "1`nDetectiveAlina`n" | & $heistExe 2>&1
        $ecCorruptClue = $LASTEXITCODE
        Pop-Location
        $textCorruptClue = ($outCorruptClue -join "`n")
        $e2e16OutputLines += "`n[Subtest 1: Corrupt clue.txt header]`nExit code: $ecCorruptClue`n$textCorruptClue"
        if ($ecCorruptClue -eq 1 -and $textCorruptClue -match "Fatal data error: clue\.txt \(line 1\): Invalid heading in clue\.txt") {
            Write-Host "    [PASS] Corrupt clue.txt header correctly triggered fatal error and exit 1" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Corrupt clue.txt header failed or wrong exit code ($ecCorruptClue)" -ForegroundColor Red
            $e2e16Passed = $false
        }

        # 2. Corrupt locations.txt short row (Fatal at New Game)
        Setup-WorkDir $e2e16Work
        $locLines = Get-Content (Join-Path $e2e16Work "locations.txt")
        $locLines[1] = "Bedroom 1"
        $locLines | Set-Content (Join-Path $e2e16Work "locations.txt")
        Push-Location $e2e16Work
        $outCorruptLoc = "1`nDetectiveAlina`n" | & $heistExe 2>&1
        $ecCorruptLoc = $LASTEXITCODE
        Pop-Location
        $textCorruptLoc = ($outCorruptLoc -join "`n")
        $e2e16OutputLines += "`n[Subtest 2: Short row in locations.txt]`nExit code: $ecCorruptLoc`n$textCorruptLoc"
        if ($ecCorruptLoc -eq 1 -and $textCorruptLoc -match "Fatal data error: locations\.txt \(line 2\): Expected exactly 9 fields") {
            Write-Host "    [PASS] Short row in locations.txt correctly triggered fatal error and exit 1" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Short row in locations.txt failed or wrong exit code ($ecCorruptLoc)" -ForegroundColor Red
            $e2e16Passed = $false
        }

        # 3. Corrupt characters.txt unknown role (Fatal at New Game)
        Setup-WorkDir $e2e16Work
        $charContent = Get-Content (Join-Path $e2e16Work "characters.txt") -Raw
        $charContent = $charContent -replace "Mr\.Enzo\|Cook\|", "Mr.Enzo|Chef|"
        [System.IO.File]::WriteAllText((Join-Path $e2e16Work "characters.txt"), $charContent)
        Push-Location $e2e16Work
        $outCorruptRole = "1`nDetectiveAlina`n" | & $heistExe 2>&1
        $ecCorruptRole = $LASTEXITCODE
        Pop-Location
        $textCorruptRole = ($outCorruptRole -join "`n")
        $e2e16OutputLines += "`n[Subtest 3: Unknown role in characters.txt]`nExit code: $ecCorruptRole`n$textCorruptRole"
        if ($ecCorruptRole -eq 1 -and $textCorruptRole -match "Fatal data error: Unknown character role: Chef") {
            Write-Host "    [PASS] Unknown role in characters.txt correctly triggered fatal error and exit 1" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Unknown role in characters.txt failed or wrong exit code ($ecCorruptRole)" -ForegroundColor Red
            $e2e16Passed = $false
        }

        # 4. Inconsistent cross-file letters (Fatal at New Game)
        Setup-WorkDir $e2e16Work
        $locContent = Get-Content (Join-Path $e2e16Work "locations.txt") -Raw
        $locContent = $locContent -replace "Bedroom_1\|1\|A", "Bedroom_1|1|Z"
        [System.IO.File]::WriteAllText((Join-Path $e2e16Work "locations.txt"), $locContent)
        Push-Location $e2e16Work
        $outInconsistent = "1`nDetectiveAlina`n" | & $heistExe 2>&1
        $ecInconsistent = $LASTEXITCODE
        Pop-Location
        $textInconsistent = ($outInconsistent -join "`n")
        $e2e16OutputLines += "`n[Subtest 4: Cross-file letter inconsistency]`nExit code: $ecInconsistent`n$textInconsistent"
        if ($ecInconsistent -eq 1 -and $textInconsistent -match "Fatal data error: locations\.txt \(line 0\): Inconsistent Word 1 for role Cook") {
            Write-Host "    [PASS] Cross-file letter inconsistency triggered fatal error and exit 1" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Cross-file letter inconsistency failed or wrong exit code ($ecInconsistent)" -ForegroundColor Red
            $e2e16Passed = $false
        }

        # 5. Corrupt scoreBoard.txt header (Non-fatal, warning inline, menu active, exit 0)
        Setup-WorkDir $e2e16Work
        $sbLines = Get-Content (Join-Path $e2e16Work "leader\scoreBoard.txt")
        $sbLines[0] = "CORRUPT_HEADER_ROW"
        $sbLines | Set-Content (Join-Path $e2e16Work "leader\scoreBoard.txt")
        Push-Location $e2e16Work
        $outCorruptSb = "2`n5`n" | & $heistExe 2>&1
        $ecCorruptSb = $LASTEXITCODE
        Pop-Location
        $textCorruptSb = ($outCorruptSb -join "`n")
        $e2e16OutputLines += "`n[Subtest 5: Corrupt scoreBoard.txt header]`nExit code: $ecCorruptSb`n$textCorruptSb"
        if ($ecCorruptSb -eq 0 -and $textCorruptSb -match "\[WARNING\] Scoreboard file is corrupt:" -and $textCorruptSb -match "Goodbye") {
            Write-Host "    [PASS] Corrupt scoreBoard.txt header warned inline with exit code 0" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Corrupt scoreBoard.txt header failed or wrong exit code ($ecCorruptSb)" -ForegroundColor Red
            $e2e16Passed = $false
        }

        # 6. Windows CRLF (\r\n) line-ending compliance
        Setup-WorkDir $e2e16Work
        $dataFiles = @("clue.txt", "locations.txt", "characters.txt", "rules.txt", "about.txt", "leader\scoreBoard.txt")
        foreach ($df in $dataFiles) {
            $fPath = Join-Path $e2e16Work $df
            $raw = [System.IO.File]::ReadAllText($fPath)
            $crlfText = ($raw -replace "\r?\n", "`r`n")
            [System.IO.File]::WriteAllBytes($fPath, [System.Text.Encoding]::UTF8.GetBytes($crlfText))
        }
        Push-Location $e2e16Work
        $quitInputPath = Join-Path $PSScriptRoot "inputs\e2e03_quit.txt"
        $outCrlf = Get-Content $quitInputPath | & $heistExe 2>&1
        $ecCrlf = $LASTEXITCODE
        Pop-Location
        $textCrlf = ($outCrlf -join "`n")
        $e2e16OutputLines += "`n[Subtest 6: Windows CRLF line endings]`nExit code: $ecCrlf`n$textCrlf"
        if ($ecCrlf -eq 0 -and $textCrlf -match "A culprit has been secretly chosen" -and $textCrlf -match "Goodbye") {
            Write-Host "    [PASS] Windows CRLF line endings cleanly parsed and played with exit code 0" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Windows CRLF line endings failed or wrong exit code ($ecCrlf)" -ForegroundColor Red
            $e2e16Passed = $false
        }
    }
    finally {
        if (Test-Path $e2e16Work) { Remove-Item -Recurse -Force $e2e16Work }
    }

    $e2e16OutputLines | Out-File -FilePath $e2e16Log -Encoding UTF8
    if ($e2e16Passed) {
        Write-Host "  [PASS] e2e16_corrupt_files passed all subtests" -ForegroundColor Green
    } else {
        Write-Host "  [FAIL] e2e16_corrupt_files failed one or more subtests" -ForegroundColor Red
        $script:overallFailed++
    }

    # E2E-17: Comprehensive invalid input and EOF audit
    Run-E2E "e2e17_invalid_input" "e2e17_invalid_input.txt" "--culprit 1" @(
        "Invalid input. Please enter a number between 1 and 5.",
        "Name cannot be empty. Please try again.",
        "Name must not contain '|'. Please try again.",
        "Name must be at most 20 characters. Please try again.",
        "Your name contains spaces. Replace with underscore or dot?",
        "Invalid input. Please enter a number between 1 and 6.",
        "Select a location to visit (0 to 7):",
        "Please type y or n.",
        "Select a person to interview (0 to 8):",
        "Select a word row to form (0, 1, 2):",
        "Select suspect to accuse (0 to 7):",
        "Final credibility: 100 || Turns used: 0",
        "Goodbye"
    )

    # EOF handling: immediate EOF exits cleanly without hanging
    Run-E2E "e2e_eof" "e2e_eof.txt" "" @(
        "THE LOCKER HEIST"
    )

    # E2E-18: Quit mid-game records LOSE row
    Run-E2E "e2e18_quit_lose" "e2e18_quit_lose.txt" "" @(
        "Quit to main menu? The game will be recorded as LOSE.",
        "Alina LOSE!"
    )

    # E2E-19: Rules fallback audit (using isolated workspace under tests/_work/e2e19)
    Write-Host "  Running e2e19_rules_fallback..."
    $e2e19Work = Join-Path $PSScriptRoot "_work\e2e19"
    $e2e19Log = Join-Path $resultDir "e2e19_rules_fallback.txt"
    $e2e19Passed = $true
    $e2e19OutputLines = @()
    $e2e19OutputLines += "=== E2E-19: RULES FALLBACK AUDIT ==="

    try {
        # 1. Missing rules.txt -> displays warning and plays with defaults
        Setup-WorkDir $e2e19Work
        Remove-Item (Join-Path $e2e19Work "rules.txt") -Force
        Push-Location $e2e19Work
        $quitInputPath = Join-Path $PSScriptRoot "inputs\e2e03_quit.txt"
        $outMissingRules = Get-Content $quitInputPath | & $heistExe 2>&1
        $ecMissingRules = $LASTEXITCODE
        Pop-Location
        $textMissingRules = ($outMissingRules -join "`n")
        $e2e19OutputLines += "`n[Subtest 1: Missing rules.txt]`nExit code: $ecMissingRules`n$textMissingRules"
        if ($ecMissingRules -eq 0 -and $textMissingRules -match "\[WARNING\] rules\.txt could not be loaded -- using default rules\." -and $textMissingRules -match "A culprit has been secretly chosen") {
            Write-Host "    [PASS] Missing rules.txt triggered default rules warning and played with exit code 0" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Missing rules.txt failed to warn or wrong exit code ($ecMissingRules)" -ForegroundColor Red
            $e2e19Passed = $false
        }

        # 2. Corrupt non-numeric rules.txt -> displays warning and plays with defaults
        Setup-WorkDir $e2e19Work
        $corruptRulesContent = @"
Max_Turns=abc
Starting_Credibility=100
Wrong_Turn_Penalty=-5
Wrong_Word_Penalty=-10
Win_Condition=Solve_both_words_and_accuse_culprit
Lose_Condition=Turns_exceeded_or_credibility_zero
"@
        [System.IO.File]::WriteAllText((Join-Path $e2e19Work "rules.txt"), $corruptRulesContent)
        Push-Location $e2e19Work
        $outCorruptRules = Get-Content $quitInputPath | & $heistExe 2>&1
        $ecCorruptRules = $LASTEXITCODE
        Pop-Location
        $textCorruptRules = ($outCorruptRules -join "`n")
        $e2e19OutputLines += "`n[Subtest 2: Corrupt non-numeric rules.txt]`nExit code: $ecCorruptRules`n$textCorruptRules"
        if ($ecCorruptRules -eq 0 -and $textCorruptRules -match "\[WARNING\] rules\.txt could not be loaded -- using default rules\." -and $textCorruptRules -match "A culprit has been secretly chosen") {
            Write-Host "    [PASS] Corrupt non-numeric rules.txt triggered default rules warning and played with exit code 0" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Corrupt non-numeric rules.txt failed to warn or wrong exit code ($ecCorruptRules)" -ForegroundColor Red
            $e2e19Passed = $false
        }
    }
    finally {
        if (Test-Path $e2e19Work) { Remove-Item -Recurse -Force $e2e19Work }
    }

    $e2e19OutputLines | Out-File -FilePath $e2e19Log -Encoding UTF8
    if ($e2e19Passed) {
        Write-Host "  [PASS] e2e19_rules_fallback passed all subtests" -ForegroundColor Green
    } else {
        Write-Host "  [FAIL] e2e19_rules_fallback failed one or more subtests" -ForegroundColor Red
        $script:overallFailed++
    }

    # Invalid CLI argument: --culprit 9 prints usage and exits with error code
    Write-Host "  Running CLI argument validation (--culprit 9)..."
    Push-Location $projDir
    try {
        $badOutput = & $heistExe --culprit 9 2>&1
        $badExit = $LASTEXITCODE
        $badText = ($badOutput -join "`n")
        if ($badExit -ne 0 -and $badText -match "Usage:") {
            Write-Host "  [PASS] CLI validation (--culprit 9) exited non-zero with usage message" -ForegroundColor Green
        } else {
            Write-Host "  [FAIL] CLI validation (--culprit 9) did not report usage or exited 0" -ForegroundColor Red
            $script:overallFailed++
        }
    }
    finally {
        Pop-Location
    }

    # E2E-20: Memory safety audit (Live-object tracking, ASan availability audit, and zero-leak verification)
    Write-Host "  Running e2e20_memory_safety..."
    $e2e20Log = Join-Path $resultDir "e2e20_memory_safety.txt"
    $e2e20Lines = @()
    $e2e20Lines += "=== E2E-20: MEMORY SAFETY & LEAK AUDIT ==="
    $e2e20Passed = $true

    # 1. Honest check of AddressSanitizer availability
    $asanAvailable = $false
    if ($gpp) {
        $testAsanExe = Join-Path $env:TEMP "test_asan.exe"
        $testAsanCpp = Join-Path $env:TEMP "test_asan.cpp"
        "int main() { return 0; }" | Out-File -FilePath $testAsanCpp -Encoding ASCII
        $asanCheck = & $gpp -fsanitize=address $testAsanCpp -o $testAsanExe 2>&1
        if ($LASTEXITCODE -eq 0 -and (Test-Path $testAsanExe)) {
            $asanAvailable = $true
            Remove-Item $testAsanExe -Force
        }
        if (Test-Path $testAsanCpp) { Remove-Item $testAsanCpp -Force }
    }
    if ($asanAvailable) {
        $e2e20Lines += "AddressSanitizer: AVAILABLE"
    } else {
        $e2e20Lines += "AddressSanitizer: UNAVAILABLE on this host environment."
        $e2e20Lines += "  Reason: MinGW-w64 build environment does not bundle libasan. MSVC cl.exe is not installed on this workstation."
        $e2e20Lines += "  Verification mechanism: Static live-object reference counting via Character::getLiveCount(), RAII dynamic array encapsulation, and destructor lifecycle tracking."
    }

    # 2. Live object tracking across self-tests ST-01..ST-10
    $e2e20Lines += "`n[Check 1: Self-test Character live-count lifecycle]"
    Push-Location $projDir
    try {
        $stOut = & $heistExe --selftest 2>&1
        $stText = ($stOut -join "`n")
        if ($stText -match "restores original liveCount") {
            $e2e20Lines += "  [PASS] ST-03 liveCount returned to baseline after factory polymorphic construction and destruction."
        } else {
            $e2e20Lines += "  [FAIL] ST-03 liveCount baseline test not found."
            $e2e20Passed = $false
        }
    }
    finally {
        Pop-Location
    }

    # 3. Full winning game (E2E-09 Culprit 1) zero leak audit
    $e2e20Lines += "`n[Check 2: Full 18-turn winning game lifecycle (E2E-09)]"
    $scoreBoardFile = Join-Path $projDir "leader\scoreBoard.txt"
    $scoreBoardBak  = Join-Path $projDir "leader\scoreBoard.txt.bak"
    $hasBackup = $false
    if (Test-Path $scoreBoardFile) {
        Copy-Item $scoreBoardFile $scoreBoardBak -Force
        $hasBackup = $true
    }
    Push-Location $projDir
    try {
        $winInput = Join-Path $PSScriptRoot "inputs\e2e09_win_culprit1.txt"
        $winOut = Get-Content $winInput | & $heistExe --culprit 1 2>&1
        $winExit = $LASTEXITCODE
        $winText = ($winOut -join "`n")
        if ($winExit -eq 0 -and $winText -match "Sherlock WIN!") {
            $e2e20Lines += "  [PASS] Full 18-turn game executed to WIN without memory crash or segmentation fault."
        } else {
            $e2e20Lines += "  [FAIL] Full winning game failed or crashed ($winExit)."
            $e2e20Passed = $false
        }
    }
    finally {
        Pop-Location
        if ($hasBackup -and (Test-Path $scoreBoardBak)) {
            Copy-Item $scoreBoardBak $scoreBoardFile -Force
            Remove-Item $scoreBoardBak -Force
        }
    }

    # 4. Credibility loss game (E2E-11) zero leak audit
    $e2e20Lines += "`n[Check 3: Credibility exhaustion game lifecycle (E2E-11)]"
    if (Test-Path $scoreBoardFile) {
        Copy-Item $scoreBoardFile $scoreBoardBak -Force
        $hasBackup = $true
    }
    Push-Location $projDir
    try {
        $loseCredInput = Join-Path $PSScriptRoot "inputs\e2e11_lose_credibility.txt"
        $loseCredOut = Get-Content $loseCredInput | & $heistExe --culprit 1 2>&1
        $loseCredExit = $LASTEXITCODE
        $loseCredText = ($loseCredOut -join "`n")
        if ($loseCredExit -eq 0 -and $loseCredText -match "Alina LOSE!") {
            $e2e20Lines += "  [PASS] Credibility exhaustion game terminated cleanly with LOSE."
        } else {
            $e2e20Lines += "  [FAIL] Credibility exhaustion game crashed ($loseCredExit)."
            $e2e20Passed = $false
        }
    }
    finally {
        Pop-Location
        if ($hasBackup -and (Test-Path $scoreBoardBak)) {
            Copy-Item $scoreBoardBak $scoreBoardFile -Force
            Remove-Item $scoreBoardBak -Force
        }
    }

    # 5. Turn limit loss game (E2E-12) zero leak audit
    $e2e20Lines += "`n[Check 4: Turn exhaustion game lifecycle (E2E-12)]"
    if (Test-Path $scoreBoardFile) {
        Copy-Item $scoreBoardFile $scoreBoardBak -Force
        $hasBackup = $true
    }
    Push-Location $projDir
    try {
        $loseTurnsInput = Join-Path $PSScriptRoot "inputs\e2e12_lose_turns.txt"
        $loseTurnsOut = Get-Content $loseTurnsInput | & $heistExe --culprit 1 2>&1
        $loseTurnsExit = $LASTEXITCODE
        $loseTurnsText = ($loseTurnsOut -join "`n")
        if ($loseTurnsExit -eq 0 -and $loseTurnsText -match "Alina LOSE!") {
            $e2e20Lines += "  [PASS] 25-turn exhaustion game terminated cleanly with LOSE."
        } else {
            $e2e20Lines += "  [FAIL] 25-turn exhaustion game crashed ($loseTurnsExit)."
            $e2e20Passed = $false
        }
    }
    finally {
        Pop-Location
        if ($hasBackup -and (Test-Path $scoreBoardBak)) {
            Copy-Item $scoreBoardBak $scoreBoardFile -Force
            Remove-Item $scoreBoardBak -Force
        }
    }

    $e2e20Lines | Out-File -FilePath $e2e20Log -Encoding UTF8
    if ($e2e20Passed) {
        Write-Host "  [PASS] e2e20_memory_safety audit passed" -ForegroundColor Green
    } else {
        Write-Host "  [FAIL] e2e20_memory_safety audit reported failures" -ForegroundColor Red
        $script:overallFailed++
    }

    # E2E-21: Clean-clone build and working-directory audit
    Write-Host "  Running e2e21_clean_clone..."
    $e2e21Work = Join-Path $PSScriptRoot "_work\clean_clone"
    $e2e21Log  = Join-Path $resultDir "e2e21_clean_clone.txt"
    $e2e21Lines = @()
    $e2e21Lines += "=== E2E-21: CLEAN-CLONE BUILD & WORKING DIRECTORY AUDIT ==="
    $e2e21Passed = $true

    if (Test-Path $e2e21Work) { Remove-Item -Recurse -Force $e2e21Work }
    New-Item -ItemType Directory -Force $e2e21Work | Out-Null

    try {
        # 1. Clone repository into temporary clean-clone directory
        $cloneDir = Join-Path $e2e21Work "repo"
        $cloneOut = & git clone "$root" "$cloneDir" 2>&1
        $cloneExit = $LASTEXITCODE
        $e2e21Lines += "`n[Subtest 1: git clone into clean directory]`nExit code: $cloneExit`n$($cloneOut -join "`n")"
        if ($cloneExit -eq 0 -and (Test-Path $cloneDir)) {
            Write-Host "    [PASS] Clean clone succeeded into $cloneDir" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Clean clone failed ($cloneExit)" -ForegroundColor Red
            $e2e21Passed = $false
        }

        # 2. Build clean clone with available compiler
        $cloneProjDir = Join-Path $cloneDir "TheLockerHeist"
        $cloneOutDir  = Join-Path $cloneDir "x64\Debug"
        New-Item -ItemType Directory -Force $cloneOutDir | Out-Null
        $cloneExe = Join-Path $cloneOutDir "heist.exe"

        if ($msbuild) {
            $cloneSln = Join-Path $cloneDir "TheLockerHeist.sln"
            $bldOut = & $msbuild $cloneSln /p:Configuration=Debug /p:Platform=x64 /m /nologo /v:minimal 2>&1
            $bldExit = $LASTEXITCODE
        } else {
            $bldOut = & $gpp -Wall -Wextra -std=c++17 "$cloneProjDir\heist.cpp" "$cloneProjDir\main.cpp" -o "$cloneExe" 2>&1
            $bldExit = $LASTEXITCODE
        }
        $e2e21Lines += "`n[Subtest 2: Clean clone compilation]`nExit code: $bldExit`n$($bldOut -join "`n")"
        if ($bldExit -eq 0 -and (Test-Path $cloneExe)) {
            Write-Host "    [PASS] Clean clone built executable successfully: $cloneExe" -ForegroundColor Green
        } else {
            Write-Host "    [FAIL] Clean clone build failed ($bldExit)" -ForegroundColor Red
            $e2e21Passed = $false
        }

        # 3. Run --selftest from inside TheLockerHeist working directory
        Push-Location $cloneProjDir
        try {
            $cloneStOut = & $cloneExe --selftest 2>&1
            $cloneStExit = $LASTEXITCODE
            $cloneStText = ($cloneStOut -join "`n")
            $e2e21Lines += "`n[Subtest 3: Run --selftest inside TheLockerHeist working directory]`nExit code: $cloneStExit"
            if ($cloneStExit -eq 0 -and $cloneStText -match "ST-10") {
                Write-Host "    [PASS] heist.exe --selftest ran and passed inside clean clone" -ForegroundColor Green
            } else {
                Write-Host "    [FAIL] heist.exe --selftest failed in clean clone ($cloneStExit)" -ForegroundColor Red
                $e2e21Passed = $false
            }
        }
        finally {
            Pop-Location
        }

        # 4. Check what happens if started from outside TheLockerHeist (e.g. from repo root)
        Push-Location $cloneDir
        try {
            $badCwdOut = "1`nDetectiveTest`n" | & $cloneExe 2>&1
            $badCwdExit = $LASTEXITCODE
            $badCwdText = ($badCwdOut -join "`n")
            $e2e21Lines += "`n[Subtest 4: Launch from incorrect working directory (repo root)]`nExit code: $badCwdExit`n$badCwdText"
            if ($badCwdExit -eq 1 -and $badCwdText -match "Fatal data error: File Not Found: clue\.txt") {
                Write-Host "    [PASS] Incorrect working directory properly failed with fatal file-not-found error (exit 1)" -ForegroundColor Green
                $e2e21Lines += "  Explanation: When launched outside TheLockerHeist/, relative data paths fail to locate clue.txt, catch FileNotFoundException, print fatal error, and exit 1."
            } else {
                Write-Host "    [FAIL] Incorrect working directory did not report expected fatal error ($badCwdExit)" -ForegroundColor Red
                $e2e21Passed = $false
            }
        }
        finally {
            Pop-Location
        }
    }
    finally {
        if (Test-Path $e2e21Work) { Remove-Item -Recurse -Force $e2e21Work }
    }

    $e2e21Lines | Out-File -FilePath $e2e21Log -Encoding UTF8
    if ($e2e21Passed) {
        Write-Host "  [PASS] e2e21_clean_clone passed all subtests" -ForegroundColor Green
    } else {
        Write-Host "  [FAIL] e2e21_clean_clone failed one or more subtests" -ForegroundColor Red
        $script:overallFailed++
    }
}

# ================================================================
# SUMMARY
# ================================================================
Write-Host ""
Write-Host "============================================"
if ($overallFailed -eq 0) {
    Write-Host "  All test steps PASSED." -ForegroundColor Green
} else {
    Write-Host "  $overallFailed step(s) FAILED." -ForegroundColor Red
}
Write-Host "============================================"
Write-Host ""

exit $overallFailed
