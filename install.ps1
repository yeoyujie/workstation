# Set up this machine from the workstation repo on Windows. No clone needed:
#   irm https://workstation.yeoyujie.workers.dev | iex
# With an option: & ([scriptblock]::Create((irm <same url>))) -Defaults
# Safe to re-run.
# Every tool is a mise module (.config\mise\config.<name>.toml). The defaults are listed in
# .config\mise\miserc.toml; a machine that picks something else keeps its own list in
# miserc.local.toml. With no options in an interactive console, a checklist opens with this
# machine's modules ticked: up/down or j/k move, space toggles, a = all/none, d = defaults,
# enter installs, q quits.
#   -Yes       no checklist: keep this machine's modules (also when not run interactively)
#   -Defaults  no checklist: the default modules, and follow them as they change
#   -All       no checklist: every module
#   -None      no checklist: no modules (mise and shell setup only)
#   -Modules go,node  no checklist: exactly these modules
param(
    [switch]$Yes,
    [switch]$Defaults,
    [switch]$All,
    [switch]$None,
    [string[]]$Modules
)
$ErrorActionPreference = 'Stop'

function Info($msg) { Write-Host "==> $msg" -ForegroundColor Blue }

$repoUrl = if ($env:WORKSTATION_REPO) { $env:WORKSTATION_REPO } else { 'https://github.com/yeoyujie/workstation.git' }   # or a fork
$configDir = Join-Path $HOME '.config\mise'

# The module list comes from a throwaway copy of the repo, before changing anything. mise keeps its
# own checkout ($checkout) and links ~/.config/mise into it; a machine is set up when it does.
$dataDir = if ($env:MISE_DATA_DIR) { $env:MISE_DATA_DIR } else { Join-Path $env:LOCALAPPDATA 'mise' }
$checkout = Join-Path $dataDir 'bootstrap-repo'
function IsSetUp {
    $link = Get-Item $configDir -Force -ErrorAction SilentlyContinue
    if (-not ($link -and $link.LinkType)) { return $false }
    $target = [IO.Path]::GetFullPath((@($link.Target)[0] -replace '^\\\\\?\\', '')).TrimEnd('\')
    $target -eq [IO.Path]::GetFullPath((Join-Path $checkout '.config\mise')).TrimEnd('\')
}
# Pick up PATH changes from winget installs without opening a new terminal.
function RefreshPath {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}
# git fetches the repo, here and in mise bootstrap. Windows doesn't ship it.
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Info 'Installing Git'
    winget install --id Git.Git --exact --accept-source-agreements --accept-package-agreements
    RefreshPath
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'could not install Git: winget install Git.Git, then run this again' }
}
$tmp = Join-Path ([IO.Path]::GetTempPath()) "workstation-$PID"
git clone -q --depth 1 $repoUrl $tmp
if ($LASTEXITCODE -ne 0) { throw "could not read $repoUrl" }
$repoConfig = Join-Path $tmp '.config\mise'
$defaultsFile = Join-Path $repoConfig 'miserc.toml'   # shared default modules (`env`), committed
$miserc = Join-Path $tmp 'miserc.local.toml'          # this run's choice, saved into the config at the end
# This machine's own choice (`env`) from an earlier run, ignored by git.
$saved = if (IsSetUp) { Join-Path $configDir 'miserc.local.toml' } else { $null }

# What can be installed: config.<name>.toml, line 1 "# Section | description | size | systems".
# Systems is optional: macos, linux (WSL too), windows. Others don't see the module.
$items = @()
foreach ($f in Get-ChildItem $repoConfig -Filter 'config.*.toml' | Where-Object { $_.Name -notlike '*local*' } | Sort-Object Name) {
    $parts = @(((Get-Content $f.FullName -TotalCount 1) -replace '^#\s*', '') -split '\|' | ForEach-Object { $_.Trim() })
    if ($parts.Count -gt 3 -and ($parts[3] -split '\s+') -notcontains 'windows') { continue }
    $items += [pscustomobject]@{ Name = ($f.Name -replace '^config\.', '' -replace '\.toml$', ''); Section = $parts[0]; Desc = $parts[1]; Size = $parts[2]; Ticked = $false }
}
# The name column fits the longest module name, so every row lines up.
$nameWidth = [Math]::Max(4, ($items | ForEach-Object { $_.Name.Length } | Measure-Object -Maximum).Maximum)

# Display order: sections alphabetically. The cursor moves through $order.
$rows = @()
foreach ($s in ($items | ForEach-Object { $_.Section } | Sort-Object -Unique)) {
    $rows += $s
    $rows += @($items | Where-Object { $_.Section -eq $s })
}
$order = @($rows | Where-Object { $_ -isnot [string] })

