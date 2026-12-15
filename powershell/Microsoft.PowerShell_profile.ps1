# Fast-start profile. Init scripts are cached and only regenerated when the tool's exe changes.
# Heavy modules (PSFzf, Terminal-Icons) are loaded lazily.

$cache = "$HOME\.cache\pwsh-init"
if (-not (Test-Path $cache)) { New-Item -ItemType Directory -Force $cache | Out-Null }

function Import-CachedInit([string]$Name, [scriptblock]$Generate) {
    $exe = (Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $exe) { return }
    $file  = Join-Path $cache "$Name.ps1"
    $stamp = (Get-Item $exe).LastWriteTimeUtc.Ticks
    if (-not (Test-Path $file) -or (Get-Content $file -TotalCount 1) -ne "# $stamp") {
        Set-Content $file -Value (@("# $stamp") + (& $Generate)) -Encoding utf8
    }
    . $file
}

# Prompt + smart cd
Import-CachedInit oh-my-posh { oh-my-posh init pwsh --config "$HOME\.config\oh-my-posh\theme.omp.json" --print }
$env:POSH_SESSION_ID = [guid]::NewGuid().ToString()   # cached init bakes in a fixed ID; keep sessions separate
Import-CachedInit zoxide    { zoxide init powershell | Out-String }

# PSReadLine
Set-PSReadLineOption -EditMode Windows -BellStyle None
Set-PSReadLineOption -HistoryNoDuplicates -MaximumHistoryCount 10000
if ($PSVersionTable.PSVersion.Major -ge 7 -or (Get-Module PSReadLine).Version -ge [version]'2.2') {
    try { Set-PSReadLineOption -PredictionSource History -PredictionViewStyle ListView } catch {}
}
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
Set-PSReadLineKeyHandler -Key UpArrow   -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
Set-PSReadLineOption -AddToHistoryHandler { param($l) $l -notmatch 'password|token|secret|apikey' }

# Lazy PSFzf: loads on first Ctrl+T / Ctrl+R
if (Get-Command fzf -ErrorAction SilentlyContinue) {
    $env:FZF_DEFAULT_OPTS = '--height 40% --layout=reverse --border'
    if (Get-Command fd -ErrorAction SilentlyContinue) { $env:FZF_DEFAULT_COMMAND = 'fd --type f --hidden --exclude .git' }
    function global:Import-PSFzfOnce {
        if (-not (Get-Module PSFzf)) {
            Import-Module PSFzf
            Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
        }
    }
    Set-PSReadLineKeyHandler -Key Ctrl+t -ScriptBlock { Import-PSFzfOnce; Invoke-FzfPsReadlineHandlerProvider }
    Set-PSReadLineKeyHandler -Key Ctrl+r -ScriptBlock { Import-PSFzfOnce; Invoke-FzfPsReadlineHandlerHistory }
}

# Lazy Terminal-Icons: loads the first time you run ls/ll/la
function Import-TerminalIconsOnce { if (-not (Get-Module Terminal-Icons) -and (Get-Module -ListAvailable Terminal-Icons)) { Import-Module Terminal-Icons } }

# Aliases / helpers
# Built-in aliases win over functions, so drop the ones we redefine below (works in PS 5.1 and 7).
# Must run at profile scope (not in a function): in 5.1 these aliases are AllScope.
$drop = @('gc','gp','gl')
if (Get-Command eza -ErrorAction SilentlyContinue) { $drop += 'ls' }
if (Get-Command bat -ErrorAction SilentlyContinue) { $drop += 'cat' }
foreach ($a in $drop) { Remove-Item "Alias:$a" -Force -ErrorAction SilentlyContinue }
Remove-Variable drop, a -ErrorAction SilentlyContinue
if (Get-Command eza -ErrorAction SilentlyContinue) {
    function ls { eza --icons --group-directories-first @args }
    function ll { eza -l --icons --group-directories-first --git @args }
    function la { eza -la --icons --group-directories-first --git @args }
    function lt { eza --tree --level=2 --icons @args }
} else {
    function ll { Import-TerminalIconsOnce; Get-ChildItem @args }
}
if (Get-Command bat -ErrorAction SilentlyContinue) {
    function cat { bat --paging=never @args }
}
function grep { rg @args }
function ..   { Set-Location .. }
function ...  { Set-Location ..\.. }
function mkcd($d) { New-Item -ItemType Directory -Force $d | Set-Location }
function which($c) { (Get-Command $c -ErrorAction SilentlyContinue).Source }
function touch($f) { if (Test-Path $f) { (Get-Item $f).LastWriteTime = Get-Date } else { New-Item $f | Out-Null } }
function reload { . $PROFILE }
function timeit { $s = Get-Date; & $args[0] @($args[1..$args.Length]); "{0:N2}s" -f ((Get-Date) - $s).TotalSeconds }
function gs { git status -sb }
function gl { git log --oneline --graph --decorate -20 }
function gd { git diff @args }
function ga { git add @args }
function gc { git commit @args }
function gp { git push @args }
