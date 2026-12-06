param([switch]$Zen, [switch]$Outerbelt, [switch]$PresentationCheck, [switch]$Incident, [switch]$PackagePrototype, [switch]$ProgressionPrototype, [switch]$DispatchPrototype, [switch]$CareerPrototype, [switch]$StartupCheck)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$engine = Join-Path $PSScriptRoot 'Godot_v4.5.1-stable_win64.exe'
$consoleEngine = Join-Path $PSScriptRoot 'Godot_v4.5.1-stable_win64_console.exe'
$importLog = Join-Path $PSScriptRoot 'startup-import.log'
$importErrors = Join-Path $PSScriptRoot 'startup-import-errors.log'
$hash = [System.Security.Cryptography.SHA256]::Create()
$launchKey = [BitConverter]::ToString($hash.ComputeHash([Text.Encoding]::UTF8.GetBytes($projectRoot.ToLowerInvariant()))).Replace('-', '')
$hash.Dispose()
$launchLock = New-Object System.Threading.Mutex($false, ('Local\FedUpStartup-' + $launchKey))
$ownsLock = $false
try {
    try { $ownsLock = $launchLock.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $ownsLock = $true }
    if (-not $ownsLock) {
        Write-Host 'FedUp is already preparing this project. Please wait for that window; do not launch another copy.' -ForegroundColor Yellow
        Start-Sleep -Seconds 5
        exit 0
    }
    $Host.UI.RawUI.WindowTitle = 'FedUp / Preparing your drive'
    Write-Host 'FEDUP / PREPARING YOUR DRIVE' -ForegroundColor Yellow
    Write-Host 'Checking artwork, models and audio. The first launch from an external drive can take several minutes.'
    Write-Host 'The game will open automatically. Please keep this window open.'
    # Source mirrors intentionally exclude .godot. Prepare imports on this drive
    # before preloaded fonts, artwork and meshes are needed by the game script.
    $prepare = Start-Process -FilePath $consoleEngine -WorkingDirectory $projectRoot -WindowStyle Hidden -ArgumentList @('--headless', '--editor', '--path', ('"' + $projectRoot + '"'), '--import', '--quit') -RedirectStandardOutput $importLog -RedirectStandardError $importErrors -PassThru
    # Windows PowerShell can lose ExitCode after Refresh unless the process
    # handle is acquired while it is alive. A successful import then looks null.
    $prepareHandle = $prepare.Handle
    $lastStatus = ''
    while (-not $prepare.HasExited) {
        $line = Get-Content -LiteralPath $importLog -Tail 1 -ErrorAction SilentlyContinue
        if ($line) {
            $status = $line -replace '\x1B\[[0-?]*[ -/]*[@-~]', '' -replace '\x00', ''
            if ($status -and $status -ne $lastStatus) { Write-Host $status; $lastStatus = $status }
        }
        Start-Sleep -Milliseconds 1000
        $prepare.Refresh()
    }
    $prepare.WaitForExit()
    $diagnostics = (Get-Content -LiteralPath $importLog -Raw) + (Get-Content -LiteralPath $importErrors -Raw)
    if ($prepare.ExitCode -ne 0 -or $diagnostics -match 'SCRIPT ERROR:|Parse Error:|Failed loading resource:|Failed to import') {
        throw "Could not prepare game assets. See $importLog and $importErrors."
    }
    $gameArguments = @('--path', ('"' + $projectRoot + '"'))
    if ($StartupCheck) { $gameArguments = @('--headless', '--quit-after', '120') + $gameArguments }
    if ($Zen -or $Outerbelt -or $PresentationCheck -or $Incident -or $PackagePrototype -or $ProgressionPrototype -or $DispatchPrototype -or $CareerPrototype -or $StartupCheck) { $gameArguments += '--' }
    if ($CareerPrototype) { $gameArguments += '--career-prototype' }
    if ($StartupCheck) { $gameArguments += '--startup-check' }
    if ($DispatchPrototype) { $gameArguments += '--dispatch-prototype' }
    if ($ProgressionPrototype) { $gameArguments += '--progression-prototype' }
    if ($PackagePrototype) { $gameArguments += '--package-prototype' }
    if ($Incident) { $gameArguments += '--incident' }
    if ($Zen) { $gameArguments += '--zen' }
    if ($Outerbelt) { $gameArguments += '--outerbelt' }
    if ($PresentationCheck) { $gameArguments += '--presentation-check' }
    if ($StartupCheck) {
        $game = Start-Process -FilePath $engine -WorkingDirectory $projectRoot -ArgumentList $gameArguments -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $PSScriptRoot 'startup-game.log') -RedirectStandardError (Join-Path $PSScriptRoot 'startup-game-errors.log')
    } else {
        $game = Start-Process -FilePath $engine -WorkingDirectory $projectRoot -ArgumentList $gameArguments -PassThru
    }
    if ($PresentationCheck -or $StartupCheck) { $gameHandle = $game.Handle; $game.WaitForExit(); exit $game.ExitCode }
} catch {
    if ($PresentationCheck -or $StartupCheck) { throw }
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'FedUp Driver could not start', 'OK', 'Error') | Out-Null
    exit 1
} finally {
    if ($ownsLock) { $launchLock.ReleaseMutex() }
    $launchLock.Dispose()
}
