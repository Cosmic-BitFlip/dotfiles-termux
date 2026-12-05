HISTFILE=~/.zsh_history; HISTSIZE=5000; SAVEHIST=5000
setopt autocd share_history hist_ignore_dups
autoload -Uz compinit && compinit -C
export EDITOR=nvim VISUAL=nvim

SPACESHIP_PROMPT_ADD_NEWLINE=false
SPACESHIP_PROMPT_ORDER=(user host dir git exec_time line_sep jobs exit_code char)
SPACESHIP_USER_SHOW=always
SPACESHIP_HOST_SHOW=always
SPACESHIP_USER_COLOR='#ebbcba'
SPACESHIP_HOST_COLOR='#31748f'
SPACESHIP_DIR_COLOR='#ebbcba'
SPACESHIP_GIT_BRANCH_COLOR='#31748f'
SPACESHIP_GIT_STATUS_COLOR='#ebbcba'
SPACESHIP_CHAR_SYMBOL='❯ '
SPACESHIP_CHAR_COLOR_SUCCESS='#ebbcba'
SPACESHIP_CHAR_COLOR_FAILURE='#eb6f92'
source ~/.zsh/spaceship/spaceship.zsh

alias vim=nvim vi=nvim ls='ls --color=auto' ll='ls -lah --color=auto'
source ~/.zsh/zsh-autosuggestions/zsh-autosuggestions.zsh
source ~/.zsh/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
export RISH_APPLICATION_ID=com.termux
preexec() { printf '\033]0;%s\007' "$1"; }
precmd()  { printf '\033]0;st\007'; }
export MOZ_USE_XINPUT2=1
