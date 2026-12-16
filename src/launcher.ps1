# ColumnCheck launcher: licence check -> update check -> open app window
# Runs hidden from ColumnCheck.exe (or the Start Menu / Desktop shortcut).
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$Here    = Split-Path -Parent $MyInvocation.MyCommand.Path
$AppHtml = Join-Path $Here 'app\ColumnCheck.html'
$VerFile = Join-Path $Here 'app\version.txt'
$PubKey  = Join-Path $Here 'app\licence_public.xml'
$Data    = Join-Path $env:APPDATA 'ColumnCheck'
$LicFile = Join-Path $Data 'licence.key'
$LogFile = Join-Path $Data 'launcher.log'
New-Item -ItemType Directory -Force -Path $Data | Out-Null
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

function Log($m) { try { Add-Content -Path $LogFile -Value ("{0:yyyy-MM-dd HH:mm:ss}  {1}" -f (Get-Date), $m) } catch {} }
function Msg($text, $title, $buttons = 'OK', $icon = 'Information') {
    $owner = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }
    $r = [System.Windows.Forms.MessageBox]::Show($owner, $text, $title, $buttons, $icon)
    $owner.Dispose(); return $r
}
function VerNum($v) {   # "V1.261216" or "1.261216.2" -> comparable [version]
    $v = ($v -replace '^[vV]', '').Trim()
    $p = @($v.Split('.') | Where-Object { $_ -ne '' } | ForEach-Object { [int]$_ })
    while ($p.Count -lt 3) { $p += 0 }
    return New-Object Version($p[0], $p[1], $p[2])
}
$Local = (Get-Content $VerFile -Raw).Trim()
$cfg = Get-Content (Join-Path $Here 'config.json') -Raw | ConvertFrom-Json

