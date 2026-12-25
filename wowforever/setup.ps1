# WoW Forever addon + macro setup for a new PC (JangHyunGyu/wowforever)
# Run in PowerShell:
#   irm https://raw.githubusercontent.com/JangHyunGyu/JangHyunGyu/main/wowforever/setup.ps1 | iex
# Installs the latest version of every addon in the work log (including macros and keybinds
# shipped in this repo's DruidMacros), applies the patches, and rebuilds the TUGs solo
# guides only if $useTugs is set. Macros and WASD-near keybinds are created in-game by
# DruidMacros (BINDV) after login; this script does not edit bindings-cache or WTF while
# the game is running. Run it again after the game has been started and closed once to
# apply the SavedVariables settings (GodJohnson arrow).
# 2026-11-28 evening: Do not install Baganator/Syndicator or other bag UI addons
# (Bagnon, AdiBags, …). They replace the default bag frames, so GodJohnson's
# bag tools (BagAnnotations.lua / BagTools.lua hook only ContainerFrame_*) stop
# marking quest items. Also do not install DruidResources, DenoNameplate, or
# TheForeverEra (UI overlapped GodJohnson). Also do not install
# MovementSpeed/WidgetTools, ElvUI/Bartender4/Dominos (bar conflict), or
# ComboPointsForever/ForeverComboBar.
# 2026-12-10: ForeverLayerHop is removed for good (LayerSwap is the layer addon; FLH was a second
# nameplate-CVar writer that errored in combat). It is in $skip, so a rerun deletes it from AddOns
# (a copy stays in staging\removed_addons). DruidMacros 5.17+ is required (combat-safe bars, auto-upgrade low-rank spells).
# 2026-12-25: DruidMacros 6.0 is required (field-PvP macros and keybinds, BINDV 12). It re-lays keys/bars by itself on login or /reload.
# 2026-12-10: Polestar 0.4.5 added Polestar_trTR (Turkish). Only koKR is kept; trTR is in $skip with the other language packs.
# Polestar_Language, Polestar_GroundTrail and Polestar_GroupFinder are real modules and are installed (Polestar's own default is off in-game).
# 2026-12-10: the user asked for the Polestar ground trail (/polestar trail) ON by default. Step 6d patches
# Polestar\Nav\WorldTrail.lua (W.DEFAULTS enabled = true) after every Polestar install, so an update does not turn it back off.
# 2026-12-12: Polestar 0.4.5.2 made the gear/upgrade stat weights default to Dungeon. The user wants Questing, so step 9 writes
# PolestarDB.settings.gear.mode.DRUID = "questing" (account SavedVariables, game closed only). GodJohnson 6.95 keeps the same
# frontArrow / navigationArrowDisabled keys, so the step 9 arrow edit is unchanged (its auto-setup button resets them: re-run this script after using it).
# 2026-12-12: the user turned on Polestar's "Hand guiding to Shortest Path Forever" (Settings > Integrations), so step 9 also writes
# 2026-12-25: faster install for a new PC. Version lookups and downloads run in parallel (runspace pool, Windows PowerShell 5.1 compatible),
# and a prebuilt patched bundle (GitHub release asset wowforever-bundle, manifest wowforever/bundle.json) is used by default;
# only addons newer than the bundle are downloaded separately. All patches still run afterwards, so the result is the same.
# PolestarDB.settings.nav.spfHandoff = true (account SavedVariables, game closed only).
& {
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$RAW = 'https://raw.githubusercontent.com/JangHyunGyu/JangHyunGyu/main/wowforever'
$UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131 Safari/537.36'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$cr = [string][char]13; $lf = [string][char]10; $tab = [string][char]9
function Say($m) { Write-Host ('[setup] ' + $m) }
# Leveling guide: Polestar (written for Forever, 1-60). Set $useTugs = $true to install Guidelime + TUGs
# with the solo patch instead of removing them (TUGs is Forever-specific only up to about level 35).
$useTugs = $false

# ---- 1. find the game ----
$wow = $null
foreach ($drv in (Get-PSDrive -PSProvider FileSystem)) {
  foreach ($p in 'Program Files (x86)\World of Warcraft', 'Program Files\World of Warcraft', 'World of Warcraft', 'Games\World of Warcraft') {
    $c = Join-Path $drv.Root $p
    if (-not $wow -and (Test-Path (Join-Path $c '_forever_\Wow.exe'))) { $wow = Join-Path $c '_forever_' }
  }
}
if (-not $wow) { throw 'WoW Forever (_forever_\Wow.exe) was not found. Install the game first.' }
$ao = Join-Path $wow 'Interface\AddOns'
New-Item -ItemType Directory -Force $ao | Out-Null
$running = [bool](Get-Process Wow -ErrorAction SilentlyContinue)
$stage = Join-Path $env:USERPROFILE ('wow_addons_' + (Get-Date -Format yyyyMMdd))
$zips = Join-Path $stage 'zips'; $ext = Join-Path $stage 'x'
New-Item -ItemType Directory -Force $zips, $ext | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
Say ('game: ' + $wow + '  (running: ' + $running + ')')
Say ('staging: ' + $stage)

function Get-File($url, $out, $referer) {
  $a = @('-sL', '--fail', '-A', $UA, '-o', $out)
  if ($referer) { $a += @('-e', $referer) }
  $a += $url
  & curl.exe @a
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path $out)) { throw ('download failed: ' + $url) }
}
# ---- 2. download the latest of everything ----
# 2026-12-25: faster install. The version lookups (GitHub releases / CurseForge files / Inven HEAD) and the file
# downloads run in parallel through a runspace pool (works on Windows PowerShell 5.1; Start-ThreadJob is not built in).
# By default a prebuilt, already-patched bundle (GitHub release asset, described by wowforever/bundle.json) is used:
# if no addon is newer than the bundle, one download brings everything; if some are newer, only those are downloaded
# (in parallel) and replace the bundle copies. Every patch step below still runs on the result, so the installed
# files are the same as downloading every addon separately. If the bundle or its manifest cannot be used, every
# addon is downloaded separately (in parallel), exactly as before.
$useBundle = $true
$meta = Join-Path $stage 'meta'
New-Item -ItemType Directory -Force $meta | Out-Null

