<#
.SYNOPSIS
  Exportiert die CurseForge-Instanz in die Pack-Quelle des Repos (pack/).

.DESCRIPTION
  Liest minecraftinstance.json und die Mod-Jars der Instanz und schreibt:
    pack/mods.json                 Modliste (CurseForge projectID/fileID, side, modIds, Abhaengigkeiten)
    pack/overrides/common/config   Configs fuer Client und Server
    pack/overrides/common/defaultconfigs  Vorlagen fuer Welt-Configs (world/serverconfig)
    pack/overrides/client/config   Client-Configs (*-client.*)
    pack/overrides/client/options.txt  nur mit -Keybinds: Tastenbelegung (key_*-Zeilen) aus der Instanz
  Profil-Update.cmd/.ps1 in pack/overrides/client bleiben unberuehrt (von Hand gepflegt).

  Angewendet werden pack/remove.json (Mods raus), pack/add.json (Mods dazu) und
  pack/sides.json (Mods nur fuer Client oder nur fuer Server). Deaktivierte Mods
  (*.disabled) werden nie exportiert.

  Danach: python scripts/build_pack.py --check

.EXAMPLE
  ./scripts/export-pack.ps1
  ./scripts/export-pack.ps1 -Instance "C:\Users\me\curseforge\minecraft\Instances\Mein Pack" -Keybinds
