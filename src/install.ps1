# Copies ColumnCheck to %LOCALAPPDATA%\Programs\ColumnCheck, adds shortcuts and an
# "Apps & features" entry, then starts the app. Saved data in %APPDATA%\ColumnCheck is never touched.
$ErrorActionPreference = 'Stop'
$Src  = Split-Path -Parent $MyInvocation.MyCommand.Path
$Dest = Join-Path $env:LOCALAPPDATA 'Programs\ColumnCheck'
$ver  = (Get-Content (Join-Path $Src 'app\version.txt') -Raw).Trim()
try {
    Write-Host "  Installing ColumnCheck V$ver to $Dest"
    New-Item -ItemType Directory -Force -Path $Dest | Out-Null
    Get-ChildItem $Src -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($Src.Length + 1); $dst = Join-Path $Dest $rel
        New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
        Copy-Item $_.FullName $dst -Force
    }
    Get-ChildItem $Dest -Recurse -File | Unblock-File -ErrorAction SilentlyContinue

    $sh  = New-Object -ComObject WScript.Shell
    $exe = Join-Path $Dest 'ColumnCheck.exe'
    $startMenu = Join-Path ([Environment]::GetFolderPath('Programs')) 'ColumnCheck'
    New-Item -ItemType Directory -Force -Path $startMenu | Out-Null
    foreach ($lnk in @((Join-Path ([Environment]::GetFolderPath('Desktop')) 'ColumnCheck.lnk'), (Join-Path $startMenu 'ColumnCheck.lnk'))) {
        $s = $sh.CreateShortcut($lnk); $s.TargetPath = $exe; $s.WorkingDirectory = $Dest
        $s.IconLocation = "$(Join-Path $Dest 'app\ColumnCheck.ico'),0"; $s.Description = 'RC column design to AS 3600'; $s.Save()
    }
    $u = $sh.CreateShortcut((Join-Path $startMenu 'Uninstall ColumnCheck.lnk'))
    $u.TargetPath = Join-Path $Dest 'Uninstall_ColumnCheck.bat'; $u.Save()

    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ColumnCheck'
    New-Item -Path $key -Force | Out-Null
    $vals = @{ DisplayName = 'ColumnCheck'; DisplayVersion = "V$ver"; Publisher = 'ColumnCheck'; DisplayIcon = "$(Join-Path $Dest 'app\ColumnCheck.ico')"
               InstallLocation = $Dest; UninstallString = "`"$(Join-Path $Dest 'Uninstall_ColumnCheck.bat')`""; NoModify = 1; NoRepair = 1 }
    foreach ($k in $vals.Keys) { New-ItemProperty -Path $key -Name $k -Value $vals[$k] -Force | Out-Null }

    Write-Host "  Done. Shortcuts added to the Desktop and Start Menu."
    Start-Process $exe -WorkingDirectory $Dest
} catch {
    Write-Host "  Install failed: $($_.Exception.Message)" -ForegroundColor Red
    Read-Host '  Press Enter to close'
    exit 1
}