function Invoke-Parallel($jobs, $throttle) {
  # $jobs: list of @{ Key; Script; Args }. Returns @{ Key; Output; Errors } in input order.
  $jobs = @($jobs)
  $results = @{}
  if ($jobs.Count -eq 0) { return @() }
  $pool = [runspacefactory]::CreateRunspacePool(1, [Math]::Max(1, [Math]::Min($throttle, $jobs.Count)))
  $pool.Open()
  $running = @()
  try {
    foreach ($j in $jobs) {
      $ps = [powershell]::Create()
      $ps.RunspacePool = $pool
      [void]$ps.AddScript([string]$j.Script)
      foreach ($a in @($j.Args)) { [void]$ps.AddArgument($a) }
      $running += [pscustomobject]@{ Key = $j.Key; PS = $ps; Handle = $ps.BeginInvoke() }
    }
    foreach ($r in $running) {
      $out = $null; $errs = @()
      try { $out = $r.PS.EndInvoke($r.Handle) } catch { $errs += $_.Exception.Message }
      foreach ($e in $r.PS.Streams.Error) { $errs += [string]$e }
      $results[$r.Key] = [pscustomobject]@{ Key = $r.Key; Output = @($out); Errors = $errs }
      $r.PS.Dispose()
    }
  } finally { $pool.Close(); $pool.Dispose() }
  return @($jobs | ForEach-Object { $results[$_.Key] })
}

$curlScript = {
  param($url, $out, $referer, $ua, $head)
  $a = @('-sL', '--fail', '-A', $ua)
  if ($head) { $a += @('-I') } else { $a += @('-o', $out) }
  if ($referer) { $a += @('-e', $referer) }
  $a += $url
  $text = & curl.exe @a 2>&1
  $code = $LASTEXITCODE
  $len = -1
  if (-not $head -and $out -and (Test-Path -LiteralPath $out)) { $len = (Get-Item -LiteralPath $out).Length }
  [pscustomobject]@{ Code = $code; Length = $len; Text = (($text | ForEach-Object { [string]$_ }) -join [string][char]10) }
}
function Get-CurlResult($r) {
  if (-not $r -or $r.Output.Count -eq 0) { return $null }
  return $r.Output[$r.Output.Count - 1]
}
function Read-Text($path) { return [IO.File]::ReadAllText($path, $utf8) }

# sources in install order (same order as before)
$sources = @()
$sources += @{ Key = 'Questie'; Kind = 'github'; Repo = 'Questie/Questie'; Pattern = 'Questie-*.zip' }
$sources += @{ Key = 'Polestar'; Kind = 'github'; Repo = 'fitzforge/polestar'; Pattern = 'Polestar-*.zip' }
if ($useTugs) { $sources += @{ Key = 'Guidelime'; Kind = 'github'; Repo = 'max-ri/Guidelime'; Pattern = 'Guidelime-*.zip' } }
$sources += @{ Key = 'ShortestPathForever'; Kind = 'github'; Repo = 'cjber/shortest-path-forever'; Pattern = '*forever.zip' }
$sources += @{ Key = 'GatherMate2'; Kind = 'github'; Repo = 'Nevcairiel/GatherMate2'; Pattern = 'GatherMate2-*.zip' }
$sources += @{ Key = 'GatherMate2_Data'; Kind = 'github'; Repo = 'Nevcairiel/GatherMate2_Data'; Pattern = 'GatherMate2_Data-*.zip' }
$sources += @{ Key = 'GodJohnson'; Kind = 'curse'; Id = 1707376; Label = 'GodJohnson' }
if ($useTugs) { $sources += @{ Key = 'TUGs'; Kind = 'curse'; Id = 335816; Label = 'GuideLime_TUGs_Forever' } }
$sources += @{ Key = 'FasterLoot'; Kind = 'curse'; Id = 261459; Label = 'FasterLoot' }
$sources += @{ Key = 'LayerSwap'; Kind = 'curse'; Id = 1710286; Label = 'LayerSwap' }
$sources += @{ Key = 'ForeverVisibility'; Kind = 'curse'; Id = 1724751; Label = 'ForeverVisibility' }
$sources += @{ Key = 'ClearHorizons'; Kind = 'github'; Repo = 'zakarulcodes/ClearHorizons'; Pattern = 'ClearHorizons-*.zip' }
$sources += @{ Key = 'Iris'; Kind = 'curse'; Id = 1745976; Label = 'Iris' }
# 2026-12-11: Deathskip 0.4.33 (CurseForge 1809217, by Bellucci; folder name UnstuckSkipsForever). Shows on the world map
# which graveyard/spirit healer you respawn at per subzone, plus an on-screen box. User-approved install (t874).
$sources += @{ Key = 'Deathskip'; Kind = 'curse'; Id = 1809217; Label = 'Deathskip' }
# 2026-12-25: PvP addons (user approved). Spy Forever = nearby enemy players, Forever Simple DR (folder ForeverDR) =
# diminishing returns, MiniAuras = big alert when an enemy player uses a defensive/important buff (Alerts only, see 6f).
$sources += @{ Key = 'SpyForever'; Kind = 'curse'; Id = 1701654; Label = 'Spy Forever' }
$sources += @{ Key = 'ForeverDR'; Kind = 'curse'; Id = 1724602; Label = 'Forever Simple DR' }
$sources += @{ Key = 'MiniAuras'; Kind = 'curse'; Id = 1439482; Label = 'MiniAuras' }
$invenRef = 'https://www.inven.co.kr/board/wow/6569/360'
foreach ($n in 'FindParty', 'MessageQueue') {
  $sources += @{ Key = $n; Kind = 'inven'; Label = $n; Url = ('https://upload3.inven.co.kr/upload/2026/10/02/bbs/' + $n + '.zip'); Referer = $invenRef }
}

# bundle manifest (small JSON in this repo)
$manifest = $null
if ($useBundle) {
  try {
    $bm = Join-Path $meta 'bundle.json'
    & curl.exe -sL --fail -A $UA -o $bm ($RAW + '/bundle.json')
    if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $bm)) { $manifest = (Read-Text $bm) | ConvertFrom-Json }
  } catch { $manifest = $null }
  if (-not $manifest) { Say 'bundle manifest not available: downloading every addon separately (in parallel)' }
}
$bundled = @{}
if ($manifest) { foreach ($b in @($manifest.sources)) { $bundled[[string]$b.key] = $b } }

# version lookups in parallel
$lookups = @()
foreach ($s in $sources) {
  if ($s.Kind -eq 'github') { $lookups += @{ Key = $s.Key; Script = $curlScript; Args = @(('https://api.github.com/repos/' + $s.Repo + '/releases?per_page=20'), (Join-Path $meta ($s.Key + '.json')), $null, 'curl', $false) } }
  elseif ($s.Kind -eq 'curse') { $lookups += @{ Key = $s.Key; Script = $curlScript; Args = @(('https://www.curseforge.com/api/v1/mods/' + $s.Id + '/files?pageIndex=0&pageSize=20&sort=dateCreated&sortDescending=true'), (Join-Path $meta ($s.Key + '.json')), $null, $UA, $false) } }
  else { $lookups += @{ Key = $s.Key; Script = $curlScript; Args = @($s.Url, $null, $s.Referer, $UA, $true) } }
}
$look = @{}
foreach ($r in (Invoke-Parallel $lookups 8)) { $look[$r.Key] = $r }

