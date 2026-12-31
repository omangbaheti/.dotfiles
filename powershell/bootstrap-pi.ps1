#Requires -Version 5.1
$ErrorActionPreference = "Stop"

$Dotfiles = if ($env:DOTFILES_DIR) { $env:DOTFILES_DIR } else { Join-Path $HOME ".dotfiles" }
$PiAgent = if ($env:PI_CODING_AGENT_DIR) { $env:PI_CODING_AGENT_DIR } else { Join-Path $HOME ".pi\agent" }
$AgentsSkills = Join-Path $HOME ".agents\skills"

New-Item -ItemType Directory -Force -Path $PiAgent | Out-Null
New-Item -ItemType Directory -Force -Path $AgentsSkills | Out-Null

function Set-Junction($Link, $Target) {
    if (Test-Path $Link) {
        $item = Get-Item $Link -Force
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            cmd /c rmdir "$Link" | Out-Null
        } else {
            Write-Warning "Skipping existing non-junction directory: $Link"
            return
        }
    }
    New-Item -ItemType Junction -Path $Link -Target $Target | Out-Null
}

function Set-FileLink($Link, $Target) {
    if (Test-Path $Link) { Remove-Item -Force $Link }
    try {
        New-Item -ItemType HardLink -Path $Link -Target $Target | Out-Null
    } catch {
        Copy-Item -Force $Target $Link
    }
}

Set-FileLink (Join-Path $PiAgent "settings.json") (Join-Path $Dotfiles "pi\agent\settings.json")
Set-FileLink (Join-Path $PiAgent "keybindings.json") (Join-Path $Dotfiles "pi\agent\keybindings.json")
Set-Junction (Join-Path $PiAgent "extensions") (Join-Path $Dotfiles "pi\agent\extensions")
Set-Junction (Join-Path $PiAgent "lazypi") (Join-Path $Dotfiles "pi\lazypi")

if (Get-Command pi -ErrorAction SilentlyContinue) {
    pi update --extensions
}
node (Join-Path $Dotfiles "pi\sync-skills.mjs")
