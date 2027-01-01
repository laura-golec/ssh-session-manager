# ssh-menu login hook. Sourced at the end of ~/.zshrc or ~/.bashrc (works in both).
# Shows the menu only on an interactive SSH login with a terminal, outside tmux/screen.
# Skip it once:   ssh -t <host> NOMENU=1 bash    (or zsh)
# Turn it off:    touch ~/.nomenu     (rm ~/.nomenu to turn it back on)
case $- in *i*)
  if [ -n "$SSH_TTY" ] && [ -t 0 ] && [ -t 1 ] && [ -z "$STY" ] && [ -z "$TMUX" ] \
     && [ -z "$NOMENU" ] && [ -z "$SSH_MENU_SHOWN" ] && [ ! -e "$HOME/.nomenu" ] \
     && [ -x "$HOME/.local/share/ssh-menu/bin/ssh-menu" ]; then
    export SSH_MENU_SHOWN=1           # shells started from this one don't show it again
    trap ':' INT                      # Ctrl-C ends the menu, not this shell's startup
    "$HOME/.local/share/ssh-menu/bin/ssh-menu"; _ssh_menu_rc=$?
    trap - INT
    [ "$_ssh_menu_rc" -eq 0 ] && exit 0   # a session ran and was detached/ended: log out
    [ "$_ssh_menu_rc" -eq 10 ] && "$HOME/.local/share/ssh-menu/bin/ssh-menu-greeting" - raw
    unset _ssh_menu_rc
  fi ;;
esac