$plan = @()
foreach ($s in $sources) {
  $r = Get-CurlResult $look[$s.Key]
  $p = @{ Key = $s.Key; Kind = $s.Kind; Ok = $false; Newer = $true; Url = $null; Out = $null; Referer = $null; Label = ''; Error = '' }
  if ($s.Kind -eq 'github') {
    $p.Label = $s.Repo
    $file = Join-Path $meta ($s.Key + '.json')
    if ($r -and $r.Code -eq 0 -and (Test-Path -LiteralPath $file)) {
      try {
        $rels = (Read-Text $file) | ConvertFrom-Json
        foreach ($rel in $rels) {
          if ($rel.prerelease) { continue }
          $as = $rel.assets | Where-Object { $_.name -like $s.Pattern } | Select-Object -First 1
          if ($as) { $p.Ok = $true; $p.Tag = [string]$rel.tag_name; $p.Asset = [string]$as.name; $p.Url = [string]$as.browser_download_url; $p.Out = Join-Path $zips $as.name; $p.Version = [string]$rel.tag_name; break }
        }
        if (-not $p.Ok) { $p.Error = 'no release asset for ' + $s.Repo }
      } catch { $p.Error = 'release list unreadable for ' + $s.Repo + ': ' + $_.Exception.Message }
    } else { $p.Error = 'release list download failed for ' + $s.Repo }
  } elseif ($s.Kind -eq 'curse') {
    $p.Label = $s.Label
    $file = Join-Path $meta ($s.Key + '.json')
    if ($r -and $r.Code -eq 0 -and (Test-Path -LiteralPath $file)) {
      try {
        $files = ((Read-Text $file) | ConvertFrom-Json).data
        $f = $files | Where-Object { $_.releaseType -eq 1 -and (@($_.gameVersions) -match '^1\.6') } | Select-Object -First 1
        if ($f) { $p.Ok = $true; $p.FileId = [string]$f.id; $p.Url = 'https://www.curseforge.com/api/v1/mods/' + $s.Id + '/files/' + $f.id + '/download'; $p.Out = Join-Path $zips $f.fileName; $p.Version = [string]$f.fileName }
        else { $p.Error = 'no Forever file on CurseForge for ' + $s.Label }
      } catch { $p.Error = 'CurseForge file list unreadable for ' + $s.Label + ': ' + $_.Exception.Message }
    } else { $p.Error = 'CurseForge file list download failed for ' + $s.Label }
  } else {
    $p.Label = $s.Label
    $p.Url = $s.Url; $p.Out = Join-Path $zips ($s.Key + '.zip'); $p.Referer = $s.Referer
    if ($r -and $r.Code -eq 0) {
      $p.Ok = $true
      $etag = ''; $lm = ''; $cl = ''
      foreach ($line in ($r.Text -split '\r?\n')) {
        if ($line -match '^HTTP/') { $etag = ''; $lm = ''; $cl = '' }
        elseif ($line -match '^(?i)etag:\s*(.+?)\s*$') { $etag = $Matches[1] }
        elseif ($line -match '^(?i)last-modified:\s*(.+?)\s*$') { $lm = $Matches[1] }
        elseif ($line -match '^(?i)content-length:\s*(\d+)') { $cl = $Matches[1] }
      }
      $p.ETag = $etag; $p.LastModified = $lm; $p.Size = $cl; $p.Version = ($etag + ' ' + $lm).Trim()
    } else { $p.Error = 'download failed: ' + $s.Url }
  }
  # compare with the bundle
  $b = $bundled[$s.Key]
  if ($p.Ok -and $b) {
    if ($s.Kind -eq 'github' -and [string]$b.tag -eq $p.Tag -and [string]$b.asset -eq $p.Asset) { $p.Newer = $false }
    elseif ($s.Kind -eq 'curse' -and [string]$b.fileId -eq $p.FileId) { $p.Newer = $false }
    elseif ($s.Kind -eq 'inven') {
      if ($p.ETag -and [string]$b.etag -eq $p.ETag) { $p.Newer = $false }
      elseif (-not $p.ETag -and $p.LastModified -and [string]$b.lastModified -eq $p.LastModified -and [string]$b.size -eq $p.Size) { $p.Newer = $false }
    }
  }
  $plan += $p
}

# lookup failures: same errors as before for the addon downloads; Inven stays a warning (step 4)
$bundleOk = $false
$bundleAddOns = $null
if ($manifest) {
  $lookupFailed = @($plan | Where-Object { -not $_.Ok -and $_.Kind -ne 'inven' })
  if ($lookupFailed.Count -gt 0) {
    foreach ($p in $lookupFailed) { Say ('WARNING: ' + $p.Error) }
    throw $lookupFailed[0].Error
  }
  $newer = @($plan | Where-Object { $_.Newer })
  try {
    $bz = Join-Path $zips ([string]$manifest.asset)
    Get-File ([string]$manifest.url) $bz $null
    $hash = (Get-FileHash -LiteralPath $bz -Algorithm SHA256).Hash.ToLower()
    if ($manifest.sha256 -and $hash -ne ([string]$manifest.sha256).ToLower()) { throw ('bundle checksum mismatch: ' + $hash) }
    $bdir = Join-Path $stage 'bundle'
    if (Test-Path -LiteralPath $bdir) { Remove-Item -LiteralPath $bdir -Recurse -Force -Confirm:$false }
    [IO.Compression.ZipFile]::ExtractToDirectory($bz, $bdir)
    $bundleAddOns = Join-Path $bdir 'AddOns'
    if (-not (Test-Path -LiteralPath $bundleAddOns)) { throw 'bundle has no AddOns folder' }
    $bundleOk = $true
    Say ('bundle ' + $manifest.asset + ' (' + $manifest.created + ') downloaded and checked')
  } catch {
    Say ('WARNING: bundle not used (' + $_.Exception.Message + '): downloading every addon separately (in parallel)')
    $bundleOk = $false
  }
}

