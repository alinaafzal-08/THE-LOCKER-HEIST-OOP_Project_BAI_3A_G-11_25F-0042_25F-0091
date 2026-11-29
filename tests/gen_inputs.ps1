# gen_inputs.ps1
# Generates automated winning test input scripts for all 7 culprit scenarios in The Locker Heist.
# Each script drives a complete match:
#   1. Starts New Game and enters detective name.
#   2. Visits all 7 mansion locations to collect Word 1 letters.
#   3. Interviews all 8 household people to collect Word 2 letters.
#   4. Solves Word 1 and Word 2 via option [4] Form a Word.
#   5. Accuses the correct culprit suspect via option [5] Accuse a Suspect.
#   6. Acknowledges the WIN banner and exits cleanly via option [5] on the main menu.

param()

$root = Split-Path -Parent $PSScriptRoot
$clueFile = Join-Path $root "TheLockerHeist\clue.txt"
$charFile = Join-Path $root "TheLockerHeist\characters.txt"
$inputDir = Join-Path $PSScriptRoot "inputs"

if (-not (Test-Path $inputDir)) {
    New-Item -ItemType Directory -Force $inputDir | Out-Null
}

# 1. Parse clue.txt (Culprit_Role|Word_1|Word_2)
$clueLines = Get-Content $clueFile | Where-Object { $_.Trim() -ne "" }
# Skip header
$clueRecords = @()
for ($i = 1; $i -lt $clueLines.Count; $i++) {
    $parts = $clueLines[$i].Split('|')
    $clueRecords += [PSCustomObject]@{
        Role  = $parts[0].Trim()
        Word1 = $parts[1].Trim()
        Word2 = $parts[2].Trim()
    }
}

# 2. Parse characters.txt to map Role -> Suspect Number (1 to 7)
$charLines = Get-Content $charFile | Where-Object { $_.Trim() -ne "" }
$suspectMap = @{}
$suspectIndex = 1
for ($i = 1; $i -lt $charLines.Count; $i++) {
    $parts = $charLines[$i].Split('|')
    $cName = $parts[0].Trim()
    $cRole = $parts[1].Trim()
    if ($cRole -ne "Victim") {
        # Normalize role string (e.g. Partner 1 vs Partner_1)
        $normRole = $cRole.Replace("_", " ")
        $suspectMap[$normRole] = $suspectIndex
        $suspectIndex++
    }
}

Write-Host "Suspect mappings from characters.txt:"
foreach ($key in $suspectMap.Keys) {
    Write-Host "  $key -> Suspect #$($suspectMap[$key])"
}

# 3. Generate input files for culprits 1 to 7
for ($c = 1; $c -le $clueRecords.Count; $c++) {
    $record = $clueRecords[$c - 1]
    $normRole = $record.Role.Replace("_", " ")
    $suspectNum = $suspectMap[$normRole]

    if ($null -eq $suspectNum) {
        Write-Error "Could not find suspect number for role: $($record.Role)"
        continue
    }

    $lines = @()

    # Main menu: [1] New Game
    $lines += "1"
    # Detective Name
    $lines += "Sherlock"

    # Visit all 7 locations (Word 1 letters)
    for ($loc = 1; $loc -le 7; $loc++) {
        $lines += "1"          # [1] Visit a Location
        $lines += "$loc"       # Location 1-7
        $lines += "y"          # Confirm search
    }

    # Interview all 8 characters (Word 2 letters)
    for ($person = 1; $person -le 8; $person++) {
        $lines += "2"          # [2] Interview a Person
        $lines += "$person"    # Person 1-8
        $lines += "y"          # Confirm interview
    }

    # Form Word 1
    $lines += "4"              # [4] Form a Word
    $lines += "1"              # Word 1
    $lines += "$($record.Word1)"

    # Form Word 2
    $lines += "4"              # [4] Form a Word
    $lines += "2"              # Word 2
    $lines += "$($record.Word2)"

    # Accuse correct culprit
    $lines += "5"              # [5] Accuse a Suspect
    $lines += "$suspectNum"    # Suspect number (1 to 7)
    $lines += "y"              # Confirm accusation

    # Enter to dismiss game-over screen and return to main menu
    $lines += ""

    # Main menu: [5] Exit
    $lines += "5"

    $outFile = Join-Path $inputDir "e2e09_win_culprit$c.txt"
    $lines | Set-Content -Path $outFile -Encoding ASCII
    Write-Host "Generated: $outFile (Culprit $c = $($record.Role), Accuse #$suspectNum, Words: $($record.Word1) / $($record.Word2))"
}

Write-Host "All 7 winning input scripts generated successfully."
