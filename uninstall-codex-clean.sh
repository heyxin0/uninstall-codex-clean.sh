#!/usr/bin/env bash
set -euo pipefail

YES=0
DRY_RUN=0

for arg in "$@"; do
  case "$arg" in
    --yes|-y)
      YES=1
      ;;
    --dry-run)
      DRY_RUN=1
      ;;
    --help|-h)
      cat <<'EOF'
Usage:
  ./uninstall-codex-clean.sh --dry-run
  ./uninstall-codex-clean.sh
  ./uninstall-codex-clean.sh --yes

Options:
  --dry-run   Print what would be removed without deleting anything.
  --yes, -y   Skip confirmation prompt.
  --help, -h  Show this help.
EOF
      exit 0
      ;;
    *)
      echo "Unknown argument: $arg" >&2
      exit 2
      ;;
  esac
done

targets=(
  "/Applications/Codex.app"
  "$HOME/.codex"
  "$HOME/Library/Application Support/Codex"
  "$HOME/Library/Logs/com.openai.codex"
  "$HOME/Library/Caches/com.openai.codex"
  "$HOME/Library/HTTPStorages/com.openai.codex"
  "$HOME/Library/Saved Application State/com.openai.codex.savedState"
  "$HOME/Library/Preferences/com.openai.codex.plist"
  "$HOME/Library/Application Support/Google/Chrome/NativeMessagingHosts/com.openai.codexextension.json"
  "$HOME/Library/Application Support/Code/User/mcp.json"
  "$HOME/Library/Application Support/Code/User/sync/mcp"
)

glob_targets=(
  "$HOME/.vscode/extensions/openai.chatgpt-"*
  "$HOME/Library/Application Support/Code/User/globalStorage/openai.chatgpt"*
)

kill_processes() {
  local patterns=(
    "Codex.app"
    "codex app-server"
    "com.openai.codex"
  )

  for pattern in "${patterns[@]}"; do
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] pkill -f \"$pattern\""
    else
      pkill -f "$pattern" 2>/dev/null || true
    fi
  done
}

remove_path() {
  local path="$1"
  if [[ -e "$path" || -L "$path" ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] rm -rf \"$path\""
    else
      rm -rf "$path"
      echo "Removed: $path"
    fi
  else
    echo "Not found: $path"
  fi
}

echo "This will completely remove Codex local app/config data:"
echo
printf '  %s\n' "${targets[@]}"
for path in "${glob_targets[@]}"; do
  [[ -e "$path" || -L "$path" ]] && printf '  %s\n' "$path"
done
echo

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "Dry run only. Nothing will be deleted."
elif [[ "$YES" -ne 1 ]]; then
  read -r -p "Type DELETE-CODEX to continue: " answer
  if [[ "$answer" != "DELETE-CODEX" ]]; then
    echo "Aborted."
    exit 1
  fi
fi

echo "Stopping Codex processes..."
kill_processes

echo "Removing Codex files..."
for path in "${targets[@]}"; do
  remove_path "$path"
done

for path in "${glob_targets[@]}"; do
  [[ -e "$path" || -L "$path" ]] && remove_path "$path"
done

echo
echo "Remaining Codex processes:"
pgrep -afil "codex|com.openai.codex" || true

echo
echo "Remaining key paths:"
for path in "$HOME/.codex" "$HOME/Library/Application Support/Codex" "/Applications/Codex.app"; do
  if [[ -e "$path" || -L "$path" ]]; then
    echo "Still exists: $path"
  else
    echo "Gone: $path"
  fi
done

echo
echo "Done."
