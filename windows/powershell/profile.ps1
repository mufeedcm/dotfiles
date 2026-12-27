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
        [string]$Arguments = "",
        [switch]$Highest
    )
    $Path = if (Test-Path $Exe) {
        (Resolve-Path $Exe).Path
    } else {
        (Get-Command $Exe -ErrorAction SilentlyContinue).Source
    }
    if (-not $Path) {
        Write-Warning "$Exe not found, skipped task: $Name"
        return
    }

    $WorkDir = Split-Path $Path -Parent
    $Action  = if ($Arguments) {
        New-ScheduledTaskAction -Execute $Path -Argument $Arguments -WorkingDirectory $WorkDir
    } else {
        New-ScheduledTaskAction -Execute $Path -WorkingDirectory $WorkDir
    }
    $Trigger   = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
    $Settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Seconds 0)
    $RunLevel  = if ($Highest) { "Highest" } else { "Limited" }
    $Principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel $RunLevel

    Register-ScheduledTask -TaskName $Name -Action $Action -Trigger $Trigger -Settings $Settings -Principal $Principal -Force | Out-Null
    Write-Host "Task ready: $Name ($Path | $RunLevel)" -ForegroundColor Green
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
    Add-StartupTask "Komorebi" "komorebic.exe" "start --whkd" -Highest
    Add-StartupTask "YASB"     "yasb.exe" -Highest
    Add-StartupTask "WezTerm"  "wezterm-gui.exe"
    Add-StartupTask "Kanata"   "kanata_windows_gui_winIOv2_x64.exe" "-c `"$Config\kanata\config.kbd`"" -Highest
    Add-StartupTask "Anchal"   "$env:LOCALAPPDATA\Programs\Anchal\anchal.exe"
}
function Update-Path {
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
                [System.Environment]::GetEnvironmentVariable("Path", "User")
    Write-Host "PATH refreshed." -ForegroundColor Green
}

Set-Alias refpath Update-Path

function anchal { Start-Process "$env:LOCALAPPDATA\Programs\Anchal\anchal.exe" }

if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide init powershell --cmd cd | Out-String) })
}

if ($host.Name -eq 'ConsoleHost' -and (Get-Module -ListAvailable PSReadLine)) {
    Set-PSReadLineOption -PredictionSource History
    Set-PSReadLineOption -PredictionViewStyle InlineView

    Set-PSReadLineOption -EditMode Vi
    Set-PSReadLineOption -ViModeIndicator Script -ViModeChangeHandler {
        param($Mode)
        if ($Mode -eq 'Command') {
            Write-Host -NoNewline "`e[2 q"  
        } else {
            Write-Host -NoNewline "`e[6 q" 
        }
    }

    Set-PSReadLineKeyHandler -Chord 'Ctrl+f' -Function ForwardWord

    Set-PSReadLineKeyHandler -ViMode Command -Key 'p' -Function Paste
    Set-PSReadLineKeyHandler -ViMode Command -Key 'P' -Function Paste

    Set-PSReadLineKeyHandler -ViMode Command -Chord 'y,y' -ScriptBlock {
        $line = $null
        $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
        if ($line) { Set-Clipboard -Value $line }
    }
}

# prompt
function prompt {
    $path = $PWD.Path
    if ($path -eq $HOME) {
        $display = "~"
    } elseif ($path.StartsWith("$HOME\", [System.StringComparison]::OrdinalIgnoreCase)) {
        $display = "~" + $path.Substring($HOME.Length)
    } else {
        $display = $path
    }
    "`n`e[36m$display`e[0m`n❯ "
}

# autostrt psmux
if (-not $env:TMUX -and $host.Name -eq 'ConsoleHost' -and (Get-Command psmux -ErrorAction SilentlyContinue)) {
    psmux new-session -s "auto_$PID"
}
