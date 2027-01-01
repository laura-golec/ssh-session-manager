# ssh-session-manager

A small menu that greets you every time you SSH into a machine:

```
1) new  2) resume  3) browse  4) raw
>
```

- **new** starts a fresh tmux (or screen) session named after a random animal (`otter`, `gecko`, `puffin`…), and shows a coloured banner for it:

  ```
      ████████████████████████████████████████████
      ████████████   OTTER · NEW   ███████████████   ← in the animal's colour
      ████████████████████████████████████████████
  ```
  Each animal group has its own colour: ocean animals are blue, reptiles green, cats orange, and so on.
- **resume** jumps back into the session you used most recently.
- **browse** lists your open sessions (name, attached/detached, last used) so you can pick one.
- **raw** gives you a plain shell, no session.

Detaching from the session (or ending it) also ends the SSH login. Names already in use are skipped, so two sessions never share an animal.

Works with **zsh or bash**, **tmux or GNU screen**, on Linux and macOS. The installer works out which you have.

## Install

On the machine you SSH **into**:

```sh
git clone https://github.com/laura-golec/ssh-session-manager.git
cd ssh-session-manager
./install.sh
```

(No git? Download the ZIP from the green **Code** button on GitHub, unzip it, and run `./install.sh` in that folder.)

That's it. Log out and SSH back in to see the menu. You can delete the downloaded folder afterwards.

The installer:

1. Uses tmux or screen, whichever you have. If you have both, it picks the one you have a config file for, otherwise tmux. If you have neither, it offers to install tmux. That needs admin rights (it asks first, and uses `sudo` or Homebrew). If it can't, it tells you to ask your IT team for `tmux`, and the menu switches itself on once tmux is there.
2. Copies everything to `~/.local/share/ssh-menu`.
3. Adds one clearly marked block to the end of `~/.zshrc` or `~/.bashrc`, depending on your login shell, and saves a backup first (`*.before-ssh-menu`). For bash it also makes sure your login file loads `~/.bashrc`. For screen it turns off the splash page in `~/.screenrc`.

Running it again is safe: it doesn't add the block twice and it keeps your settings.

## Everyday use

| To…                          | Do this |
|------------------------------|---------|
| Skip the menu once           | `ssh -t yourhost NOMENU=1 zsh` (or `bash`) |
| Turn the menu off            | `touch ~/.nomenu` (and `rm ~/.nomenu` to turn it back on) |
| Change the animals or colours| edit `~/.local/share/ssh-menu/animals.txt` |
| Switch between tmux and screen | edit `MUX=` in `~/.local/share/ssh-menu/config` |
| Change the banner width      | `BANNER_WIDTH=` in the same file: `auto` (fills the terminal, the default) or a number of columns to cap it at |

The menu only appears on an interactive SSH login with a terminal. `scp`, `rsync`, `ssh host some-command`, and shells inside tmux/screen never see it. Ctrl-C at the menu gives you a normal shell.

### animals.txt

One animal per line. A `## <group> = <colour>` line starts a colour group:

```
## ocean = blue
otter
whale

## cats = orange
lynx
```

Colours: blue, green, cyan, red, orange, yellow, white, brown, pink, purple, grey. On terminals without 256 colours, the nearest basic colour is used. If every animal is in use, sessions get a timestamp name such as `0101-1530`.

## Uninstall

```sh
~/.local/share/ssh-menu/uninstall.sh
```

This removes the marked blocks and the installed files. It leaves tmux/screen and any open sessions alone.

## License

Public domain ([Unlicense](LICENSE)): do whatever you like with it.
