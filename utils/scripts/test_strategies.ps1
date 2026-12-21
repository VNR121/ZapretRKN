# test_strategies.ps1
$ErrorActionPreference = "SilentlyContinue"

$root        = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$stratDir    = Join-Path $root "strategies"
$generalBat  = Join-Path $root "general.bat"
$bestFile    = Join-Path $env:TEMP "zapret_best_strategy.txt"

$targets = @(
    "https://www.youtube.com",
    "https://discord.com",
    "https://www.google.com"
)

# Останавливаем службу, если она запущена, чтобы она не мешала тесту
$svc = Get-Service -Name zapret -ErrorAction SilentlyContinue
if ($svc -and $svc.Status -eq 'Running') {
    Write-Host "[WARN] Служба zapret запущена. Останавливаю для корректного теста..."
    Stop-Service -Name zapret -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
}

if (-not (Test-Path $generalBat)) { Write-Host "[ОШИБКА] Нет general.bat"; exit 1 }
$originalGeneral = [System.IO.File]::ReadAllBytes($generalBat)

Remove-Item $bestFile -Force -ErrorAction SilentlyContinue

function Write-Atomic([string]$Path, [string]$Text) {
    $tmp = "$Path.tmp"
    [System.IO.File]::WriteAllText($tmp, $Text, (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -Path $tmp -Destination $Path -Force
}

function Stop-Winws {
    Get-Process -Name winws, winws2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ((Get-Process -Name winws, winws2 -ErrorAction SilentlyContinue) -and $sw.Elapsed.TotalSeconds -lt 5) {
        Start-Sleep -Milliseconds 200
    }
    & sc.exe stop WinDivert 2>&1 | Out-Null
    & sc.exe stop WinDivert14 2>&1 | Out-Null
    Start-Sleep -Milliseconds 500
}

function Wait-NewWinws {
    param([int[]]$OldPids, [int]$TimeoutSec = 10)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
        $now = @(Get-Process -Name winws, winws2 -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)
        if (($now | Where-Object { $_ -notin $OldPids }).Count -gt 0) { return $true }
        Start-Sleep -Milliseconds 300
    }
    return $false
}

function Test-Url {
    param([string]$Url)
    if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
        $code = & curl.exe -s -L -o NUL -w "%{http_code} %{size_download}" --max-time 5 $Url 2>$null
        $parts = $code -split ' '
        if ($parts.Count -eq 2 -and $parts[0] -match '^(2|3)\d{2}$' -and [int]$parts[1] -gt 1000) {
            return $true
        }
        return $false
    } else {
        try { 
            $r = Invoke-WebRequest -Uri $Url -TimeoutSec 5 -UseBasicParsing
            return ($r.StatusCode -lt 400 -and $r.RawContentLength -gt 1000)
        } catch { return $false }
    }
}

function Test-Strategy {
    param([string]$BatPath)
    if (-not (Test-Path $BatPath)) { return $null }
    
    $oldPids = @(Get-Process -Name winws, winws2 -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)
    $proc = $null
    
    try {
        Copy-Item -Path $BatPath -Destination $generalBat -Force -ErrorAction Stop
        $proc = Start-Process -FilePath "cmd.exe" `
            -ArgumentList "/c", "`"$generalBat`" notray" `
            -WindowStyle Hidden -PassThru -ErrorAction Stop
        
        if (-not (Wait-NewWinws -OldPids $oldPids -TimeoutSec 10)) {
            if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
            Stop-Winws
            return $null
        }
        
        Start-Sleep -Milliseconds 1500
        $passed = @()
        foreach ($t in $targets) { $passed += [bool](Test-Url -Url $t) }
        
        if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
        Stop-Winws
        return $passed
    } catch {
        if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
        Stop-Winws
        return $null
    }
}

$strategies = @(Get-ChildItem -Path $stratDir -Filter "*.bat" | Sort-Object Name)
if ($strategies.Count -eq 0) {
    Write-Host "[ОШИБКА] Нет стратегий"
    [System.IO.File]::WriteAllBytes($generalBat, $originalGeneral)
    exit 1
}

Write-Host ""
Write-Host "Тестирование стратегий. Это займёт ~1-2 минуты."
Write-Host ""

$results = @()
try {
    foreach ($s in $strategies) {
        Write-Host ("[{0,-20}] тестирую..." -f $s.Name) -NoNewline
        $passed = Test-Strategy -BatPath $s.FullName
        if ($null -eq $passed) {
            $results += [PSCustomObject]@{ Name = $s.Name; Score = 0; Passed = @($false) * $targets.Count }
            Write-Host " не запустилась"
        } else {
            $score = ($passed | Where-Object { $_ }).Count
            $results += [PSCustomObject]@{ Name = $s.Name; Score = $score; Passed = $passed }
            Write-Host (" OK: $score / $($targets.Count)")
        }
    }
} finally {
    [System.IO.File]::WriteAllBytes($generalBat, $originalGeneral)
    Stop-Winws
}

Write-Host ""
Write-Host "=== РЕЗУЛЬТАТЫ ==="
if ($results.Count -eq 0) {
    Write-Host "  Тестирование не дало результатов."
} else {
    $results | Sort-Object Score -Descending | ForEach-Object {
        $marks = ($_.Passed | ForEach-Object { if ($_) { "+" } else { "-" } }) -join " "
        Write-Host ("  {0,-20} {1}/{2}  [{3}]" -f $_.Name, $_.Score, $targets.Count, $marks)
    }
}
Write-Host ""
Write-Host ("  Сайты: " + (($targets | ForEach-Object { ([System.Uri]$_).Host }) -join ", "))
Write-Host ""

if ($results.Count -gt 0) {
    $best = $results | Sort-Object Score -Descending | Select-Object -First 1
    if ($best.Score -gt 0) {
        Write-Host "[РЕЗУЛЬТАТ] Лучшая: $($best.Name) ($($best.Score) / $($targets.Count))"
        Write-Atomic -Path $bestFile -Text $best.Name
        exit 0
    }
}

Write-Host "[РЕЗУЛЬТАТ] Ни одна не сработала."
exit 2