<#
.SYNOPSIS
    Links this repository into the AddOns folder of World of Warcraft Retail.

.DESCRIPTION
    Creates a directory junction named AssistantButtonVisualizer inside <WowRoot>\<flavor>\Interface\AddOns.
    Junctions do not require administrator rights and let the game load the working copy
    directly, so a /reload picks up code changes.

.PARAMETER WowRoot
    World of Warcraft installation folder.

.PARAMETER Flavors
    Folders of the game to link. Another one is only needed for a test version, such as _ptr_.

.PARAMETER Remove
    Removes the junctions instead of creating them.

.EXAMPLE
    ./tools/link-wow.ps1
    ./tools/link-wow.ps1 -WowRoot "D:\Games\World of Warcraft"
#>
param(
    [string]$WowRoot = "C:\Program Files (x86)\World of Warcraft",
    [string[]]$Flavors = @("_retail_"),
    [switch]$Remove
)

$ErrorActionPreference = "Stop"
$addonName = "AssistantButtonVisualizer"
$source = Split-Path -Parent $PSScriptRoot

if (-not (Test-Path $WowRoot)) {
    throw "WoW folder not found: $WowRoot"
}

foreach ($flavor in $Flavors) {
    if (-not (Test-Path (Join-Path $WowRoot $flavor))) {
        throw "This version of the game is not installed: $flavor"
    }
    $addons = Join-Path $WowRoot "$flavor\Interface\AddOns"
    $target = Join-Path $addons $addonName

    if ($Remove) {
        if (Test-Path $target) {
            # Removing a junction only deletes the link, never the repository.
            (Get-Item $target).Delete()
            Write-Host "Removed $target"
        }
        continue
    }

    New-Item -ItemType Directory -Force $addons | Out-Null
    if (Test-Path $target) {
        $item = Get-Item $target
        if ($item.LinkType -eq "Junction") {
            Write-Host "Already linked: $target"
            continue
        }
        Write-Warning "Skipping $target`: a real folder already exists there."
        continue
    }

    New-Item -ItemType Junction -Path $target -Target $source | Out-Null
    Write-Host "Linked $target -> $source"
}
