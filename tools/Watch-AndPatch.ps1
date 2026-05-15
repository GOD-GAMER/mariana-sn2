#Requires -Version 5.1
<#
.SYNOPSIS
    Watches for a UE4SS CXXHeaderDump, runs Mariana.Tools, then patches
    all _dbCandidates arrays and C++ path constants with confirmed names.

.PARAMETER GameWin64
    Path to the game Win64 directory (where the game .exe lives).

.PARAMETER ProjectRoot
    Root of the Mariana project. Defaults to parent of this script's folder.

.EXAMPLE
    .\Watch-AndPatch.ps1 -GameWin64 "E:\SteamLibrary\steamapps\common\Subnautica2\Subnautica2\Binaries\Win64"
#>
param(
    [string]$GameWin64   = (Join-Path $PSScriptRoot "..\Subnautica2\Binaries\Win64"),
    [string]$ProjectRoot = (Join-Path $PSScriptRoot "..")
)

Set-StrictMode -Off
$ErrorActionPreference = "Stop"

$GameWin64    = (Resolve-Path $GameWin64).Path
$ProjectRoot  = (Resolve-Path $ProjectRoot).Path

$DumpDir = $null
foreach ($candidate in @(
    "ue4ss\UHTHeaderDump",
    "ue4ss\UE4SS_Output\CXXHeaderDump",
    "UE4SS_Output\CXXHeaderDump"
)) {
    $p = Join-Path $GameWin64 $candidate
    if (Test-Path $p) { $DumpDir = $p; break }
}
if (-not $DumpDir) { $DumpDir = Join-Path $GameWin64 "ue4ss\UHTHeaderDump" }
$GeneratedDir = Join-Path $ProjectRoot "Subnautica2\Binaries\Win64\Mods\Mariana\Scripts\generated"
$ToolProject  = Join-Path $ProjectRoot "Mariana\Mariana.csproj"
$ApiDir       = Join-Path $ProjectRoot "Subnautica2\Binaries\Win64\Mods\Mariana\Scripts\api"
$HooksDir     = Join-Path $ProjectRoot "MarianaCPP\src\hooks"

Write-Host ""
Write-Host "=== Mariana Watch-AndPatch ===" -ForegroundColor Cyan
Write-Host "Watching : $DumpDir"
Write-Host "Output   : $GeneratedDir"
Write-Host "Press Ctrl+C to stop."
Write-Host ""

# ------------------------------------------------------------------
# Wait for the dump directory to appear and stop changing
# ------------------------------------------------------------------
function WaitForDump {
    while (-not (Test-Path $DumpDir)) {
        Write-Host "  [wait] dump dir not present yet, sleeping 5s..." -ForegroundColor DarkGray
        Start-Sleep -Seconds 5
    }
    Write-Host "  [wait] dump dir found, waiting for writes to settle..." -ForegroundColor DarkGray
    $settled = $false
    while (-not $settled) {
        Start-Sleep -Seconds 3
        $newest = Get-ChildItem $DumpDir -Recurse -File |
                  Sort-Object LastWriteTime -Descending |
                  Select-Object -First 1
        if ($newest) {
            $age = ((Get-Date) - $newest.LastWriteTime).TotalSeconds
            $settled = $age -ge 3
        } else {
            $settled = $true
        }
        if (-not $settled) {
            Write-Host "  [wait] still writing..." -ForegroundColor DarkGray
        }
    }
}

# ------------------------------------------------------------------
# Run Mariana.Tools to generate SN2Classes.lua + SN2Functions.lua
# ------------------------------------------------------------------
function RunMarianaTool {
    Write-Host ""
    Write-Host "[1/4] Running Mariana.Tools..." -ForegroundColor Yellow
    if (-not (Test-Path $GeneratedDir)) {
        New-Item -ItemType Directory -Path $GeneratedDir -Force | Out-Null
    }
    & dotnet run --project $ToolProject --no-launch-profile -- $DumpDir $GeneratedDir
    if ($LASTEXITCODE -ne 0) {
        throw "Mariana.Tools failed with exit code $LASTEXITCODE"
    }
    Write-Host "      Stubs written to $GeneratedDir" -ForegroundColor Green
}

# ------------------------------------------------------------------
# Parse SN2Classes.lua -> hashtable of ClassName->ClassName
# ------------------------------------------------------------------
function ReadClasses {
    $file = Join-Path $GeneratedDir "SN2Classes.lua"
    if (-not (Test-Path $file)) { throw "SN2Classes.lua not found at $file" }
    $map = @{}
    foreach ($line in (Get-Content $file)) {
        if ($line -match '^SN2Classes\.\w+\s*=\s*"(\w+)"') {
            $map[$Matches[1]] = $Matches[1]
        }
    }
    Write-Host "      Parsed $($map.Count) classes" -ForegroundColor DarkCyan
    return $map
}

