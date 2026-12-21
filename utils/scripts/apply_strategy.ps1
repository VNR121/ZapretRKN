param(
    [string]$StrategyFile,
    [string]$OutputFile,
    [string]$ProjectRoot
)

$content = Get-Content -Raw -Path $StrategyFile

$trayBlock = @"
rem --- Запуск трея ---
set "START_TRAY=0"
if /i not "%~1"=="notray" if exist "%~dp0utils\scripts\rkn_tray.ps1" set "START_TRAY=1"
if %START_TRAY%==1 (
    powershell -NoProfile -Command "exit [Diagnostics.Process]::GetCurrentProcess().SessionId" 2>nul
    if not errorlevel 1 set "START_TRAY=0"
)
if %START_TRAY%==1 (
    start "" powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0utils\scripts\rkn_tray.ps1"
)

"@

$pattern = '(?m)^cd /d ".*"\r?\n'
if ($content -match $pattern) {
    $content = $content -replace $pattern, ('$0' + $trayBlock)
} else {
    Write-Host "[WARN] Не найдена строка cd /d. Вставка трея может быть некорректной."
}

[IO.File]::WriteAllText($OutputFile, $content, (New-Object System.Text.UTF8Encoding $false))
Write-Host "[OK] Код трея успешно вставлен."