#!/usr/bin/env bash
# Installs ssh-menu for the current user: no admin rights needed unless tmux/screen is missing.
#   ./install.sh
# What it does:
#   1. picks tmux or screen (installs tmux if neither is there and it can)
#   2. copies the files to ~/.local/share/ssh-menu
#   3. adds a marked block to ~/.zshrc or ~/.bashrc (whichever your login shell uses)
# Run it again any time: it keeps your animals.txt and config. Undo: ./uninstall.sh
set -u

SRC=$(cd "$(dirname "$0")" && pwd)
DEST=$HOME/.local/share/ssh-menu
BEGIN='# >>> ssh-menu >>>'
END='# <<< ssh-menu <<<'

have() { command -v "$1" >/dev/null 2>&1; }
say()  { printf '%s\n' "$*"; }
ask()  {  # $1 = question; Enter means yes
  local a
  if [ -t 0 ]; then read -r -p "$1 [Y/n] " a || return 1
  elif { : </dev/tty; } 2>/dev/null; then read -r -p "$1 [Y/n] " a </dev/tty 2>/dev/tty || return 1
  else return 1   # no keyboard to ask: don't install anything
  fi
  case $a in ''|[Yy]*) return 0 ;; *) return 1 ;; esac
}

# add_block <file> <lines...>: append a marked block unless the file already has one
add_block() {
  local f=$1; shift
  if [ -f "$f" ] && grep -qF "$BEGIN" "$f"; then
    say "  $f: already set up"
    return
  fi
  if [ -s "$f" ]; then
    cp -p "$f" "$f.before-ssh-menu"
    say "  $f: added a block at the end (backup: $f.before-ssh-menu)"
  else
    say "  $f: created"
  fi
  { [ -s "$f" ] && echo; echo "$BEGIN"; printf '%s\n' "$@"; echo "$END"; } >> "$f"
}

say "Installing ssh-menu"
say

# --- 1. tmux or screen -------------------------------------------------------
MUX=
if [ -r "$DEST/config" ]; then
  MUX=$(sed -n 's/^MUX=\([a-z]*\).*/\1/p' "$DEST/config" | head -n 1)
  have "$MUX" || MUX=
fi
if [ -z "$MUX" ]; then
  if have tmux && have screen; then
    # both: go with the one that has a config file, else tmux
    if [ -e "$HOME/.screenrc" ] && [ ! -e "$HOME/.tmux.conf" ] && [ ! -e "$HOME/.config/tmux/tmux.conf" ]; then
      MUX=screen
    else
      MUX=tmux
    fi
  elif have tmux; then MUX=tmux
  elif have screen; then MUX=screen
  fi
fi

if [ -z "$MUX" ]; then
  say "Neither tmux nor screen is installed. The menu needs one of them."
  install_cmd=
  if have brew; then install_cmd="brew install tmux"
  elif have apt-get; then install_cmd="apt-get install -y tmux"
  elif have dnf; then install_cmd="dnf install -y tmux"
  elif have yum; then install_cmd="yum install -y tmux"
  elif have pacman; then install_cmd="pacman -S --noconfirm tmux"
  elif have zypper; then install_cmd="zypper --non-interactive install tmux"
  elif have apk; then install_cmd="apk add tmux"
  fi
  if [ -n "$install_cmd" ]; then
    case $install_cmd in
      brew*) ;;
      *) if [ "$(id -u)" -ne 0 ]; then
           if have sudo; then install_cmd="sudo $install_cmd"; else install_cmd=; fi
         fi ;;
    esac
  fi
  if [ -n "$install_cmd" ] && ask "Install tmux now? (runs: $install_cmd)"; then
    case $install_cmd in *apt-get*) ${install_cmd%% install*} update >/dev/null 2>&1 ;; esac
    $install_cmd && have tmux && MUX=tmux
  fi
  if [ -z "$MUX" ]; then
    say
    say "!! tmux isn't installed (installing it usually needs admin rights)."
    say "!! Ask your IT team to install \"tmux\" (or \"GNU screen\") on this machine."
    say "!! Everything else is installed now: the menu starts working by itself once"
    say "!! tmux or screen is there. Until then you just get a normal shell."
    say
  fi
fi
[ -n "$MUX" ] && say "Using: $MUX"

# --- 2. files ----------------------------------------------------------------
mkdir -p "$DEST/bin"
cp "$SRC/bin/ssh-menu" "$SRC/bin/ssh-menu-greeting" "$DEST/bin/"
cp "$SRC/hook.sh" "$SRC/uninstall.sh" "$DEST/"
chmod +x "$DEST/bin/ssh-menu" "$DEST/bin/ssh-menu-greeting" "$DEST/uninstall.sh"
if [ -e "$DEST/animals.txt" ]; then
  say "Kept your animals.txt"
else
  cp "$SRC/animals.txt" "$DEST/"
fi
if [ -e "$DEST/config" ]; then
  [ -n "$MUX" ] && sed -i.bak "s/^MUX=.*/MUX=$MUX/" "$DEST/config" && rm -f "$DEST/config.bak"
  say "Kept your config"
else
  cat > "$DEST/config" <<EOF
# ssh-menu settings. Edit freely; the menu reads this on every login.
MUX=${MUX:-tmux}          # tmux or screen (if it's missing, the other one is used)
BANNER_WIDTH=auto # auto = full terminal width, or a number of columns to cap it at
EOF
fi
say "Files: $DEST"
say

# --- 3. shell startup files --------------------------------------------------
HOOK='[ -f "$HOME/.local/share/ssh-menu/hook.sh" ] && . "$HOME/.local/share/ssh-menu/hook.sh"'
shell=$(basename "${SHELL:-bash}")
case $shell in
  zsh)
    add_block "$HOME/.zshrc" "$HOOK" ;;
  bash)
    add_block "$HOME/.bashrc" "$HOOK"
    # An SSH login runs bash as a login shell, which reads only the first of these it finds.
    # Make sure that file loads ~/.bashrc, or the menu never shows.
    login=
    for f in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
      [ -f "$f" ] && { login=$f; break; }
    done
    if [ -z "$login" ]; then
      add_block "$HOME/.bash_profile" '[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"'
    elif ! grep -q 'bashrc' "$login"; then
      add_block "$login" '[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"'
    fi ;;
  *)
    say "!! Your login shell is $shell. ssh-menu supports zsh and bash, so I didn't"
    say "!! change any startup file. To use it, switch to zsh or bash and run this again." ;;
esac

# screen shows a splash page that waits for a key; switch it off
if [ "$MUX" = screen ] && ! grep -qs '^[[:space:]]*startup_message[[:space:]]\+off' "$HOME/.screenrc"; then
  add_block "$HOME/.screenrc" 'startup_message off'
fi

say
say "Done. Log in over SSH to see the menu:"
say "  1) new  2) resume  3) browse  4) raw"
say "Skip it once: ssh -t <host> NOMENU=1 $shell    Turn it off: touch ~/.nomenu"
say "Animals and colours: $DEST/animals.txt    Settings: $DEST/config"
say "Uninstall: $DEST/uninstall.sh"
