# Copies ColumnCheck to %LOCALAPPDATA%\Programs\ColumnCheck, adds shortcuts that open it in an
# Edge (or Chrome) app window, adds an "Apps & features" entry, then opens it.
# Saved work and the licence stay in %APPDATA%\ColumnCheck and are never touched.
$ErrorActionPreference = 'Stop'
$Src  = Split-Path -Parent $MyInvocation.MyCommand.Path
$Dest = Join-Path $env:LOCALAPPDATA 'Programs\ColumnCheck'
$Data = Join-Path $env:APPDATA 'ColumnCheck'
$ver  = (Get-Content (Join-Path $Src 'app\version.txt') -Raw).Trim()
try {
    Write-Host "  Installing ColumnCheck V$ver to $Dest"
    New-Item -ItemType Directory -Force -Path $Dest, $Data | Out-Null
    # files from older versions that are no longer used (ColumnCheck.exe was flagged by antivirus)
    foreach ($old in 'ColumnCheck.exe', 'launcher.ps1', 'config.json') { Remove-Item (Join-Path $Dest $old) -Force -ErrorAction SilentlyContinue }
    Get-ChildItem $Src -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($Src.Length + 1); $dst = Join-Path $Dest $rel
        New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
        Copy-Item $_.FullName $dst -Force
    }
    Get-ChildItem $Dest -Recurse -File | Unblock-File -ErrorAction SilentlyContinue

    # Machine ID (for PC-locked licences) and any licence key saved by an older version
    try { $g = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Cryptography' -Name MachineGuid).MachineGuid } catch { $g = $env:COMPUTERNAME }
    $h = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($g.ToUpper()))
    $mid = ([BitConverter]::ToString($h) -replace '-', '').Substring(0, 12)
    $oldKey = ''; $kf = Join-Path $Data 'licence.key'
    if (Test-Path $kf) { $oldKey = ((Get-Content $kf -Raw) -replace '[^A-Za-z0-9_\-\.]', '') }
    Set-Content -Path (Join-Path $Dest 'app\machine.js') -Value "window.CC_MACHINE='$mid';window.CC_SAVED_KEY='$oldKey';" -Encoding ASCII

    # Shortcut target: Edge or Chrome in app mode, with its own profile so saved work survives updates
    $html = Join-Path $Dest 'app\ColumnCheck.html'
    $ico  = Join-Path $Dest 'app\ColumnCheck.ico'
    $url  = 'file:///' + ($html -replace '\\', '/')
    $br = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe", "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe",
            "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") |
          Where-Object { Test-Path $_ } | Select-Object -First 1
    $brArgs = "--app=`"$url`" --user-data-dir=`"$(Join-Path $Data 'browser')`" --no-first-run --no-default-browser-check --window-size=1500,950"

    $sh = New-Object -ComObject WScript.Shell
    $startMenu = Join-Path ([Environment]::GetFolderPath('Programs')) 'ColumnCheck'
    New-Item -ItemType Directory -Force -Path $startMenu | Out-Null
    foreach ($lnk in @((Join-Path ([Environment]::GetFolderPath('Desktop')) 'ColumnCheck.lnk'), (Join-Path $startMenu 'ColumnCheck.lnk'))) {
        $s = $sh.CreateShortcut($lnk)
        if ($br) { $s.TargetPath = $br; $s.Arguments = $brArgs } else { $s.TargetPath = $html }
        $s.WorkingDirectory = $Dest; $s.IconLocation = "$ico,0"; $s.Description = 'RC column design to AS 3600'; $s.Save()
    }
    $u = $sh.CreateShortcut((Join-Path $startMenu 'Uninstall ColumnCheck.lnk'))
    $u.TargetPath = Join-Path $Dest 'Uninstall_ColumnCheck.bat'; $u.Save()

    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ColumnCheck'
    New-Item -Path $key -Force | Out-Null
    $vals = @{ DisplayName = 'ColumnCheck'; DisplayVersion = "V$ver"; Publisher = 'ColumnCheck'; DisplayIcon = $ico
               InstallLocation = $Dest; UninstallString = "`"$(Join-Path $Dest 'Uninstall_ColumnCheck.bat')`""; NoModify = 1; NoRepair = 1 }
    foreach ($k in $vals.Keys) { New-ItemProperty -Path $key -Name $k -Value $vals[$k] -Force | Out-Null }
    Start-Process "$env:SystemRoot\System32\ie4uinit.exe" -ArgumentList '-show' -ErrorAction SilentlyContinue   # refresh icon cache

    Write-Host "  Done. Shortcuts added to the Desktop and Start Menu."
    if ($br) { Start-Process -FilePath $br -ArgumentList $brArgs } else { Start-Process $html }
} catch {
    Write-Host "  Install failed: $($_.Exception.Message)" -ForegroundColor Red
    Read-Host '  Press Enter to close'
    exit 1
}
