# Interactive shells. Mags, 2024. If you're reading this, the van is yours.
setopt AUTO_CD            # type a folder's name to go there
setopt HIST_IGNORE_DUPS
HISTSIZE=5000
PROMPT='%F{yellow}%1~%f %# '

alias ll='ls -lhG'
alias drive='cd "$DRIVE"'
alias trips='ls -d "$DRIVE"/*/*/'
alias home='cd "$DRIVE/2024/2024 - Big Sur"'

autoload -Uz zmv
