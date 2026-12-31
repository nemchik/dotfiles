$config_dirs = @(
    "git",
    "husky",
    "lefthook"
)

$home_files = @(
    ".claude",
    ".dotfilesrc",
    ".fnmrc"
)

$powershell_modules = @(
    # "Terminal-Icons", # This constantly causes error messages when opening a new terminal
    "PSReadLine" # Windows PowerShell 5.1 ships 2.0, which lacks the prediction options the profile sets
)

$scoop_buckets = @(
    "nerd-fonts"
)

$scoop_packages = @(
    "GeistMono-NF",
    "GeistMono-NF-Mono",
    "GeistMono-NF-Propo",
    "NerdFontsSymbolsOnly"
)

function Install-Packages-Winget {
    Write-Output "Installing winget packages"

    if (!(Get-Command winget)) {
        Write-Output "Installing winget"
        Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction SilentlyContinue
    }

    winget import -i (Join-Path $PSScriptRoot "winget-packages.json") --accept-package-agreements --accept-source-agreements
    winget upgrade --all --accept-package-agreements
}

function Install-Packages-Scoop {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingInvokeExpression', '', Justification = 'the documented scoop installer is piped into Invoke-Expression')]
    param()

    Write-Output "Installing scoop packages"

    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
    if (!(Get-Command scoop)) {
        Write-Output "Installing scoop"
        Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
    }

    foreach ($scoop_bucket in $scoop_buckets) {
        scoop bucket add $scoop_bucket
    }

    scoop install $scoop_packages
    scoop update *
}

function Install-Modules-PowerShell {
    Write-Output "Installing PowerShell modules"

    foreach ($powershellModule in $powershell_modules) {
        Install-Module -Name $powershellModule -Scope CurrentUser -AllowClobber -Force -ErrorAction SilentlyContinue
    }

    Update-Module
}

# Symbolic Links
$backup_dir = Join-Path $env:USERPROFILE ".dotfiles-backup\$(Get-Date -Format yyyyMMdd-HHmmss)"

# The repo's files win. Brings in what the repo doesn't have from an existing folder, moves the original
# to the backup folder, then links. Warns and skips the link if the copy or the move fails.
function New-SymbolicLink {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'setup takes no flags, so there is no -WhatIf to support')]
    Param
    (
        [Parameter(Mandatory = $true, Position = 0)]
        [string] $source,
        [Parameter(Mandatory = $true, Position = 1)]
        [string] $destination
    )
    $existing = Get-Item -LiteralPath $destination -Force -ErrorAction SilentlyContinue
    if ($existing -and @($existing.Target)[0] -eq $source) {
        return
    }
    if ($existing) {
        # A link to nothing has nothing to copy.
        # Test-Path reports a broken link as present, so check its target.
        $broken = $existing.LinkType -and !(Test-Path -LiteralPath ([IO.Path]::Combine((Split-Path $destination), @($existing.Target)[0])))
        if ($existing.PSIsContainer -and !$broken) {
            # /XC /XN /XO skip every file the repo already has.
            # /SJ keeps junctions as junctions. Symbolic links are copied as their contents,
            # because robocopy can't create them without administrator rights.
            # /R:0 /W:0 fail at once instead of retrying.
            robocopy $destination $source /E /XC /XN /XO /SJ /R:0 /W:0 /NFL /NDL /NJH /NJS | Out-Null
            if ($LASTEXITCODE -ge 8) {
                Write-Warning "Copying $destination into $source failed; left it in place"
                return
            }
        }
        New-Item -ItemType Directory -Path $backup_dir -Force | Out-Null
        Move-Item -LiteralPath $destination -Destination $backup_dir -ErrorAction SilentlyContinue
        if (!$?) {
            Write-Warning "Moving $destination to $backup_dir failed, maybe partway; did not link it"
            return
        }
        Write-Output "Moved $destination to $backup_dir"
    }
    New-Item -ItemType SymbolicLink -Path $destination -Target $source -Force
}