#>
[CmdletBinding()]
param(
  [string]$Instance = (Join-Path $env:USERPROFILE "curseforge\minecraft\Instances\Create'a Colony (modified)"),
  [switch]$Keybinds
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$repo = Split-Path -Parent $PSScriptRoot
$pack = Join-Path $repo 'pack'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Read-Json([string]$path) { [IO.File]::ReadAllText($path, $utf8) | ConvertFrom-Json }
function Write-Text([string]$path, [string]$text) {
  New-Item -ItemType Directory -Force (Split-Path -Parent $path) | Out-Null
  [IO.File]::WriteAllText($path, $text.Replace("`r`n", "`n"), $utf8)
}

if (-not (Test-Path -LiteralPath (Join-Path $Instance 'minecraftinstance.json'))) { throw "Keine CurseForge-Instanz gefunden: $Instance" }
$inst    = Read-Json (Join-Path $Instance 'minecraftinstance.json')
# Windows PowerShell 5.1 gibt JSON-Arrays als ein Objekt zurueck -> mit ForEach-Object ausrollen
$remove  = @(Read-Json (Join-Path $pack 'remove.json') | ForEach-Object { $_ })
$add     = @(Read-Json (Join-Path $pack 'add.json')    | ForEach-Object { $_ })
$sides   = @(Read-Json (Join-Path $pack 'sides.json')  | ForEach-Object { $_ })
$packCfg = Read-Json (Join-Path $pack 'pack.json')

if ($inst.gameVersion -ne $packCfg.minecraft) { throw "Instanz hat Minecraft $($inst.gameVersion), pack.json erwartet $($packCfg.minecraft)" }
if ($inst.baseModLoader.name -ne $packCfg.loader) { Write-Warning "Instanz-Loader $($inst.baseModLoader.name) <> pack.json $($packCfg.loader) - pack.json anpassen?" }

$removeIds = @{}; foreach ($r in $remove) { $removeIds[[int]$r.projectID] = $r.name }
$sideOf = @{};    foreach ($s in $sides)  { $sideOf[[int]$s.projectID] = $s.side }

# ---------- Jar-Metadaten (neoforge.mods.toml, auch verschachtelte Jars) ----------
function Read-Toml([string]$t, [string]$jarVersion) {
  $ids = @(); $deps = @(); $clientHint = $false; $versions = @{}
  foreach ($b in [regex]::Matches($t, '(?s)\[\[mods\]\](.*?)(?=\n\s*\[|\z)')) {
    $id = [regex]::Match($b.Groups[1].Value, 'modId\s*=\s*"([^"]+)"').Groups[1].Value
    if ($id) {
      $ids += $id
      $v = [regex]::Match($b.Groups[1].Value, '(?m)^\s*version\s*=\s*"([^"]+)"').Groups[1].Value
      if ($v -like '*${file.jarVersion}*') { $v = $jarVersion }
      if ($v -and $v -notmatch '\$\{') { $versions[$id] = $v }
    }
    if ($b.Groups[1].Value -match 'clientSideOnly\s*=\s*"?true') { $clientHint = $true }
  }
  if ($t -match 'displayTest\s*=\s*"IGNORE_ALL_VERSION"') { $clientHint = $true }
  foreach ($b in [regex]::Matches($t, '(?s)\[\[dependencies\.([^\]]+)\]\](.*?)(?=\n\s*\[|\z)')) {
    $v = $b.Groups[2].Value
    $type = [regex]::Match($v, '(?i)\btype\s*=\s*"([^"]+)"').Groups[1].Value.ToLower()
    if (-not $type) { $type = if ([regex]::Match($v, 'mandatory\s*=\s*(\w+)').Groups[1].Value -eq 'true') { 'required' } else { 'optional' } }
    if ($type -notin 'required', 'incompatible', 'discouraged') { continue }
    $side = [regex]::Match($v, 'side\s*=\s*"([^"]+)"').Groups[1].Value.ToUpper()
    if (-not $side) { $side = 'BOTH' }
    $deps += [ordered]@{
      modId = [regex]::Match($v, 'modId\s*=\s*"([^"]+)"').Groups[1].Value
      type  = $type
      side  = $side
      range = [regex]::Match($v, 'versionRange\s*=\s*"([^"]*)"').Groups[1].Value
    }
  }
  return @{ ids = $ids; deps = $deps; clientHint = $clientHint; versions = $versions }
}

function Scan-Zip($zip, [int]$depth) {
  $res = @{ ids = @(); deps = @(); clientHint = $false; fabricOnly = $false; versions = @{} }
  $hasToml = $false
  $jarVersion = ''
  $mf = $zip.Entries | Where-Object FullName -eq 'META-INF/MANIFEST.MF' | Select-Object -First 1
  if ($mf) { $jarVersion = [regex]::Match((New-Object IO.StreamReader($mf.Open())).ReadToEnd(), '(?m)^Implementation-Version:\s*(\S+)').Groups[1].Value }
  foreach ($e in $zip.Entries) {
    if ($e.FullName -in 'META-INF/neoforge.mods.toml', 'META-INF/mods.toml') {
      $hasToml = $true
      $r = Read-Toml ((New-Object IO.StreamReader($e.Open())).ReadToEnd()) $jarVersion
      $res.ids += $r.ids; $res.deps += $r.deps
      foreach ($k in $r.versions.Keys) { $res.versions[$k] = $r.versions[$k] }
      if ($depth -eq 0 -and $r.clientHint) { $res.clientHint = $true }
    }
    elseif ($depth -lt 2 -and $e.FullName -like 'META-INF/*' -and $e.FullName -like '*.jar') {
      $ms = New-Object IO.MemoryStream; $s = $e.Open(); $s.CopyTo($ms); $s.Dispose(); $ms.Position = 0
      $inner = New-Object IO.Compression.ZipArchive($ms)
      try {
        $r = Scan-Zip $inner ($depth + 1); $res.ids += $r.ids; $res.deps += $r.deps
        foreach ($k in $r.versions.Keys) { if (-not $res.versions.ContainsKey($k)) { $res.versions[$k] = $r.versions[$k] } }
      } finally { $inner.Dispose() }
    }
  }
  if (-not $hasToml -and $depth -eq 0 -and ($zip.Entries | Where-Object FullName -eq 'fabric.mod.json')) { $res.fabricOnly = $true }
  return $res
}

# ---------- Modliste ----------
$mods = New-Object System.Collections.ArrayList
$skipped = @()
foreach ($a in $inst.installedAddons) {
  $f = $a.installedFile; $pid_ = [int]$a.addonID; $name = $a.name -replace '[^\u0020-\u007E\u00C0-\u017F]', '' -replace '\s+$', ''
  $jar = Join-Path $Instance "mods\$($f.fileName)"
  $kind = if ($f.fileName -like '*.jar') { 'mod' }
          elseif (Test-Path -LiteralPath (Join-Path $Instance "shaderpacks\$($f.fileName)")) { 'shaderpack' }
          else { 'resourcepack' }
  if ($kind -eq 'mod' -and -not (Test-Path -LiteralPath $jar)) {
    if (Test-Path -LiteralPath "$jar.disabled") { $skipped += "$name (deaktiviert)" } else { $skipped += "$name (Jar fehlt)" }
    continue
  }
  if ($removeIds.ContainsKey($pid_)) { $skipped += "$name (remove.json)"; continue }

  $side = if ($sideOf.ContainsKey($pid_)) { $sideOf[$pid_] } elseif ($kind -ne 'mod') { 'client' } else { 'both' }
  $entry = [ordered]@{ name = $name; projectID = $pid_; fileID = [int]$f.id; fileName = $f.fileName; kind = $kind; side = $side }
  if ($kind -eq 'mod') {
    $z = [IO.Compression.ZipFile]::OpenRead($jar)
    try { $meta = Scan-Zip $z 0 } finally { $z.Dispose() }
    if ($meta.fabricOnly) { Write-Warning "$name ist ein reiner Fabric-Mod - ohne Sinytra Connector laeuft er nicht." }
    $entry.modIds = @($meta.ids | Sort-Object -Unique)
    $mv = [ordered]@{}; foreach ($k in ($meta.versions.Keys | Sort-Object)) { $mv[$k] = $meta.versions[$k] }
    $entry.modVersions = $mv
    $entry.dependencies = @($meta.deps | Where-Object { $_.modId -and $entry.modIds -notcontains $_.modId } |
      Sort-Object { "$($_.type)|$($_.modId)|$($_.side)" } -Unique)
    if ($meta.clientHint -and $side -eq 'both') { $entry.clientOnlyHint = $true }
  }
  [void]$mods.Add($entry)
}
foreach ($a in $add) {
  if ($mods | Where-Object { $_.projectID -eq [int]$a.projectID }) { Write-Warning "$($a.name) ist schon in der Instanz - add.json-Eintrag wird ignoriert"; continue }
  [void]$mods.Add([ordered]@{ name = $a.name; projectID = [int]$a.projectID; fileID = [int]$a.fileID; fileName = $a.fileName; kind = 'mod'; side = $a.side; modIds = @($a.modIds); modVersions = $a.modVersions; dependencies = @(); source = 'add.json' })
}
$sorted = @($mods | Sort-Object { $_.name.ToLower() })
$out = [ordered]@{ minecraft = $inst.gameVersion; loader = $inst.baseModLoader.name; mods = $sorted }
Write-Text (Join-Path $pack 'mods.json') ($out | ConvertTo-Json -Depth 8)

# ---------- Configs ----------
# config/ und defaultconfigs/ (Vorlagen fuer Welt-Configs in world/serverconfig, z. B. Open Parties and Claims;
# NeoForge kopiert sie nur, wenn die Datei in der Welt noch fehlt)
foreach ($d in 'overrides\common\config', 'overrides\client\config', 'overrides\common\defaultconfigs', 'overrides\client\defaultconfigs') {
  $p = Join-Path $pack $d; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force }
}
$n = @{ common = 0; client = 0 }
foreach ($sub in 'config', 'defaultconfigs') {
  $cfgRoot = Join-Path $Instance $sub
  if (-not (Test-Path -LiteralPath $cfgRoot)) { continue }
  foreach ($file in Get-ChildItem -LiteralPath $cfgRoot -Recurse -File) {
    if ($file.Name -match '\.bak$|\.bak\d*$|\.log$|\.tmp$') { continue }
    $rel = $file.FullName.Substring($cfgRoot.Length + 1)
    $bucket = if ($file.Name -match '(^|[-_])client([-_.]|$)' -or $rel -match '(^|\\)client\\') { 'client' } else { 'common' }
    $dest = Join-Path $pack "overrides\$bucket\$sub\$rel"
    New-Item -ItemType Directory -Force (Split-Path -Parent $dest) | Out-Null
    Copy-Item -LiteralPath $file.FullName -Destination $dest
    $n[$bucket]++
  }
}

