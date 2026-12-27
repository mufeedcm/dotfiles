New-Item -ItemType SymbolicLink -Path $env:LOCALAPPDATA\nvim -Target "C:\Users\mufeedcm\dotfiles\windows\nvim"


#### packages

```powershell
winget install -e --id LGUG2Z.komorebi
winget install -e --id LGUG2Z.whkd
winget install -e --id AmN.yasb
winget install -e --id jtroo.kanata_gui

winget install -e --id Microsoft.PowerShell
winget install -e --id Git.Git
winget install -e --id GitHub.cli
winget install -e --id wez.wezterm
winget install -e --id Neovim.Neovim
winget install -e --id marlocarlo.psmux
winget install -e --id Fastfetch-cli.Fastfetch

winget install -e --id OpenJS.NodeJS.LTS
winget install -e --id zig.zig

winget install -e --id 7zip.7zip
winget install -e --id Mozilla.Firefox
winget install -e --id PersepolisDownloadManager.Persepolis

winget install -e --id gerardog.gsudo
winget install -e --id ajeetdsouza.zoxide
```

#### powershell stuff

```powershell
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser

New-Item -ItemType Directory -Path (Split-Path $PROFILE) -Force | Out-Null
Set-Content -Path $PROFILE -Value '$p = "$HOME\dotfiles\windows\powershell\profile.ps1"; if (Test-Path $p) { . $p }'
```
