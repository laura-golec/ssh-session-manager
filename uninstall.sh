#!/usr/bin/env bash
# Removes ssh-menu: the marked blocks in your startup files and ~/.local/share/ssh-menu.
# Leaves tmux/screen installed and doesn't touch your sessions.
set -u
DEST=$HOME/.local/share/ssh-menu

for f in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.bash_login" \
         "$HOME/.profile" "$HOME/.screenrc"; do
  [ -f "$f" ] && grep -qF '# >>> ssh-menu >>>' "$f" || continue
  tmp=$(mktemp)
  # drop the block, and the blank line the installer put before it
  awk '
    /^# >>> ssh-menu >>>$/ { skip = 1; held = 0; next }
    skip { if (/^# <<< ssh-menu <<<$/) skip = 0; next }
    held { print ""; held = 0 }
    /^$/ { held = 1; next }
    { print }
    END { if (held) print "" }
  ' "$f" > "$tmp"
  if [ -s "$tmp" ]; then
    cat "$tmp" > "$f"          # write through, so symlinks and permissions stay
    echo "Cleaned $f"
  else
    rm -f "$f"                 # the installer created it and nothing else is in it
    echo "Removed $f (only had the ssh-menu block)"
  fi
  rm -f "$tmp"
done

rm -rf "$DEST"
echo "Removed $DEST"
echo "Backups the installer made (*.before-ssh-menu) are left in place; delete them if you like."
