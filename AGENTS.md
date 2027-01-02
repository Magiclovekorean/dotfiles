# AGENTS.md

NixOS dotfiles flake (single `x86_64-linux` system per host, home-manager as a NixOS module). `README.md` is a stale-ish install guide; trust `flake.nix`, `configuration.nix`, `home.nix`.

## Structure

- `flake.nix` **auto-discovers hosts**: every dir under `hosts/` except `example` becomes a `nixosConfiguration`. No flake edit needed to add a host. Current hosts: `hp-nixos-btw` (this machine, per `~/.hostname`), `hp-red-laptop`.
- Module order per host: `hosts/<host>/configuration.nix` (host-only: bootloader, hostname, hardware) → shared `configuration.nix` (system) → `home.nix` (home-manager, `users.${username}`).
- Per-host identity files `hosts/<host>/{username,git-name,git-email}` are read (trimmed) by `flake.nix` and passed as `username`/`gitName`/`gitEmail` via `specialArgs` and `extraSpecialArgs`. Username is `magictt` on real hosts.
- Flake inputs reach modules via args, not overlays: `hyprland` is in `specialArgs` only (not available in `home.nix`); `zen-browser`, `tmux-project-switcher`, `workmux` go to both; `spicetify-nix` is a home-manager `sharedModule`. `workmux` is overridden in `flake.nix` with `doCheck = false` (flaky upstream test) — keep that.
- `home.nix` auto-maps whole directories (no manual entries):
  - `home/config/<name>` → `~/.config/<name>` as **out-of-store symlinks** (edits apply live, no rebuild needed for content changes; adding a new dir needs a rebuild).
  - `bin/*` → `~/.local/bin/*` (copied into the store, executable — rebuild to pick up changes).
- Symlinks point at absolute `~/Desktop/repos/dotfiles/...`; the repo must stay at that path.
- Not auto-linked: `home/.zshrc` and `home/.tmux.conf` are inlined via `builtins.readFile`; `home/rofi/*` is referenced directly.
- `home/config/opencode` is opencode's **global** config (`~/.config/opencode`), not repo-local config.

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
- `home.nix` pins rev+hash for several `fetchFromGitHub` sources (e.g. ohmyzsh plugin); update the hash when bumping the rev.
- `sudo` NOPASSWD is only for `~/.local/bin/toggle-airplane` — don't extend without justification.
- GPU group access (`video`, `render`) is configured via `users.users.${username}.extraGroups` in `configuration.nix`, not sudo rules.
- Runtime files (`.zshrc`, `.tmux.conf`, waybar on-click) use `$HOME`, not a hardcoded username.
- `home/config/hypr` uses `hyprland.lua` (not `hyprland.conf`). The nvim namespace `magictt.core` is unrelated to the account name.
- Branches: work on `main`; `origin/arch` is legacy Arch + `stow` dotfiles, reference only.
- **New feature/bugfix branches: always create a new branch and use a git worktree** (e.g. `git worktree add ../dotfiles-<branch> <branch>` or `workmux`/`opencode.worktree_create`). This keeps the main working directory on `main` and avoids disrupting the current session. Delete the worktree when done.
- **Consider opening a GitHub issue** for the feature/bugfix if one doesn't exist. Reference it in the branch name (e.g. `fix/123-battery-module`) and in commits with `Closes #123` to auto-close on push.
- `tmp/` is gitignored scratch space. Working tree may have uncommitted changes — check `git status`.

## Where things go

- System packages/services: `configuration.nix`; user packages/dotfiles: `home.nix`.
- Host hardware/boot: `hosts/<host>/`.
- Waybar: `home/config/waybar/config.jsonc`; Hyprland: `home/config/hypr/hyprland.lua`.

## Comment policy

**Zero comments by default**, in every language and file type (Nix, Python, Bash, Lua, JSON, YAML, workflow files, …) and for every agent. A comment is acceptable only when it explains non-obvious reasoning the code cannot carry itself.

Never add comments that:

- restate a variable, function, or attribute name;
- describe a dependency, input, or option already identifiable from its name or URL;
- explain a straightforward configuration option;
- decorate code with section headers or banner separators;
- narrate the implementation step by step.

Comments should primarily explain:

- why an implementation or configuration decision exists;
- non-obvious constraints or assumptions;
- workarounds and compatibility requirements;
- behaviour that would otherwise be difficult to understand.

When in doubt, omit the comment rather than adding one speculatively.

Before completing any work, re-read every comment you introduced and remove those that add no information. Preserve existing comments that record real technical reasoning or constraints; never delete them when editing nearby code.
