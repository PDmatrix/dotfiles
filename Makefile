STATE_HOME := $(if $(XDG_STATE_HOME),$(XDG_STATE_HOME),$(HOME)/.local/state)
PROFILE_FILE := $(STATE_HOME)/dotfiles/profile
PROFILE ?= $(shell if test -r "$(PROFILE_FILE)"; then head -n 1 "$(PROFILE_FILE)"; else printf '%s' desktop; fi)

PACKAGES.desktop := atuin ghostty nvim pi secrets starship zsh
PACKAGES.server := atuin nvim pi secrets starship zsh
PACKAGES := $(PACKAGES.$(PROFILE))

ifeq ($(strip $(PACKAGES)),)
$(error Unknown PROFILE '$(PROFILE)'; expected desktop or server)
endif

STOW := stow --dir=$(CURDIR) --target=$(HOME) --no-folding

SECRETS := secrets/.config/secrets/env.enc

.PHONY: bootstrap stow restow unstow check secrets-edit secrets-rekey

bootstrap:
	./bootstrap --profile $(PROFILE)

stow:
	$(STOW) --stow $(PACKAGES)

restow:
	$(STOW) --restow $(PACKAGES)

unstow:
	$(STOW) --delete $(PACKAGES)

check:
	$(STOW) --simulate --verbose=2 --stow $(PACKAGES)

# Keep the plaintext edit out of Neovim plugins, swap files and ShaDa.
# SOPS exits with 200 when the editor closes without changes.
secrets-edit: export SOPS_EDITOR ?= nvim -u NONE -i NONE -n --cmd 'set noswapfile nowritebackup nomodeline'
secrets-edit:
	TMPDIR="$${XDG_RUNTIME_DIR:-$${TMPDIR:-/tmp}}" sops edit $(SECRETS) || test $$? -eq 200

# updatekeys also succeeds when the user declines. Rotate only on a change.
secrets-rekey:
	@set -e; before=$$(cksum < $(SECRETS)); \
	sops updatekeys $(SECRETS); \
	if [ "$$before" != "$$(cksum < $(SECRETS))" ]; then \
		sops rotate --in-place $(SECRETS); \
	fi