# ---------------------------------------------------------------- licence
function MachineId {
    try { $g = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Cryptography' -Name MachineGuid).MachineGuid } catch { $g = $env:COMPUTERNAME }
    $h = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($g.ToUpper()))
    return (([BitConverter]::ToString($h) -replace '-', '').Substring(0, 12))
}
function CheckKey($key) {   # returns licence object, or $null with $script:LicErr set
    try {
        $parts = $key.Trim() -split '\.'
        if ($parts.Count -ne 2) { throw 'not a ColumnCheck key' }
        $b = { param($s) $s = $s.Replace('-', '+').Replace('_', '/'); while ($s.Length % 4) { $s += '=' }; [Convert]::FromBase64String($s) }
        $payload = & $b $parts[0]; $sig = & $b $parts[1]
        $x = [xml](Get-Content $PubKey -Raw)
        $p = New-Object Security.Cryptography.RSAParameters
        $p.Modulus = [Convert]::FromBase64String($x.RSAKeyValue.Modulus); $p.Exponent = [Convert]::FromBase64String($x.RSAKeyValue.Exponent)
        $rsa = [Security.Cryptography.RSA]::Create(); $rsa.ImportParameters($p)
        $ok = $rsa.VerifyData($payload, $sig, [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
        if (-not $ok) { throw 'signature is not valid' }
        $lic = [Text.Encoding]::UTF8.GetString($payload) | ConvertFrom-Json
        if ($lic.product -ne 'ColumnCheck') { throw 'key is for another product' }
        if ([datetime]::ParseExact($lic.expires, 'yyyy-MM-dd', $null).AddDays(1) -lt (Get-Date)) { throw "licence expired on $($lic.expires)" }
        if ($lic.machine -and $lic.machine -ne (MachineId)) { throw 'licence is locked to another computer' }
        return $lic
    } catch { $script:LicErr = $_.Exception.Message; return $null }
}
function AskKey($why) {
    $f = New-Object System.Windows.Forms.Form -Property @{ Text = 'ColumnCheck – licence'; Width = 560; Height = 300; StartPosition = 'CenterScreen'; TopMost = $true; FormBorderStyle = 'FixedDialog'; MaximizeBox = $false; MinimizeBox = $false }
    $l = New-Object System.Windows.Forms.Label -Property @{ Left = 12; Top = 12; Width = 520; Height = 70; Text = "$why`r`n`r`nPaste your licence key below. To request one, send this Machine ID to the app owner: $(MachineId)" }
    $t = New-Object System.Windows.Forms.TextBox -Property @{ Left = 12; Top = 90; Width = 520; Height = 110; Multiline = $true; ScrollBars = 'Vertical' }
    $c = New-Object System.Windows.Forms.Button -Property @{ Text = 'Copy Machine ID'; Left = 12; Top = 215; Width = 130 }
    $c.Add_Click({ [System.Windows.Forms.Clipboard]::SetText((MachineId)) })
    $ok = New-Object System.Windows.Forms.Button -Property @{ Text = 'Activate'; Left = 352; Top = 215; Width = 85; DialogResult = 'OK' }
    $no = New-Object System.Windows.Forms.Button -Property @{ Text = 'Cancel'; Left = 447; Top = 215; Width = 85; DialogResult = 'Cancel' }
    $f.Controls.AddRange(@($l, $t, $c, $ok, $no)); $f.AcceptButton = $ok; $f.CancelButton = $no
    $r = $f.ShowDialog(); $k = $t.Text; $f.Dispose()
    if ($r -eq 'OK') { return $k } else { return $null }
}

$lic = $null
if (Test-Path $LicFile) { $lic = CheckKey (Get-Content $LicFile -Raw) }
$why = if (Test-Path $LicFile) { "Your licence could not be used: $LicErr." } else { 'ColumnCheck needs a licence key.' }
while (-not $lic) {
    $k = AskKey $why
    if ($null -eq $k) { exit 1 }
    $lic = CheckKey $k
    if ($lic) { Set-Content -Path $LicFile -Value $k.Trim() -NoNewline } else { $why = "That key was not accepted: $LicErr." }
}
$daysLeft = ([datetime]::ParseExact($lic.expires, 'yyyy-MM-dd', $null) - (Get-Date).Date).Days
if ($daysLeft -le 30) { Msg "Your ColumnCheck licence (licensed to $($lic.name)) expires on $($lic.expires), in $daysLeft day(s). Ask the app owner for a new key." 'ColumnCheck – licence' | Out-Null }
Log "start V$Local, licensed to $($lic.name) until $($lic.expires)"

# ---------------------------------------------------------------- update check
if ($cfg.updateBase -and $cfg.updateBase -notmatch '<') {
    try {
        $wc = New-Object Net.WebClient; $wc.Encoding = [Text.Encoding]::UTF8
        if ($wc.Proxy) { $wc.Proxy.Credentials = [Net.CredentialCache]::DefaultNetworkCredentials }   # company proxy
        $info = $wc.DownloadString("$($cfg.updateBase)/version.json?t=" + [DateTime]::Now.Ticks) | ConvertFrom-Json
        if ((VerNum $info.version) -gt (VerNum $Local)) {
            $notes = "$($info.notes)".Trim(); if ($notes.Length -gt 900) { $notes = $notes.Substring(0, 900) + ' …' }
            $q = "A new version of ColumnCheck is available.`r`n`r`n   Installed:  V$Local`r`n   New:          V$($info.version)  ($($info.date))`r`n`r`nWhat's new:`r`n$notes`r`n`r`nUpdate now? (Choose No to open the current version.)"
            if ((Msg $q 'ColumnCheck – update available' 'YesNo' 'Question') -eq 'Yes') {
                $tmp = Join-Path $env:TEMP ("ColumnCheck_upd_" + [guid]::NewGuid().ToString('N'))
                New-Item -ItemType Directory -Path $tmp | Out-Null
                $zip = Join-Path $tmp 'ColumnCheck.zip'
                $wc.DownloadFile("$($cfg.updateBase)/ColumnCheck.zip", $zip)
                $sha = (Get-FileHash $zip -Algorithm SHA256).Hash
                if ($sha -ne "$($info.zip_sha256)".ToUpper()) { throw 'downloaded file failed its SHA-256 check' }
                Expand-Archive -Path $zip -DestinationPath (Join-Path $tmp 'x') -Force
                $src = Join-Path $tmp 'x\ColumnCheck'
                $bak = Join-Path $Data "backup\V$Local"
                New-Item -ItemType Directory -Force -Path $bak | Out-Null
                Copy-Item (Join-Path $Here 'app\*') $bak -Recurse -Force
                Get-ChildItem $src -Recurse -File | ForEach-Object {
                    $rel = $_.FullName.Substring($src.Length + 1); $dst = Join-Path $Here $rel
                    New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
                    try { Copy-Item $_.FullName $dst -Force } catch { Log "skipped $rel (in use)" }
                }
                Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
                Log "updated V$Local -> V$($info.version)"
                Msg "ColumnCheck has been updated to V$($info.version).`r`nThe previous version is kept in $bak" 'ColumnCheck – updated' | Out-Null
            }
        }
    } catch { Log "update check skipped: $($_.Exception.Message)" }
}

# ---------------------------------------------------------------- keep shortcut icons current
# Shortcuts made by an older install point at an older icon; point them at app\ColumnCheck.ico
try {
    $ico = Join-Path $Here 'app\ColumnCheck.ico'
    if (Test-Path $ico) {
        $sh = New-Object -ComObject WScript.Shell; $changed = $false
        foreach ($lnk in @((Join-Path ([Environment]::GetFolderPath('Desktop')) 'ColumnCheck.lnk'), (Join-Path ([Environment]::GetFolderPath('Programs')) 'ColumnCheck\ColumnCheck.lnk'))) {
            if (Test-Path $lnk) {
                $s = $sh.CreateShortcut($lnk)
                if ($s.IconLocation -ne "$ico,0") { $s.IconLocation = "$ico,0"; $s.Save(); $changed = $true }
            }
        }
        if ($changed) {
            Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ColumnCheck' -Name DisplayIcon -Value $ico -ErrorAction SilentlyContinue
            Start-Process "$env:SystemRoot\System32\ie4uinit.exe" -ArgumentList '-show' -WindowStyle Hidden -ErrorAction SilentlyContinue   # refresh Windows icon cache
            Log 'shortcut icons updated'
        }
    }
} catch { Log "shortcut icon update skipped: $($_.Exception.Message)" }

# ---------------------------------------------------------------- open app window
$url = 'file:///' + ($AppHtml -replace '\\', '/')
$profileDir = Join-Path $Data 'browser'   # saved inputs/projects (browser storage) live here and survive updates
$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe", "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
$chrome = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
$br = if ($edge) { $edge } else { $chrome }
if ($br) {
    Start-Process -FilePath $br -ArgumentList @("--app=`"$url`"", "--user-data-dir=`"$profileDir`"", '--no-first-run', '--no-default-browser-check', '--window-size=1500,950')
} else {
    Start-Process $AppHtml
}