# ------------------------------------------------------------------
# Parse SN2Functions.lua -> hashtable of "Class.Func"->"/Script/..."
# ------------------------------------------------------------------
function ReadFunctions {
    $file = Join-Path $GeneratedDir "SN2Functions.lua"
    if (-not (Test-Path $file)) { throw "SN2Functions.lua not found at $file" }
    $map = @{}
    foreach ($line in (Get-Content $file)) {
        if ($line -match '^SN2Functions\.\w+\s*=\s*"(/Script/[^"]+)"') {
            $path  = $Matches[1]
            $parts = $path -split '\.'
            if ($parts.Count -ge 3) {
                $key       = $parts[-2] + "." + $parts[-1]
                $map[$key] = $path
            }
        }
    }
    Write-Host "      Parsed $($map.Count) UFunctions" -ForegroundColor DarkCyan
    return $map
}

# ------------------------------------------------------------------
# Find the first class name matching any of the given wildcards
# ------------------------------------------------------------------
function FindBestClass {
    param([hashtable]$Classes, [string[]]$Patterns)
    foreach ($pat in $Patterns) {
        $hit = $Classes.Keys | Where-Object { $_ -like $pat } | Select-Object -First 1
        if ($hit) { return $hit }
    }
    return $null
}

# ------------------------------------------------------------------
# Find a UFunction path by class-wildcard + exact function name
# ------------------------------------------------------------------
function FindFunctionPath {
    param([hashtable]$Functions, [string]$ClassPat, [string]$FuncName)
    $hit = $Functions.Keys | Where-Object {
        $parts = $_ -split '\.'
        $parts.Count -eq 2 -and $parts[0] -like $ClassPat -and $parts[1] -eq $FuncName
    } | Select-Object -First 1
    if ($hit) { return $Functions[$hit] }
    return $null
}

# ------------------------------------------------------------------
# Patch the first string value inside _dbCandidates = { ... } in a Lua file
# ------------------------------------------------------------------
function PatchLuaCandidate {
    param([string]$FilePath, [string]$NewName, [string]$Subsystem)

    if (-not $NewName) {
        Write-Host "  [skip] $Subsystem - no matching class in headers" -ForegroundColor DarkYellow
        return
    }

    $content = [System.IO.File]::ReadAllText($FilePath)

    # Match: _dbCandidates = {\n    "OldLeadingName",
    # Capture groups: (1) everything up to and including the opening quote
    #                 (2) the old class name
    #                 (3) the closing quote
    $regex   = New-Object System.Text.RegularExpressions.Regex(
        '(_dbCandidates\s*=\s*\{[^"]*")([^"]+)(")',
        [System.Text.RegularExpressions.RegexOptions]::Singleline
    )

    $replaced = $false
    $newContent = $regex.Replace($content, {
        param($m)
        $replaced = $true
        $m.Groups[1].Value + $NewName + $m.Groups[3].Value
    })

    if ($newContent -eq $content) {
        Write-Host "  [skip] $Subsystem - pattern not found in $(Split-Path $FilePath -Leaf)" -ForegroundColor DarkYellow
        return
    }

    [System.IO.File]::WriteAllText($FilePath, $newContent, [System.Text.Encoding]::UTF8)
    Write-Host "  [patch] $Subsystem -> '$NewName' in $(Split-Path $FilePath -Leaf)" -ForegroundColor Green
}

# ------------------------------------------------------------------
# Patch a kXxx path constant in a C++ file
# ------------------------------------------------------------------
function PatchCppConstant {
    param([string]$FilePath, [string]$ConstName, [string]$NewPath)

    if (-not $NewPath) { return }

    $content = [System.IO.File]::ReadAllText($FilePath)

    $regex = New-Object System.Text.RegularExpressions.Regex(
        "(static\s+constexpr\s+const\s+wchar_t\*\s+" + [regex]::Escape($ConstName) + "\s*=\s*STR\("")([^""]+)("")",
        [System.Text.RegularExpressions.RegexOptions]::None
    )

    $newContent = $regex.Replace($content, {
        param($m)
        $m.Groups[1].Value + $NewPath + $m.Groups[3].Value
    })

    if ($newContent -eq $content) { return }

    [System.IO.File]::WriteAllText($FilePath, $newContent, [System.Text.Encoding]::UTF8)
    Write-Host "  [patch] $ConstName -> '$NewPath' in $(Split-Path $FilePath -Leaf)" -ForegroundColor Green
}