$zipList = @()
$invenFromBundle = @{}
if ($bundleOk) {
  $need = @($plan | Where-Object { $_.Newer })
  $dl = @()
  foreach ($p in $need) { if ($p.Ok) { $dl += @{ Key = $p.Key; Script = $curlScript; Args = @($p.Url, $p.Out, $p.Referer, $UA, $false) } } }
  $got = @{}
  foreach ($r in (Invoke-Parallel $dl 8)) { $got[$r.Key] = Get-CurlResult $r }
  foreach ($p in $plan) {
    if (-not $p.Newer) { Say ($p.Label + '  ' + $(if ($bundled[$p.Key].version) { $bundled[$p.Key].version } else { 'bundle' }) + '  (from bundle)'); if ($p.Kind -eq 'inven') { $invenFromBundle[$p.Key] = $true }; continue }
    if ($p.Kind -eq 'inven') { continue }  # step 4 downloads it
    $g = $got[$p.Key]
    if (-not $p.Ok -or -not $g -or $g.Code -ne 0 -or $g.Length -le 0) { throw ('download failed: ' + $p.Url + ' (' + $p.Label + ')') }
    Say ($p.Label + '  ' + $p.Version + '  (newer than bundle, downloaded)')
    $zipList += $p.Out
  }
} else {
  $dl = @()
  foreach ($p in $plan) { if ($p.Kind -ne 'inven' -and $p.Ok) { $dl += @{ Key = $p.Key; Script = $curlScript; Args = @($p.Url, $p.Out, $p.Referer, $UA, $false) } } }
  $got = @{}
  foreach ($r in (Invoke-Parallel $dl 8)) { $got[$r.Key] = Get-CurlResult $r }
  foreach ($p in $plan) {
    if ($p.Kind -eq 'inven') { continue }
    if (-not $p.Ok) { throw $p.Error }
    $g = $got[$p.Key]
    if (-not $g -or $g.Code -ne 0 -or $g.Length -le 0) { throw ('download failed: ' + $p.Url) }
    Say ($p.Label + '  ' + $p.Version)
    $zipList += $p.Out
  }
}

# ---- 3. extract and copy (never QuestieTrace, retail GatherMate2 storage, movement speed addons) ----
$skip = '^(ForeverLayerHop|QuestieTrace|GatherMate2Storage_.*|MovementSpeed|WidgetTools|WidgetToolbox.*|DruidResources|DenoNameplate|TheForeverEra|Baganator|Syndicator|Polestar_(deDE|esES|esMX|frFR|ptBR|ruRU|trTR|zhCN|zhTW))$'
if (-not $useTugs) { $skip = $skip.Replace('^(', '^(Guidelime|GuideLime_TUGs_Forever|') }
if ($bundleOk) {
  # bundle copies first; addons newer than the bundle are copied over them from their own zip below
  $refreshed = @{}
  foreach ($p in $plan) { if ($p.Newer -and $bundled[$p.Key]) { foreach ($f in @($bundled[$p.Key].folders)) { $refreshed[[string]$f] = $true } } }
  foreach ($sub in (Get-ChildItem -LiteralPath $bundleAddOns -Directory)) {
    if ($sub.Name -match $skip -or $refreshed.ContainsKey($sub.Name)) { continue }
    if ($sub.Name -eq 'DruidMacros') { continue }  # step 7 always installs DruidMacros from this repo
    Copy-Item -LiteralPath $sub.FullName -Destination $ao -Recurse -Force
  }
}
foreach ($zip in $zipList) {
  $dir = Join-Path $ext ([IO.Path]::GetFileNameWithoutExtension($zip))
  if (Test-Path $dir) { Remove-Item $dir -Recurse -Force -Confirm:$false }
  [IO.Compression.ZipFile]::ExtractToDirectory($zip, $dir)
  foreach ($sub in (Get-ChildItem $dir -Directory)) {
    if ($sub.Name -notmatch $skip) { Copy-Item $sub.FullName -Destination $ao -Recurse -Force }
  }
}
foreach ($sub in (Get-ChildItem $ao -Directory)) {
  if ($sub.Name -match $skip) {
    $keep = Join-Path $stage 'removed_addons'
    New-Item -ItemType Directory -Force $keep | Out-Null
    Copy-Item $sub.FullName -Destination $keep -Recurse -Force
    Remove-Item $sub.FullName -Recurse -Force -Confirm:$false
    Say ('removed forbidden addon (backup kept in staging): ' + $sub.Name)
  }
}

# ---- 4. party finder (Inven attachment; AutoHotkey scripts are not copied) ----
try {
  foreach ($n in 'FindParty', 'MessageQueue') {
    $zp = Join-Path $zips ($n + '.zip')
    if ($bundleOk -and $invenFromBundle[$n]) {
      $src = Join-Path $bundleAddOns $n
      if (-not (Test-Path -LiteralPath $src)) { throw ($n + ' missing from bundle') }
      $dst = Join-Path $ao $n
      New-Item -ItemType Directory -Force $dst | Out-Null
      Get-ChildItem -LiteralPath $src | Where-Object { $_.Extension -ne '.ahk' } | Copy-Item -Destination $dst -Recurse -Force
      continue
    }
    Get-File ('https://upload3.inven.co.kr/upload/2026/10/02/bbs/' + $n + '.zip') $zp 'https://www.inven.co.kr/board/wow/6569/360'
    $dir = Join-Path $ext ('inven_' + $n)
    if (Test-Path $dir) { Remove-Item $dir -Recurse -Force -Confirm:$false }
    [IO.Compression.ZipFile]::ExtractToDirectory($zp, $dir)
    $src = $dir; if (Test-Path (Join-Path $dir $n)) { $src = Join-Path $dir $n }
    $dst = Join-Path $ao $n
    New-Item -ItemType Directory -Force $dst | Out-Null
    Get-ChildItem $src | Where-Object { $_.Extension -ne '.ahk' } | Copy-Item -Destination $dst -Recurse -Force
  }
  Say 'FindParty + MessageQueue installed'
} catch { Say ('WARNING: party finder not installed: ' + $_.Exception.Message) }

# ---- 5. Guidelime koKR font patch ----
$mw = Join-Path $ao 'Guidelime\MainWindow.lua'
$txt = 'koKR font fix'; if (Test-Path $mw) { $txt = [IO.File]::ReadAllText($mw, $utf8) }
if ($txt -notmatch 'koKR font fix') {
  $nl = $lf; if ($txt.Contains($cr + $lf)) { $nl = $cr + $lf }
  $anchor = 'function MW.getFontPath()' + $nl
  $pos = $txt.IndexOf($anchor)
  if ($pos -ge 0) {
    $ins = $anchor + $tab + '-- koKR font fix' + $nl + $tab + 'if GetLocale() == "koKR" and STANDARD_TEXT_FONT then return STANDARD_TEXT_FONT end' + $nl
    $txt = $txt.Substring(0, $pos) + $ins + $txt.Substring($pos + $anchor.Length)
    [IO.File]::WriteAllText($mw, $txt, $utf8)
    Say 'Guidelime koKR font patch applied'
  } else { Say 'WARNING: Guidelime patch anchor not found (MW.getFontPath changed upstream)' }
}

# ---- 6. (retired 2026-12-10) ForeverLayerHop slider patch: ForeverLayerHop is no longer installed (LayerSwap only), see $skip above ----

