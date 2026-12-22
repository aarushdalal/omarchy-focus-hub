#!/usr/bin/env bash
# ==============================================================================
# Installer for Focus Hub (daemon0.focus-hub)
# Safe user-scope installer with --dry-run and rollback support
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=0
TARGET_PLUGIN_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/daemon0.focus-hub"
BACKUP_BASE="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/backups/daemon0.focus-hub"
BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"

for arg in "$@"; do
  if [[ "$arg" == "--dry-run" ]]; then
    DRY_RUN=1
  fi
done

run_cmd() {
  if (( DRY_RUN )); then
    echo "[DRY-RUN] $*"
  else
    "$@"
  fi
}

check_deps() {
  echo "Checking requirements for Focus Hub..."
  local missing=0

  if command -v omarchy >/dev/null 2>&1; then
    echo "  [OK] Omarchy is installed ($(omarchy --version 2>/dev/null || echo 'active'))"
  else
    echo "  [FAIL] Omarchy CLI is required."
    missing=1
  fi

  if command -v quickshell >/dev/null 2>&1; then
    echo "  [OK] Quickshell is installed ($(quickshell --version 2>/dev/null || echo 'active'))"
  else
    echo "  [FAIL] Quickshell is required."
    missing=1
  fi

  if command -v python3 >/dev/null 2>&1; then
    echo "  [OK] Python 3 is installed ($(python3 --version 2>&1))"
  else
    echo "  [FAIL] Python 3 is required."
    missing=1
  fi

  if command -v jq >/dev/null 2>&1; then
    echo "  [OK] jq is installed"
  else
    echo "  [FAIL] jq is required."
    missing=1
  fi

  if (( missing )); then
    echo "Error: Required dependencies are missing. Please install them before proceeding." >&2
    return 1
  fi
  echo "All required dependencies are satisfied."
  return 0
}

do_backup() {
  if [[ -d "$TARGET_PLUGIN_DIR" ]]; then
    local ts
    ts=$(date +%Y%m%d_%H%M%S)
    local bdir="$BACKUP_BASE/$ts"
    echo "Creating backup of existing plugin at $bdir"
    if (( ! DRY_RUN )); then
      mkdir -p "$bdir"
      cp -r "$TARGET_PLUGIN_DIR" "$bdir/"
    else
      echo "[DRY-RUN] mkdir -p '$bdir' && cp -r '$TARGET_PLUGIN_DIR' '$bdir/'"
    fi
  fi
}

