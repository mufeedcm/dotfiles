OS="$(uname)"

# === Environment Variables ===
HISTSIZE=10000           # Number of commands to remember in the current session
SAVEHIST=10000           # Number of commands to save to history file
HISTFILE=~/.zsh_history  # Path to the history file

export FUNCNEST=1000
export XDG_CONFIG_HOME="$HOME/.config"
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export PATH="$HOME/.local/bin:$PATH"

export EDITOR=nvim
export VISUAL=nvim
export RANGER_LOAD_DEFAULT_RC=false
export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow'

if [[ "$OS" == "Linux" ]]; then
  export GTK_MODULES=gail:atk-bridge
  export AT_SPI_BUS=at-spi-bus-launcher

  # source ~/emsdk/emsdk_env.sh
  export JAVA_HOME=/opt/android-studio/jbr
  export ANDROID_HOME=$HOME/Android/Sdk
  export PATH=$ANDROID_HOME/platform-tools:$PATH
  export PATH="$HOME/code/flutter/bin:$PATH"
  export PNPM_HOME="/home/mufeedcm/.local/share/pnpm"
  #pnpm
  export PATH=~/.npm-global/bin:$PATH
  case ":$PATH:" in
    *":$PNPM_HOME/bin:"*) ;;
    *) export PATH="$PNPM_HOME/bin:$PATH" ;;
  esac
  # pnpm end

  #antigravity
  export PATH="/home/mufeedcm/.local/bin:$PATH"
  export PATH="$HOME/.cargo/bin:$PATH"
fi

if [[ "$OS" == "Darwin" ]]; then
export JAVA_HOME=$(/usr/libexec/java_home -v 17)
export PATH="/opt/homebrew/opt/openjdk@17/bin:$PATH"
export ANDROID_HOME=$HOME/Library/Android/sdk
export ANDROID_SDK_ROOT=$ANDROID_HOME
export PATH="$ANDROID_HOME/platform-tools:$PATH"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
export PATH="$HOME/dev/flutter/bin:$PATH"
export PATH="$PATH:$HOME/.pub-cache/bin"
fi

setopt extendedglob

# for wezterm
setopt COMBINING_CHARS
bindkey -M vicmd "^C"    undefined-key
bindkey -M vicmd "^[[1;6C" undefined-key