# ---- 6b. ForeverVisibility: leave weatherDensity to ClearHorizons ----
$fvStore = Join-Path $ao 'ForeverVisibility\Store.lua'
if (Test-Path $fvStore) {
  $txt = [IO.File]::ReadAllText($fvStore, $utf8)
  if ($txt -notmatch 'ClearHorizons owns weatherDensity') {
    $nl = $lf; if ($txt.Contains($cr + $lf)) { $nl = $cr + $lf }
    $anchor = 'function ns.IsManaged(entry)' + $nl + '    local flag = ns.db and ns.db.manage[entry.key]'
    $ins = 'function ns.IsManaged(entry)' + $nl + '    -- 2026-11-28: ClearHorizons owns weatherDensity and RAIDweatherDensity' + $nl + '    if entry and entry.key == "weatherDensity" then return false end' + $nl + '    local flag = ns.db and ns.db.manage[entry.key]'
    if ($txt.Contains($anchor)) {
      $bak = Join-Path $stage 'backup_ForeverVisibility'
      New-Item -ItemType Directory -Force $bak | Out-Null
      Copy-Item $fvStore $bak -Force
      [IO.File]::WriteAllText($fvStore, $txt.Replace($anchor, $ins), $utf8)
      Say 'ForeverVisibility weatherDensity left to ClearHorizons (Store.lua backup in staging)'
    } else {
      # 2026-12-17: ForeverVisibility 0.26.6 ships a compiled Store.lua (ns.IsManaged = function(entry)).
      $anchor2 = 'ns.IsManaged = function(entry)' + $nl
      if ($txt.Contains($anchor2)) {
        $ins2 = $anchor2 + '    -- 2026-12-17: ClearHorizons owns weatherDensity and RAIDweatherDensity (ForeverVisibility 0.26.6 compiled form of IsManaged)' + $nl + '    if entry and entry.key == "weatherDensity" then return false end' + $nl
        $bak = Join-Path $stage 'backup_ForeverVisibility'
        New-Item -ItemType Directory -Force $bak | Out-Null
        Copy-Item $fvStore $bak -Force
        [IO.File]::WriteAllText($fvStore, $txt.Replace($anchor2, $ins2), $utf8)
        Say 'ForeverVisibility weatherDensity left to ClearHorizons (0.26.6 compiled Store.lua; backup in staging)'
      } else { Say 'WARNING: ForeverVisibility IsManaged anchor not found; weather overlap may remain' }
    }
  } else { Say 'ForeverVisibility weatherDensity already left to ClearHorizons' }
} else { Say 'WARNING: ForeverVisibility Store.lua not found, weather patch skipped' }


# ---- 6c. ForeverVisibility: leave brightness/contrast/gamma to Iris ----
$fvStore = Join-Path $ao 'ForeverVisibility\Store.lua'
if ((Test-Path $fvStore) -and (Test-Path (Join-Path $ao 'Iris'))) {
  $txt = [IO.File]::ReadAllText($fvStore, $utf8)
  if ($txt -notmatch 'Iris owns brightness') {
    $nl = $lf; if ($txt.Contains($cr + $lf)) { $nl = $cr + $lf }
    $anchor = '    if entry and entry.key == "weatherDensity" then return false end' + $nl + '    local flag = ns.db and ns.db.manage[entry.key]'
    $ins = '    if entry and entry.key == "weatherDensity" then return false end' + $nl + '    -- 2026-11-30: Iris owns Brightness, Contrast and Gamma' + $nl + '    if entry and (entry.key == "brightness" or entry.key == "contrast" or entry.key == "gamma") then return false end' + $nl + '    local flag = ns.db and ns.db.manage[entry.key]'
    if ($txt.Contains($anchor)) {
      $bak = Join-Path $stage 'backup_ForeverVisibility'
      New-Item -ItemType Directory -Force $bak | Out-Null
      Copy-Item $fvStore $bak -Force
      [IO.File]::WriteAllText($fvStore, $txt.Replace($anchor, $ins), $utf8)
      Say 'ForeverVisibility brightness/contrast/gamma left to Iris (Store.lua backup in staging)'
    } else {
      # 2026-12-17: 0.26.6 compiled Store.lua: insert right after the weatherDensity early return added by 6b.
      $anchor2 = '    if entry and entry.key == "weatherDensity" then return false end' + $nl
      if ($txt.Contains($anchor2)) {
        $ins2 = $anchor2 + '    -- 2026-12-17: Iris owns Brightness, Contrast and Gamma' + $nl + '    if entry and (entry.key == "brightness" or entry.key == "contrast" or entry.key == "gamma") then return false end' + $nl
        $bak = Join-Path $stage 'backup_ForeverVisibility'
        New-Item -ItemType Directory -Force $bak | Out-Null
        if (-not (Test-Path (Join-Path $bak 'Store.lua'))) { Copy-Item $fvStore $bak -Force }
        [IO.File]::WriteAllText($fvStore, $txt.Replace($anchor2, $ins2), $utf8)
        Say 'ForeverVisibility brightness/contrast/gamma left to Iris (0.26.6 compiled Store.lua; backup in staging)'
      } else { Say 'WARNING: ForeverVisibility IsManaged Iris anchor not found; picture-cvar overlap may remain' }
    }
  } else { Say 'ForeverVisibility brightness/contrast/gamma already left to Iris' }
} elseif (Test-Path $fvStore) { Say 'WARNING: Iris folder missing, brightness overlap patch skipped' }

# ---- 6d. Polestar ground trail ON by default (2026-12-10, user request) ----
# Polestar 0.4.5 ships W.DEFAULTS enabled = false in Polestar\Nav\WorldTrail.lua (setting nav.worldTrail,
# account-wide PolestarDB.settings.nav.worldTrail; a value equal to the default is not stored).
# Idempotent: does nothing when the default is already true. SavedVariables are not touched here: a stored
# ["worldTrail"] = false would be the player turning it off in-game, and that choice is kept.
$wt = Join-Path $ao 'Polestar\Nav\WorldTrail.lua'
if (Test-Path $wt) {
  $txt = [IO.File]::ReadAllText($wt, $utf8)
  $nl = $lf; if ($txt.Contains($cr + $lf)) { $nl = $cr + $lf }
  $off = 'W.DEFAULTS = {' + $nl + $tab + 'enabled = false,'
  $on = 'W.DEFAULTS = {' + $nl + $tab + 'enabled = true,'
  if ($txt.Contains('W.DEFAULTS = {' + $nl + $tab + '-- 2026-12-10 setup patch: ground trail ON by default (user request)') -or $txt.Contains($on)) {
    Say 'Polestar ground trail default is already ON'
  } elseif ($txt.Contains($off)) {
    $bak = Join-Path $stage 'backup_Polestar_WorldTrail'
    New-Item -ItemType Directory -Force $bak | Out-Null
    Copy-Item $wt -Destination $bak -Force
    $ins = 'W.DEFAULTS = {' + $nl + $tab + '-- 2026-12-10 setup patch: ground trail ON by default (user request)' + $nl + $tab + 'enabled = true,'
    [IO.File]::WriteAllText($wt, $txt.Replace($off, $ins), $utf8)
    Say 'Polestar ground trail set ON by default (WorldTrail.lua backup in staging\backup_Polestar_WorldTrail)'
  } else {
    Say 'WARNING: Polestar WorldTrail.lua W.DEFAULTS anchor not found (upstream changed); ground trail default not patched'
  }
} else { Say 'Polestar Nav\WorldTrail.lua not found; ground trail default patch skipped' }

