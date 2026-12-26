# Dotfiles

Personal dotfiles for Zsh, Atuin, Starship, Ghostty, Neovim, and the Pi coding agent, managed with [GNU Stow](https://www.gnu.org/software/stow/).

## Managed configuration

| Stow package | Destination |
| --- | --- |
| `zsh` | `~/.zshrc` |
| `atuin` | `~/.config/atuin/config.toml` |
| `starship` | `~/.config/starship.toml` |
| `ghostty` | `~/.config/ghostty/config.ghostty` |
| `nvim` | `~/.config/nvim/` |
| `pi` | `~/.pi/agent/settings.json` |
| `secrets` | `~/.config/secrets/env.enc` (encrypted) |

## Installation

Install Git, clone the repository, and run the bootstrap script:

```sh
sudo pacman -S git
git clone git@github.com:PDmatrix/dotfiles.git ~/dotfiles
cd ~/dotfiles
./bootstrap
```

On Arch Linux, `bootstrap` reads [`packages.arch`](packages.arch) and installs only the dependencies belonging to the selected Stow packages. Dependencies marked `@bootstrap` are always installed. Tools distributed outside pacman are listed in [`packages.external`](packages.external); when one is missing, bootstrap prints its installer command for review instead of executing a remote script automatically.

If a managed destination already exists as a regular file, `bootstrap` moves it to a timestamped directory under:

```text
~/.local/state/dotfiles/backups/
```

The script invokes Stow with `--no-folding`, ensuring directories such as `~/.pi/agent` remain real directories while individual managed files are symlinked.

With no arguments, bootstrap uses the `desktop` profile. Use the `server` profile to install the same shell and coding tools without Ghostty:

```sh
./bootstrap --profile desktop
./bootstrap --profile server
```

Specific packages can also be selected directly. They are the only packages whose Arch dependencies will be installed:

```sh
./bootstrap zsh starship
```

Neovim plugins and Tree-sitter parsers are installed automatically on first launch. The configuration requires Neovim 0.12+ and includes Catppuccin, Telescope, Oil, Git signs, completion, formatting, and LSP support. Run `:checkhealth` inside Neovim if a language tool is not detected.

Package arguments used with `--profile` are added for that bootstrap run. Bootstrap records the selected profile under `~/.local/state/dotfiles/profile`, so later Make commands use its standard package set automatically. Run `./bootstrap --help` to show the profile contents.

## Usage

Managed files can be edited through their normal paths or directly in the repository. Both paths refer to the same file:

```sh
$EDITOR ~/.zshrc
$EDITOR ~/dotfiles/zsh/.zshrc
```

After pulling changes that add, remove, or relocate managed files, refresh the links:

```sh
git pull
make restow
```

Maintenance commands use the profile saved by bootstrap (`desktop` when none has been saved):

```sh
make check     # simulate Stow and report conflicts
make stow      # create links for the active profile
make restow    # refresh links for the active profile
make unstow    # remove links for the active profile
```

Override it for a single invocation when needed, for example `make stow PROFILE=server`.

## Shared environment secrets

Both profiles include `secrets`. On an existing installation, run `./bootstrap secrets` once. Bootstrap creates a machine-local age identity at `~/.config/sops/age/keys.txt` (under `$XDG_CONFIG_HOME` if set) unless one already exists. **Never commit or share this private file.** Before storing real credentials, back it up securely or enroll an offline recovery key. Git cannot recover the secrets if every authorized key is lost.

### Edit on an authorized machine

```sh
make secrets-edit
```

Enter one literal `NAME=value` per line, for example `EXAMPLE_API_KEY=replace-me`. Use uppercase names, digits and underscores, starting with a letter. Do not add `export` or shell quotes. Everything after the first `=` is literal; blank lines and lines starting with `#` are ignored.

SOPS opens a temporary plaintext file in a minimal Neovim session (override with `SOPS_EDITOR`) and encrypts the entire file on save and exit. Commit only `secrets/.config/secrets/env.enc` for value changes. Never edit the encrypted file directly or type secrets into the shell history.

After pulling changes, open a fresh terminal. Zsh decrypts in memory without evaluating shell code. Existing variables take precedence, and child processes inherit the exported values. Check a key without printing it: `[[ -n $EXAMPLE_API_KEY ]] && echo loaded`.

### Enroll another machine

1. Run bootstrap on the new machine. Copy **only its public key** using `age-keygen -y "${XDG_CONFIG_HOME:-$HOME/.config}/sops/age/keys.txt"`.
2. On an authorized machine, verify the key through a trusted channel. Add it as another `- age1…` entry under `age:` in `.sops.yaml`. Every recipient can read every value.
3. Run `make secrets-rekey`, review the recipient changes and confirm. Commit and push **both** `.sops.yaml` and `secrets/.config/secrets/env.enc`.
4. Pull on the new machine and open a fresh terminal. To check access without displaying secrets, run `sops decrypt ~/.config/secrets/env.enc >/dev/null`.

To remove a machine, delete its recipient on a remaining authorized machine and repeat step 3. Rekeying rotates the file encryption key, but old Git revisions remain decryptable with the old identity. Revoke or rotate the underlying credentials too.

## Pi data boundaries

Only Pi settings are managed. Mutable or sensitive Pi data remains under `~/.pi/agent` and is excluded from the repository, including:

- credentials and authentication state
- model caches and trust decisions
- session history
- installed npm and Git packages
- downloaded binaries and debug logs