# `env` from a miserc file, or $null when the file has no env key.
function ReadEnv($path) {
    if (-not (Test-Path $path)) { return $null }
    $envLine = Select-String -Path $path -Pattern '^env\s*=' | Select-Object -First 1
    if (-not $envLine) { return $null }
    , @(($envLine.Line -replace '^env\s*=\s*', '' -replace '[\[\]" ]', '') -split ',' | Where-Object { $_ })
}
$defaultEnv = ReadEnv $defaultsFile
if ($null -eq $defaultEnv) { $defaultEnv = @() }
# This machine's modules: its own env if it set one (even an empty one), else the defaults.
$current = if ($saved) { ReadEnv $saved } else { $null }
if ($null -eq $current) { $current = $defaultEnv }
foreach ($m in $items) { $m.Ticked = $current -contains $m.Name }
function SetDefaults { foreach ($m in $items) { $m.Ticked = $defaultEnv -contains $m.Name } }

# "Selected: 10 modules, about 1.6 GB" (sizes in MB, 1 GB = 1024 MB).
function SelectedSummary {
    $ticked = @($items | Where-Object { $_.Ticked })
    $mb = 0
    foreach ($t in $ticked) { if ($t.Size -match '^(\d+) MB$') { $mb += [int]$Matches[1] } }
    $amount = if ($mb -ge 1024) { '{0:0.0} GB' -f ([Math]::Floor($mb * 10 / 1024) / 10) } else { "$mb MB" }
    $noun = if ($ticked.Count -eq 1) { 'module' } else { 'modules' }
    "Selected: $($ticked.Count) $noun, about $amount"
}

# Checklist
function Pick {
    if (-not $order.Count) { return }
    $n = $order.Count; $cur = 0
    $width = [Math]::Max(40, [Console]::WindowWidth - 1)
    function Line($text, $style) {
        $text = $text.PadRight($width).Substring(0, $width)
        switch ($style) {
            'cursor' { Write-Host $text -ForegroundColor Black -BackgroundColor Gray }
            'heading' { Write-Host $text -ForegroundColor Cyan }
            'dim' { Write-Host $text -ForegroundColor DarkGray }
            default { Write-Host $text }
        }
    }
    function Draw {
        Line 'Pick tools (d resets to the defaults)'
        Line (('        {0} {1,7}  {2}' -f 'Tool'.PadRight($nameWidth), 'Size', 'What')) 'dim'
        foreach ($row in $rows) {
            if ($row -is [string]) { Line $row 'heading'; continue }
            $isCur = [object]::ReferenceEquals($row, $order[$cur])
            $mark = if ($row.Ticked) { '[x]' } else { '[ ]' }
            $prefix = if ($isCur) { '  > ' } else { '    ' }
            $style = if ($isCur) { 'cursor' } else { $null }
            Line ('{0}{1} {2} {3,7}  {4}' -f $prefix, $mark, $row.Name.PadRight($nameWidth), $row.Size, $row.Desc) $style
        }
        Line (SelectedSummary)
        Line 'up/down move  space toggle  a all/none  d defaults  enter install  q quit'
    }
    $cursorVisible = [Console]::CursorVisible
    [Console]::CursorVisible = $false
    try {
        Draw
        $top = [Console]::CursorTop - ($rows.Count + 4)
        while ($true) {
            $key = [Console]::ReadKey($true)
            switch ($key.Key) {
                'UpArrow' { $cur = ($cur - 1 + $n) % $n }
                'K' { $cur = ($cur - 1 + $n) % $n }
                'DownArrow' { $cur = ($cur + 1) % $n }
                'J' { $cur = ($cur + 1) % $n }
                'Spacebar' { $order[$cur].Ticked = -not $order[$cur].Ticked }
                'A' {
                    $all = -not ($items | Where-Object { -not $_.Ticked })
                    foreach ($m in $items) { $m.Ticked = -not $all }
                }
                'D' { SetDefaults }
                'Enter' { return }
                'Q' { throw 'cancelled, nothing changed' }
            }
            [Console]::SetCursorPosition(0, $top)
            Draw
        }
    } finally {
        [Console]::CursorVisible = $cursorVisible
    }
}

