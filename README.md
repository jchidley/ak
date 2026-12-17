# ak - API Key Manager

GPG-encrypted secrets with gpg-agent caching. On Jack's machines the authoritative store and all decryption live only in the WSL distro nominated by the Windows-side `~/.config/ak/vault.conf`; Windows callers use fail-closed wrappers that name that distro explicitly.

## Quick Start

From `~/git/ak` in the nominated WSL distro, use Bash to list services without installing anything or decrypting values:

```bash
bash bin/ak list
```

A ✓ means an encrypted file is present, not that the credential is unlocked or valid. If the CLI is already installed, `ak list` does the same check.

For an explicitly required credential, use the consuming skill's managed launcher, which captures the selected service internally. Do not run `ak get` or `ak export` alone in an agent tool call. Initialisation, storage, rotation, installation/link replacement and GPG configuration require approval for their concrete effects; they are not automatic fixes for a missing credential.

## Commands

Run `bash bin/ak --help` from the checkout for command syntax. See [the operational reference](LLM.md#scope-and-effects) for command effects and limits.

## Installation and shell integration

If link installation or replacement is approved, link the administrative CLI in the nominated WSL distro:

```bash
ln -sfn "$HOME/git/ak/bin/ak" "$HOME/.local/bin/ak"
```

For a setup that uses `SSH_ASKPASS` with `ssh-add`, the separate [askpass helper](bin/ak-ssh-askpass) supplies the SSH key passphrase. It uses the same GPG unlock rules as `ak get`; it is not a general credential launcher or part of the environment profile.

```bash
ln -sfn "$HOME/git/ak/bin/ak-ssh-askpass" "$HOME/.local/bin/ak-ssh-askpass"
```

Source code directories do not need to be added to `PATH`. A reviewed `.envrc` may call `use_ak` with an explicit service allowlist; that same managed allowlist is imported by Windows PowerShell. Do not use no-argument/bulk loading, and do not add non-exportable credentials to an environment profile.

## Security

- Passphrase caching depends on the installed GPG agent configuration; see the [cache example](LLM.md#agent-cache)
- `gpgconf --kill gpg-agent` clears the agent cache and affects other consumers; do not run it as routine validation
- Stored secret files are encrypted; decryption/export, logs, process arguments and consumers can still expose plaintext
- Services marked `export: false` cannot be exported, even when named explicitly
- Windows Credential Manager and Bitwarden are not fallbacks for the nominated WSL store

## Validation

From the checkout root, run ShellCheck on changed Bash scripts. For changes to explicit export, run the standalone check with synthetic data and fake GPG. Neither check needs a live vault.

```bash
shellcheck --severity=warning --shell=bash bin/ak tests/export-check.sh
bash tests/export-check.sh
```

For changes to the retained PowerShell code, run the Windows/WSL skill’s pinned PSScriptAnalyzer wrapper. The offline invocation uses its verified module cache:

```bash
bash "$HOME/git/agent-skills/skills/windows-env/ps-lint" --offline bin/ak.ps1 bin/build-credmanager.ps1
```

## Documentation

See [LLM.md](LLM.md) for GPG unlock, administration, and implementation limits. Legacy shell bulk-load helpers, alternate-platform code and broad `ak-test` provider smoke are retained, not approved fallback/startup or success-gate recipes. The reviewed direnv allowlist can skip unavailable services; consumers must check their required value internally without logging it.
