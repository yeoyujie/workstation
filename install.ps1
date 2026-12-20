# Set up this machine from the workstation repo on Windows. No clone needed:
#   irm https://raw.githubusercontent.com/yeoyujie/workstation/main/install.ps1 | iex
# With an option: & ([scriptblock]::Create((irm <same url>))) -Defaults
# From a clone (to edit the config): powershell -ExecutionPolicy Bypass -File .\install.ps1 [option]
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
param(
    [switch]$Yes,
    [switch]$Defaults,
    [switch]$All,
    [switch]$None
)
$ErrorActionPreference = 'Stop'

function Info($msg) { Write-Host "==> $msg" -ForegroundColor Blue }

$repoUrl = if ($env:WORKSTATION_REPO) { $env:WORKSTATION_REPO } else { 'https://github.com/yeoyujie/workstation.git' }   # or a fork
$configDir = Join-Path $HOME '.config\mise'

# Which checkout the module list comes from, before changing anything:
#   1. run from a clone (to edit the config): that clone
#   2. already set up: the checkout ~/.config/mise links into (mise's own, or your clone)
#   3. new machine: a throwaway copy, only to draw the checklist; bootstrap fetches its own
function CheckoutOf($dir) { $top = git -C $dir rev-parse --show-toplevel 2>$null; if ($LASTEXITCODE -eq 0) { $top } }
$repo = $null; $tmp = $null
$link = Get-Item $configDir -ErrorAction SilentlyContinue
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot '.config\mise\miserc.toml'))) {
    $repo = CheckoutOf $PSScriptRoot
    if (-not $repo) { throw "$PSScriptRoot is not a git clone; use the irm | iex install instead" }
} elseif ($link -and $link.LinkType -and (Test-Path (Join-Path $configDir 'miserc.toml'))) {
    $repo = CheckoutOf (@($link.Target)[0])
}
if ($repo) {
    $origin = git -C $repo remote get-url origin
    if ($LASTEXITCODE -ne 0) { throw "$repo has no origin remote" }
    git -C $repo pull --ff-only -q 2>$null
    if ($LASTEXITCODE -ne 0) { Info "Could not update $repo; using it as is" }
    $repoConfig = Join-Path $repo '.config\mise'
} else {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'git is needed: winget install Git.Git, then run this again' }
    $origin = $repoUrl
    $tmp = Join-Path ([IO.Path]::GetTempPath()) "workstation-$PID"
    git clone -q --depth 1 $repoUrl $tmp
    if ($LASTEXITCODE -ne 0) { throw "could not read $repoUrl" }
    $repoConfig = Join-Path $tmp '.config\mise'
}
$defaultsFile = Join-Path $repoConfig 'miserc.toml'   # shared default modules (`env`), committed
$miserc = Join-Path $repoConfig 'miserc.local.toml'   # this machine's own choice (`env`), ignored by git

# What can be installed: config.<name>.toml, line 1 "# Section | description | size".
# Display only: these comments never decide what gets installed.
$items = @()
foreach ($f in Get-ChildItem $repoConfig -Filter 'config.*.toml' | Where-Object { $_.Name -notlike '*local*' } | Sort-Object Name) {
    $parts = @(((Get-Content $f.FullName -TotalCount 1) -replace '^#\s*', '') -split '\|' | ForEach-Object { $_.Trim() })
    $items += [pscustomobject]@{ Name = ($f.Name -replace '^config\.', '' -replace '\.toml$', ''); Section = $parts[0]; Desc = $parts[1]; Size = $parts[2]; Ticked = $false }
}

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
$current = ReadEnv $miserc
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
        Line ('        {0,-12} {1,7}  {2}' -f 'Tool', 'Size', 'What') 'dim'
        foreach ($row in $rows) {
            if ($row -is [string]) { Line $row 'heading'; continue }
            $isCur = [object]::ReferenceEquals($row, $order[$cur])
            $mark = if ($row.Ticked) { '[x]' } else { '[ ]' }
            $prefix = if ($isCur) { '  > ' } else { '    ' }
            $style = if ($isCur) { 'cursor' } else { $null }
            Line ('{0}{1} {2,-12} {3,7}  {4}' -f $prefix, $mark, $row.Name, $row.Size, $row.Desc) $style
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
elseif ($Yes -or -not [Environment]::UserInteractive -or [Console]::IsInputRedirected) { }
else { Pick }
$chosen = @($order | Where-Object { $_.Ticked } | ForEach-Object { $_.Name })

# Record the choice in miserc.local.toml, keeping any other keys in the file. The same set as the
# defaults stores no env, so this machine follows miserc.toml when the defaults change.
$sameAsDefaults = -not ($items | Where-Object { $_.Ticked -ne ($defaultEnv -contains $_.Name) })
$others = @()
if (Test-Path $miserc) { $others = @(Get-Content $miserc | Where-Object { $_ -notmatch '^env\s*=' }) }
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

# 1. Install mise
if (Get-Command mise -ErrorAction SilentlyContinue) {
    Info "mise already installed: $(mise --version)"
} else {
    Info 'Installing mise'
    winget install --id jdx.mise --exact --accept-source-agreements --accept-package-agreements
    # Pick up the PATH change without opening a new terminal
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}

# 2. bootstrap needs ~/.config/mise to be missing, empty, or already the link it makes.
#    Move any other existing config aside (older versions of this script linked only config.toml).
$existing = Get-Item $configDir -ErrorAction SilentlyContinue
if ($existing -and -not $existing.LinkType -and (Get-ChildItem -Force $configDir)) {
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

# 4. Bootstrap: links ~/.config/mise into the repo, installs packages and tools, picks up new commits
#    (fast-forward only). A new machine gets mise's own checkout; otherwise --from-dir reuses the one above.
$names = if ($chosen.Count) { $chosen -join ' ' } else { 'none' }
Info "Installing modules: $names ($((SelectedSummary) -replace '^Selected: ', ''))"
$fromDir = if ($tmp) { @() } else { @('--from-dir', $repo) }
mise bootstrap --from $origin @fromDir --config-dir .config/mise --update
if ($LASTEXITCODE -ne 0) { throw "mise bootstrap failed ($LASTEXITCODE)" }

# A new machine's choice was written to the throwaway copy: move it into the real config.
if ($tmp) {
    if (Test-Path $miserc) { Copy-Item $miserc (Join-Path $configDir 'miserc.local.toml') }
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

Info 'Done. Open a new terminal, then check with: mise run doctor'
Info 'Unticked a module? Its tools stay on disk until you run: mise prune'