# ---- 6e. ClearHorizons: stop the volumeFogLevel OnUpdate flip (FPS drop, 2026-12-24 PC-008) ----
# ClearHorizons v1.1.3 flips volumeFogLevel between 0 and 1 every few frames from an OnUpdate in Apply().
# Each change makes the client log "Render Settings Changed" (gx.log, about every 140 ms on PC-008) and
# rebuild render settings, which dropped FPS to about 13-14. This patch makes Apply() restore the real
# fog level and never start the pulse. Weather clearing (ApplyWeather / EnforceWeather) is not touched.
# Idempotent: does nothing when the patch comment is already present. CRLF/LF safe. UTF-8 without BOM.
$chLua = Join-Path $ao 'ClearHorizons\ClearHorizons.lua'
if (Test-Path $chLua) {
  $txt = [IO.File]::ReadAllText($chLua, $utf8)
  $mark = '-- Patched: disable volumeFogLevel OnUpdate flip (prevents Render Settings Changed FPS drop)'
  if ($txt.Contains($mark)) {
    Say 'ClearHorizons volumeFogLevel flip already disabled'
  } else {
    $nl = $lf; if ($txt.Contains($cr + $lf)) { $nl = $cr + $lf }
    $anchor = 'local function Apply()' + $nl + $tab + 'pulse:SetScript("OnUpdate", nil)' + $nl + $tab + 'if not db.enabled then return RestoreLevel() end'
    $repl = 'local function Apply()' + $nl + $tab + 'pulse:SetScript("OnUpdate", nil)' + $nl + $tab + $mark + $nl + $tab + 'if true then return RestoreLevel() end'
    if ($txt.Contains($anchor)) {
      $bak = Join-Path $stage 'backup_ClearHorizons'
      New-Item -ItemType Directory -Force $bak | Out-Null
      Copy-Item $chLua -Destination $bak -Force
      $i = $txt.IndexOf($anchor)
      $txt = $txt.Substring(0, $i) + $repl + $txt.Substring($i + $anchor.Length)
      [IO.File]::WriteAllText($chLua, $txt, $utf8)
      Say 'ClearHorizons volumeFogLevel flip disabled (ClearHorizons.lua backup in staging\backup_ClearHorizons)'
    } else {
      Say 'WARNING: ClearHorizons Apply() anchor not found (upstream changed); fog flip patch not applied'
    }
  }
} else { Say 'ClearHorizons\ClearHorizons.lua not found; fog flip patch skipped' }

# ---- 6f. PvP addons: Spy Forever, Forever DR, MiniAuras defaults (2026-12-25, user approved) ----
# Changes defaults only, so anything the user sets in game wins. Spy: sound on the Master channel, at most
# 8 rows. Forever DR: next duration as text (50% / 25% / IMM), bigger target icons, smaller nameplate icons.
# MiniAuras: only the Alerts module stays on (GodJohnson and the default nameplates already show the rest),
# no starter aura icons, and Blizzard nameplate settings are left alone.
# Idempotent: does nothing when the patch comment is already present. UTF-8 without BOM.
$pvpMark = '-- 2026-12-25 setup patch (PvP defaults, wowforever/setup.ps1)'
$pvpPatches = @(
  @{ Name = 'Spy'; File = 'Spy\Spy.lua'; Anchor = 'SM:Register("statusbar", "Flat"'; Lines = @(
    'Default_Profile.profile.SoundChannel = "Master"',
    'Default_Profile.profile.ResizeSpyLimit = 8') },
  @{ Name = 'ForeverDR'; File = 'ForeverDR\Store.lua'; Anchor = 'rules = {' + $lf + '    x = {-3000, 3000},'; Lines = @(
    'defaults.stackStyle = "next"',
    'defaults.iconSize = 40',
    'defaults.plateSize = 26') },
  @{ Name = 'MiniAuras'; File = 'MiniAuras\Config\Defaults.lua'; Anchor = 'addon.Config.Defaults = dbDefaults'; Lines = @(
    'for name, module in pairs(dbDefaults.Modules) do',
    '  if name ~= "Alerts" and type(module.Enabled) == "table" then',
    '    for context in pairs(module.Enabled) do module.Enabled[context] = false end',
    '  end',
    'end',
    'dbDefaults.Modules.PersonalAuras.SeededDefaults = true',
    'dbDefaults.ConfigureBlizzardNameplates = false') }
)
foreach ($pp in $pvpPatches) {
  $pf = Join-Path $ao $pp.File
  if (-not (Test-Path $pf)) { Say ('WARNING: ' + $pp.File + ' not found; PvP defaults not applied'); continue }
  $txt = [IO.File]::ReadAllText($pf, $utf8)
  if ($txt.Contains($pvpMark)) { Say ($pp.Name + ' PvP defaults already applied'); continue }
  $nl = $lf; $anchor = $pp.Anchor
  if ($txt.Contains($cr + $lf)) { $nl = $cr + $lf; $anchor = $anchor.Replace($lf, $nl) }
  $i = $txt.IndexOf($anchor)
  if ($i -lt 0) { Say ('WARNING: ' + $pp.Name + ' defaults anchor not found (upstream changed); PvP defaults not applied'); continue }
  $bak = Join-Path $stage ('backup_' + $pp.Name)
  New-Item -ItemType Directory -Force $bak | Out-Null
  Copy-Item $pf -Destination $bak -Force
  $txt = $txt.Substring(0, $i) + $pvpMark + $nl + ($pp.Lines -join $nl) + $nl + $txt.Substring($i)
  [IO.File]::WriteAllText($pf, $txt, $utf8)
  Say ($pp.Name + ' PvP defaults applied')
}

# ---- 7. DruidMacros (this repo: macros + keybinds; never an older pinned zip) ----
$dm = Join-Path $ao 'DruidMacros'
New-Item -ItemType Directory -Force $dm | Out-Null
foreach ($n in 'DruidMacros.lua', 'DruidMacros.toc') { Get-File ($RAW + '/DruidMacros/' + $n) (Join-Path $dm $n) $null }
$ver = (Select-String -Path (Join-Path $dm 'DruidMacros.toc') -Pattern '^## Version:\s*(.+)$' | Select-Object -First 1).Matches[0].Groups[1].Value
$luaMd5 = (Get-FileHash (Join-Path $dm 'DruidMacros.lua') -Algorithm MD5).Hash.ToLower()
$tocMd5 = (Get-FileHash (Join-Path $dm 'DruidMacros.toc') -Algorithm MD5).Hash.ToLower()
Say ('DruidMacros ' + $ver + '  lua=' + $luaMd5 + '  toc=' + $tocMd5)
$need = [version]'6.0'
$got = $null; [void][version]::TryParse($ver, [ref]$got)
if (-not $got -or $got -lt $need) { throw ('DruidMacros in this repo is ' + $ver + ', need 6.0 or newer') }