if ($Keybinds) {
  $opt = Join-Path $Instance 'options.txt'
  if (-not (Test-Path -LiteralPath $opt)) { throw "options.txt fehlt - Instanz einmal starten und Tasten belegen." }
  $lines = Get-Content -LiteralPath $opt
  $version = $lines | Where-Object { $_ -like 'version:*' } | Select-Object -First 1
  $map = (Read-Json (Join-Path $pack 'keybinds.json')).overrides
  $changed = 0; $seen = @{}
  $keys = foreach ($l in ($lines | Where-Object { $_ -like 'key_*' })) {
    $name = ($l -split ':', 2)[0].Substring(4)
    $seen[$name] = $true
    $o = $map.PSObject.Properties[$name]
    if ($o) { $changed++; "key_${name}:$($o.Value.key)" } else { $l }
  }
  # Tasten von Mods, die nur ueber add.json ins Pack kommen, stehen nicht in der options.txt der Instanz.
  # Eintraege mit "addJson": true werden deshalb angehaengt.
  foreach ($p in $map.PSObject.Properties) {
    if ($seen.ContainsKey($p.Name)) { continue }
    if ($p.Value.addJson) { $changed++; $keys = @($keys) + "key_$($p.Name):$($p.Value.key)" }
    else { Write-Warning "keybinds.json: '$($p.Name)' gibt es in der Instanz nicht" }
  }
  # Nur version + Tasten: alle anderen Einstellungen (Grafik, Sprache, ...) setzt Minecraft auf Standard bzw. waehlt jeder selbst
  Write-Text (Join-Path $pack 'overrides\client\options.txt') (((@($version) + $keys) -join "`n") + "`n")
  Write-Host "Tastenbelegung uebernommen: $($keys.Count) Eintraege, davon $changed angepasst (keybinds.json)"
}

$c = @($sorted | Where-Object side -eq 'client').Count
$s = @($sorted | Where-Object side -eq 'server').Count
$b = @($sorted | Where-Object side -eq 'both').Count
Write-Host ("Exportiert: {0} Eintraege (both {1}, client {2}, server {3}); Configs common {4}, client {5}" -f $sorted.Count, $b, $c, $s, $n.common, $n.client)
Write-Host "Nicht exportiert:"; $skipped | Sort-Object | ForEach-Object { Write-Host "  - $_" }
$hints = $sorted | Where-Object { $_.clientOnlyHint }
if ($hints) { Write-Host "Hinweis: Diese Mods melden sich als reine Client-Mods, stehen aber auf 'both' (ggf. in sides.json eintragen):"; $hints | ForEach-Object { Write-Host "  - $($_.name) ($($_.projectID))" } }
Write-Host "Weiter mit: python scripts/build_pack.py --check"
