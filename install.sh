#!/bin/sh
# OMAR Forge - One-command Termux setup, by Omar Cherigui
# Usage:     curl -fsSL <raw-url>/install.sh | sh
# Uninstall: curl -fsSL <raw-url>/install.sh | sh -s -- --uninstall
# Everything lives in functions and main runs on the last line, so a
# partially downloaded script never executes.

VERSION="1.0.0"
MARK="# >>> managed by OMAR Forge >>>"
OLD_MARK="# >>> managed by OMAR"
BAR=20

color() { printf '\033[38;5;%sm' "$1"; }

setup_ui() {
  ANIMATE=0
  R='' B='' GRAY='' RED='' YELLOW='' W=''
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    ANIMATE=1
    R=$(printf '\033[0m'); B=$(printf '\033[1m')
    GRAY=$(color 246); RED=$(color 196); YELLOW=$(color 220); W=$(color 255)
  fi
  i=1; while [ $i -le 6 ]; do eval "P$i=0"; i=$((i + 1)); done
  TICK=0; STAGE=1; PCT=0; NOTES=''; JOB=''
  BAR=20
  [ $ANIMATE -eq 0 ] || build_palette
}

# Prebuild every colored bar and label once, so animation stays light.
# shellcheck disable=SC2154
build_palette() {
  screen_size
  [ "$COLS" -ge 45 ] || BAR=12
  i=0
  for c in 39 75 111 141 177 213 214 220; do eval "M$i=\$(color $c)"; i=$((i + 1)); done
  GREEN=$(color 46)
  b=0
  # name, then the gradient of its bar from first to last color
  for spec in "Storage 27 33 39 45 51" "Update 57 63 69 75 81" "Tools 93 129 135 141 147" \
              "Plugins 161 198 199 205 212" "Shell 166 202 208 209 215" "Verify 172 178 214 220 226"; do
    b=$((b + 1))
    # shellcheck disable=SC2086
    set -- $spec
    name=$1; shift
    i=0; for c in "$@"; do eval "g$i=\$(color $c)"; i=$((i + 1)); done
    n=0; done_part=''
    while [ $n -le $BAR ]; do
      rest=''; k=$n
      while [ $k -lt $BAR ]; do rest="$rest▯"; k=$((k + 1)); done
      eval "BAR_${b}_$n=\$done_part\$GRAY\$rest"
      eval "part=\$g$(( n * 5 / (BAR + 1) ))"
      eval "TONE_${b}_$n=\$part"
      done_part="$done_part$part▮"
      n=$((n + 1))
    done
    # label with 0..len lit letters, padded to 7 columns
    len=${#name}; lit=0
    while [ $lit -le "$len" ]; do
      text=''; rest=$name; k=0
      while [ -n "$rest" ]; do
        ch=${rest%"${rest#?}"}; rest=${rest#?}
        if [ $k -lt $lit ]; then eval "text=\$text\$g$(( k * 5 / len ))\$ch"
        else text="$text$GRAY$ch"; fi
        k=$((k + 1))
      done
      [ $lit -lt "$len" ] || text="$g4$B$name"
      eval "LABEL_${b}_$lit=\$text\$R\$(printf '%*s' $(( 7 - len )) '')"
      lit=$((lit + 1))
    done
    eval "LEN_$b=$len END_$b=\$g4"
  done
}

screen_size() {
  size=$( (stty size </dev/tty) 2>/dev/null )
  COLS=${size##* }; ROWS=${size%% *}
  case "$COLS" in ''|*[!0-9]*) COLS=40 ;; esac
  case "$ROWS" in ''|*[!0-9]*) ROWS=0 ;; esac
}

# Print text after $1 spaces and clear the rest of the line.
at() { n=$1; [ "$n" -gt 0 ] || n=0; printf '%*s%s%s\033[K\n' "$n" '' "$2" "$R"; }
center() { at $(( (COLS - ${#2}) / 2 )) "$1$2"; }

# One framed row of the loading panel. $1 is the text, $2 its frame color.
panel() { printf '%*s%s│%s %s %s│%s\033[K\n' "$LEFT" '' "$EDGE" "$R" "$1" "$EDGE" "$R"; }

# A stage: its boxed name, bar and percentage.
# shellcheck disable=SC2154
stage() {
  eval "p=\$P$1 len=\$LEN_$1 end=\$END_$1"
  n=$(( p * BAR / 100 ))
  eval "bar=\$BAR_$1_$n tone=\$TONE_$1_$n label=\$LABEL_$1_$(( p * len / 100 ))"
  mark=' '
  if [ "$p" -ge 100 ]; then mark='✓'; tone=$end
  elif [ "$p" -eq 0 ]; then tone=$GRAY; fi
  gap=$(printf '%*s' $(( BAR + 8 )) '')
  [ "$BOXED" -eq 0 ] || panel "$tone╭─────────╮$R$gap" 
  panel "$tone│$R $label $tone│$R $bar$R $(printf '%s%3d%% %s' "$tone" "$p" "$mark")$R"
  [ "$BOXED" -eq 0 ] || panel "$tone╰─────────╯$R$gap"
}

rule() {
  line=''; k=0
  while [ $k -lt $(( INNER + 2 )) ]; do line="$line─"; k=$((k + 1)); done
  printf '%*s%s%s%s%s%s\033[K\n' "$LEFT" '' "$EDGE" "$1" "$line" "$2" "$R"
}

# The whole screen is rebuilt each time, so resizing never breaks the layout.
# The outer frame changes color with overall progress and ends bright green.
frame() {
  total=$(( (P1 + P2 + P3 + P4 + P5 + P6) / 6 ))
  if [ $total -ge 100 ]; then EDGE=$GREEN$B
  else eval "EDGE=\$M$(( total * 8 / 100 ))"; fi
  INNER=$(( BAR + 19 ))
  LEFT=$(( (COLS - INNER - 4) / 2 )); [ $LEFT -ge 0 ] || LEFT=0
  BOXED=1; height=22
  if [ "$ROWS" -gt 0 ] && [ "$ROWS" -lt 22 ]; then BOXED=0; height=10; fi
  printf '\033[H'
  top=$(( (ROWS - height) / 2 ))
  while [ $top -gt 0 ]; do printf '\033[K\n'; top=$((top - 1)); done
  rule '╭' '╮'
  blank=$(printf '%*s' "$INNER" '')
  panel "$blank"
  for i in 1 2 3 4 5 6; do stage $i; done
  panel "$blank"
  rule '╰' '╯'
  printf '\033[J'
}

draw() {
  [ $ANIMATE -eq 1 ] || return 0
  screen_size
  out=$(frame)
  printf '%s' "$out"
}

set_pct() {
  [ "$1" -gt "$PCT" ] || return 0
  PCT=$1; eval "P$STAGE=$PCT"
}

begin() { STAGE=$1; PCT=0; draw; }

# Fill the current bar smoothly up to $1.
fill() {
  while [ "$PCT" -lt "$1" ]; do
    n=$((PCT + 10)); [ $n -lt "$1" ] || n=$1
    set_pct "$n"
    [ $ANIMATE -eq 1 ] || continue
    TICK=$((TICK + 1)); draw; sleep 0.05
  done
}

done_stage() {
  fill 100
  [ $ANIMATE -eq 1 ] || printf '[%s/6] %s: 100%%\n' "$STAGE" "$1"
}

note() { NOTES="$NOTES$1
"; }

die() {
  printf '\n  %s✘ %s%s\n' "$RED" "$1" "$R" >&2
  [ -f "${LOG:-}" ] && printf '  %sLog: %s%s\n' "$GRAY" "$LOG" "$R" >&2
  exit 1
}

# Run a command in the background and animate until it ends.
# $1..$2 is the part of the current bar that this command covers.
# apt reports real progress on fd 3; other commands advance by estimate.
job() {
  lo=$1; hi=$2; shift 2
  : >"$STATUS"
  "$@" </dev/null >>"$LOG" 2>&1 3>>"$STATUS" &
  JOB=$!
  n=0
  while kill -0 "$JOB" 2>/dev/null; do
    if [ $ANIMATE -eq 1 ]; then
      line=$(tail -n 1 "$STATUS" 2>/dev/null)
      real=$(printf '%s' "$line" | cut -d: -f3 | cut -d. -f1)
      case "$real" in
        ''|*[!0-9]*)
          n=$((n + 1))
          if [ $((n % 5)) -eq 0 ] && [ "$PCT" -lt $((hi - 1)) ]; then set_pct $((PCT + 1)); fi ;;
        *)
          case "$line" in dlstatus*) real=$((real / 2)) ;; *) real=$((50 + real / 2)) ;; esac
          set_pct $(( lo + (hi - lo) * real / 100 )) ;;
      esac
      TICK=$((TICK + 1)); draw
    fi
    sleep 0.2
  done
  wait "$JOB"; rc=$?
  JOB=''
  [ $rc -ne 0 ] || fill "$hi"
  return $rc
}

apt_job() {
  lo=$1; hi=$2; shift 2
  job "$lo" "$hi" apt-get -o APT::Status-Fd=3 -o Dpkg::Options::=--force-confold -y "$@"
}

pm_install() {
  if [ "$PM" = apt ]; then apt_job "$1" "$2" install "$3"
  else job "$1" "$2" pacman -S --needed --noconfirm "$3"; fi
}

check_system() {
  # Detect by layout, not by app name, so renamed and modified builds work too.
  case "${PREFIX:-}" in
    /*/files/usr) ;;
    *) die "This script runs inside Termux (or a Termux-based app) only." ;;
  esac
  [ "$(id -u)" != "0" ] || die "Do not run as root. Open a normal Termux session."
  if command -v apt-get >/dev/null 2>&1; then PM=apt
  elif command -v pacman >/dev/null 2>&1; then PM=pacman
  else die "No supported package manager (apt or pacman)."; fi
  SDK=$(getprop ro.build.version.sdk 2>/dev/null)
  case "$SDK" in ''|*[!0-9]*) SDK=0 ;; esac
}

setup_storage() {
  if [ ! -d "$HOME/storage/shared" ] && command -v termux-setup-storage >/dev/null 2>&1; then
    termux-setup-storage </dev/null >>"$LOG" 2>&1
    i=0
    while [ $i -lt 150 ] && [ ! -d "$HOME/storage/shared" ]; do
      if [ $((i % 5)) -eq 0 ] && [ "$PCT" -lt 90 ]; then set_pct $((PCT + 3)); fi
      TICK=$((TICK + 1)); draw; sleep 0.2; i=$((i + 1))
    done
  fi
  [ -d "$HOME/storage/shared" ] || note "Storage not granted. Run: termux-setup-storage"
}

refresh() { job 0 30 apt-get -o APT::Update::Error-Mode=any update; }

# Official mirrors are only valid for the official prefix on Android 7+.
try_official_mirrors() {
  case "$PREFIX" in */com.termux/files/usr) ;; *) return 1 ;; esac
  if [ "$SDK" -gt 0 ] && [ "$SDK" -lt 24 ]; then return 1; fi
  list="$PREFIX/etc/apt/sources.list"
  [ -f "$list" ] && cp "$list" "$list.omar-backup"
  for url in https://packages-cf.termux.dev/apt/termux-main \
             https://packages.termux.dev/apt/termux-main; do
    echo "deb $url stable main" >"$list"
    refresh && return 0
  done
  [ -f "$list.omar-backup" ] && cp "$list.omar-backup" "$list"
  return 1
}

update_packages() {
  if [ "$PM" = pacman ]; then
    job 0 100 pacman -Syu --noconfirm || note "Upgrade failed, kept current packages"
    return
  fi
  refresh || try_official_mirrors || note "Mirror unreachable, used cached lists"
  fill 30
  apt_job 30 100 dist-upgrade || note "Upgrade failed, kept current packages"
}

# A tool counts only if it actually runs.
works() { "$1" --version </dev/null >>"$LOG" 2>&1; }

# zsh is required. Everything else is skipped if this build does not offer it.
install_packages() {
  pm_install 0 20 zsh
  works zsh || die "zsh could not be installed on this build."
  INSTALLED='zsh' SKIPPED=''
  at_pct=20
  for pkg in git curl python proot-distro; do
    pm_install $at_pct $((at_pct + 20)) "$pkg"
    at_pct=$((at_pct + 20)); fill $at_pct
    if [ "$pkg" = proot-distro ]; then check="command -v"; else check=works; fi
    if $check "$pkg" >/dev/null 2>&1; then INSTALLED="$INSTALLED $pkg"
    else SKIPPED="$SKIPPED $pkg"; fi
  done
}

# Use the Termux package when it exists, otherwise clone from GitHub.
install_plugin() {
  pm_install "$1" "$2" "$3" && return
  dir="$HOME/.zsh/$3"
  [ -f "$dir/$3.zsh" ] && return
  rm -rf "$dir"
  job "$1" "$2" git clone --depth 1 "https://github.com/zsh-users/$3" "$dir" || note "$3 skipped (optional)"
}

write_zshrc() {
  rc="$HOME/.zshrc"
  # Back up a user-made config once; never overwrite that backup.
  if [ -f "$rc" ] && ! grep -qF "$OLD_MARK" "$rc" && [ ! -f "$rc.omar-backup" ]; then
    cp "$rc" "$rc.omar-backup" || die "Could not back up .zshrc."
    note "Old .zshrc saved as .zshrc.omar-backup"
  fi
  { echo "$MARK"; cat <<'ZRC'
# Put your own settings in ~/.zshrc.local (kept across reinstalls).
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_DUPS HIST_IGNORE_SPACE PROMPT_SUBST

autoload -Uz compinit vcs_info && compinit -i
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':vcs_info:git:*' formats ' %F{207}(%b)%f'
precmd() { vcs_info }

PROMPT='%F{203}te%F{208}rm%F{220}ux%F{213}㉿%F{51}local%F{75}host %F{208}%~%f${vcs_info_msg_0_}
%(?.%F{51}.%F{209})❯%f '

alias 5='cd /storage/emulated/0/Download'
alias ll='ls -lah --color=auto'
alias ls='ls --color=auto'
export LS_COLORS='di=1;38;5;117:ln=38;5;183:ex=38;5;218'
if (( $+commands[pkg] )); then alias up='pkg update && pkg upgrade'
else alias up='pacman -Syu'; fi

[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

# Plugins (syntax highlighting must be loaded last).
for name in zsh-autosuggestions zsh-syntax-highlighting; do
  for f in "$PREFIX/share/$name/$name.zsh" "$HOME/.zsh/$name/$name.zsh"; do
    [[ -f $f ]] && { source "$f"; break; }
  done
done
unset name f

# Light colors for highlighting and suggestions.
typeset -A ZSH_HIGHLIGHT_STYLES
for k in command builtin alias function precommand hashed-command arg0; do
  ZSH_HIGHLIGHT_STYLES[$k]='fg=51'
done
unset k
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=246'
ZRC
  } >"$rc" || die "Could not write .zshrc."
}

verify() {
  touch "$HOME/.hushlogin"
  job 0 60 chsh -s zsh || note "Set the shell manually: chsh -s zsh"
  works zsh || die "Verification failed: zsh does not run."
}

# Keys pressed during the install are neither shown nor kept. Ctrl+C still works.
TTY_STATE=''
lock_input() {
  [ -t 1 ] && (: </dev/tty) 2>/dev/null || return 0
  TTY_STATE=$( (stty -g </dev/tty) 2>/dev/null )
  [ -n "$TTY_STATE" ] || return 0
  stty -echo -icanon </dev/tty
  printf '\033[?25l'
}

unlock_input() {
  [ -n "$TTY_STATE" ] || return 0
  # Throw away anything typed during the install.
  stty -icanon min 0 time 1 </dev/tty
  dd bs=4096 count=16 </dev/tty >/dev/null 2>&1
  stty "$TTY_STATE" </dev/tty
  printf '\033[?25h'
  TTY_STATE=''
}

cleanup() {
  [ -z "$JOB" ] || kill "$JOB" 2>/dev/null
  [ -z "${STATUS:-}" ] || rm -f "$STATUS"
  unlock_input
}

# Original red dragon in braille dots. $1 is the number of rows to show.
dragon() {
  shown=$1
  n=0
  for row in \
    '      ⣀⣠⣤⣴⠶              ⠲⣦⣤⣄⣀      ' \
    '   ⢀⣴⣾⢟⣫⠝⠁ ⢀            ⡀ ⠈⠫⣝⡻⣷⣦⡀   ' \
    '  ⣴⣿⢟⣴⣿⣿⣷⣶⠄ ⣷⣄        ⣠⣾⠁⠠⣶⣾⣿⣿⣦⡻⣿⣦  ' \
    ' ⣼⣿⢏⣾⣿⣿⠟⠋   ⠸⣿⣷⣄⡀  ⢀⣠⣾⣿⠏   ⠙⠻⣿⣿⣷⡹⣿⣧ ' \
    '⢠⣿⡟⣼⣿⣿⣦⣤⣤⣀   ⠈⠻⣿⣿⣾⣷⣿⣿⠟⠁   ⣀⣤⣤⣴⣿⣿⣧⢻⣿⡄' \
    '⢸⣿⡇⣿⣿⣿⣿⡿⠋⠁  ⢤⣀⣠⡿⣿⣿⣿⣿⢿⡆⣀⡤   ⠙⢿⣿⣿⣿⣿⣸⣿⡇' \
    '⢸⣿⡏⣿⣿⡿⠋      ⠻⣿⣧⣈⣽⣯⣁⣼⢿⠟      ⠙⢿⣿⣿⢹⣿⡇' \
    '⠘⣿⣧⢻⣿⣿⣿⣷⣶⡶    ⠁⠈⣿⣿⣿⣿⠃⠈    ⢲⣶⣾⣿⣿⣿⡟⣼⣿⠃' \
    ' ⠹⣿⣮⠻⣿⣿⣿⡿⠁     ⢠⠿⣿⣿⠿⡄      ⢿⣿⣿⣿⠟⣵⣿⠏ ' \
    '  ⠙⣿⣷⣍⡻⣿⣁⣠⣴⣶⣿⣦⣀⣿⠷⣶⣶⠿⣿⣀⣴⣿⣶⣦⣄⣈⣿⢟⣫⣾⣿⠋  ' \
    '   ⠈⠙⢿⣿⣶⣭⣛⠿⢿⣿⣿⣿⣿⡷⣶⣶⢿⣿⣿⣿⣿⡿⠿⣛⣭⣶⣿⡿⠋⠁   ' \
    '      ⠈⠙⠛⠿⠿⣿⣾⣿⣿⣽⣷⣶⣶⣿⣯⣿⣿⣿⣿⠿⠿⠛⠋⠁      ' \
    '           ⠈ ⠈⠉⠉⠁⠈⠁⠈⠉⠉⠁ ⠁           '
  do
    n=$((n + 1))
    if [ $n -le "$shown" ]; then at $(( (COLS - 36) / 2 )) "$RED$row"; else at 0 ''; fi
  done
}

# Moving color number $1 of the welcome card.
# shellcheck disable=SC2154
hue() { eval "HUE=\$M$(( ($1 + TICK / 2) % 8 ))"; }

card_edge() {
  line=''; k=0
  while [ $k -lt $(( CARD - 2 )) ]; do line="$line─"; k=$((k + 1)); done
  printf '%*s%s%s%s%s%s\033[K\n' "$LEFT" '' "$EDGE" "$1" "$line" "$2" "$R"
}

# A card row. $1 is the visible width of $2, which may contain colors.
card() {
  before=$(( (CARD - 2 - $1) / 2 ))
  printf '%*s%s│%*s%s%*s%s│%s\033[K\n' "$LEFT" '' "$EDGE" "$before" '' "$2$R" \
    $(( CARD - 2 - $1 - before )) '' "$EDGE" "$R"
}

# A centered card row of plain ASCII text, shown from step $2 on.
say() {
  if [ "$STEP_NOW" -ge "$2" ]; then hue "$3"; card ${#1} "$HUE$1"; else card 0 ''; fi
}

# The name, letter by letter, each in its own moving color.
owner() {
  if [ "$STEP_NOW" -lt 17 ]; then card 0 ''; return; fi
  text=''; rest='Omar Cherigui'; k=0
  while [ -n "$rest" ]; do
    ch=${rest%"${rest#?}"}; rest=${rest#?}
    hue $k; text="$text$HUE$B$ch"; k=$((k + 1))
  done
  card 13 "$text"
}

# "label  value" row, shown from step $1 on.
fact() {
  if [ "$STEP_NOW" -lt "$1" ]; then card 0 ''; return; fi
  hue "$4"
  card 32 "$HUE✓ $(printf '%-9s' "$2")$W$(printf '%-21.21s' "$3")"
}

# Blank card rows are dropped on very short screens.
spacer() { [ "$ROWS" -gt 0 ] && [ "$ROWS" -lt 26 ] || card 0 ''; }

welcome_frame() {
  STEP_NOW=$1
  CARD=$(( COLS - 4 )); [ $CARD -le 44 ] || CARD=44; [ $CARD -ge 36 ] || CARD=36
  LEFT=$(( (COLS - CARD) / 2 )); [ $LEFT -ge 0 ] || LEFT=0
  printf '\033[H'
  top=$(( (ROWS - 26) / 2 ))
  while [ $top -gt 0 ]; do printf '\033[K\n'; top=$((top - 1)); done
  dragon "$STEP_NOW"
  hue 0; EDGE=$HUE
  card_edge '╭' '╮'
  say 'Welcome' 15 2
  owner
  spacer
  fact 20 Device "$(uname -m), Android $RELEASE" 0
  fact 23 Storage "ready" 1
  fact 26 Termux "updated" 2
  tools=''; for t in $INSTALLED; do
    case "$t" in zsh|proot-distro) ;; *) tools="$tools$t " ;; esac
  done
  fact 29 Tools "${tools:-none}" 3
  case " $INSTALLED " in *" proot-distro "*) linux="proot-distro" ;; *) linux="not available" ;; esac
  fact 32 Linux "$linux" 4
  fact 35 Shell "zsh configured" 5
  spacer
  say 'Star omarforge on GitHub' 38 6
  card_edge '╰' '╯'
  printf '\033[J'
}