do_install() {
  check_deps || exit 1
  do_backup

  echo "Installing Focus Hub to $TARGET_PLUGIN_DIR..."
  run_cmd mkdir -p "$TARGET_PLUGIN_DIR"

  for item in "$SCRIPT_DIR"/*; do
    local base="$(basename "$item")"
    case "$base" in
      install.sh|README.md|LICENSE|CHANGELOG.md|project-manifest.json|docs|assets|.git|.gitignore|bin|hooks|systemd|examples|rust)
        ;;
      *)
        run_cmd cp -r "$item" "$TARGET_PLUGIN_DIR/"
        ;;
    esac
  done

  # Install or build native Rust omarchy-tools fast-path CLI (with Python fallback preserved)
  local rust_lib_dir="$HOME/.local/lib/daemonos-rust"
  local rust_src="${DAEMONOS_RUST_SRC:-$HOME/Projects/daemonos-rust}"
  run_cmd mkdir -p "$rust_lib_dir"
  if [[ -x "$rust_lib_dir/omarchy-tools" ]]; then
    echo "Using installed omarchy-tools at $rust_lib_dir/omarchy-tools"
  elif [[ -f "$rust_src/Cargo.toml" ]] && command -v cargo >/dev/null 2>&1; then
    if (( DRY_RUN )); then
      echo "[DRY-RUN] cargo build --release --manifest-path '$rust_src/Cargo.toml' -p omarchy-tools"
    else
      cargo build --release --manifest-path "$rust_src/Cargo.toml" -p omarchy-tools &&
        install -m 0755 "$rust_src/target/release/omarchy-tools" "$rust_lib_dir/omarchy-tools" || true
    fi
  elif [[ "$(uname -m)" == "x86_64" ]] && command -v curl >/dev/null 2>&1; then
    local asset_url="https://github.com/aarushdalal/omarchy-focus-hub/releases/download/v1.3.0/omarchy-tools-linux-x86_64.tar.gz"
    if (( DRY_RUN )); then
      echo "[DRY-RUN] curl -fsSL '$asset_url' | tar -xz -C '$rust_lib_dir'"
    else
      curl -fsSL "$asset_url" | tar -xz -C "$rust_lib_dir" 2>/dev/null && chmod +x "$rust_lib_dir/omarchy-tools" || true
    fi
  fi

  # Install CLI executables
  if [[ -d "$SCRIPT_DIR/bin" ]]; then
    run_cmd mkdir -p "$BIN_DIR"
    for b in "$SCRIPT_DIR/bin"/*; do
      if [[ -f "$b" ]]; then
        echo "Installing executable $(basename "$b") to $BIN_DIR"
        run_cmd cp "$b" "$BIN_DIR/"
        run_cmd chmod +x "$BIN_DIR/$(basename "$b")"
      fi
    done
  fi

  echo "Validating installed plugin with Omarchy..."
  if (( ! DRY_RUN )); then
    if command -v omarchy >/dev/null 2>&1; then
      omarchy plugin validate "$TARGET_PLUGIN_DIR"
      omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
    fi
  fi

  echo "Focus Hub installed successfully!"
  echo "To enable in Omarchy bar: omarchy plugin enable daemon0.focus-hub"
}

do_status() {
  echo "=== Focus Hub Status ==="
  if [[ -d "$TARGET_PLUGIN_DIR" ]]; then
    echo "  Installed at: $TARGET_PLUGIN_DIR"
    if [[ -f "$TARGET_PLUGIN_DIR/manifest.json" ]]; then
      local ver
      ver=$(jq -r '.version // "unknown"' "$TARGET_PLUGIN_DIR/manifest.json")
      echo "  Version: $ver"
    fi
  else
    echo "  Not installed in user plugins directory."
  fi

  if command -v omarchy >/dev/null 2>&1; then
    echo -n "  Omarchy plugin state: "
    omarchy plugin list 2>/dev/null | grep "daemon0.focus-hub" || echo "Not registered/disabled"
  fi
}

do_uninstall() {
  echo "Uninstalling Focus Hub..."
  if command -v omarchy >/dev/null 2>&1; then
    run_cmd omarchy plugin disable "daemon0.focus-hub" >/dev/null 2>&1 || true
  fi

  if [[ -d "$TARGET_PLUGIN_DIR" ]]; then
    do_backup
    echo "Removing $TARGET_PLUGIN_DIR"
    run_cmd rm -rf "$TARGET_PLUGIN_DIR"
  fi

  if [[ -d "$SCRIPT_DIR/bin" ]]; then
    for b in "$SCRIPT_DIR/bin"/*; do
      local bname="$(basename "$b")"
      if [[ -f "$BIN_DIR/$bname" ]]; then
        echo "Removing $BIN_DIR/$bname"
        run_cmd rm -f "$BIN_DIR/$bname"
      fi
    done
  fi

  echo "Focus Hub uninstalled cleanly. Reversible backups preserved under $BACKUP_BASE."
}

case "${1:-check}" in
  check)
    check_deps
    ;;
  install)
    do_install
    ;;
  update)
    echo "Updating Focus Hub..."
    do_install
    ;;
  status)
    do_status
    ;;
  uninstall)
    do_uninstall
    ;;
  *)
    echo "Usage: $0 {check|install|update|status|uninstall} [--dry-run]"
    exit 1
    ;;
esac
