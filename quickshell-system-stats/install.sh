#!/usr/bin/env bash
# Install the System Stats → Phone integration into an existing Quickshell `ii` config.
# Safe by default: --dry-run changes nothing; a real run backs up before writing.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SNAPSHOT="$SCRIPT_DIR/active-config-ii"

CONFIG_DIR="${QS_II_CONFIG:-$HOME/.config/quickshell/ii}"
JSON_FILE="${II_CONFIG_JSON:-$HOME/.config/illogical-impulse/config.json}"
DRY_RUN=0

FILES=(
  "services/SystemStatsNotifier.qml"
  "scripts/system-stats-payload.sh"
  "modules/common/Config.qml"
  "modules/settings/ServicesConfig.qml"
  "shell.qml"
)

BASELINE_FILES=(
  "services/ResourceUsage.qml"
  "modules/common/Config.qml"
  "modules/settings/ServicesConfig.qml"
  "shell.qml"
)

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
info() { printf '%s\n' "$*"; }

usage() {
  cat <<'USAGE'
Usage: install.sh [options]

Options:
  --dry-run          Print what would happen; do not write anything.
  --config-dir DIR   Quickshell ii config directory.
                     Default: ~/.config/quickshell/ii
  --json FILE        Illogical Impulse config.json.
                     Default: ~/.config/illogical-impulse/config.json
  -h, --help         Show this help.

Environment overrides:
  QS_II_CONFIG, II_CONFIG_JSON
USAGE
}

while (($#)); do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --config-dir)
      (($# >= 2)) || die "--config-dir needs a value"
      CONFIG_DIR="$2"; shift 2 ;;
    --json)
      (($# >= 2)) || die "--json needs a value"
      JSON_FILE="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

for cmd in python3 gdbus bash ps awk head date; do
  command -v "$cmd" >/dev/null 2>&1 || die "missing required command: $cmd"
done

for cmd in curl jq; do
  command -v "$cmd" >/dev/null 2>&1 || warn "'$cmd' not found; ActivityWatch lines will be unavailable"
done

command -v qs >/dev/null 2>&1 || warn "'qs' not found in PATH; install Quickshell first"

[[ -d "$SNAPSHOT" ]] || die "snapshot folder not found: $SNAPSHOT"
[[ -d "$CONFIG_DIR" ]] || die "Quickshell config directory not found: $CONFIG_DIR"

for rel in "${BASELINE_FILES[@]}"; do
  [[ -f "$CONFIG_DIR/$rel" ]] || die "target does not look like the ii config: missing $CONFIG_DIR/$rel"
done

[[ -f "$JSON_FILE" ]] || die "config.json not found: $JSON_FILE"

for rel in "${FILES[@]}"; do
  [[ -f "$SNAPSHOT/$rel" ]] || die "snapshot file missing: $SNAPSHOT/$rel"
done

BACKUP_ROOT="$CONFIG_DIR/.system-stats-backup-$(date +%Y%m%d-%H%M%S)"

info "System Stats → Phone installer"
info "  snapshot: $SNAPSHOT"
info "  config:   $CONFIG_DIR"
info "  json:     $JSON_FILE"
info "  mode:     $([[ $DRY_RUN -eq 1 ]] && printf 'dry-run' || printf 'write')"

if [[ $DRY_RUN -eq 1 ]]; then
  info "Would back up touched files to: $BACKUP_ROOT"
  for rel in "${FILES[@]}"; do
    if [[ -f "$CONFIG_DIR/$rel" ]]; then
      info "Would copy: $SNAPSHOT/$rel -> $CONFIG_DIR/$rel"
    else
      info "Would create: $CONFIG_DIR/$rel"
    fi
  done
  info "Would patch: $JSON_FILE"
else
  mkdir -p "$BACKUP_ROOT"
  cp -a "$JSON_FILE" "$BACKUP_ROOT/illogical-impulse-config.json"

  for rel in "${FILES[@]}"; do
    dest="$CONFIG_DIR/$rel"
    if [[ -f "$dest" ]]; then
      mkdir -p "$BACKUP_ROOT/$(dirname "$rel")"
      cp -a "$dest" "$BACKUP_ROOT/$rel"
    fi
    mkdir -p "$(dirname "$dest")"
    cp -f "$SNAPSHOT/$rel" "$dest"
  done

  chmod +x "$CONFIG_DIR/scripts/system-stats-payload.sh"
  info "Backed up touched files to: $BACKUP_ROOT"
fi

python3 - "$JSON_FILE" "$DRY_RUN" <<'PY'
import json
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
dry_run = sys.argv[2] == "1"
defaults = {
    "enabled": True,
    "intervalSeconds": 60,
    "spikeAlerts": True,
    "cpuThreshold": 0.8,
    "cpuJump": 0.2,
    "memoryThreshold": 0.65,
    "gpuThreshold": 0.9,
    "temperatureThreshold": 85,
    "cooldownMinutes": 5,
}

try:
    data = json.loads(path.read_text())
except Exception as exc:
    raise SystemExit(f"ERROR: cannot parse {path}: {exc}")

if not isinstance(data, dict):
    raise SystemExit(f"ERROR: expected a JSON object at top level in {path}")

block = data.setdefault("systemStatsNotifier", {})
if not isinstance(block, dict):
    raise SystemExit(f"ERROR: systemStatsNotifier in {path} is not an object")

missing = [key for key in defaults if key not in block]
if dry_run:
    if missing:
        print(f"Would add missing options: {', '.join(missing)}")
    else:
        print("All systemStatsNotifier options already present")
    raise SystemExit(0)

for key, value in defaults.items():
    block.setdefault(key, value)

path.write_text(json.dumps(data, indent=4, sort_keys=True) + "\n")
print(f"Patched {path}" if missing else f"JSON already complete: {path}")
PY

if [[ $DRY_RUN -eq 0 ]]; then
  python3 - "$JSON_FILE" <<'PY'
import json
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
data = json.loads(path.read_text())
block = data.get("systemStatsNotifier", {})
required = {
    "enabled", "intervalSeconds", "spikeAlerts", "cpuThreshold", "cpuJump",
    "memoryThreshold", "gpuThreshold", "temperatureThreshold", "cooldownMinutes",
}
missing = required - set(block)
if missing:
    raise SystemExit(f"ERROR: verification failed; missing {sorted(missing)}")
print("Verified JSON options")
PY

  for rel in "${FILES[@]}"; do
    cmp -s "$SNAPSHOT/$rel" "$CONFIG_DIR/$rel" || die "verification failed for $rel"
  done

  (cd "$SCRIPT_DIR" && sha256sum -c SHA256SUMS >/dev/null)
  info "Verified copied files and SHA256SUMS"
fi

info ""
info "Next steps:"
info "  1. Reload Quickshell: Super+N -> right sidebar -> 'Reload Hyprland & Quickshell'."
info "  2. Make sure KDE Connect is paired and the sendnotifications plugin is enabled."
info "  3. Ensure generalPersistent=true in the KDE Connect plugin config."
info "  4. Optional: start ActivityWatch for NOW/ACTIVE/INPUT lines."
info "  5. The phone should show one 'System Stats' notification that updates in place."
