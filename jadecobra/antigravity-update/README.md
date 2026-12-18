# Antigravity and pi auto-update

`agy plugin install` copies a git source once and has no update command, and its auto-upgrade only covers marketplace plugins (see the PR for the help text). So a launchd job fast-forwards a read-only clone of `dist`, and `~/.gemini/config/plugins/pstack` points at that clone. `update.sh` never runs `sync.sh`, never pushes, refuses a dirty tree, and logs each run to `~/Library/Logs/pstack-antigravity-update.log`.

The same job then runs `pi update https://github.com/jadecobra/agentic` when pi is installed. pi has no setting that updates packages on start, and a plain `pi update` updates only pi itself. The per-package form leaves other pi packages alone. The job keeps its Antigravity name so an existing install picks this up with no reinstall: the script updates itself with the clone.

Install (owner approval needed; nothing here runs on its own):

```sh
git clone --branch dist --single-branch https://github.com/jadecobra/agentic.git ~/.local/share/pstack-dist
S=~/.local/share/pstack-dist/jadecobra/antigravity-update
sed -e "s|__SCRIPT__|$S/update.sh|" -e "s|__HOME__|$HOME|" "$S/com.jadecobra.pstack-antigravity.plist" > ~/Library/LaunchAgents/com.jadecobra.pstack-antigravity.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.jadecobra.pstack-antigravity.plist
ln -sfn ~/.local/share/pstack-dist/harness/pstack/antigravity ~/.gemini/config/plugins/pstack
```

Uninstall: `launchctl bootout gui/$(id -u)/com.jadecobra.pstack-antigravity`, delete the plist, and point the symlink back at a local clone.