# ---- 8. TUGs solo guides: drop dungeon / instance quests everywhere, elite quests in guides from level 20,
#         quests that need a removed quest first, and the dungeon-only instruction lines ----
$soloAll = '17,166,167,168,214,350,373,377,386,387,388,389,391,392,393,394,395,396,434,704,709,721,722,723,724,725,726,727,971,1050,1139,1198,1199,1200,1275,1360,2040,2198,2199,2200,2201,2204,2240,2278,2279,2361,2398,2418,2439,2745,2746,2768,2864,2865,2922,2923,2924,2925,2926,2927,2928,2929,2930,2931,2963,3042,3527,3801,3802,4024,4123,4126,4128,4241,4262,4286,4341,5848,92415,95161,95189,95195,95250,95647,95737,95772,96393,96394,96395,96403'
$soloElite = '19,55,115,169,193,197,208,228,248,303,304,474,543,628,630,631,632,633,634,682,684,685,694,695,696,697,706,717,762,779,1380,1448,1449,1450,2879,2942,2943,2944,2946,2954,2964,2977,3181,3182,3201,3372,3452,3453,3454,3462,3463,3481,3566,4023,4182,4183,4184,4185,4186,4223,4224,5153,5154,5156,5168,5181,5210,6025,6182,6183,6184,6185,7701,95999'
$soloDrop = 'Start looking for a Halls of Thanes group|CAREFUL, the endboss FEARS|Use the lever right next to the Quest you just accepted|I suggest to do RoL now|Look for a group for deadmines|The first 2 quests are in the cave but before the dungeon|Do the dungeon now. The endboss drops|Either use Hearthstone now OR run out and turnin the quests: The Defias|As a Group do Ruuzel|If you do NOT have the stockade quests|We will turn in the other 2 dungeons quests|Search for people to do the Elite quests with|are pretty hard quests solo. I usually skip them|Start looking for a BFD dungeon group|You do BFD now|in a group, do the follow up ELITE|in a group, accept the follow up ELITE|If you are in a group, do the follow-up elite quest|If you dont intent to do Uldaman|Now do Uldaman quests|Go further into Uldaman|If you havent found|Do a full run of Uldaman|Run into the room with Ironaya|Take the Gni|In the same Room as the dwarves there is an Urn|In the Room with Galgann Firehammer|Kill Grimlok, loot the Sapphire|BUY: 5 Silver Bars|If youre not doing brd, fly to Ironforge|Were going into BRD soon|Run back to the Blackrock go into the middle part|If youre in a group do the next step,if not skip it|The next quest requires you to interact with a corpse downstairs'
$al = Join-Path $ao 'GuideLime_TUGs_Forever\TUGs\Alliance'
$bk = $al + '_backup_original'
if (Test-Path $al) {
  New-Item -ItemType Directory -Force $bk | Out-Null
  Copy-Item (Join-Path $al '*.lua') $bk -Force
  $setAll = @{}; foreach ($q in $soloAll.Split(',')) { $setAll[$q] = 1 }
  $setElite = @{}; foreach ($q in $soloElite.Split(',')) { $setElite[$q] = 1 }
  $dropList = $soloDrop.Split('|')
  $rx = [regex]'\[Q[A-Z]{1,2}\s*(\d+)[^\]]*\]'
  $total = 0; $changed = 0
  foreach ($file in (Get-ChildItem -LiteralPath $bk -Filter *.lua)) {
    $raw = [IO.File]::ReadAllText($file.FullName, $utf8)
    $nl = $lf; if ($raw.Contains($cr + $lf)) { $nl = $cr + $lf }
    $level = 0; $m = [regex]::Match($raw, '\[N\s*(\d+)'); if ($m.Success) { $level = [int]$m.Groups[1].Value }
    $kept = New-Object System.Collections.ArrayList
    $removed = 0
    foreach ($line in ($raw -split '\r?\n')) {
      $tags = $rx.Matches($line); $drop = $false; $new = $line
      if ($tags.Count -gt 0) {
        $gone = @()
        foreach ($tg in $tags) {
          $id = $tg.Groups[1].Value
          if ($setAll.ContainsKey($id) -or ($level -ge 20 -and $setElite.ContainsKey($id))) { $gone += $tg }
        }
        if ($gone.Count -eq $tags.Count) { $drop = $true } else { foreach ($tg in $gone) { $new = $new.Replace($tg.Value, '') } }
      } else {
        foreach ($w in $dropList) { if ($line.Contains($w)) { $drop = $true } }
      }
      if ($drop) { $removed++ } else { [void]$kept.Add($new) }
    }
    if ($removed -gt 0 -and @($kept | Where-Object { $rx.IsMatch($_) }).Count -eq 0) {
      $shell = New-Object System.Collections.ArrayList
      foreach ($k in $kept) {
        if ($k -match '^(Guidelime\.registerGuide\(|\[\[|\]\]|\[(GA|N|NX|D)[ \d]|Thanks for using|$)') { [void]$shell.Add($k) } else { $removed++ }
      }
      $kept = $shell
    }
    [IO.File]::WriteAllText((Join-Path $al $file.Name), ($kept -join $nl), $utf8)
    if ($removed -gt 0) { $changed++; $total += $removed }
  }
  Say ('TUGs solo guides rebuilt: ' + $total + ' lines removed in ' + $changed + ' files (originals in Alliance_backup_original)')
} else { Say 'WARNING: TUGs Alliance folder not found, solo patch skipped' }

