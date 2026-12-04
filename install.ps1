<#
.SYNOPSIS
  Installa (o rimuove) Inzoop: UE4SS + la mod co-op sperimentale per inZOI (Steam).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1
  powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall
  powershell -ExecutionPolicy Bypass -File .\install.ps1 -GameDir "D:\SteamLibrary\steamapps\common\inZOI"
#>
param(
    [string]$GameDir = "",
    [switch]$Uninstall
)
$ErrorActionPreference = 'Stop'

# UE4SS pinned release (official GitHub, checked by SHA-256)
$Ue4ssUrl  = 'https://github.com/UE4SS-RE/RE-UE4SS/releases/download/v4.0.0/UE4SS_v4.0.0.zip'
$Ue4ssHash = '251AD0D1381A241750E036F5918CBF2B5D7EC58EBC608CB2DD09D459D0C81E45'
$ModName   = 'InZoiCoopProbe'
$Here      = Split-Path -Parent $MyInvocation.MyCommand.Path

function Find-InZoi {
    $candidates = @()
    $steam = $null
    try { $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath } catch {}
    if ($steam) {
        $steam = $steam -replace '/', '\'
        $candidates += $steam
        $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
        if (Test-Path $vdf) {
            foreach ($m in (Select-String -Path $vdf -Pattern '"path"\s+"([^"]+)"')) {
                $candidates += ($m.Matches[0].Groups[1].Value -replace '\\\\', '\')
            }
        }
    }
    foreach ($lib in ($candidates | Select-Object -Unique)) {
        $g = Join-Path $lib 'steamapps\common\inZOI'
        if (Test-Path (Join-Path $g 'BlueClient\Binaries\Win64\inZOI-Win64-Shipping.exe')) { return $g }
    }
    return $null
}

if (-not $GameDir) { $GameDir = Find-InZoi }
if (-not $GameDir -or -not (Test-Path (Join-Path $GameDir 'BlueClient\Binaries\Win64\inZOI-Win64-Shipping.exe'))) {
    Write-Host "inZOI non trovato. Rilancia con -GameDir ""<cartella di inZOI>""" -ForegroundColor Red
    exit 1
}
$Win64 = Join-Path $GameDir 'BlueClient\Binaries\Win64'
Write-Host "inZOI: $GameDir"

if (Get-Process -Name 'inZOI-Win64-Shipping' -ErrorAction SilentlyContinue) {
    Write-Host "Chiudi inZOI prima di continuare." -ForegroundColor Red
    exit 1
}

if ($Uninstall) {
    foreach ($p in @((Join-Path $Win64 'dwmapi.dll'), (Join-Path $Win64 'ue4ss'))) {
        if (Test-Path $p) { Remove-Item -LiteralPath $p -Recurse -Force; Write-Host "Rimosso $p" }
    }
    Write-Host "Disinstallazione completata. Il gioco e' tornato originale." -ForegroundColor Green
    exit 0
}

# 1) backup dei salvataggi
$saves = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'inZOI'
if (Test-Path $saves) {
    $bk = Join-Path $Here ("backup\saves_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
    New-Item -ItemType Directory -Force (Split-Path $bk) | Out-Null
    Copy-Item $saves $bk -Recurse
    Write-Host "Backup salvataggi: $bk"
}

# 2) UE4SS
if (-not (Test-Path (Join-Path $Win64 'ue4ss\UE4SS.dll'))) {
    $tmp = Join-Path $env:TEMP ("inzoop_" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force $tmp | Out-Null
    $zip = Join-Path $tmp 'ue4ss.zip'
    Write-Host "Scarico UE4SS v4.0.0..."
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $Ue4ssUrl -OutFile $zip -UseBasicParsing
    $h = (Get-FileHash $zip -Algorithm SHA256).Hash
    if ($h -ne $Ue4ssHash) { Remove-Item $tmp -Recurse -Force; throw "Hash UE4SS non valido ($h). Interrotto." }
    Expand-Archive $zip (Join-Path $tmp 'x') -Force
    Copy-Item (Join-Path $tmp 'x\dwmapi.dll') $Win64 -Force
    Copy-Item (Join-Path $tmp 'x\ue4ss') $Win64 -Recurse -Force
    Remove-Item $tmp -Recurse -Force
    Write-Host "UE4SS installato."
} else {
    Write-Host "UE4SS gia' presente."
}

# 3) impostazioni UE4SS: console + hot reload (Ctrl+R)
$ini = Join-Path $Win64 'ue4ss\UE4SS-settings.ini'
$c = Get-Content $ini
$c = $c -replace '^EnableHotReloadSystem = 0', 'EnableHotReloadSystem = 1' -replace '^ConsoleEnabled = 0', 'ConsoleEnabled = 1'
Set-Content $ini $c -Encoding UTF8

# 4) mod
$dst = Join-Path $Win64 "ue4ss\Mods\$ModName"
New-Item -ItemType Directory -Force $dst | Out-Null
Copy-Item (Join-Path $Here "mod\$ModName\*") $dst -Recurse -Force
$mods = Join-Path $Win64 'ue4ss\Mods\mods.txt'
$lines = @(Get-Content $mods)
if (-not ($lines -match "^$ModName\s*:")) {
    $i = [array]::IndexOf($lines, ($lines | Where-Object { $_ -match '^BPModLoaderMod\s*:' } | Select-Object -First 1))
    if ($i -lt 0) { $lines = @("$ModName : 1") + $lines }
    else { $lines = $lines[0..$i] + "$ModName : 1" + $lines[($i + 1)..($lines.Length - 1)] }
    Set-Content $mods $lines -Encoding UTF8
}
Write-Host "Mod $ModName installata." -ForegroundColor Green
Write-Host "Avvia inZOI da Steam. Il log e' in: $Win64\ue4ss\UE4SS.log"