# ------------------------------------------------------------------
# Run all patches
# ------------------------------------------------------------------
function RunAllPatches {
    param([hashtable]$Classes, [hashtable]$Functions)

    Write-Host ""
    Write-Host "[3/4] Patching Lua candidate arrays..." -ForegroundColor Yellow

    PatchLuaCandidate (Join-Path $ApiDir "items.lua")    (FindBestClass $Classes @("*Item*Database*","*ItemRegistry*","*TechType*Database*","*ItemData*"))    "Items"
    PatchLuaCandidate (Join-Path $ApiDir "crafting.lua") (FindBestClass $Classes @("*Recipe*Database*","*CraftData*","*Fabricator*Database*","*RecipeRegistry*")) "Crafting"
    PatchLuaCandidate (Join-Path $ApiDir "biome.lua")    (FindBestClass $Classes @("*Biome*Manager*","*Biome*Registry*","*OceanBiome*","*WorldBiome*"))          "Biome"
    PatchLuaCandidate (Join-Path $ApiDir "creature.lua") (FindBestClass $Classes @("*Creature*Manager*","*Creature*Registry*","*Wildlife*","*SpawnManager*"))     "Creature"
    PatchLuaCandidate (Join-Path $ApiDir "sound.lua")    (FindBestClass $Classes @("*Audio*Manager*","*FMOD*Manager*","*SoundManager*","*AudioSystem*"))          "Sound"
    PatchLuaCandidate (Join-Path $ApiDir "options.lua")  (FindBestClass $Classes @("*OptionsPanel*","*ModOptions*","*OptionsWidget*","*ModMenu*"))                "Options"
    PatchLuaCandidate (Join-Path $ApiDir "savedata.lua") (FindBestClass $Classes @("*SaveManager*","*SaveGame*Manager*","*SaveSubsystem*","*GameSave*"))          "SaveData"

    Write-Host ""
    Write-Host "[4/4] Patching C++ UFunction path constants..." -ForegroundColor Yellow

    $playerFile = Join-Path $HooksDir "PlayerHooks.cpp"
    PatchCppConstant $playerFile "kTakeDamage"  (FindFunctionPath $Functions "*Character*" "TakeDamage")
    PatchCppConstant $playerFile "kOnDeath"     (FindFunctionPath $Functions "*Character*" "OnDeath")
    PatchCppConstant $playerFile "kOnInteract"  (FindFunctionPath $Functions "*Character*" "OnInteract")
    PatchCppConstant $playerFile "kGetInventory"(FindFunctionPath $Functions "*Character*" "GetInventory")

    $itemFile = Join-Path $HooksDir "ItemHooks.cpp"
    PatchCppConstant $itemFile "kPickupItem"  (FindFunctionPath $Functions "*Inventory*"  "PickupItem")
    PatchCppConstant $itemFile "kDropItem"    (FindFunctionPath $Functions "*Inventory*"  "DropItem")
    PatchCppConstant $itemFile "kCraftItem"   (FindFunctionPath $Functions "*Fabricator*" "CraftItem")
    PatchCppConstant $itemFile "kEquipItem"   (FindFunctionPath $Functions "*Equipment*"  "EquipItem")
    PatchCppConstant $itemFile "kUnequipItem" (FindFunctionPath $Functions "*Equipment*"  "UnequipItem")

    $saveFile = Join-Path $HooksDir "SaveHooks.cpp"
    PatchCppConstant $saveFile "kSaveGame"   (FindFunctionPath $Functions "*SaveManager*" "SaveGame")
    PatchCppConstant $saveFile "kLoadGame"   (FindFunctionPath $Functions "*SaveManager*" "LoadGame")
    PatchCppConstant $saveFile "kDeleteSave" (FindFunctionPath $Functions "*SaveManager*" "DeleteSave")
}

# ------------------------------------------------------------------
# Main
# ------------------------------------------------------------------
try {
    WaitForDump

    Write-Host ""
    Write-Host "[!] Header dump detected." -ForegroundColor Cyan

    RunMarianaTool

    Write-Host ""
    Write-Host "[2/4] Parsing generated stubs..." -ForegroundColor Yellow
    $classes   = ReadClasses
    $functions = ReadFunctions

    RunAllPatches -Classes $classes -Functions $functions

    Write-Host ""
    Write-Host "=== Done. All patches applied. ===" -ForegroundColor Cyan
    Write-Host "Review the changes, then rebuild MarianaCPP."
    Write-Host ""
    Write-Host "Press any key to close..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}
catch {
    Write-Host ""
    Write-Host "[ERROR] $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Press any key to close..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}