function Install-Profile-PowerShell {
    Write-Output "Installing PowerShell 5 and 7 profiles"

    $source = Join-Path $PSScriptRoot "config\PowerShell"
    $documents = [Environment]::GetFolderPath("MyDocuments") # follows redirection, e.g. to OneDrive
    foreach ($profile_dir in @("WindowsPowerShell", "PowerShell")) {
        New-SymbolicLink -source $source -destination (Join-Path $documents $profile_dir)
    }
    # 5.1 keeps its own execution policy and blocks the profile without this.
    powershell -NoProfile -Command "Set-ExecutionPolicy RemoteSigned -Scope CurrentUser"
}

function Install-Profile-Terminal {
    Write-Output "Installing Terminal profile"

    $source = Join-Path $PSScriptRoot "config\Terminal"
    $destination = Join-Path $env:LOCALAPPDATA "Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState"
    New-SymbolicLink -source $source -destination $destination
}

function Install-Dirs-Config {
    Write-Output "Installing config directories"

    foreach ($config_dir in $config_dirs) {
        $source = Join-Path $PSScriptRoot "config\$config_dir"
        $destination = Join-Path $env:USERPROFILE ".config\$config_dir"
        New-SymbolicLink -source $source -destination $destination
    }
    # Every lefthook hook runs LEFTHOOK_BIN first; a user variable reaches whatever runs git (docs/adr/0003).
    $lefthook_bin = Join-Path $env:USERPROFILE ".config\lefthook\bin.sh"
    [Environment]::SetEnvironmentVariable("LEFTHOOK_BIN", $lefthook_bin, "User")
    # Git writes --global changes to ~/.gitconfig only if it can read it, otherwise into the repo (docs/adr/0001).
    $gitconfig = Join-Path $env:USERPROFILE ".gitconfig"
    if (!(Test-Path -LiteralPath $gitconfig)) {
        New-Item -ItemType File -Path $gitconfig | Out-Null
    }
}

function Install-Files-Home {
    Write-Output "Installing home files"

    foreach ($home_file in $home_files) {
        $source = Join-Path $PSScriptRoot "config\$home_file"
        $destination = Join-Path $env:USERPROFILE $home_file
        New-SymbolicLink -source $source -destination $destination
    }
}

# Git Bash keeps its own shell files. One line in them loads ~/.dotfilesrc (docs/adr/0009).
function Install-Files-Shell {
    Write-Output "Adding .dotfilesrc to the Git Bash files"

    $line = 'if [ -f "${HOME}/.dotfilesrc" ]; then . "${HOME}/.dotfilesrc"; fi'
    foreach ($shell_file in @(".bash_profile", ".bashrc", ".profile")) {
        $path = Join-Path $env:USERPROFILE $shell_file
        $existing = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
        # A link to nothing is left from when the repo tracked these files.
        if ($existing.LinkType -and !(Test-Path -LiteralPath ([IO.Path]::Combine($env:USERPROFILE, @($existing.Target)[0])))) {
            $existing.Delete()
            $existing = $null
        }
        # Git Bash writes a .bash_profile that loads .bashrc if there is no other login file.
        if (!$existing -and $shell_file -ne ".bashrc") {
            continue
        }
        $content = ""
        if ($existing) {
            $content = [IO.File]::ReadAllText($path)
            if ($content.Contains(".dotfilesrc")) {
                continue
            }
            New-Item -ItemType Directory -Path $backup_dir -Force | Out-Null
            Copy-Item -LiteralPath $path -Destination $backup_dir -ErrorAction Stop
        }
        # Not Set-Content, because Windows PowerShell 5.1 would add a BOM or change the encoding.
        [IO.File]::WriteAllText($path, "$line`n$content")
        Write-Output "Added ~/.dotfilesrc to $path"
    }
}

function Main {
    $identity = [Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()
    if ($identity.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Error "Run setup.ps1 as yourself, not as administrator."
        exit 1
    }
    $developerMode = Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock" -ErrorAction SilentlyContinue
    if ($developerMode.AllowDevelopmentWithoutDevLicense -ne 1) {
        Write-Error "Turn on Developer Mode (Settings > System > For developers) so symbolic links work without administrator rights."
        exit 1
    }

    Install-Packages-Winget
    Install-Packages-Scoop
    Install-Profile-PowerShell
    Install-Profile-Terminal
    Install-Modules-PowerShell
    Install-Dirs-Config
    Install-Files-Home
    Install-Files-Shell
    Write-Output "Done!"
}

Main
