# Installation Guide — Bitwarden Secrets Skill

This skill can be installed manually or via package managers.

## Prerequisites

- **Bitwarden CLI** (`bw`) — install via:
  ```bash
  npm install -g @bitwarden/cli
  # or download from https://bitwarden.com/download/?app=cli&platform=linux
  ```
- **jq** — JSON processor:
  ```bash
  sudo apt install jq   # Debian/Ubuntu
  ```

## Quick Install (Manual)

```bash
# 1. Copy skill to your skills directory
mkdir -p ~/.config/ai/skills/utility
cp -r <skill-folder> ~/.config/ai/skills/utility/bitwarden

# 2. Create credential file
mkdir -p ~/.config/bitwarden
cat > ~/.config/bitwarden/credentials <<'EOF'
export BW_CLIENTID="your-client-id"
export BW_CLIENTSECRET="your-client-secret"
export BW_PASSWORD="your-master-password"
EOF
chmod 600 ~/.config/bitwarden/credentials

# 3. Test
~/.config/ai/skills/utility/bitwarden/bitwarden.sh status
~/.config/ai/skills/utility/bitwarden/bitwarden.sh get-secret --name "SOME_ITEM" --field password
```

## Git Install (Recommended for Updates)

```bash
cd ~/.config/ai/skills/utility
git clone <repository-url> bitwarden
cd bitwarden
# Configure credentials as above
```

## Configuration

### Bitwarden API Key Setup

1. Log into https://vault.bitwarden.com
2. Go to **Settings → Security → API Key**
3. Click **Create New Key**
4. Copy the `client_id` and `client_secret`
5. Add them to `~/.config/bitwarden/credentials`:

```bash
export BW_CLIENTID="user.xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
export BW_CLIENTSECRET="xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
export BW_PASSWORD="your-vault-master-password"
```

**Note:** `BW_PASSWORD` is your Bitwarden vault master password (same as login password). The skill uses it to unlock the vault after API authentication.

### Verify Installation

```bash
# Check vault status
bitwarden.sh status

# Should output:
# {"serverUrl":null,"status":"locked"}   # locked is OK
```

### Test Secret Retrieval

```bash
# Replace "Item Name" with an actual vault item
bitwarden.sh get-secret --name "Item Name" --field password
```

If you see the password value, the skill works.

## Usage

### Bash / Shell

```bash
# Direct calls
~/.config/ai/skills/utility/bitwarden/bitwarden.sh get-secret --name "OPENAI_API_KEY" --field password

# Or add to PATH (optional)
export PATH="$HOME/.config/ai/skills/utility/bitwarden:$PATH"
# Then just:
bitwarden.sh get-secret --name "OPENAI_API_KEY" --field password
```

### Python

```python
from bitwarden_skill import BitwardenSecrets
bw = BitwardenSecrets()
api_key = bw.get_secret("OPENAI_API_KEY", field="password")
```

See `SKILL.md` for full API reference.

## Uninstall

```bash
rm -rf ~/.config/ai/skills/utility/bitwarden
# Credentials remain in ~/.config/bitwarden/credentials (delete manually if desired)
```

## Troubleshooting

**"Error: BW_CLIENTID not set"** — Credentials file missing or unreadable. Check:
```bash
ls -l ~/.config/bitwarden/credentials   # should be 600
cat ~/.config/bitwarden/credentials      # should have export lines
```

**"Error: Item not found"** — Item name doesn't match exactly. List your items:
```bash
bitwarden.sh list-secrets --search "api"   # partial match
```

**"Vault is locked" repeatedly** — Master password incorrect. Verify:
```bash
bw login --apikey --nointeraction    # should succeed
bw status                            # should show locked
bw unlock --passwordenv BW_PASSWORD  # should unlock
```

**"bw: command not found"** — Install Bitwarden CLI:
```bash
npm install -g @bitwarden/cli
# or see: https://bitwarden.com/help/article/cli/
```

## Updating

If installed via git:
```bash
cd ~/.config/ai/skills/utility/bitwarden
git pull
```

If manually copied, replace the folder with the new version.
