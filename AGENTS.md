# AGENTS.md

NixOS dotfiles flake (single `x86_64-linux` system per host, home-manager as a NixOS module). `CLAUDE.md` just includes this file. `README.md` is a stale-ish install guide; trust `flake.nix`, `configuration.nix`, `home.nix`.

## Structure

- `flake.nix` **auto-discovers hosts**: every dir under `hosts/` except `example` becomes a `nixosConfiguration`. No flake edit needed to add a host. Current hosts: `hp-nixos-btw` (this machine, per `~/.hostname`), `hp-red-laptop`.
- Module order per host: `hosts/<host>/configuration.nix` (host-only: bootloader, hostname, hardware) → shared `configuration.nix` (system) → `home.nix` (home-manager, `users.${username}`).
- Per-host identity files `hosts/<host>/{username,git-name,git-email}` are read (trimmed) by `flake.nix` and passed as `username`/`gitName`/`gitEmail` via `specialArgs` and `extraSpecialArgs`. Username is `magictt` on real hosts.
- Flake inputs reach modules via args, not overlays: `hyprland` is in `specialArgs` only (not available in `home.nix`); `zen-browser`, `tmux-project-switcher`, `workmux` go to both; `spicetify-nix` is a home-manager `sharedModule`. `workmux` is overridden in `flake.nix` with `doCheck = false` (flaky upstream test) — keep that.
- `home.nix` auto-maps whole directories (no manual entries):
  - `home/config/<name>` → `~/.config/<name>` as **out-of-store symlinks** (edits apply live, no rebuild needed for content changes; adding a new dir needs a rebuild).
  - `home/claude/{agents,commands}/*` → `~/.claude/{agents,commands}/*` per file (Claude keeps runtime state in `~/.claude`), and also → `~/.pi/agent/prompts/*` for the pi agent (files without `$ARGUMENTS` get a generated copy with a `## Request` section appended).
  - `bin/*` → `~/.local/bin/*` (copied into the store, executable — rebuild to pick up changes).
- Symlinks point at absolute `~/Desktop/repos/dotfiles/...`; the repo must stay at that path.
- Not auto-linked: `home/.zshrc` and `home/.tmux.conf` are inlined via `builtins.readFile`; `home/rofi/*` is referenced directly; `home/pi/extensions/exa-always-on.ts` has an explicit link.
- `home/config/opencode` is opencode's **global** config (`~/.config/opencode`), not repo-local config.
- `.claude/skills` is a symlink to `.agents/skills` (vendored skills, tracked in `skills-lock.json`).

## Build / verify

- To verify: `nix flake check` + build all hosts (tests/test-flake/). CI runs this on PRs; locally it's slow — don't run casually.
- Rebuild current host: `nrs` (script in `bin/nrs`, reads `~/.hostname`, runs `sudo nixos-rebuild switch --flake ~/Desktop/repos/dotfiles#<host>`). `nix-upgrade` (zsh alias) = `nix flake update` + switch.
- Explicit: `sudo nixos-rebuild switch --flake .#hp-nixos-btw`.
- CI (`.github/workflows/test-flake.yml`, on PRs/pushes to main, skips `**.md`-only changes) runs `bash tests/test-flake.sh` = `nix flake check` then `nix build .#nixosConfigurations.<host>.config.system.build.toplevel` for every non-example host. Run that locally for full verification; it's slow — don't run casually. Single host without sudo: `nix build --no-link .#nixosConfigurations.hp-nixos-btw.config.system.build.toplevel`.
- `update-flake.yml` weekly bumps `flake.lock`, tests, and opens a PR on `chore/update-flake-lock`.
- Formatters: Nix → `alejandra`, Lua → `stylua`. Commits use conventional style (`feat(scope):`, `chore(...)`, `docs(...)`).

## Gotchas

- **Flake only sees git-tracked files.** New files (hosts, `home/config/<dir>`, `bin/*`) must be `git add`ed before a build or they are invisible/"does not exist". Don't gitignore whole dirs under `home/config` (breaks the `readDir` mapping); ignore specific files instead (see `.gitignore` for anki/opencode secrets).
- Never commit `home/config/opencode/service.json` or `home/config/anki/sync-{username,key}` (secrets, gitignored).
- `hosts/example` is the install template: placeholders `changeme` (username), `changeme-host` (hostname), `<GITNAME>`/`<GITEMAIL>`; its `hardware-configuration.nix` import is optional via `pathExists`. Never build it. `autoSetup.sh` (run from the NixOS ISO) copies it to `hosts/<hostname>`, `sed`s the placeholders, copies hardware config from `/mnt`, writes `~/.hostname` and `~/.username`, then `nixos-install --flake`.
- If `~/.hostname` stops matching a `hosts/` dir, `nrs`/`nix-upgrade` break.
- Hyprland must come from its own flake input, which must **not** `follows` root `nixpkgs` (breaks the `hyprland.cachix.org` cache → compiles from source). Keep that substituter + key in `configuration.nix` (CI also uses the cachix action).
- `home.nix` pins rev+hash for several `fetchFromGitHub` sources (e.g. `better-claude` marketplace for Claude Code plugins, ohmyzsh plugin); update the hash when bumping the rev.
- `sudo` NOPASSWD is only for `~/.local/bin/toggle-airplane` — don't extend without justification.
- Runtime files (`.zshrc`, `.tmux.conf`, waybar on-click) use `$HOME`, not a hardcoded username.
- `home/config/hypr` uses `hyprland.lua` (not `hyprland.conf`). The nvim namespace `magictt.core` is unrelated to the account name.
- Branches: work on `main`; `origin/arch` is legacy Arch + `stow` dotfiles, reference only.
- **New feature/bugfix branches: always create a new branch and use a git worktree** (e.g. `git worktree add ../dotfiles-<branch> <branch>` or `workmux`/`opencode.worktree_create`). This keeps the main working directory on `main` and avoids disrupting the current session. Delete the worktree when done.
- **Session workflow for ALL agents (T3 Code, Claude Code, pi, etc.):** when starting work on a branch, **automatically move the session to the worktree** for that branch. The diff panel, file ops, and commands all run from the worktree directory.
  - **Universal launcher:** `bin/worktree-session <branch> [agent] [args...]` — creates/finds the worktree and launches the agent with it as cwd.
    - `opencode` → outputs JSON for `tools.opencode.session.move` (use from OpenCode)
    - `claude` → launches `claude` CLI in worktree
    - `pi` → launches `pi` agent in worktree
    - `shell`/`zsh`/`bash` → interactive shell in worktree
    - `t3-thread` → new T3 Code thread in worktree
    - `<any-command>` → runs command in worktree
    - *(no agent)* → prints worktree path for manual use
  - **OpenCode-only helper:** `bin/worktree-session-opencode <branch>` — outputs JSON for `tools.opencode.session.move({ directory: "..." })`.
  - The worktree IS the project root for that branch. Worktrees live at `../dotfiles-worktrees/<branch>/`.
- **Consider opening a GitHub issue** for the feature/bugfix if one doesn't exist. Reference it in the branch name (e.g. `fix/123-battery-module`) and in commits with `Closes #123` to auto-close on push.
- `tmp/` is gitignored scratch space. Working tree may have uncommitted changes — check `git status`.

## Where things go

- System packages/services: `configuration.nix`; user packages/dotfiles: `home.nix`.
- Host hardware/boot: `hosts/<host>/`.
- Waybar: `home/config/waybar/config.jsonc`; Hyprland: `home/config/hypr/hyprland.lua`.
