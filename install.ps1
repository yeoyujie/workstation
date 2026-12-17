# Set up this machine from the workstation repo on Windows. No clone needed:
#   irm https://raw.githubusercontent.com/yeoyujie/workstation/main/install.ps1 | iex
# From a clone (to edit the config): powershell -ExecutionPolicy Bypass -File .\install.ps1
# Safe to re-run.
$ErrorActionPreference = 'Stop'

function Info($msg) { Write-Host "==> $msg" -ForegroundColor Blue }

$repoUrl = if ($env:WORKSTATION_REPO) { $env:WORKSTATION_REPO } else { 'https://github.com/yeoyujie/workstation.git' }   # or a fork
$configDir = Join-Path $HOME '.config\mise'

# Which checkout to bootstrap from, before changing anything:
#   1. run from a clone (to edit the config): that clone
#   2. already set up: the checkout ~/.config/mise links into (mise's own, or your clone)
#   3. new machine: none yet; bootstrap fetches its own
function CheckoutOf($dir) { $top = git -C $dir rev-parse --show-toplevel 2>$null; if ($LASTEXITCODE -eq 0) { $top } }
$repo = $null
$link = Get-Item $configDir -ErrorAction SilentlyContinue
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot '.config\mise\config.toml'))) {
    $repo = CheckoutOf $PSScriptRoot
    if (-not $repo) { throw "$PSScriptRoot is not a git clone; use the irm | iex install instead" }
} elseif ($link -and $link.LinkType -and (Test-Path (Join-Path $configDir 'config.toml'))) {
    $repo = CheckoutOf (@($link.Target)[0])
}
if ($repo) {
    $origin = git -C $repo remote get-url origin
    if ($LASTEXITCODE -ne 0) { throw "$repo has no origin remote" }
    $fromDir = @('--from-dir', $repo)
} else {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'git is needed: winget install Git.Git, then run this again' }
    $origin = $repoUrl
    $fromDir = @()
}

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
#    Move any other existing config aside.
$existing = Get-Item $configDir -ErrorAction SilentlyContinue
if ($existing -and -not $existing.LinkType -and (Get-ChildItem -Force $configDir)) {
    $backup = "$configDir.bak.$(Get-Date -Format yyyyMMddHHmmss)"
    Info "Moving existing $configDir to $backup"
    Move-Item $configDir $backup
}

# 3. Activate mise in the PowerShell profile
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
Info 'Bootstrapping (packages and tools)'
mise bootstrap --from $origin @fromDir --config-dir .config/mise --update
if ($LASTEXITCODE -ne 0) { throw "mise bootstrap failed ($LASTEXITCODE)" }

Info 'Done. Open a new terminal, then check with: mise run doctor'
