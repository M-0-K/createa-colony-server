<#
Profil-Update fuer Create'a Colony (modified).

Liegt im Client-Pack und landet beim Import im Ordner des NEUEN CurseForge-Profils.
Start per Doppelklick auf "Profil-Update.cmd" (im neuen Profil: Profil -> ... -> Open Folder).

Sucht unter den anderen CurseForge-Profilen das zuletzt gespielte mit demselben Pack
und kopiert die eigenen Daten ins neue Profil: Welten, Karten und Wegpunkte, Baupläne,
Screenshots, Serverliste, Einstellungen, selbst hinzugefügte Mods, Ressourcen- und Shaderpacks.
Das alte Profil wird nicht verändert und nicht gelöscht.

Einstellungen (config/, options.txt): Profil-Update-Referenz.json enthält für jede Pack-Version
Prüfsummen der Pack-Configs und die Tastenbelegung. Je Datei bzw. Taste:
  du hast nichts geändert         -> neuer Stand des Packs
  nur du hast geändert            -> deine Fassung
  du und das Pack haben geändert  -> Rückfrage (Vorgabe: Pack), beide Fassungen in Profil-Update-Konflikte

  -Quelle <Ordner>   altes Profil selbst angeben statt automatisch suchen
  -Ja                alle Rückfragen mit der Vorgabe beantworten (für Tests)
#>
[CmdletBinding()]
param(
  [string]$Quelle,
  [switch]$Ja
)

$ErrorActionPreference = 'Stop'
$Ziel = $PSScriptRoot
$PackName = "Create'a Colony (modified)"
$Utf8 = New-Object System.Text.UTF8Encoding $false
$Fehler = New-Object System.Collections.Generic.List[string]
$Latin1 = [Text.Encoding]::GetEncoding(28591)   # Bytes 1:1 als Text
$Sha = [Security.Cryptography.SHA256]::Create()

function Say([string]$Text, [string]$Farbe = 'Gray') { Write-Host $Text -ForegroundColor $Farbe }
function Titel([string]$Text) { Write-Host ''; Write-Host $Text -ForegroundColor Cyan }

function Frage([string]$Text, [bool]$Vorgabe) {
  $hint = if ($Vorgabe) { '[J/n]' } else { '[j/N]' }
  if ($Ja) { Say "$Text $hint -> $(if ($Vorgabe) { 'j' } else { 'n' }) (automatisch)"; return $Vorgabe }
  $a = Read-Host "$Text $hint"
  if ([string]::IsNullOrWhiteSpace($a)) { return $Vorgabe }
  return $a.Trim().ToLower() -in @('j', 'ja', 'y', 'yes')
}

function Ende([int]$Code) {
  try { Stop-Transcript | Out-Null } catch {}
  exit $Code
}

function Lies-Profil([string]$Ordner) {
  $f = Join-Path $Ordner 'minecraftinstance.json'
  if (-not (Test-Path -LiteralPath $f)) { return $null }
  try { return [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8) | ConvertFrom-Json } catch { return $null }
}

# Traegt Profilbild.png (kommt mit dem Pack) als Bild des CurseForge-Profils ein.
# Nur das eine Feld wird ersetzt, der Rest von minecraftinstance.json bleibt Byte fuer Byte.
function Setze-Profilbild([string]$Ordner) {
  $bild = Join-Path $Ordner 'Profilbild.png'
  if (-not (Test-Path -LiteralPath $bild)) { return }
  $f = Join-Path $Ordner 'minecraftinstance.json'
  try {
    $json = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
    $wert = '"profileImagePath":' + (ConvertTo-Json $bild -Compress)
    $re = [regex]'"profileImagePath"\s*:\s*(null|"(?:[^"\\]|\\.)*")'
    if (-not $re.IsMatch($json)) { Say '  Profilbild: Feld profileImagePath nicht gefunden, nicht eingetragen.' 'Yellow'; return }
    $neuJson = $re.Replace($json, [Text.RegularExpressions.MatchEvaluator] { param($m) $wert }, 1)
    if ($neuJson -ne $json) { [IO.File]::WriteAllText($f, $neuJson, $Utf8) }
    Say '  ok      Profilbild eingetragen (erscheint nach einem Neustart von CurseForge)' 'Green'
  } catch {
    Say "  Profilbild nicht eingetragen: $($_.Exception.Message)" 'Yellow'
  }
}

