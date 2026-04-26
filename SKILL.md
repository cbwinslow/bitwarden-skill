---
name: bitwarden
description: "Secure credential management for AI agents using Bitwarden Password Manager CLI"
version: "1.1.0"
category: security
tags:
  - passwords
  - secrets
  - credentials
  - vault
  - cli
agents:
  - all
maintainer: "cbwinslow"
source: "https://github.com/bitwarden/cli"
documentation: "https://bitwarden.com/help/cli/"
---

# Bitwarden Secrets Skill

Autonomous secret retrieval from Bitwarden vault for AI agents.

**Standard credential location:** `~/.config/bitwarden/credentials` (loaded automatically)

## Prerequisites

- Bitwarden CLI (`bw`) installed and in PATH
- `jq` for JSON processing
- Bitwarden account with [Personal API Key](https://vault.bitwarden.com/#/settings/security)

## Installation

### 1. Configure credentials (one-time)

```bash
# Create standard credential file
mkdir -p ~/.config/bitwarden
cat > ~/.config/bitwarden/credentials <<'EOF'
export BW_CLIENTID="your-client-id"
export BW_CLIENTSECRET="your-client-secret"
export BW_PASSWORD="your-master-password"
EOF
chmod 600 ~/.config/bitwarden/credentials
```

### 2. Verify skill is available

```bash
~/.config/ai/skills/utility/bitwarden/bitwarden.sh status
```

## Usage

### Direct secret retrieval

```bash
# Get a password field
bitwarden.sh get-secret --name "OPENROUTER_API_KEY" --field password

# Get username
bitwarden.sh get-secret --name "GitHub" --field username

# Get full login credentials (JSON: name, username, password, uri)
bitwarden.sh get-login --service "postgresql cbwdellr720"

# List secrets matching a search term
bitwarden.sh list-secrets --search "api key"
```

### Python integration

```python
from bitwarden_skill import BitwardenSecrets

bw = BitwardenSecrets()

# Get single secret
api_key = bw.get_secret("OPENROUTER_API_KEY", field="password")

# Get login credentials
creds = bw.get_login("postgresql cbwdellr720")
# Returns: {"name": "...", "username": "...", "password": "...", "uri": "..."}
```

### Environment injection (run commands with secrets)

Create `bitwarden-env-map.json`:
```json
{
  "env_file": ".env",
  "create_backup": true,
  "write_mode": "ephemeral",
  "secrets": [
    {
      "env": "OPENROUTER_API_KEY",
      "source": "item_field",
      "search": "OPENROUTER_API_KEY",
      "field": "password"
    },
    {
      "env": "GITHUB_PAT",
      "source": "item_field",
      "search": "GITHUB_PAT",
      "field": "password"
    }
  ]
}
```

```bash
# Write to .env file (merge mode)
bitwarden.sh populate-env-from-map

# Or run a command with secrets in environment (no disk write)
bitwarden.sh inject-env --from-map bitwarden-env-map.json -- npm start
```

## How It Works

1. **Auto-load credentials** from `~/.config/bitwarden/credentials` (or `~/.bash_secrets`)
2. **API key login** — `bw login --apikey --nointeraction` (once per session)
3. **Unlock vault** — `bw unlock --passwordenv BW_PASSWORD` ( session cached 30d )
4. **Session reuse** — `BW_SESSION` saved to `~/.config/bitwarden-ai/session.env`
5. **Auto-renew** — expired session triggers re-login + unlock automatically

## Security

- Master password stored with file perms 600
- Session token cached with perms 600 (valid until vault lock)
- No secrets written to stdout except explicit `get-secret` calls
- `.env` backups created when overwriting
- Full vault listing disabled by default (requires `BITWARDEN_LIST_ALL=1`)

## Troubleshooting

**"Vault is locked"** — Session expired or missing. Skill auto-repairs on next call.

**"Item not found"** — Item name must match exactly. Use `list-secrets --search <term>` to find it.

**"BW_PASSWORD not set"** — Create `~/.config/bitwarden/credentials` with export lines.

## File Structure

```
~/.config/bitwarden/
├── credentials          # Your API key + master password (chmod 600)
└── agent-map.json       # Optional: mapping file for env injection

~/.config/ai/skills/utility/bitwarden/
├── bitwarden.sh        # Main skill script (781 lines)
├── bitwarden_skill.py  # Python wrapper class
├── SKILL.md            # This file
├── README.md           # Full documentation
├── CHANGELOG.md        # Version history
└── .gitignore          # Excludes credentials, sessions, .env files

~/.config/bitwarden-ai/
└── session.env         # Cached BW_SESSION (auto-managed, chmod 600)
```

## API Reference

See `bitwarden.sh --help` or function docstrings in `bitwarden_skill.py` for:
- `get_status()` — vault configuration check
- `login()` / `unlock()` / `lock()` — session management
- `get_secret(name, field)` — single value retrieval
- `get_login(service)` — full login credentials
- `list_secrets(search)` — search vault
- `generate_password(length)` — password generator
- `populate_from_map(map_file)` — .env writer
- `inject_env(map_file, command)` — runtime injection