export NVM_DIR="$HOME/.nvm"
if [[ "$OS" == "Linux" ]]; then
  [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"
elif [[ "$OS" == "Darwin" ]]; then
  [ -s "/opt/homebrew/opt/nvm/nvm.sh" ] && . "/opt/homebrew/opt/nvm/nvm.sh"
  [ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ] && \
    . "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"
fi


#tmux 
if [ -z "$TMUX" ] && [ -n "$PS1" ]; then
  tmux new -s "auto_$PPID"
fi

# pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac


# opencode
export PATH="$HOME/.opencode/bin:$PATH"

eval "$(zoxide init zsh)"


setopt PROMPT_SUBST
custom_pwd() {
  if [[ $PWD == $HOME ]]; then
    echo "~"
  elif [[ $PWD == $HOME/* ]]; then
    echo "~${PWD/~}"
    # echo ${PWD/#$HOME/~}
  else
    echo $PWD
  fi
}
PROMPT='
%F{cyan}$(custom_pwd)%f
❯ '

source $HOME/.zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source $HOME/.zsh/plugins/zsh-vi-mode/zsh-vi-mode.plugin.zsh
source $HOME/.zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

if [[ "$OS" == "Darwin" ]]; then
  alias cbprint='pbpaste'
elif [[ "$OS" == "Linux" ]]; then
  alias cbprint='wl-paste --no-newline'
fi

zvm_vi_yank () {
  zvm_yank
  if [[ "$OS" == "Darwin" ]]; then
    printf %s "${CUTBUFFER}" | pbcopy
  elif [[ "$OS" == "Linux" && -n "$WAYLAND_DISPLAY" ]]; then
    printf %s "${CUTBUFFER}" | wl-copy
  fi
  zvm_exit_visual_mode
}


my_zvm_vi_put_after() {
  CUTBUFFER=$(cbprint)
  zvm_vi_put_after
  zvm_highlight clear 
}

my_zvm_vi_put_before() {
  CUTBUFFER=$(cbprint)
  zvm_vi_put_before
  zvm_highlight clear
}

zvm_after_lazy_keybindings() {
  zvm_define_widget my_zvm_vi_put_after
  zvm_define_widget my_zvm_vi_put_before

  zvm_bindkey vicmd  'p' my_zvm_vi_put_after
  zvm_bindkey vicmd  'P' my_zvm_vi_put_before
}


jumptofolder() {
  cd "$(find -L ~ -type d -maxdepth 5 2>/dev/null \
    | fzf --prompt='open > ' --height=40% --reverse)" 2>/dev/null
  }

pdfclean() {
  local targets=()
  local copy_only=()

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -c|--copy-only)
        copy_only+=("$2")
        shift 2
        ;;
      *)
        targets+=("$1")
        shift
        ;;
    esac
  done

  if [[ ${#targets[@]} -eq 0 ]]; then
    targets=("$PWD")
  fi

  local item src dst folder
  for item in "${targets[@]}"; do
    src="${item:A}"
    if [[ ! -d "$src" ]]; then
      echo "Skipping '$item': not a directory."
      continue
    fi

    dst="${src}_comp"
    mkdir -p "$dst"
    echo "=== Cleaning: $src -> $dst ==="

    find "$src" -type f -print0 | while IFS= read -r -d "" input; do
      local rel_path="${input#$src/}"
      local output="$dst/$rel_path"
      mkdir -p "$(dirname "$output")"

      local is_passthrough=0
      for folder in "${copy_only[@]}"; do
        if [[ "$rel_path" == "$folder"/* || "$rel_path" == */"$folder"/* ]]; then
          is_passthrough=1
          break
        fi
      done

      if (( is_passthrough )) || [[ "${input:l}" != *.pdf ]]; then
        cp -p "$input" "$output"
        echo " -> Copied untouched: $rel_path"
        continue
      fi

      local tmpdir=$(mktemp -d)
      local tmp1="$tmpdir/step1.pdf"
      local tmp2="$tmpdir/step2.pdf"
      local best_src="$input"

      echo "Processing: $rel_path"

      gs -sDEVICE=pdfwrite \
         -dCompatibilityLevel=1.5 \
         -dNOPAUSE -dQUIET -dBATCH \
         -dDownsampleColorImages=true \
         -dColorImageDownsampleType=/Bicubic \
         -dColorImageResolution=200 \
         -dDownsampleGrayImages=true \
         -dGrayImageDownsampleType=/Bicubic \
         -dGrayImageResolution=200 \
         -dDownsampleMonoImages=true \
         -dMonoImageDownsampleType=/Subsample \
         -dMonoImageResolution=300 \
         -dAutoFilterColorImages=false \
         -dColorImageFilter=/DCTEncode \
         -dJPEGQ=85 \
         -sOutputFile="$tmp1" \
         "$input"

      if [[ -f "$tmp1" ]] && (( $(stat -c%s "$tmp1") < $(stat -c%s "$input") )); then
        best_src="$tmp1"
      fi

      exiftool -all:all= \
               -XMP:all= \
               -XMPToolkit= \
               -o "$tmp2" \
               "$best_src" >/dev/null 2>&1

      qpdf --empty --pages "$tmp2" 1-z -- --linearize --deterministic-id "$output"

      rm -rf "$tmpdir"
      echo " -> Saved: $rel_path ($(du -h "$input" | cut -f1) -> $(du -h "$output" | cut -f1))"
    done

    find "$dst" -type f -print0 | while IFS= read -r -d "" f; do
      local rel_f="${f#$dst/}"
      local skip_touch=0
      for folder in "${copy_only[@]}"; do
        if [[ "$rel_f" == "$folder"/* || "$rel_f" == */"$folder"/* ]]; then
          skip_touch=1
          break
        fi
      done
      (( skip_touch )) || touch -t 202001010000 "$f"
    done
    find "$dst" -type d -exec touch -t 202001010000 {} +
  done
}

open() {
  GSK_RENDERER=gl xdg-open "$@" >/dev/null 2>&1 &!
}

# === Aliases ===
alias op='open'
alias cd='z'
alias ls='ls --color=auto'
alias la='ls -lahr --color=auto'
alias jp='jumptofolder'
alias grep='grep --color=auto'
alias cls='clear'
alias conf='cd $HOME/.config'
alias confnvim='nvim $HOME/.config/nvim/'
alias sourcezshrc='source $HOME/.zshrc'


