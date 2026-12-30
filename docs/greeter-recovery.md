# When the login screen fails

greetd shows a Bloodshell greeter on TTY 1. Its files are in `/etc/greetd` and are not versioned here.

## Get back in

1. Press Ctrl + Alt + F3 and log in with your user.
2. Run `start-hyprland`. The desktop does not need greetd.

If the login screen keeps coming back and gets in the way, stop it from a TTY that is not the first one:

```bash
sudo systemctl disable --now greetd     # closes the greeter and any session it started
sudo systemctl enable greetd            # to use it again from the next boot
```

If no TTY answers, add `systemd.unit=multi-user.target systemd.mask=greetd.service` to the kernel line in the boot
menu. It only lasts for that boot.

## Find out why

```bash
cd ~/dotfiles
./scripts/greeter.sh logs      # greeter, greetd, and what the session said
./scripts/greeter.sh check     # known mistakes in /etc/greetd
```

How to read it:

| What you see | What it means |
| --- | --- |
| `session opened` and `session closed` in the same second, and nothing from `login-session` | The command never ran. Look at the one in `bloodshell-greeter` |
| `login-session` or `uwsm` says a compositor or `graphical-session` target is already active | Your user still has a desktop open in another TTY. Close it, or reboot |
| `login-session` has another error | The compositor failed. `journalctl --user -b -u 'wayland-wm@*'` has the rest |
| `greetd reported` in `bloodshell-greeter` | greetd refused the login: password, account or PAM |

## Go back

```bash
./scripts/greeter.sh fallback                             # greetd's text login instead of Bloodshell
./scripts/greeter.sh restore /var/backups/greetd/<date>   # put a backup back
```

Both back up first, and apply the next time greetd starts. Do not restart greetd from a desktop it started: that closes it.

## The rule for session commands

greetd joins the command with spaces and gives it to a shell. In `init.lua`, each item of `cmd` has to be one plain word:
no `sh -c "..."` and no redirections. `{ "/bin/sh", "-c", "exec uwsm start" }` ends up as `sh -c exec`, which exits
without an error, and the login screen comes back.