# 0. Decide which modules to install, before changing anything.
if ($Defaults) { SetDefaults }
elseif ($All) { foreach ($m in $items) { $m.Ticked = $true } }
elseif ($None) { foreach ($m in $items) { $m.Ticked = $false } }
elseif ($Modules) {
    $wanted = @($Modules -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    foreach ($w in $wanted) {
        if (-not ($items | Where-Object { $_.Name -eq $w })) { throw "unknown module: $w (modules: $(($items | ForEach-Object Name) -join ' '))" }
    }
    foreach ($m in $items) { $m.Ticked = $wanted -contains $m.Name }
}
elseif ($Yes -or -not [Environment]::UserInteractive -or [Console]::IsInputRedirected) { }
else { Pick }
$chosen = @($order | Where-Object { $_.Ticked } | ForEach-Object { $_.Name })

# Record the choice in miserc.local.toml, keeping any other keys in the file. The same set as the
# defaults stores no env, so this machine follows miserc.toml when the defaults change.
$sameAsDefaults = -not ($items | Where-Object { $_.Ticked -ne ($defaultEnv -contains $_.Name) })
$others = @()
if ($saved -and (Test-Path $saved)) { $others = @(Get-Content $saved | Where-Object { $_ -notmatch '^env\s*=' }) }
if ($sameAsDefaults -and -not $others.Count) {
    Remove-Item $miserc -ErrorAction SilentlyContinue
} else {
    $lines = @()
    if (-not $sameAsDefaults) { $lines += "env = [$(($chosen | ForEach-Object { '"' + $_ + '"' }) -join ', ')]" }
    $lines += $others
    [IO.File]::WriteAllText($miserc, (($lines | ForEach-Object { "$_`n" }) -join ''), [Text.UTF8Encoding]::new($false))
}
# mise reads miserc.local.toml at startup, before bootstrap links the config on a first run,
# so pass the same choice for this run too.
$env:MISE_ENV = $chosen -join ','

# 1. Install mise, or update it on a re-run. mise refuses to update itself when winget installed
#    it, so winget does it. A mise installed some other way stays as it is.
if (Get-Command mise -ErrorAction SilentlyContinue) {
    Info "Updating mise $(mise --version)"
    winget upgrade --id jdx.mise --exact --accept-source-agreements --accept-package-agreements | Out-Host
    # 0x8A15002B: no newer version. Anything else (say, mise not from winget) leaves mise as it is.
    if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189) { Info "Could not update mise with winget; going on with $(mise --version)" }
    RefreshPath
} else {
    Info 'Installing mise'
    winget install --id jdx.mise --exact --accept-source-agreements --accept-package-agreements
    RefreshPath
}

# 2. bootstrap needs ~/.config/mise to be missing, empty, or already the link it makes.
#    Move anything else aside: your own config, or a link to another folder.
$existing = Get-Item $configDir -Force -ErrorAction SilentlyContinue
if ($existing -and -not (IsSetUp) -and ($existing.LinkType -or (Get-ChildItem -Force $configDir))) {
    $backup = "$configDir.bak.$(Get-Date -Format yyyyMMddHHmmss)"
    Info "Moving existing $configDir to $backup"
    Move-Item $configDir $backup
}

# 3. Activate mise in the PowerShell profile. mise bootstrap's shell activation covers only bash, zsh
#    and fish, and its [dotfiles] edits need a fixed path, while $PROFILE moves with Documents
#    (often redirected to OneDrive).
if (-not (Test-Path $PROFILE)) {
    New-Item -ItemType File -Force -Path $PROFILE | Out-Null
}
if (Select-String -Path $PROFILE -SimpleMatch 'mise activate' -Quiet) {
    Info "mise already activated in $PROFILE"
} else {
    Add-Content -Path $PROFILE -Value "`n# mise (added by workstation/install.ps1)`n(&mise activate pwsh) | Out-String | Invoke-Expression"
    Info "Added mise activation to $PROFILE"
}

# 4. A ticked module's [dotfiles] entry won't replace a regular file, such as your own VS Code
#    settings.json, and stops bootstrap.
function BackupDotfiles {
    $ErrorActionPreference = 'Continue'   # PowerShell 5.1 turns a native command's stderr into errors
    $env:MISE_CONFIG_DIR = $repoConfig
    try { $json = (mise dot status --json 2>$null) -join "`n"; $ok = $LASTEXITCODE -eq 0 }
    finally { Remove-Item Env:MISE_CONFIG_DIR -ErrorAction SilentlyContinue }
    if (-not $ok -or -not $json) { return }
    $stamp = Get-Date -Format yyyyMMddHHmmss
    foreach ($f in @(($json | ConvertFrom-Json).files)) {
        if ($f.state -ne 'differs') { continue }
        $path = if ($f.target.StartsWith('~')) { $HOME + $f.target.Substring(1) } else { $f.target }
        $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
        if ($item -and -not $item.PSIsContainer -and -not $item.LinkType) {
            Info "Moving existing $($f.target) to $($f.target).bak.$stamp"
            Move-Item -LiteralPath $path "$path.bak.$stamp"
        }
    }
}
if ($env:MISE_ENV) { BackupDotfiles }

# 5. Bootstrap: packages, tools. mise clones the repo into its own checkout on a new machine, and
#    fast-forwards that checkout on a re-run.
$names = if ($chosen.Count) { $chosen -join ' ' } else { 'none' }
Info "Installing modules: $names ($((SelectedSummary) -replace '^Selected: ', ''))"
mise bootstrap --from $repoUrl --config-dir .config/mise --update
$rc = $LASTEXITCODE

# Save the choice into the linked config, even when bootstrap stopped partway, so a re-run or
# `mise bootstrap --update` finishes the same modules.
if (IsSetUp) {
    $dest = Join-Path $configDir 'miserc.local.toml'
    if (Test-Path $miserc) { Copy-Item $miserc $dest -Force } else { Remove-Item $dest -ErrorAction SilentlyContinue }
}
Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
if ($rc -ne 0) { throw "mise bootstrap failed (exit $rc); fix the error above, then run the same command again" }

Info 'Done. Open a new terminal, then check with: mise run doctor'
Info 'Unticked a module? Its tools stay on disk until you run: mise prune'
