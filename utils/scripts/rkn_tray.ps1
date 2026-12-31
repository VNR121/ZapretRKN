# rkn_tray.ps1 - ZapretRKN tray icon

$logPath = Join-Path $env:TEMP "zapret_tray.log"
"===== $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') =====" | Out-File -Append -Encoding UTF8 $logPath

try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    $mutex = New-Object System.Threading.Mutex($false, "Local\ZapretRKNTray_v1")
    $acquired = $false
    try { $acquired = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $acquired = $true }
    if (-not $acquired) { exit }

    $script:appVersion   = "1.3.2"
    $script:scriptDir    = $PSScriptRoot
    $script:scriptPath   = Join-Path $script:scriptDir "rkn_tray.ps1"
    $script:utilsDir     = Split-Path -Parent $script:scriptDir
    $script:projectRoot  = Split-Path -Parent $script:utilsDir
    $script:iconPath     = Join-Path $script:scriptDir "icon.ico"
    $script:iconGreyPath = Join-Path $script:scriptDir "icon_grey.ico"
    $script:vbsPath      = Join-Path $script:scriptDir "run_hidden.vbs"
    $script:checkerPath  = Join-Path $script:scriptDir "check_updates.ps1"
    $script:connChecker  = Join-Path $script:scriptDir "check_connectivity.ps1"
    $script:generalBat   = Join-Path $script:projectRoot "general.bat"
    $script:serviceBat   = Join-Path $script:projectRoot "service.bat"
    $script:stratDir     = Join-Path $script:projectRoot "strategies"
    $script:listsDir     = Join-Path $script:projectRoot "lists"
    $script:userListFile = Join-Path $script:listsDir "list-general-user.txt"
    $script:updateFile   = Join-Path $env:TEMP "zapret_update.txt"
    $script:connFile     = Join-Path $env:TEMP "zapret_connectivity.txt"
    $script:regPath      = "HKLM:\System\CurrentControlSet\Services\zapret"
    $script:regValue     = "zapret-discord-youtube"
    $script:stratFile    = Join-Path $script:utilsDir "current_strategy.txt"

    $script:isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

    if (-not ("ZapretRKN_MenuRenderer" -as [type])) {
        $wfPath      = [System.Windows.Forms.Form].Assembly.Location
        $drawingPath = [System.Drawing.Bitmap].Assembly.Location
        Add-Type -ReferencedAssemblies $wfPath, $drawingPath -TypeDefinition @"
using System;
using System.Drawing;
using System.Windows.Forms;

public class ZapretRKN_DarkColorTable : ProfessionalColorTable
{
    public override Color MenuItemSelected { get { return Color.FromArgb(50, 60, 60, 60); } }
    public override Color MenuItemSelectedGradientBegin { get { return Color.FromArgb(50, 60, 60, 60); } }
    public override Color MenuItemSelectedGradientEnd { get { return Color.FromArgb(50, 60, 60, 60); } }
    public override Color MenuItemBorder { get { return Color.FromArgb(0, 0, 0, 0); } }
    public override Color MenuBorder { get { return Color.FromArgb(60, 60, 60); } }
    public override Color ToolStripDropDownBackground { get { return Color.FromArgb(32, 32, 32); } }
    public override Color ImageMarginGradientBegin { get { return Color.FromArgb(32, 32, 32); } }
    public override Color ImageMarginGradientMiddle { get { return Color.FromArgb(32, 32, 32); } }
    public override Color ImageMarginGradientEnd { get { return Color.FromArgb(32, 32, 32); } }
    public override Color MenuItemPressedGradientBegin { get { return Color.FromArgb(45, 45, 45); } }
    public override Color MenuItemPressedGradientEnd { get { return Color.FromArgb(45, 45, 45); } }
    public override Color SeparatorDark { get { return Color.FromArgb(0, 0, 0, 0); } }
    public override Color SeparatorLight { get { return Color.FromArgb(0, 0, 0, 0); } }
}

public class ZapretRKN_MenuRenderer : ToolStripProfessionalRenderer
{
    public ZapretRKN_MenuRenderer() : base(new ZapretRKN_DarkColorTable()) { }

    protected override void OnRenderMenuItemBackground(ToolStripItemRenderEventArgs e)
    {
        if (e.Item.Selected && e.Item.Enabled)
        {
            Rectangle r = new Rectangle(0, 0, e.Item.Width, e.Item.Height);
            using (SolidBrush b = new SolidBrush(Color.FromArgb(50, 60, 60, 60)))
                e.Graphics.FillRectangle(b, r);
            using (SolidBrush accent = new SolidBrush(Color.FromArgb(80, 140, 210)))
                e.Graphics.FillRectangle(accent, 0, 0, 3, e.Item.Height);
        }
    }

    protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e)
    {
        if (e.Item.Enabled)
            e.TextColor = Color.FromArgb(235, 235, 235);
        else
            e.TextColor = Color.FromArgb(130, 130, 130);
        base.OnRenderItemText(e);
    }

    protected override void OnRenderSeparator(ToolStripSeparatorRenderEventArgs e)
    {
        using (Pen p = new Pen(Color.FromArgb(55, 55, 55)))
        {
            int y = e.Item.Height / 2;
            e.Graphics.DrawLine(p, 12, y, e.Item.Width - 12, y);
        }
    }
}
"@
    }

    if (-not ("ZapretRKN_WinApi" -as [type])) {
        Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class ZapretRKN_WinApi {
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
"@
    }

    function Load-Icon($path) {
        if (-not (Test-Path $path)) { return $null }
        try { return New-Object System.Drawing.Icon($path) } catch {
            try {
                $bmp = New-Object System.Drawing.Bitmap($path)
                $h = $bmp.GetHicon()
                return [System.Drawing.Icon]::FromHandle($h)
            } catch { return $null }
        }
    }

    $script:iconRed  = Load-Icon $script:iconPath
    $script:iconGrey = Load-Icon $script:iconGreyPath
    if ($null -eq $script:iconRed)  { $script:iconRed  = [System.Drawing.SystemIcons]::Application }
    if ($null -eq $script:iconGrey) { $script:iconGrey = $script:iconRed }

    $script:notifiedVersion     = $null
    $script:engineVersion       = "2.0.0"
    $script:connectivityStatus  = "unknown"
    $script:releaseUrl          = "https://github.com/VNR121/ZapretRKN/releases/latest"
    $script:balloonOpensRelease = $false
    $script:autostartCached     = $false
    $script:autostartLastCheck  = [DateTime]::MinValue

    $script:engineVersionFile = Join-Path $script:projectRoot "bin\engine_version.txt"
    if (Test-Path $script:engineVersionFile) {
        try {
            $v = (Get-Content $script:engineVersionFile -Raw).Trim()
            if ($v) { $script:engineVersion = $v }
        } catch { }
    }

    # --- Helpers ---
    function Get-ZapretStatus {
        $p = Get-Process -Name winws, winws2 -ErrorAction SilentlyContinue
        if ($p) { return "running" } else { return "stopped" }
    }

    function Get-CurrentStrategy {
        if (Test-Path $script:stratFile) {
            try {
                $s = (Get-Content $script:stratFile -Raw).Trim()
                if ($s) { return $s }
            } catch {}
        }
        try { return (Get-ItemProperty -Path $script:regPath -Name $script:regValue -ErrorAction Stop).$script:regValue } catch { return $null }
    }

    function Normalize-StrategyName {
        param([string]$Name)
        if (-not $Name) { return $null }
        if ($Name -notmatch '\.bat$') { return "$Name.bat" }
        return $Name
    }

    function Get-AutostartCached {
        if (((Get-Date) - $script:autostartLastCheck).TotalSeconds -lt 30) {
            return $script:autostartCached
        }
        try {
            if (Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue) {
                $t = Get-ScheduledTask -TaskName "ZapretRKN" -ErrorAction SilentlyContinue
                $script:autostartCached = [bool]$t
            } else {
                $global:LASTEXITCODE = 0
                & schtasks.exe /Query /TN "ZapretRKN" 2>$null | Out-Null
                $script:autostartCached = ($LASTEXITCODE -eq 0)
            }
        } catch {
            $script:autostartCached = $false
        }
        $script:autostartLastCheck = Get-Date
        return $script:autostartCached
    }

    function Hide-WinwsWindow {
        for ($i = 0; $i -lt 5; $i++) {
            $found = $false
            Get-Process -Name winws, winws2 -ErrorAction SilentlyContinue | ForEach-Object {
                if ($_.MainWindowHandle -ne [IntPtr]::Zero) {
                    [ZapretRKN_WinApi]::ShowWindow($_.MainWindowHandle, 0) | Out-Null
                    $found = $true
                }
            }
            if (-not $found) { break }
            Start-Sleep -Milliseconds 300
        }
    }

    function Stop-Zapret {
        Get-Process -Name winws, winws2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 500
    }

    function Start-Zapret {
        if (-not $script:isAdmin) {
            $script:notifyIcon.BalloonTipTitle = "ZapretRKN"
            $script:notifyIcon.BalloonTipText  = "Для запуска обхода нужны права администратора."
            $script:notifyIcon.BalloonTipIcon  = [System.Windows.Forms.ToolTipIcon]::Warning
            $script:notifyIcon.ShowBalloonTip(4000)
            return
        }
        if (-not (Test-Path $script:generalBat)) {
            $script:notifyIcon.BalloonTipTitle = "ZapretRKN"
            $script:notifyIcon.BalloonTipText  = "Файл general.bat не найден."
            $script:notifyIcon.BalloonTipIcon  = [System.Windows.Forms.ToolTipIcon]::Error
            $script:notifyIcon.ShowBalloonTip(4000)
            return
        }
        if (Test-Path $script:vbsPath) {
            Start-Process -FilePath "wscript.exe" -ArgumentList "`"$script:vbsPath`" `"$script:generalBat`"" -WindowStyle Hidden
        } else {
            Start-Process -FilePath "cmd.exe" -ArgumentList "/c", "`"$script:generalBat`"" -WindowStyle Hidden
        }
        Start-Sleep -Milliseconds 1500
        Hide-WinwsWindow
    }

    function Start-UpdateCheck {
        if (-not (Test-Path $script:checkerPath)) { return }
        Remove-Item $script:updateFile -Force -ErrorAction SilentlyContinue
        Start-Process -FilePath "powershell.exe" `
            -ArgumentList "-NoProfile","-ExecutionPolicy","Bypass","-WindowStyle","Hidden","-File","`"$script:checkerPath`"" `
            -WindowStyle Hidden
    }

    function Start-ConnectivityCheck {
        if (-not (Test-Path $script:connChecker)) { return }
        Start-Process -FilePath "powershell.exe" `
            -ArgumentList "-NoProfile","-ExecutionPolicy","Bypass","-WindowStyle","Hidden","-File","`"$script:connChecker`"" `
            -WindowStyle Hidden
    }

    function Update-EngineVersion {
        if (Test-Path $script:engineVersionFile) {
            try {
                $v = (Get-Content $script:engineVersionFile -Raw).Trim()
                if ($v) { $script:engineVersion = $v }
            } catch { }
        }
    }

    function Register-AutostartTask {
        $tmpPs1 = Join-Path $env:TEMP ("zapret_autostart_{0}.ps1" -f ([Guid]::NewGuid().ToString("N")))
        try {
            $batEsc = ($script:generalBat -replace "'", "''")
            $vbsEsc = ($script:vbsPath -replace "'", "''")
            $content = @"
`$ErrorActionPreference = 'Stop'
`$batPath = '$batEsc'
`$vbs = '$vbsEsc'
`$q = [char]34
`$arg = `$q + `$vbs + `$q + ' ' + `$q + `$batPath + `$q
`$action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument `$arg
`$trigger = New-ScheduledTaskTrigger -AtLogOn
`$principal = New-ScheduledTaskPrincipal -UserId "`$env:USERDOMAIN\`$env:USERNAME" -RunLevel Highest
`$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
Register-ScheduledTask -TaskName 'ZapretRKN' -Action `$action -Trigger `$trigger -Principal `$principal -Settings `$settings -Force | Out-Null
"@
            [System.IO.File]::WriteAllText($tmpPs1, $content, (New-Object System.Text.UTF8Encoding($false)))
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $tmpPs1
            return ($LASTEXITCODE -eq 0)
        } catch {
            "Register-AutostartTask error: $($_.Exception.Message)" | Out-File -Append -Encoding UTF8 $logPath
            return $false
        } finally {
            Remove-Item $tmpPs1 -Force -ErrorAction SilentlyContinue
        }
    }

    function Switch-Strategy {
        param([string]$Name)
        if (-not $script:isAdmin) {
            $script:notifyIcon.BalloonTipTitle = "ZapretRKN"
            $script:notifyIcon.BalloonTipText  = "Смена стратегии требует прав администратора."
            $script:notifyIcon.BalloonTipIcon  = [System.Windows.Forms.ToolTipIcon]::Warning
            $script:notifyIcon.ShowBalloonTip(4000)
            return $false
        }
        try {
            $src = Join-Path $script:stratDir $Name
            if (-not (Test-Path $src)) {
                [System.Windows.Forms.MessageBox]::Show(
                    "Файл стратегии не найден: $src",
                    "ZapretRKN", [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                ) | Out-Null
                return $false
            }

            Copy-Item -Path $src -Destination $script:generalBat -Force
            [System.IO.File]::WriteAllText($script:stratFile, $Name, (New-Object System.Text.UTF8Encoding($false)))

            $svc = Get-Service -Name zapret -ErrorAction SilentlyContinue
            if ($svc -and (Test-Path $script:serviceBat)) {
                Start-Process -FilePath "cmd.exe" `
                    -ArgumentList "/c", "`"$script:serviceBat`" reinstall_from_general" `
                    -WindowStyle Hidden -Wait | Out-Null
            } else {
                Stop-Zapret
                Start-Sleep -Milliseconds 300
                Start-Zapret
            }
            return $true
        } catch {
            $script:notifyIcon.BalloonTipTitle = "ZapretRKN"
            $script:notifyIcon.BalloonTipText  = "Не удалось сменить стратегию: $($_.Exception.Message)"
            $script:notifyIcon.BalloonTipIcon  = [System.Windows.Forms.ToolTipIcon]::Error
            $script:notifyIcon.ShowBalloonTip(5000)
            return $false
        }
    }

    function Show-UserListsEditor {
        $form = New-Object System.Windows.Forms.Form
        $form.Text = "ZapretRKN - Свой список доменов"
        $form.Size = New-Object System.Drawing.Size(560, 460)
        $form.StartPosition = "CenterScreen"
        $form.FormBorderStyle = "FixedDialog"
        $form.MaximizeBox = $false
        $form.MinimizeBox = $false
        $form.BackColor = [System.Drawing.Color]::FromArgb(32, 32, 32)
        $form.ForeColor = [System.Drawing.Color]::FromArgb(235, 235, 235)
        $form.Font = New-Object System.Drawing.Font("Segoe UI", 9)

        $label = New-Object System.Windows.Forms.Label
        $label.Text = "Каждая строка - один домен. После сохранения перезапустите обход."
        $label.Location = New-Object System.Drawing.Point(12, 10)
        $label.Size = New-Object System.Drawing.Size(520, 20)
        $label.ForeColor = [System.Drawing.Color]::FromArgb(200, 200, 200)
        $form.Controls.Add($label)

        $textBox = New-Object System.Windows.Forms.TextBox
        $textBox.Multiline = $true
        $textBox.ScrollBars = "Both"
        $textBox.Location = New-Object System.Drawing.Point(12, 35)
        $textBox.Size = New-Object System.Drawing.Size(520, 340)
        $textBox.BackColor = [System.Drawing.Color]::FromArgb(24, 24, 24)
        $textBox.ForeColor = [System.Drawing.Color]::FromArgb(235, 235, 235)
        $textBox.Font = New-Object System.Drawing.Font("Consolas", 9)

        if (Test-Path $script:userListFile) {
            try {
                $raw = [System.IO.File]::ReadAllText($script:userListFile, [System.Text.Encoding]::UTF8)
                $raw = $raw -replace "`r`n", "`n" -replace "`r", "`n"
                $textBox.Text = $raw -replace "`n", "`r`n"
            } catch {
                $textBox.Text = ""
            }
        } else {
            $textBox.Text = "# Список ваших доменов. По одному на строку.`r`n# Пример:`r`ndomain.example.abc"
        }
        $form.Controls.Add($textBox)

        $btnSave = New-Object System.Windows.Forms.Button
        $btnSave.Text = "Сохранить"
        $btnSave.Location = New-Object System.Drawing.Point(347, 385)
        $btnSave.Size = New-Object System.Drawing.Size(90, 28)
        $btnSave.BackColor = [System.Drawing.Color]::FromArgb(60, 100, 60)
        $btnSave.ForeColor = [System.Drawing.Color]::White
        $btnSave.FlatStyle = "Flat"
        $form.Controls.Add($btnSave)

        $btnCancel = New-Object System.Windows.Forms.Button
        $btnCancel.Text = "Отмена"
        $btnCancel.Location = New-Object System.Drawing.Point(442, 385)
        $btnCancel.Size = New-Object System.Drawing.Size(90, 28)
        $btnCancel.BackColor = [System.Drawing.Color]::FromArgb(60, 60, 60)
        $btnCancel.ForeColor = [System.Drawing.Color]::White
        $btnCancel.FlatStyle = "Flat"
        $form.Controls.Add($btnCancel)

        $btnSave.add_Click({
            try {
                $content = $textBox.Text -replace "`r`n", "`n" -replace "`r", "`n"
                [System.IO.File]::WriteAllText($script:userListFile, $content, (New-Object System.Text.UTF8Encoding($false)))
                $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
                $form.Close()
            } catch {
                [System.Windows.Forms.MessageBox]::Show(
                    "Не удалось сохранить файл: $($_.Exception.Message)",
                    "ZapretRKN",
                    [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Error
                ) | Out-Null
            }
        })

        $btnCancel.add_Click({
            $form.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
            $form.Close()
        })

        $result = $form.ShowDialog()
        if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
            $restart = [System.Windows.Forms.MessageBox]::Show(
                "Список сохранён. Перезапустить обход сейчас?",
                "ZapretRKN",
                [System.Windows.Forms.MessageBoxButtons]::YesNo,
                [System.Windows.Forms.MessageBoxIcon]::Question
            )
            if ($restart -eq [System.Windows.Forms.DialogResult]::Yes) {
                Stop-Zapret
                Start-Sleep -Milliseconds 300
                Start-Zapret
            }
        }
    }

    # --- NotifyIcon ---
    $wait = 0
    while (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue) -and $wait -lt 90) {
        Start-Sleep -Seconds 2
        $wait += 2
    }

    $script:notifyIcon = New-Object System.Windows.Forms.NotifyIcon
    $script:notifyIcon.Icon    = $script:iconRed
    $script:notifyIcon.Text    = "ZapretRKN"
    $script:notifyIcon.Visible = $true

    # --- Menu ---
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    $menu.Renderer = New-Object ZapretRKN_MenuRenderer
    $menu.BackColor = [System.Drawing.Color]::FromArgb(32, 32, 32)
    $menu.ForeColor = [System.Drawing.Color]::FromArgb(235, 235, 235)
    $menu.ShowImageMargin = $false
    $menu.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $menu.Padding = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)

    $script:itemHeader    = New-Object System.Windows.Forms.ToolStripMenuItem("ZapretRKN")
    $script:itemHeader.Enabled = $false
    $script:itemToggle    = New-Object System.Windows.Forms.ToolStripMenuItem("Остановить")
    $script:itemRestart   = New-Object System.Windows.Forms.ToolStripMenuItem("Перезапустить")
    $script:itemStrategy  = New-Object System.Windows.Forms.ToolStripMenuItem("Стратегия")
    $script:itemStrategy.ForeColor = [System.Drawing.Color]::FromArgb(235, 235, 235)
    $script:itemUserList  = New-Object System.Windows.Forms.ToolStripMenuItem("Свой список доменов")
    $script:itemAutostart = New-Object System.Windows.Forms.ToolStripMenuItem("Автозагрузка: выкл")

    $itemMore = New-Object System.Windows.Forms.ToolStripMenuItem("Ещё")
    $script:itemService  = New-Object System.Windows.Forms.ToolStripMenuItem("Менеджер службы")
    $script:itemFolder   = New-Object System.Windows.Forms.ToolStripMenuItem("Папка ZapretRKN")
    $itemLogs            = New-Object System.Windows.Forms.ToolStripMenuItem("Открыть лог")
    $itemCheckUpd        = New-Object System.Windows.Forms.ToolStripMenuItem("Проверить обновления")
    $itemAbout           = New-Object System.Windows.Forms.ToolStripMenuItem("О программе")
    [void]$itemMore.DropDownItems.Add($script:itemService)
    [void]$itemMore.DropDownItems.Add($script:itemFolder)
    [void]$itemMore.DropDownItems.Add($itemLogs)
    [void]$itemMore.DropDownItems.Add($itemCheckUpd)
    [void]$itemMore.DropDownItems.Add($itemAbout)

    $itemExit = New-Object System.Windows.Forms.ToolStripMenuItem("Закрыть трей")
    $script:itemStrategy.DropDownDirection = [System.Windows.Forms.ToolStripDropDownDirection]::Right
    $itemMore.DropDownDirection = [System.Windows.Forms.ToolStripDropDownDirection]::Right

    $script:strategyItems = @{}
    if (Test-Path $script:stratDir) {
        $strategies = @(Get-ChildItem -Path $script:stratDir -Filter "*.bat" -ErrorAction SilentlyContinue | Sort-Object Name)
        if ($strategies.Count -eq 0) {
            $empty = New-Object System.Windows.Forms.ToolStripMenuItem("(нет стратегий)")
            $empty.Enabled = $false
            [void]$script:itemStrategy.DropDownItems.Add($empty)
        } else {
            foreach ($s in $strategies) {
                $sub = New-Object System.Windows.Forms.ToolStripMenuItem($s.Name)
                $sub.Tag = $s.Name
                $sub.add_Click({
                    param($sender, $e)
                    if (Switch-Strategy -Name $sender.Tag) { Update-TrayState }
                })
                [void]$script:itemStrategy.DropDownItems.Add($sub)
                $script:strategyItems[$s.Name] = $sub
            }
        }
    } else {
        $empty = New-Object System.Windows.Forms.ToolStripMenuItem("(папка strategies не найдена)")
        $empty.Enabled = $false
        [void]$script:itemStrategy.DropDownItems.Add($empty)
    }

    $itemPadding = New-Object System.Windows.Forms.Padding(8, 2, 16, 2)
    foreach ($it in @($script:itemToggle, $script:itemRestart, $script:itemStrategy, $script:itemUserList, $script:itemAutostart, $itemMore, $itemExit)) {
        $it.Padding = $itemPadding
    }

    [void]$menu.Items.Add($script:itemHeader)
    [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))

    if (-not $script:isAdmin) {
        $itemElevate = New-Object System.Windows.Forms.ToolStripMenuItem("Запустить от имени администратора")
        $itemElevate.ForeColor = [System.Drawing.Color]::FromArgb(255, 100, 100)
        $itemElevate.Padding = $itemPadding
        $elevatePath = $script:scriptPath
        $itemElevate.add_Click({
            Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$elevatePath`"" -Verb RunAs
            $script:notifyIcon.Visible = $false
            [System.Windows.Forms.Application]::Exit()
        })
        [void]$menu.Items.Add($itemElevate)
        [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
    }

    [void]$menu.Items.Add($script:itemToggle)
    [void]$menu.Items.Add($script:itemRestart)
    [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
    [void]$menu.Items.Add($script:itemStrategy)
    [void]$menu.Items.Add($script:itemUserList)
    [void]$menu.Items.Add($script:itemAutostart)
    [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
    [void]$menu.Items.Add($itemMore)
    [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
    [void]$menu.Items.Add($itemExit)

    $script:notifyIcon.ContextMenuStrip = $menu

    # --- State updater ---
    function Update-TrayState {
        try {
            Update-EngineVersion
            $status = Get-ZapretStatus

            if (Test-Path $script:connFile) {
                $raw = ""
                try { $raw = (Get-Content $script:connFile -Raw -ErrorAction Stop).Trim() } catch { }
                if ($raw -match '^(\d+)\|(\d+)\|(\d+)$') {
                    $ts = [int64]$matches[3]
                    if (([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - $ts) -lt 120) {
                        $got = [int]$matches[1]
                        $total = [int]$matches[2]
                        if ($got -eq 0) { $script:connectivityStatus = "bad" }
                        elseif ($got -eq $total) { $script:connectivityStatus = "good" }
                        else { $script:connectivityStatus = "partial" }
                    } else {
                        $script:connectivityStatus = "unknown"
                    }
                }
            }

            if ($status -eq "running") {
                $script:notifyIcon.Icon = $script:iconRed
                $script:itemToggle.Text = "Остановить"
                $script:itemHeader.Text = "ZapretRKN - Включен"
                $tip = "ZapretRKN: Включен"
            } else {
                $script:notifyIcon.Icon = $script:iconGrey
                $script:itemToggle.Text = "Запустить"
                $script:itemHeader.Text = "ZapretRKN - Выключен"
                $tip = "ZapretRKN: Выключен"
            }

            if ($script:connectivityStatus -eq "good") { $tip += " | Сеть: OK" }
            elseif ($script:connectivityStatus -eq "partial") { $tip += " | Сеть: Частично" }
            elseif ($script:connectivityStatus -eq "bad") { $tip += " | Сеть: Ошибка" }

            $script:notifyIcon.Text = $tip.Substring(0, [Math]::Min($tip.Length, 63))

            $currentStratRaw = Get-CurrentStrategy
            if (-not $currentStratRaw) { $currentStratRaw = "general" }
            $currentStrat = Normalize-StrategyName $currentStratRaw

            $displayStrat = $currentStrat -replace '\.bat$', ''
            $script:itemStrategy.Text = "Стратегия: $displayStrat"

            foreach ($key in $script:strategyItems.Keys) {
                $script:strategyItems[$key].Checked = ($key -eq $currentStrat)
            }

            $autostart = Get-AutostartCached
            if ($autostart) {
                $script:itemAutostart.Text = "Автозагрузка: вкл"
                $script:itemAutostart.Checked = $true
            } else {
                $script:itemAutostart.Text = "Автозагрузка: выкл"
                $script:itemAutostart.Checked = $false
            }

            $itemAbout.Text = "О программе (движок: $($script:engineVersion))"
        } catch {
            "Update-TrayState error: $($_.Exception.Message)" | Out-File -Append -Encoding UTF8 $logPath
        }
    }

    # --- Event handlers ---
    $script:itemToggle.add_Click({
        $status = Get-ZapretStatus
        if ($status -eq "running") { Stop-Zapret } else { Start-Zapret }
        Update-TrayState
    })

    $script:itemRestart.add_Click({
        Stop-Zapret
        Start-Sleep -Milliseconds 500
        Start-Zapret
        Update-TrayState
    })

    $script:itemUserList.add_Click({ Show-UserListsEditor })

    $script:itemAutostart.add_Click({
        if (-not $script:isAdmin) {
            $script:notifyIcon.BalloonTipTitle = "ZapretRKN"
            $script:notifyIcon.BalloonTipText  = "Изменение автозагрузки требует прав администратора."
            $script:notifyIcon.BalloonTipIcon  = [System.Windows.Forms.ToolTipIcon]::Warning
            $script:notifyIcon.ShowBalloonTip(4000)
            return
        }
        if (Get-AutostartCached) {
            powershell -NoProfile -Command "Unregister-ScheduledTask -TaskName 'ZapretRKN' -Confirm:`$false -ErrorAction SilentlyContinue"
            $script:autostartCached = $false
        } else {
            $ok = Register-AutostartTask
            $script:autostartCached = $ok
            if (-not $ok) {
                $script:notifyIcon.BalloonTipTitle = "ZapretRKN"
                $script:notifyIcon.BalloonTipText  = "Не удалось зарегистрировать задачу автозагрузки."
                $script:notifyIcon.BalloonTipIcon  = [System.Windows.Forms.ToolTipIcon]::Error
                $script:notifyIcon.ShowBalloonTip(4000)
            }
        }
        $script:autostartLastCheck = [DateTime]::MinValue
        Update-TrayState
    })

    $script:itemService.add_Click({
        if ($script:isAdmin) {
            Start-Process -FilePath "cmd.exe" -ArgumentList "/c", "`"$script:serviceBat`""
        } else {
            Start-Process -FilePath "cmd.exe" -ArgumentList "/c", "`"$script:serviceBat`"" -Verb RunAs
        }
    })

    $script:itemFolder.add_Click({ explorer.exe $script:projectRoot })
    $itemLogs.add_Click({ if (Test-Path $logPath) { Start-Process notepad.exe $logPath } })
    $itemCheckUpd.add_Click({ Start-Process $script:releaseUrl })
    $itemAbout.add_Click({
        [System.Windows.Forms.MessageBox]::Show(
            "ZapretRKN Manager v$($script:appVersion)`n`nТрей-меню для управления обходом DPI.`nДвижок: $($script:engineVersion)`n`nGitHub: $($script:releaseUrl)",
            "О программе",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
    })

    $itemExit.add_Click({
        $script:notifyIcon.Visible = $false
        [System.Windows.Forms.Application]::Exit()
    })

    $script:notifyIcon.add_MouseDoubleClick({ $script:itemToggle.PerformClick() })

    # --- Timer ---
    $script:timer = New-Object System.Windows.Forms.Timer
    $script:timer.Interval = 3000
    $script:timer.add_Tick({ Update-TrayState })
    $script:timer.Start()

    Update-TrayState
    Hide-WinwsWindow

    Start-UpdateCheck
    Start-ConnectivityCheck

    $script:checkTimer = New-Object System.Windows.Forms.Timer
    $script:checkTimer.Interval = 60000
    $script:checkTimer.add_Tick({
        Start-ConnectivityCheck
        if (Test-Path $script:updateFile) {
            $raw = ""
            try { $raw = (Get-Content $script:updateFile -Raw -ErrorAction Stop).Trim() } catch { }
            if ($raw -match '^([\d\.]+)\|([\d\.]+)$') {
                $remote = $matches[1]
                if ($remote -ne $script:notifiedVersion) {
                    $script:notifiedVersion = $remote
                    $script:balloonOpensRelease = $true
                    $script:notifyIcon.BalloonTipTitle = "Доступна новая версия ZapretRKN"
                    $script:notifyIcon.BalloonTipText = "Версия $remote уже доступна. Нажмите здесь, чтобы открыть страницу загрузки."
                    $script:notifyIcon.BalloonTipIcon = [System.Windows.Forms.ToolTipIcon]::Info
                    $script:notifyIcon.ShowBalloonTip(10000)
                }
            }
        }
        Update-EngineVersion
    })
    $script:checkTimer.Start()

    $script:notifyIcon.add_BalloonTipClicked({
        if ($script:balloonOpensRelease) {
            $script:balloonOpensRelease = $false
            Start-Process $script:releaseUrl
        }
    })

    [System.Windows.Forms.Application]::Run()
} catch {
    $_ | Out-File -Append -Encoding UTF8 $logPath
}

