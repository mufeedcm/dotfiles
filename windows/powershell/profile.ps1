# Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
# 
# New-Item -ItemType Directory -Path (Split-Path $PROFILE) -Force | Out-Null
# Set-Content -Path $PROFILE -Value '$p = "$HOME\dotfiles\windows\powershell\profile.ps1"; if (Test-Path $p) { . $p }'

function la { Get-ChildItem -Force @args }

function Link-Dot {
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Dest
    )
    if (-not (Test-Path $Source)) {
        Write-Warning "Source missing, skipped: $Source"
        return
    }

    $Parent = Split-Path $Dest -Parent
    if (-not (Test-Path $Parent)) {
        New-Item -ItemType Directory -Path $Parent -Force | Out-Null
    }

    if (Test-Path $Dest) {
        $Item = Get-Item $Dest -Force
        if ($Item.LinkType -eq "SymbolicLink" -and $Item.Target -eq $Source) {
            Write-Host "Already linked: $Dest" -ForegroundColor DarkGray
            return
        }
        if ($Item.LinkType -eq "SymbolicLink") {
            Remove-Item $Dest -Force
        } else {
            $Stamp  = Get-Date -Format "yyyyMMdd-HHmmss"
            $Backup = "$Dest.$Stamp.bak"
            Rename-Item $Dest -NewName (Split-Path $Backup -Leaf) -Force
            Write-Warning "Backed up existing item to $Backup"
        }
    }

    New-Item -ItemType SymbolicLink -Path $Dest -Target $Source | Out-Null
    Write-Host "Linked: $Dest -> $Source" -ForegroundColor Green
}

function Add-StartupTask {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Exe,
        [string]$Arguments = ""
    )
    $Path = (Get-Command $Exe -ErrorAction SilentlyContinue).Source
    if (-not $Path) {
        Write-Warning "$Exe not found on PATH, skipped task: $Name"
        return
    }

    $Action    = if ($Arguments) {
        New-ScheduledTaskAction -Execute $Path -Argument $Arguments
    } else {
        New-ScheduledTaskAction -Execute $Path
    }
    $Trigger   = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
    $Settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Seconds 0)
    $Principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest

    Register-ScheduledTask -TaskName $Name -Action $Action -Trigger $Trigger -Settings $Settings -Principal $Principal -Force | Out-Null
    Write-Host "Task ready: $Name ($Path)" -ForegroundColor Green
}

function Setup-Win {
    $IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $IsAdmin) {
        Write-Error "Run PowerShell as Administrator first."
        return
    }

    $Dotfiles = "$HOME\dotfiles"
    $Config   = "$HOME\.config"

    # Symlinks (.config + non-XDG)
    Link-Dot "$Dotfiles\common\fastfetch"        "$Config\fastfetch"
    Link-Dot "$Dotfiles\common\wezterm"          "$Config\wezterm"
    Link-Dot "$Dotfiles\windows\komorebi"        "$Config\komorebi"
    Link-Dot "$Dotfiles\windows\yasb"            "$Config\yasb"
    Link-Dot "$Dotfiles\windows\whkd\whkdrc"     "$Config\whkdrc"
    Link-Dot "$Dotfiles\common\nvim"             "$env:LOCALAPPDATA\nvim"
    Link-Dot "$Dotfiles\common\tmux\tmux.conf"   "$HOME\.tmux.conf"
    Link-Dot "$Dotfiles\common\kanata"           "$Config\kanata"
    
    # Startup tasks 
    Add-StartupTask "Komorebi" "komorebic.exe" "start --whkd"
    Add-StartupTask "YASB"     "yasb.exe"
    Add-StartupTask "WezTerm" "wezterm-gui.exe"
    Add-StartupTask "Kanata" "kanata_windows_gui_winIOv2_x64.exe" "-c `"$Config\kanata\config.kbd`""
}