# ---- 9. SavedVariables (only with the game closed, only once the files exist) ----
if ($running) {
  Say 'The game is running: SavedVariables were not touched. Close the game and run this again for the GodJohnson arrow setting, the Polestar gear weights (Questing), the Polestar hand-off to Shortest Path Forever and ForeverVisibility weatherDensity unmanage.'
} else {
  $svs = @(Get-ChildItem (Join-Path $wow 'WTF\Account') -Recurse -Filter 'GodJohnsonGoldBorder.lua' -ErrorAction SilentlyContinue | Where-Object { $_.DirectoryName -like '*SavedVariables' })
  if ($svs.Count -eq 0) { Say 'GodJohnson settings file does not exist yet. Log in once, close the game, then run this again.' }
  foreach ($sv in $svs) {
    $old = [IO.File]::ReadAllText($sv.FullName, $utf8)
    $new = [regex]::Replace($old, '(\["frontArrow"\]\s*=\s*)true', '$1false')
    $new = [regex]::Replace($new, '(\["navigationArrowDisabled"\]\s*=\s*)false', '$1true')
    if ($new -ne $old) {
      $svb = Join-Path $stage 'sv_backup'
      New-Item -ItemType Directory -Force $svb | Out-Null
      Copy-Item $sv.FullName -Destination $svb -Force
      [IO.File]::WriteAllText($sv.FullName, $new, $utf8)
      Say 'GodJohnson 3D arrow turned off (backup in staging\sv_backup)'
    } elseif ($old -match '\["frontArrow"\]\s*=\s*false') {
      Say 'GodJohnson 3D arrow already off'
    } else {
      Say 'GodJohnson arrow keys not found in the settings file: turn the 3D arrow off in the GodJohnson options instead'
    }
  }
  $pvs = @(Get-ChildItem (Join-Path $wow 'WTF\Account') -Recurse -Filter 'Polestar.lua' -ErrorAction SilentlyContinue | Where-Object { $_.DirectoryName -like '*SavedVariables' })
  if ($pvs.Count -eq 0) { Say 'Polestar settings file does not exist yet. Log in once, close the game, then run this again to set the gear stat weights to Questing.' }
  foreach ($sv in $pvs) {
    $old = [IO.File]::ReadAllText($sv.FullName, $utf8)
    if ($old -match '\["gear"\]\s*=\s*\{') {
      Say 'Polestar gear stat weights already stored in SavedVariables (left as is)'
      continue
    }
    $rxs = New-Object System.Text.RegularExpressions.Regex('(?m)^(\["settings"\]\s*=\s*\{)')
    $new = $rxs.Replace($old, ('$1' + $lf + '["gear"] = { ["mode"] = { ["DRUID"] = "questing" } },'), 1)
    if ($new -ne $old) {
      $svb = Join-Path $stage 'sv_backup'
      New-Item -ItemType Directory -Force $svb | Out-Null
      Copy-Item $sv.FullName -Destination $svb -Force
      [IO.File]::WriteAllText($sv.FullName, $new, $utf8)
      Say 'Polestar gear stat weights set to Questing for Druid (backup in staging\sv_backup)'
    } else {
      Say 'WARNING: could not find the settings table in Polestar.lua; set Gear weights to Questing in the Polestar options'
    }
  }
  # 2026-12-12 (2-21): Polestar "Hand guiding to Shortest Path Forever" (nav.spfHandoff, default off) ON, so routes are
  # always planned by ShortestPathForever. While handed off, Polestar hides its own arrow, route lines, trail dots and
  # ground trail (Nav.HandedOff), so only ShortestPathForever's route shows. Only the account file has ["settings"].
  foreach ($sv in $pvs) {
    $old = [IO.File]::ReadAllText($sv.FullName, $utf8)
    if ($old -notmatch '(?m)^\["settings"\]\s*=\s*\{') { continue }
    if ($old -match '\["spfHandoff"\]\s*=\s*true') { Say 'Polestar hand guiding to Shortest Path Forever already on'; continue }
    $nlh = if ($old.Contains("`r`n")) { "`r`n" } else { $lf }
    if ($old -match '\["spfHandoff"\]\s*=\s*false') {
      $new = [regex]::Replace($old, '(\["spfHandoff"\]\s*=\s*)false', '${1}true', 1)
    } else {
      $si = $old.IndexOf("`n[`"settings`"] = {")
      $ni = if ($si -ge 0) { $old.IndexOf("`n[`"nav`"] = {", $si) } else { -1 }
      if ($ni -ge 0) {
        $ins = $ni + "`n[`"nav`"] = {".Length
        $new = $old.Substring(0, $ins) + $nlh + '["spfHandoff"] = true,' + $old.Substring($ins)
      } else {
        $rxn = New-Object System.Text.RegularExpressions.Regex('(?m)^(\["settings"\]\s*=\s*\{)')
        $new = $rxn.Replace($old, ('$1' + $nlh + '["nav"] = { ["spfHandoff"] = true },'), 1)
      }
    }
    if ($new -ne $old) {
      $svb = Join-Path $stage 'sv_backup'
      New-Item -ItemType Directory -Force $svb | Out-Null
      if (-not (Test-Path (Join-Path $svb $sv.Name))) { Copy-Item $sv.FullName -Destination $svb -Force }
      [IO.File]::WriteAllText($sv.FullName, $new, $utf8)
      Say 'Polestar hand guiding to Shortest Path Forever turned on (backup in staging\sv_backup)'
    } else {
      Say 'WARNING: could not find the settings table in Polestar.lua; turn on Settings > Integrations > Hand guiding to Shortest Path Forever in Polestar'
    }
  }
  $fvs = @(Get-ChildItem (Join-Path $wow 'WTF\Account') -Recurse -Filter 'ForeverVisibility.lua' -ErrorAction SilentlyContinue | Where-Object { $_.DirectoryName -like '*SavedVariables' })
  if ($fvs.Count -eq 0) { Say 'ForeverVisibility settings file does not exist yet. Log in once, close the game, then run this again to unmanage weatherDensity.' }
  foreach ($sv in $fvs) {
    $old = [IO.File]::ReadAllText($sv.FullName, $utf8)
    if ($old -match '\["manage"\][\s\S]{0,400}?\["weatherDensity"\]\s*=\s*false') {
      Say 'ForeverVisibility weatherDensity already unmanaged in SavedVariables'
      continue
    }
    $new = [regex]::Replace($old, '(\["manage"\]\s*=\s*\{)', ('$1' + $lf + '["weatherDensity"] = false,'))
    if ($new -ne $old) {
      $svb = Join-Path $stage 'sv_backup'
      New-Item -ItemType Directory -Force $svb | Out-Null
      Copy-Item $sv.FullName -Destination $svb -Force
      [IO.File]::WriteAllText($sv.FullName, $new, $utf8)
      Say 'ForeverVisibility weatherDensity unmanaged in SavedVariables (backup in staging\sv_backup)'
    } else {
      Say 'WARNING: could not add weatherDensity=false to ForeverVisibility manage table'
    }
  }
}

# ---- 10. summary ----
Say '--- installed ---'
foreach ($sub in (Get-ChildItem $ao -Directory | Sort-Object Name)) {
  if ($sub.Name -like 'GodJohnsonFontChoice*') { continue }
  $v = ''
  foreach ($toc in (Get-ChildItem $sub.FullName -Filter *.toc)) {
    if (Select-String -Path $toc.FullName -Pattern '^## Interface:.*16001' -Quiet) {
      $hit = Select-String -Path $toc.FullName -Pattern '^## Version:\s*(.+)$' | Select-Object -First 1
      if ($hit) { $v = $hit.Matches[0].Groups[1].Value.Trim() }
    }
  }
  Say ('  ' + $sub.Name + '  ' + $v)
}
Say 'Done. Restart the game completely (a /reload does not load new addon folders), enable every addon on the character screen,'
Say 'then log in on the druid: DruidMacros builds the macros and action bars after 3 seconds.'
}
