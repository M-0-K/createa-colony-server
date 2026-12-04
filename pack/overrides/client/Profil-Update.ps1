<#
Profil-Update fuer Create'a Colony (modified).

Liegt im Client-Pack und landet beim Import im Ordner des NEUEN CurseForge-Profils.
Start per Doppelklick auf "Profil-Update.cmd" (im neuen Profil: Profil -> ... -> Open Folder).

Sucht unter den anderen CurseForge-Profilen das zuletzt gespielte mit demselben Pack
und kopiert die eigenen Daten ins neue Profil: Welten, Karten und Wegpunkte, Baupläne,
Screenshots, Serverliste, eigene Einstellungen, selbst hinzugefügte Mods, Ressourcen- und Shaderpacks.
Was das Pack selbst mitbringt (Mods, Pack-Configs), bleibt im neuen Stand.
Das alte Profil wird nicht verändert und nicht gelöscht.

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

# ---------------------------------------------------------------------------------------------

try { Start-Transcript -Path (Join-Path $Ziel 'Profil-Update.log') -Force | Out-Null } catch {}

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
Kopiere-Datei 'servers.dat' 'Serverliste'
Kopiere-Datei 'ponders_watched.json' 'gesehene Create-Ponder'

# --- eigene Einstellungen in config/ ----------------------------------------------------------
# Kopiert nur Dateien, die keines der beiden Packs mitbringt (die schreibt die Mod selbst, z. B.
# Sprachchat-Mikrofon, Sodium-Grafik, Iris-Shaderwahl). Pack-Configs bleiben im neuen Stand.
Titel 'Eigene Einstellungen (config)'
$packDateien = New-Object 'System.Collections.Generic.HashSet[string]'
$listeDa = ($altP.PSObject.Properties.Name -contains 'modpackOverrides') -and ($neu.PSObject.Properties.Name -contains 'modpackOverrides') -and $neu.modpackOverrides
if (-not $listeDa) {
  Say '  übersprungen: CurseForge hat nicht gespeichert, welche Configs vom Pack stammen.' 'Yellow'
} else {
  foreach ($x in @($altP.modpackOverrides) + @($neu.modpackOverrides)) { if ($x) { [void]$packDateien.Add((Normiere $x)) } }
  $cfgAlt = Join-Path $AltPfad 'config'
  $nCfg = 0
  if (Test-Path -LiteralPath $cfgAlt) {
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
  Say ("  ok      {0} eigene Config-Dateien übernommen, Pack-Configs bleiben neu" -f $nCfg) 'Green'
}

# --- options.txt: deine Einstellungen, neue Vorgaben vom Pack ---------------------------------
# options.pack.txt ist die unveränderte options.txt aus dem Pack (liegt ab 1.2.1 in jedem Profil).
# Vergleich je Eintrag: altes Pack / deine Datei / neues Pack. Hast du nichts geändert, gilt das
# neue Pack. Hast du geändert, bleibt deins. Nur wenn beide dieselbe Taste geändert haben, wird gefragt.
Titel 'Grafik, Ton und Tastenbelegung (options.txt)'
$optAltDatei = Join-Path $AltPfad 'options.txt'
$optNeuDatei = Join-Path $Ziel 'options.txt'
$refNeuDatei = Join-Path $Ziel 'options.pack.txt'
if (-not (Test-Path -LiteralPath $optAltDatei)) {
  Say '  übersprungen: Im alten Profil gibt es keine options.txt.' 'Yellow'
} else {
  if (-not (Test-Path -LiteralPath $refNeuDatei) -and (Test-Path -LiteralPath $optNeuDatei)) {
    Copy-Item -LiteralPath $optNeuDatei -Destination $refNeuDatei   # Referenz fürs nächste Update
  }
  $optAlt = Lies-Optionen $optAltDatei
  $packNeu = Lies-Optionen $refNeuDatei
  $refAlt = Lies-Optionen (Join-Path $AltPfad 'options.pack.txt')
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
    }
    foreach ($k in ($konflikt | Select-Object -First 20)) {
      Say ("    {0,-50} deine: {1,-28} Pack: {2}" -f ($k -replace '^key_', ''), $optAlt[$k], $packNeu[$k])
    }
    if ($konflikt.Count -gt 20) { Say ("    ... und {0} weitere" -f ($konflikt.Count - 20)) }
    if (-not $mitRef) {
      Say '  Das alte Profil ist älter als 1.2.1, deshalb ist nicht erkennbar, was davon du selbst'
      Say '  geändert hast und was neue Vorgaben des Packs sind (siehe Release-Notiz).'
    }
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
Write-Host '  Mit dem alten Profil kommst du nicht mehr auf den Server (falsche' -ForegroundColor Yellow
Write-Host '  Version), und zwei gleich benannte Profile verwechselt man leicht.' -ForegroundColor Yellow
Write-Host ''
Say 'Fertig. Protokoll: Profil-Update.log im neuen Profil.' 'Green'
Ende 0
