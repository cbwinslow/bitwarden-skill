# Bitwarden Skill — Library functions
# sourced by the various command scripts

BITWARDEN_SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/bitwarden.sh"

# ---------------------------------------------------------------------------
# Session Management
# ---------------------------------------------------------------------------

ensure_session() {
    if [[ -n "${BW_SESSION:-}" ]] && bw status --session "$BW_SESSION" &>/dev/null | grep -q '"status":"unlocked"'; then
        return 0
    fi
    if [[ -f "$HOME/.config/bitwarden-ai/session.env" ]]; then
        # shellcheck disable=SC1091
        source "$HOME/.config/bitwarden-ai/session.env" 2>/dev/null || true
        if [[ -n "${BW_SESSION:-}" ]] && bw status --session "$BW_SESSION" &>/dev/null | grep -q '"status":"unlocked"'; then
            export BW_SESSION
            return 0
        fi
    fi
    # Need to authenticate
    login_and_unlock
}

login_and_unlock() {
    # Load credentials from bash_secrets if needed
    if [[ -z "${BW_CLIENTID:-}" || -z "${BW_CLIENTSECRET:-}" || -z "${BW_PASSWORD:-}" ]]; then
        if [[ -f "$HOME/.bash_secrets" ]]; then
            # shellcheck disable=SC1091
            source "$HOME/.bash_secrets" 2>/dev/null || true
        fi
    fi
    echo "Logging into Bitwarden..." >&2
    bw login --apikey --nointeraction 2>/dev/null || echo "Already logged in"
    echo "Unlocking vault..." >&2
    export BW_SESSION=$(bw unlock --passwordenv BW_PASSWORD --raw)
    mkdir -p "$HOME/.config/bitwarden-ai"
    echo "export BW_SESSION=\"$BW_SESSION\"" > "$HOME/.config/bitwarden-ai/session.env"
    chmod 600 "$HOME/.config/bitwarden-ai/session.env"
    echo "Vault unlocked." >&2
}

# ---------------------------------------------------------------------------
# Secret Retrieval
# ---------------------------------------------------------------------------

get_secret() {
    local name="${1:?get_secret: item name required}"
    local field="${2:-password}"
    ensure_session
    
    local item_json
    item_json=$(bw get item "$name" --session "$BW_SESSION" 2>/dev/null) || {
        echo "Error: Item '$name' not found" >&2
        return 1
    }
    
    case "$field" in
        password)  echo "$item_json" | jq -r '.login.password' ;;
        username)  echo "$item_json" | jq -r '.login.username' ;;
        uri)       echo "$item_json" | jq -r '.login.uris[0].uri // empty' ;;
        notes)     echo "$item_json" | jq -r '.notes // empty' ;;
        type)      echo "$item_json" | jq -r '.type' ;;
        *)         echo "$item_json" | jq -r --arg f "$field" '.fields[] | select(.name==$f) | .value' ;;
    esac
}

get_login() {
    local service="${1:?get_login: service name required}"
    ensure_session
    
    bw get item "$service" --session "$BW_SESSION" 2>/dev/null | jq -r '
        .name,
        .login.username,
        .login.password,
        (.login.uris[0].uri // "null")
    ' | paste -sd '|' -
}

list_secrets() {
    local search="${1:-}"
    ensure_session
    
    if [[ -z "$search" ]]; then
        echo "Error: List entire vault disabled. Provide a search term." >&2
        return 1
    fi
    
    bw list items --search "$search" --session "$BW_SESSION" 2>/dev/null \
        | jq -r '.[].name'
}

# ---------------------------------------------------------------------------
# Environment Injection
# ---------------------------------------------------------------------------

inject_env() {
    local map_file="${1:-bitwarden-env-map.json}"
    shift 2>/dev/null || true
    local cmd=("$@")
    
    if [[ ! -f "$map_file" ]]; then
        echo "Error: Mapping file not found: $map_file" >&2
        return 1
    fi
    
    local env_vars=()
    jq -c '.secrets[]?' "$map_file" | while read -r secret; do
        local env_name search_name field
        env_name=$(jq -r '.env' <<<"$secret")
        search_name=$(jq -r '.search' <<<"$secret")
        field=$(jq -r '.field // "password"' <<<"$secret")
        
        local value
        value=$(get_secret "$search_name" "$field") || continue
        
        env_vars+=("${env_name}=${value}")
    done
    
    if [[ ${#env_vars[@]} -eq 0 ]]; then
        echo "Error: No secrets retrieved from mapping" >&2
        return 1
    fi
    
    if [[ ${#cmd[@]} -eq 0 ]]; then
        # No command: output exports to source
        for var in "${env_vars[@]}"; do
            echo "export $var"
        done
    else
        # Run command with env vars
        export "${env_vars[@]}"
        exec "${cmd[@]}"
    fi
}