# About ten seconds, then a clean screen for the first prompt.
welcome() {
  if [ $ANIMATE -eq 0 ]; then
    echo "Welcome to OMAR Forge by Omar Cherigui. Setup is complete."
  else
    RELEASE=$(getprop ro.build.version.release 2>/dev/null)
    printf '\033[2J\033[3J'
    step=1
    while [ $step -le 55 ]; do
      screen_size
      TICK=$step
      out=$(welcome_frame "$step")
      printf '%s%s' "$R" "$out"
      sleep 0.15
      step=$((step + 1))
    done
    printf '%s\033[2J\033[3J\033[H' "$R"
  fi
  if [ -n "$NOTES" ]; then printf '%s%s%s\n' "$YELLOW" "$NOTES" "$R"; fi
}

uninstall() {
  rc="$HOME/.zshrc"
  if [ -f "$rc.omar-backup" ]; then mv "$rc.omar-backup" "$rc"
  elif [ -f "$rc" ] && grep -qF "$OLD_MARK" "$rc"; then rm -f "$rc"; fi
  rm -f "$HOME/.hushlogin"
  chsh -s bash </dev/null >/dev/null 2>&1
  echo "Removed. Packages were kept. Restart Termux."
}

main() {
  setup_ui
  if [ "${1:-}" = "--uninstall" ]; then uninstall; return; fi
  screen_size
  check_system
  LOG="$HOME/omarforge.log"; STATUS="$HOME/.omarforge.status"
  echo "OMAR Forge $VERSION" >"$LOG"
  export DEBIAN_FRONTEND=noninteractive
  trap cleanup EXIT
  trap 'exit 130' INT TERM HUP
  lock_input
  if [ $ANIMATE -eq 1 ]; then
    printf '\033[2J\033[3J'
  fi
  begin 1; setup_storage;   done_stage "Storage"
  begin 2; update_packages; done_stage "Update"
  begin 3; install_packages; done_stage "Tools"
  begin 4; install_plugin 0 50 zsh-autosuggestions; fill 50
           install_plugin 50 100 zsh-syntax-highlighting; done_stage "Plugins"
  begin 5; write_zshrc;     done_stage "Shell"
  begin 6; verify;          done_stage "Verify"
  [ $ANIMATE -eq 0 ] || sleep 5
  welcome
  cleanup
  trap - EXIT
  # stdin is the curl pipe: reattach the new shell to the real terminal.
  if [ -t 1 ] && (: </dev/tty) 2>/dev/null; then
    cd "$HOME" || exit 1
    exec zsh -l </dev/tty
  fi
}

main "$@"
