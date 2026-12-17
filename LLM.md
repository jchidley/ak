# ak - API Key Manager (LLM Reference)

GPG-encrypted secret storage with gpg-agent passphrase caching. On Jack's machines this repository is authoritative only inside the WSL distro nominated by the Windows-side `~/.config/ak/vault.conf`. Windows wrappers name that distro explicitly and do not fall back to another distro, Credential Manager, or Bitwarden.

## Directory Structure

```
~/git/ak/
├── bin/
│   ├── ak                  # Main CLI (bash)
│   ├── ak-test             # Retained provider smoke script, not a validation gate
│   ├── ak-functions.sh     # Legacy/convenience shell functions; do not auto-load
│   ├── ak.ps1              # Retained cross-platform code; not an approved local fallback
│   └── review-api-usage    # Monthly security review checklist
├── secrets/*.gpg           # Encrypted secrets
├── services/*.yaml         # Service metadata (URLs, env vars, notes)
├── integrations/
│   └── direnv.sh           # Direnv helper (symlinked to ~/.config/direnv/lib/ak.sh)
├── legacy/                 # Archived Bitwarden docs
└── .gpg-key-id             # Selected GPG key ID
```

## Scope and effects

Reviews are read-only. Prefer the consuming skill's managed launcher for the single explicitly needed service, capturing its value internally; never invoke a value-returning helper alone in an agent tool call. Read-only inventory does not require decryption. Installation/link replacement, initialisation, metadata edits, secret storage/rotation, GPG configuration and cross-machine transfer require concrete approval. Do not use these administrative recipes as automatic recovery for a failed read.

`bin/ak` is an administrative Bash CLI, not a sandbox. Name validation is not uniform across all commands; use reviewed literal service names for approved administration. YAML parsing is limited, and direnv can skip unavailable services or leave partial environment changes. Explicit export fails without emitting an assignment when the credential is unavailable; legacy bulk export can still mask a failed decrypt. Consumers must verify their required credential is present without logging it. No secret retrieval is implied by this reference.

## Commands and inventory

From the checkout root, `bash bin/ak --help` lists command syntax and `bash bin/ak list` shows the current service inventory without decrypting values. [Service YAML files](services/) own variable names, management URLs, and rotation and recovery notes. `ak show <service>` displays that metadata, which can include private notes.

## Service YAML Format

```yaml
name: "Human-readable name"
env_var: SERVICE_API_KEY
url: "https://provider.com/api-keys"
notes: |
  Multi-line notes for rotation instructions,
  account details, etc.
last_rotated: 2026-01-16T14:16:49+01:00
export: true           # Set false for credentials that must never enter an environment
```

## Shell Integration

See [installation and shell integration](README.md#installation-and-shell-integration) for the CLI and optional SSH askpass links.

A managed `.envrc` may call `use_ak` with a reviewed, explicit service allowlist. Windows PowerShell imports the same managed profile from the nominated WSL vault, duplicating environment variables but not secret storage. No-argument `use_ak`, unbounded shell startup exports, Credential Manager, and Bitwarden are not approved fallbacks.

## GPG Configuration

### Unlock and key selection

Background reads (direnv, Windows helpers, and jobs) cannot prompt for a passphrase. If GPG needs one, unlock through the visible login in the nominated WSL distro. Pinentry is allowed only for an explicitly enabled, visible terminal. Starting `gpg-agent` alone does not unlock it.

`ak init` is for approved setup, not unlocking. It selects an existing GPG recipient, creates storage directories, and records the selected key in `.gpg-key-id`.

### Agent cache

Example `~/.gnupg/gpg-agent.conf` settings only; the active configuration determines the cache lifetime and pinentry program:

```text
default-cache-ttl 72000
max-cache-ttl 72000
pinentry-program /usr/bin/pinentry-gnome3
```

`gpgconf --kill gpg-agent` stops the agent and clears its cached passphrases, affecting other consumers. Do not run it as routine validation. Clearing the cache does not revoke credentials already retrieved by a process.

## Cross-Machine Sync

Key export/import, trust changes and encrypted-store replication are separate security-sensitive operations, not routine setup or troubleshooting. Establish approved source/destination ownership, secure transport/storage, recipient trust and preservation before requesting concrete approval. Do not write private-key material to a predictable temporary file, assume ultimate trust, or copy a vault to an arbitrary host from this reference.

## Adding New Services

```bash
ak edit myservice  # Creates template YAML
ak set myservice   # Store the secret
```

## Key Rotation Workflow

```bash
ak rotate <service>  # Shows notes, opens dashboard URL
# 1. Create new key in provider dashboard
# 2. Copy new key
ak set <service>     # Paste new key
```

## Security Model

- **Encryption**: GPG (RSA/AES-256)
- **Key**: the GPG recipient selected by `ak init`; do not document its passphrase
- **Cache**: gpg-agent caches passphrase (configurable TTL)
- **Storage**: `secrets/*.gpg` files with mode 600, only in the nominated WSL distro
- **Routing**: Windows callers explicitly name the configured distro and fail closed
- **Export control**: `export: false` prevents both bulk and explicit shell export
- **Exposure**: Once unlocked, any user process in the nominated distro can decrypt for the cache duration

## Monthly Review

`bash bin/review-api-usage` prints a historical dashboard/rotation checklist; it does not inspect accounts or establish current balances, limits or provider terms. Any account access, revocation, replacement or paid validation requires its own scope and approval.

## Troubleshooting

- **Credential unavailable:** Check the read-only inventory first. If the encrypted file is present but the cache is cold, use the [visible-login unlock path](#unlock-and-key-selection). If the visible login keeps prompting, inspect the active cache settings in `~/.gnupg/gpg-agent.conf`.
- **“No GPG key configured”:** Check that you are in the nominated WSL distro and that the vault has a `.gpg-key-id`. Use `ak init` only for approved setup, not to repair a failed read.
- **Direnv not loading:** Check that `~/.config/direnv/lib/ak.sh` points to [the integration](integrations/direnv.sh) and that `.envrc` uses the reviewed allowlist. `direnv allow` authorizes that file to run.
- **“gpg: decryption failed: No secret key”:** In the nominated distro, use `gpg --list-secret-keys` to check whether the recipient recorded in `.gpg-key-id` is available. Re-selecting a recipient does not change which key can decrypt an existing file.

## Legacy

The `legacy/` directory contains archived Bitwarden integration docs from before the GPG migration. Not actively used.

## Testing

Use the [README validation commands](README.md#validation) for routine checks. The standalone export check uses synthetic GPG fixtures; it does not validate real provider or encryption behaviour.

`bin/ak-test` retrieves multiple credentials, performs provider requests including generation/crawling, can expose keys in process arguments, and prints some failures without failing the overall run. It is not a reliable success gate or an approved bulk credential consumer. Use a separately reviewed provider-specific check only when needed and authorized.

Historical Bitwarden automation experiments are retained under `legacy/bitwarden/`; they are not active workspace credential commands.

## Implementation Notes

- `ak` CLI is ~300 lines of bash
- YAML parsing is regex-based (no deps): `grep "^field:" | sed ...`
- Secrets stored as `echo -n "$value" | gpg --encrypt -r $KEY_ID -o file.gpg`
- Decryption: `gpg --quiet --decrypt file.gpg`