function Als-Datum($v) {
  if ($v -is [datetime]) { return $v }
  if (-not $v) { return [datetime]::MinValue }
  try { return [datetime]::Parse([string]$v, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind) }
  catch { return [datetime]::MinValue }
}

function Vergleiche-Version([string]$a, [string]$b) {
  $va = $null; $vb = $null
  if ([version]::TryParse($a, [ref]$va) -and [version]::TryParse($b, [ref]$vb)) { return $va.CompareTo($vb) }
  return [string]::Compare($a, $b)
}

function Groesse([string]$Pfad) {
  if (-not (Test-Path -LiteralPath $Pfad)) { return 0 }
  $s = (Get-ChildItem -LiteralPath $Pfad -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
  if ($s) { return [long]$s } else { return 0 }
}

function Text-Groesse([long]$Bytes) {
  if ($Bytes -ge 1GB) { return '{0:N1} GB' -f ($Bytes / 1GB) }
  if ($Bytes -ge 1MB) { return '{0:N0} MB' -f ($Bytes / 1MB) }
  return '{0:N0} KB' -f ($Bytes / 1KB)
}

function Kopiere-Ordner([string]$Rel, [string]$Was, [switch]$NurFehlende) {
  $src = Join-Path $AltPfad $Rel
  if (-not (Test-Path -LiteralPath $src -PathType Container)) { return }
  $n = @(Get-ChildItem -LiteralPath $src -Recurse -File -Force -ErrorAction SilentlyContinue).Count
  if ($n -eq 0) { return }
  $rcArgs = @($src, (Join-Path $Ziel $Rel), '/E', '/R:1', '/W:1', '/NP', '/NJH', '/NJS', '/NFL', '/NDL')
  if ($NurFehlende) { $rcArgs += @('/XC', '/XN', '/XO') }   # vorhandene Dateien nicht anfassen
  & robocopy.exe @rcArgs | Out-Null
  if ($LASTEXITCODE -ge 8) {
    $Fehler.Add("$Rel konnte nicht vollständig kopiert werden (robocopy $LASTEXITCODE)")
    Say ("  FEHLER  {0,-30} {1}" -f $Rel, $Was) 'Red'
  } else {
    Say ("  ok      {0,-30} {1} ({2})" -f $Rel, $Was, (Text-Groesse (Groesse $src))) 'Green'
  }
}

function Kopiere-Datei([string]$Rel, [string]$Was) {
  $src = Join-Path $AltPfad $Rel
  if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { return }
  Copy-Item -LiteralPath $src -Destination (Join-Path $Ziel $Rel) -Force
  Say ("  ok      {0,-30} {1}" -f $Rel, $Was) 'Green'
}

function Lies-Optionen([string]$Datei) {
  $map = [ordered]@{}
  if (-not (Test-Path -LiteralPath $Datei)) { return $map }
  foreach ($line in [IO.File]::ReadAllLines($Datei, [Text.Encoding]::UTF8)) {
    $i = $line.IndexOf(':')
    if ($i -gt 0) { $map[$line.Substring(0, $i)] = $line.Substring($i + 1) }
  }
  return $map
}

function Normiere([string]$p) { return $p.Replace('\', '/').ToLowerInvariant() }

# Prüfsumme ohne CR (CRLF/LF egal), gleiche Rechnung wie short_hash in scripts/build_pack.py
function Hash-Datei([string]$Pfad) {
  $t = $Latin1.GetString([IO.File]::ReadAllBytes($Pfad)).Replace("`r", '')
  $h = $Sha.ComputeHash($Latin1.GetBytes($t))
  return -join ($h[0..7] | ForEach-Object { $_.ToString('x2') })
}

function Als-Tabelle($Obj) {
  $h = [ordered]@{}
  if ($Obj) { foreach ($p in $Obj.PSObject.Properties) { $h[$p.Name] = [string]$p.Value } }
  return $h
}

function Ref-Stand([string]$Version) {
  if (-not $Ref -or -not $Ref.versionen) { return $null }
  $p = $Ref.versionen.PSObject.Properties[$Version]
  if ($p) { return $p.Value } else { return $null }
}

function Lies-Int([byte[]]$B, [int]$Pos) { return ([int]$B[$Pos] -shl 24) -bor ([int]$B[$Pos + 1] -shl 16) -bor ([int]$B[$Pos + 2] -shl 8) -bor [int]$B[$Pos + 3] }
function Schreib-Int([int]$N) { return [byte[]]@((($N -shr 24) -band 255), (($N -shr 16) -band 255), (($N -shr 8) -band 255), ($N -band 255)) }

# servers.dat ist unkomprimiertes NBT: Compound "" { List "servers" of Compound { ip, name, ... } }
function Server-Liste {
  $src = Join-Path $AltPfad 'servers.dat'
  $dst = Join-Path $Ziel 'servers.dat'
  if (-not (Test-Path -LiteralPath $src)) { return }
  $adresse = if ($Ref -and $Ref.server) { [string]$Ref.server } else { '' }
  $alt = [IO.File]::ReadAllBytes($src)
  if (-not $adresse -or $Latin1.GetString($alt).Contains($adresse)) {
    Copy-Item -LiteralPath $src -Destination $dst -Force
    Say ("  ok      {0,-30} {1}" -f 'servers.dat', 'Serverliste') 'Green'
    return
  }
  # Unser Server fehlt in deiner Liste: Eintrag aus der Liste des Packs vorn einfügen
  $kopf = [byte[]](@(0x0A, 0, 0, 0x09, 0, 7) + @($Latin1.GetBytes('servers')))
  $ok = $false
  if (Test-Path -LiteralPath $dst) {
    $pack = [IO.File]::ReadAllBytes($dst)
    $passt = ($alt.Length -ge 19) -and ($pack.Length -ge 19)
    for ($i = 0; $passt -and $i -lt $kopf.Length; $i++) { $passt = ($alt[$i] -eq $kopf[$i]) -and ($pack[$i] -eq $kopf[$i]) }
    if ($passt -and $pack[13] -eq 0x0A) {
      $nAlt = Lies-Int $alt 14
      $nPack = Lies-Int $pack 14
      if ($alt[13] -eq 0x0A -or $nAlt -eq 0) {
        $neuDat = New-Object System.Collections.Generic.List[byte]
        $neuDat.AddRange($kopf); $neuDat.Add(0x0A); $neuDat.AddRange([byte[]](Schreib-Int ($nAlt + $nPack)))
        $neuDat.AddRange([byte[]]$pack[18..($pack.Length - 2)])
        $neuDat.AddRange([byte[]]$alt[18..($alt.Length - 1)])
        [IO.File]::WriteAllBytes($dst, $neuDat.ToArray())
        $ok = $true
        Say ("  ok      {0,-30} {1}" -f 'servers.dat', "Serverliste, $adresse ergänzt") 'Green'
      }
    }
  }
  if (-not $ok) {
    Copy-Item -LiteralPath $src -Destination $dst -Force
    Say ("  ok      {0,-30} {1}" -f 'servers.dat', "Serverliste. Darin fehlt $adresse, bitte im Spiel hinzufügen.") 'Yellow'
  }
}

# ---------------------------------------------------------------------------------------------

try { Start-Transcript -Path (Join-Path $Ziel 'Profil-Update.log') -Force | Out-Null } catch {}

trap {
  Write-Host ''
  Write-Host "FEHLER: $_" -ForegroundColor Red
  Write-Host 'Abgebrochen. Das alte Profil ist unverändert, bitte NICHT löschen.' -ForegroundColor Red
  Write-Host 'Schick das Protokoll Profil-Update.log (im neuen Profil) an den Admin.' -ForegroundColor Red
  Ende 3
}

Say '================================================================' 'Cyan'
Say "  Profil-Update: $PackName" 'Cyan'
Say '  Übernimmt deine Daten aus dem alten CurseForge-Profil.' 'Cyan'
Say '================================================================' 'Cyan'

$neu = Lies-Profil $Ziel
if (-not $neu) {
  Say ''
  Say 'Hier fehlt die Datei minecraftinstance.json. Das Skript muss im Ordner des NEUEN' 'Red'
  Say 'CurseForge-Profils liegen (in CurseForge beim neuen Profil: ... -> Open Folder).' 'Red'
  Ende 1
}
if ($neu.manifest -and $neu.manifest.name) { $PackName = $neu.manifest.name }
$neuVersion = if ($neu.manifest) { [string]$neu.manifest.version } else { '?' }
Say ''
Say "Neues Profil: $($neu.name)  (Pack-Version $neuVersion)"
Say "              $Ziel"
Setze-Profilbild $Ziel

$Ref = $null
$refDatei = Join-Path $Ziel 'Profil-Update-Referenz.json'
if (Test-Path -LiteralPath $refDatei) {
  try { $Ref = [IO.File]::ReadAllText($refDatei, [Text.Encoding]::UTF8) | ConvertFrom-Json } catch { $Ref = $null }
}

$jars = @(Get-ChildItem -LiteralPath (Join-Path $Ziel 'mods') -Filter *.jar -File -ErrorAction SilentlyContinue)
if ($jars.Count -eq 0) {
  Say ''
  Say 'Im neuen Profil sind noch keine Mods. Warte, bis CurseForge den Import abgeschlossen hat, dann noch einmal starten.' 'Red'
  Ende 1
}

# --- altes Profil finden ----------------------------------------------------------------------
Titel 'Altes Profil suchen'
$kandidaten = @()
if ($Quelle) {
  $p = Lies-Profil $Quelle
  if (-not $p) { Say "In '$Quelle' ist kein CurseForge-Profil (minecraftinstance.json fehlt)." 'Red'; Ende 1 }
  $kandidaten = @([pscustomobject]@{ Pfad = (Resolve-Path -LiteralPath $Quelle).Path; Profil = $p })
} else {
  $instanzen = Split-Path -Parent $Ziel
  foreach ($d in Get-ChildItem -LiteralPath $instanzen -Directory -ErrorAction SilentlyContinue) {
    if ($d.FullName.TrimEnd('\') -eq $Ziel.TrimEnd('\')) { continue }
    $p = Lies-Profil $d.FullName
    if ($p -and $p.manifest -and $p.manifest.name -eq $PackName) {
      $kandidaten += [pscustomobject]@{ Pfad = $d.FullName; Profil = $p }
    }
  }
}
$kandidaten = @($kandidaten | Sort-Object { Als-Datum $_.Profil.lastPlayed } -Descending)

if ($kandidaten.Count -eq 0) {
  Say "Kein anderes Profil mit '$PackName' gefunden in:" 'Yellow'
  Say "  $(Split-Path -Parent $Ziel)" 'Yellow'
  Say 'Liegt das alte Profil woanders, gib den Ordner selbst an, z. B. in PowerShell:' 'Yellow'
  Say '  .\Profil-Update.cmd -Quelle "D:\Pfad\zum\alten\Profil"' 'Yellow'
  Ende 1
}

for ($i = 0; $i -lt $kandidaten.Count; $i++) {
  $k = $kandidaten[$i]
  $lp = Als-Datum $k.Profil.lastPlayed
  $wann = if ($lp -eq [datetime]::MinValue) { 'nie gespielt' } else { 'zuletzt gespielt ' + $lp.ToLocalTime().ToString('dd.MM.yyyy HH:mm') }
  Say ("  [{0}] {1}  (Version {2}, {3})" -f ($i + 1), $k.Profil.name, $k.Profil.manifest.version, $wann)
}
$wahl = 0
if ($kandidaten.Count -gt 1 -and -not $Ja) {
  $a = Read-Host "Aus welchem Profil übernehmen? Nummer [1]"
  if (-not [string]::IsNullOrWhiteSpace($a)) {
    $n = 0
    if (-not [int]::TryParse($a.Trim(), [ref]$n) -or $n -lt 1 -or $n -gt $kandidaten.Count) { Say 'Ungültige Nummer, abgebrochen.' 'Red'; Ende 1 }
    $wahl = $n - 1
  }
}
$AltPfad = $kandidaten[$wahl].Pfad
$altP = $kandidaten[$wahl].Profil
$altVersion = [string]$altP.manifest.version
Say ''
Say "Altes Profil: $($altP.name)  (Pack-Version $altVersion)"
Say "              $AltPfad"

# --- Plausibilität ----------------------------------------------------------------------------
$warnung = $false
if ((Vergleiche-Version $altVersion $neuVersion) -ge 0) {
  Say ''
  Say "Achtung: Das alte Profil hat nicht die ältere Version ($altVersion, neu ist $neuVersion)." 'Yellow'
  Say 'Prüfe, ob du das Skript im richtigen (neuen) Profil gestartet hast.' 'Yellow'
  $warnung = $true
}
if ((Als-Datum $neu.lastPlayed) -ne [datetime]::MinValue) {
  Say ''
  Say 'Achtung: Das neue Profil wurde schon gestartet. Gleichnamige Welten, Karten und' 'Yellow'
  Say 'Einstellungen darin werden mit denen aus dem alten Profil überschrieben.' 'Yellow'
  $warnung = $true
}
if ($warnung -and -not (Frage 'Trotzdem fortfahren?' $false)) { Say 'Abgebrochen, nichts geändert.'; Ende 1 }

try {
  $laeuft = @(Get-CimInstance Win32_Process -Filter "Name='javaw.exe' OR Name='java.exe'" -ErrorAction Stop |
    Where-Object { $_.CommandLine -and ($_.CommandLine.Contains($AltPfad) -or $_.CommandLine.Contains($Ziel.TrimEnd('\'))) })
} catch { $laeuft = @() }
if ($laeuft.Count -gt 0) {
  Say ''
  Say 'Minecraft läuft noch mit einem der beiden Profile. Bitte das Spiel schließen und das Skript neu starten.' 'Red'
  Ende 1
}

Say ''
if (-not (Frage 'Daten aus dem alten ins neue Profil kopieren? Das alte Profil bleibt unverändert.' $true)) { Say 'Abgebrochen, nichts geändert.'; Ende 1 }

# --- Ordner und Dateien -----------------------------------------------------------------------
Titel 'Kopieren'
Kopiere-Ordner 'saves' 'Einzelspieler-Welten'
Kopiere-Ordner 'xaero' 'Wegpunkte, lokale Karten'
Kopiere-Ordner 'xmmp' 'Karte vom Server (Zwischenspeicher)'
Kopiere-Ordner 'Distant_Horizons_server_data' 'Weitsicht-Daten (Zwischenspeicher)'
Kopiere-Ordner 'blueprints' 'MineColonies-Baupläne (Scans)'
Kopiere-Ordner 'schematics' 'Create-Schematics'
Kopiere-Ordner 'screenshots' 'Screenshots'
foreach ($d in Get-ChildItem -LiteralPath $AltPfad -Directory -Filter 'XaeroWaypoints_BACKUP*' -ErrorAction SilentlyContinue) {
  Kopiere-Ordner $d.Name 'Wegpunkt-Sicherung von Xaero'
}
Kopiere-Ordner 'resourcepacks' 'eigene Ressourcenpakete' -NurFehlende
Kopiere-Ordner 'shaderpacks' 'eigene Shader und Shader-Einstellungen' -NurFehlende
Server-Liste
Kopiere-Datei 'ponders_watched.json' 'gesehene Create-Ponder'

# --- Einstellungen in config/ ------------------------------------------------------------------
Titel 'Einstellungen (config)'
$standAlt = Ref-Stand $altVersion
$standNeu = Ref-Stand $neuVersion
$cfgAlt = Join-Path $AltPfad 'config'
if ($standAlt -and $standNeu) {
  $hAlt = Als-Tabelle $standAlt.dateien
  $hNeu = Als-Tabelle $standNeu.dateien
  $eigene = 0
  $deine = @()
  $konfliktCfg = @()
  if (Test-Path -LiteralPath $cfgAlt) {
    foreach ($f in Get-ChildItem -LiteralPath $cfgAlt -Recurse -File -Force -ErrorAction SilentlyContinue) {
      $rel = ('config' + $f.FullName.Substring($cfgAlt.Length)).Replace('\', '/')
      $dst = Join-Path $Ziel $rel
      $daNeu = Test-Path -LiteralPath $dst
      $imNeu = $hNeu.Contains($rel)
      $imAlt = $hAlt.Contains($rel)
      if (-not $imNeu -and -not $imAlt) {
        # keine Pack-Datei: schreibt die Mod selbst (z. B. Sprachchat-Mikrofon)
        if (-not $daNeu) {
          New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null
          Copy-Item -LiteralPath $f.FullName -Destination $dst
          $eigene++
        }
        continue
      }
      $meine = Hash-Datei $f.FullName
      if (-not $imNeu) {
        # Pack bringt die Datei nicht mehr mit: nur übernehmen, wenn du sie geändert hast
        if (-not $daNeu -and $meine -ne $hAlt[$rel]) {
          New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null
          Copy-Item -LiteralPath $f.FullName -Destination $dst
          $deine += $rel
        }
        continue
      }
      $packNeuH = if ($daNeu) { Hash-Datei $dst } else { $hNeu[$rel] }
      if ($meine -eq $packNeuH) { continue }                      # schon gleich
      if ($imAlt -and $meine -eq $hAlt[$rel]) { continue }        # du hast nichts geändert: neuer Pack-Stand
      if ($imAlt -and $hAlt[$rel] -eq $packNeuH) {                # nur du hast geändert
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null
        Copy-Item -LiteralPath $f.FullName -Destination $dst -Force
        $deine += $rel
        continue
      }
      $konfliktCfg += $rel                                         # du und das Pack haben geändert
    }
  }
  Say ("  ok      {0} von dir geänderte Pack-Einstellungen übernommen" -f $deine.Count) 'Green'
  foreach ($r in $deine) { Say "            $r" }
  Say ("  ok      {0} weitere Config-Dateien der Mods übernommen" -f $eigene) 'Green'
  if ($konfliktCfg.Count -gt 0) {
    $kOrdner = Join-Path $Ziel 'Profil-Update-Konflikte'
    Say ''
    Say ("  Diese {0} Dateien hast du geändert, und das Pack bringt eine neue Fassung mit:" -f $konfliktCfg.Count) 'Yellow'
    foreach ($r in $konfliktCfg) {
      Say "    $r"
      foreach ($paar in @(@('deine', (Join-Path $AltPfad $r)), @('pack', (Join-Path $Ziel $r)))) {
        if (Test-Path -LiteralPath $paar[1]) {
          $sich = Join-Path (Join-Path $kOrdner $paar[0]) $r
          New-Item -ItemType Directory -Force -Path (Split-Path -Parent $sich) | Out-Null
          Copy-Item -LiteralPath $paar[1] -Destination $sich -Force
        }
      }
    }
    Say '  Beide Fassungen liegen in Profil-Update-Konflikte (deine / pack).'
    Say '  Neue Fassung des Packs: deine Änderung in diesen Dateien im Spiel noch einmal einstellen.'
    if (Frage '  Stattdessen deine Fassung verwenden? (Neuerungen des Packs darin fehlen dann)' $false) {
      foreach ($r in $konfliktCfg) { Copy-Item -LiteralPath (Join-Path $AltPfad $r) -Destination (Join-Path $Ziel $r) -Force }
      Say '  Deine Fassung übernommen.'
    } else {
      Say '  Fassung des Packs bleibt.'
    }
  }
} else {
  # ohne Referenz (Pack älter als 1.2.1 im neuen Profil): nur Dateien, die keines der Packs mitbringt
  Say '  Ohne Profil-Update-Referenz.json: nur Configs, die nicht vom Pack stammen.' 'Yellow'
  $packDateien = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($x in @($altP.modpackOverrides) + @($neu.modpackOverrides)) { if ($x) { [void]$packDateien.Add((Normiere $x)) } }
  $nCfg = 0
  if ($packDateien.Count -gt 0 -and (Test-Path -LiteralPath $cfgAlt)) {
    foreach ($f in Get-ChildItem -LiteralPath $cfgAlt -Recurse -File -Force -ErrorAction SilentlyContinue) {
      $rel = 'config' + $f.FullName.Substring($cfgAlt.Length)
      if ($packDateien.Contains((Normiere $rel))) { continue }
      $dst = Join-Path $Ziel $rel
      if (Test-Path -LiteralPath $dst) { continue }
      New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null
      Copy-Item -LiteralPath $f.FullName -Destination $dst
      $nCfg++
    }
  }
  Say ("  ok      {0} eigene Config-Dateien übernommen" -f $nCfg) 'Green'
}

# --- options.txt: Grafik, Ton, Tasten ---------------------------------------------------------
# Wie bei config, aber je Eintrag: Vergleich altes Pack / deine Datei / neues Pack.
Titel 'Grafik, Ton und Tastenbelegung (options.txt)'
$optAltDatei = Join-Path $AltPfad 'options.txt'
$optNeuDatei = Join-Path $Ziel 'options.txt'
if (-not (Test-Path -LiteralPath $optAltDatei)) {
  Say '  übersprungen: Im alten Profil gibt es keine options.txt.' 'Yellow'
} else {
  $optAlt = Lies-Optionen $optAltDatei
  $packNeu = if ($standNeu) { Als-Tabelle $standNeu.optionen } else { Lies-Optionen $optNeuDatei }
  $refAlt = if ($standAlt) { Als-Tabelle $standAlt.optionen } else { [ordered]@{} }
  $mitRef = $refAlt.Count -gt 0
  $ergebnis = [ordered]@{}
  foreach ($k in $optAlt.Keys) { $ergebnis[$k] = $optAlt[$k] }
  $neueTasten = 0
  $vomPack = @()
  $konflikt = @()
  foreach ($k in $packNeu.Keys) {
    $p = $packNeu[$k]
    if (-not $ergebnis.Contains($k)) { $ergebnis[$k] = $p; if ($k.StartsWith('key_')) { $neueTasten++ }; continue }
    $m = $ergebnis[$k]
    if ($m -ceq $p) { continue }
    if ($mitRef) {
      if (-not $refAlt.Contains($k)) { continue }                                   # kam nicht vom Pack: deins
      if ($m -ceq $refAlt[$k]) { $ergebnis[$k] = $p; $vomPack += $k }               # nur das Pack hat geändert
      elseif ($refAlt[$k] -cne $p) { $konflikt += $k }                              # beide haben geändert
    } elseif ($k.StartsWith('key_')) {
      $konflikt += $k                                                                # ohne Referenz nicht unterscheidbar
    }
  }
  if ($vomPack.Count -gt 0) {
    Say ("  Vom Pack neu belegt und übernommen ({0}):" -f $vomPack.Count)
    foreach ($k in $vomPack) { Say ("    {0,-50} jetzt: {1}" -f ($k -replace '^key_', ''), $packNeu[$k]) }
  }
  if ($konflikt.Count -gt 0) {
    if ($mitRef) {
      Say ("  Bei {0} Einträgen haben du und das Pack dieselbe Einstellung geändert:" -f $konflikt.Count) 'Yellow'
    } else {
      Say ("  Bei {0} Tasten weicht deine Belegung von der des Packs ab:" -f $konflikt.Count) 'Yellow'
      Say '  (Ohne Referenz des alten Packs ist nicht erkennbar, was du selbst geändert hast.)'
    }
    foreach ($k in ($konflikt | Select-Object -First 20)) {
      Say ("    {0,-50} deine: {1,-28} Pack: {2}" -f ($k -replace '^key_', ''), $optAlt[$k], $packNeu[$k])
    }
    if ($konflikt.Count -gt 20) { Say ("    ... und {0} weitere" -f ($konflikt.Count - 20)) }
    if (Frage '  Hier die Belegung des Packs übernehmen?' $false) {
      foreach ($k in $konflikt) { $ergebnis[$k] = $packNeu[$k] }
      Say '  Pack-Belegung übernommen.'
    } else {
      Say '  Deine Belegung bleibt.'
    }
  }
  $zeilen = foreach ($k in $ergebnis.Keys) { "{0}:{1}" -f $k, $ergebnis[$k] }
  [IO.File]::WriteAllLines($optNeuDatei, [string[]]$zeilen, $Utf8)
  Say ("  ok      deine Einstellungen übernommen, {0} neue Tasten vom Pack ergänzt" -f $neueTasten) 'Green'
}

# --- selbst hinzugefügte Mods -----------------------------------------------------------------
Titel 'Selbst hinzugefügte Mods'
$addons = @()
if ($altP.PSObject.Properties.Name -contains 'installedAddons') { $addons = @($altP.installedAddons) }
if (-not $altP.manifest.files -or $addons.Count -eq 0) {
  Say '  übersprungen: CurseForge-Daten des alten Profils unvollständig. Eigene Mods bitte von Hand' 'Yellow'
  Say '  über "Add Content" wieder hinzufügen.' 'Yellow'
} else {
  $altPack = New-Object 'System.Collections.Generic.HashSet[int]'
  foreach ($f in $altP.manifest.files) { [void]$altPack.Add([int]$f.projectID) }
  $neuPack = New-Object 'System.Collections.Generic.HashSet[int]'
  if ($neu.manifest -and $neu.manifest.files) { foreach ($f in $neu.manifest.files) { [void]$neuPack.Add([int]$f.projectID) } }
  $packJars = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
  $addonVonDatei = @{}
  foreach ($a in $addons) {
    if (-not $a.fileNameOnDisk) { continue }
    $addonVonDatei[$a.fileNameOnDisk.ToLowerInvariant()] = $a
    if ($altPack.Contains([int]$a.addonID)) { [void]$packJars.Add($a.fileNameOnDisk) }
  }
  $neuJars = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
  foreach ($j in $jars) { [void]$neuJars.Add($j.Name) }

  $eigene = @()
  $imPack = @()
  foreach ($j in Get-ChildItem -LiteralPath (Join-Path $AltPfad 'mods') -Filter *.jar -File -ErrorAction SilentlyContinue) {
    if ($packJars.Contains($j.Name) -or $neuJars.Contains($j.Name)) { continue }
    $a = $addonVonDatei[$j.Name.ToLowerInvariant()]
    $name = if ($a) { $a.name } else { $j.Name }
    if ($a -and $neuPack.Contains([int]$a.addonID)) { $imPack += $name; continue }
    $eigene += [pscustomobject]@{ Datei = $j; Name = $name }
  }
  foreach ($n in $imPack) { Say "  $n ist jetzt im Pack enthalten, wird nicht kopiert." }
  if ($eigene.Count -eq 0) {
    Say '  keine gefunden'
  } else {
    foreach ($e in $eigene) { Say ("    {0}  ({1})" -f $e.Name, $e.Datei.Name) }
    Say '  Nur Client-Mods (z. B. leuchtende Erze, Minimap-Extras) gehen. Eine Mod, die auch der'
    Say '  Server braucht, verhindert das Verbinden.'
    if (Frage '  Diese Mods ins neue Profil kopieren?' $true) {
      foreach ($e in $eigene) { Copy-Item -LiteralPath $e.Datei.FullName -Destination (Join-Path $Ziel 'mods') -Force }
      Say ("  ok      {0} Mods kopiert" -f $eigene.Count) 'Green'
    } else {
      Say '  nicht kopiert'
    }
  }
}

# --- Abschluss --------------------------------------------------------------------------------
Titel 'Noch von Hand in CurseForge'
$ram = 8192
if ($neu.manifest -and $neu.manifest.minecraft -and $neu.manifest.minecraft.recommendedRam) { $ram = [int]$neu.manifest.minecraft.recommendedRam }
$altRam = if ($altP.isMemoryOverride) { "im alten Profil waren $($altP.allocatedMemory) MB eingestellt" } else { 'im alten Profil stand "Use System Memory Settings"' }
Say "  Arbeitsspeicher: beim neuen Profil ... -> Profile Options, mindestens $ram MB ($altRam)."
if (Test-Path -LiteralPath (Join-Path $Ziel 'Profilbild.png')) {
  Say '  Profilbild: fehlt das Logo mit der Versionsnummer auch nach einem Neustart von CurseForge,'
  Say '  beim neuen Profil ... -> Profile Options das Bild ändern: Profilbild.png in diesem Ordner.'
}

if ($Fehler.Count -gt 0) {
  Titel 'Fehler'
  foreach ($f in $Fehler) { Say "  $f" 'Red' }
  Say '  Das alte Profil NICHT löschen, bevor das geklärt ist. Protokoll: Profil-Update.log' 'Red'
  Ende 2
}

$altGroesse = Text-Groesse (Groesse $AltPfad)
Write-Host ''
Write-Host '################################################################' -ForegroundColor Yellow
Write-Host '#  EMPFEHLUNG: Altes Profil löschen, sobald das neue läuft      #' -ForegroundColor Yellow
Write-Host '################################################################' -ForegroundColor Yellow
Write-Host ''
Write-Host '  1. Das NEUE Profil starten und auf den Server gehen.' -ForegroundColor Yellow
Write-Host '     Sind Wegpunkte, Karte, Welten und Einstellungen da?' -ForegroundColor Yellow
Write-Host "  2. Dann in CurseForge das ALTE Profil löschen: `"$($altP.name)`"" -ForegroundColor Yellow
Write-Host "     (Version $altVersion, $altGroesse) -> ... -> Delete." -ForegroundColor Yellow
Write-Host ''
Write-Host '  Das alte Profil brauchst du danach nicht mehr. Zwei gleich benannte' -ForegroundColor Yellow
Write-Host '  Profile verwechselt man leicht, und nach dem nächsten Server-Update' -ForegroundColor Yellow
Write-Host '  kommst du mit dem alten nicht mehr auf den Server.' -ForegroundColor Yellow
Write-Host ''
Say 'Fertig. Protokoll: Profil-Update.log im neuen Profil.' 'Green'
Ende 0
