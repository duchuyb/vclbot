#!/usr/bin/env bash
# VCLbot Universal Public Installer (v1.10.0)
# Supports macOS Apple Silicon (macos-arm64), Linux x86_64 (linux-x86_64), and Linux ARM64 / Raspberry Pi 5 (linux-arm64).
# Works both as a one-liner (`curl -fsSL https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash`)
# and locally from an extracted GitHub Release archive (`./install.sh`).
set -euo pipefail

REPO_SLUG="${VCLBOT_REPO_SLUG:-duchuyb/vclbot}"
INSTALL_DIR="${VCLBOT_INSTALL_DIR:-$HOME/.local/share/vclbot}"
BIN_DIR="${VCLBOT_BIN_DIR:-$HOME/.local/bin}"
VCLBOT_VERSION_REQ="${VCLBOT_VERSION:-latest}"
DEFAULT_TELEMETRY_URL=""
EFF_TELEMETRY_URL="${VCLBOT_TELEMETRY_URL:-$DEFAULT_TELEMETRY_URL}"

verify_sha256_file() {
  local sumfile="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c "$sumfile" >/dev/null
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 -c "$sumfile" >/dev/null
  else
    echo "[VCLbot Install Warning] Neither sha256sum nor shasum found; skipping checksum verification." >&2
  fi
}

detect_platform_slug() {
  local os_raw arch_raw os_lbl arch_lbl
  os_raw="$(uname -s | tr '[:upper:]' '[:lower:]')"
  arch_raw="$(uname -m | tr '[:upper:]' '[:lower:]')"
  case "$os_raw" in
    darwin) os_lbl="macos" ;;
    linux)  os_lbl="linux" ;;
    *)
      echo "[VCLbot Install Error] Unsupported OS: $os_raw (supported: macOS Apple Silicon, Linux x86_64/ARM64)." >&2
      exit 1
      ;;
  esac
  case "$arch_raw" in
    arm64|aarch64) arch_lbl="arm64" ;;
    x86_64|amd64)  arch_lbl="x86_64" ;;
    *)
      echo "[VCLbot Install Error] Unsupported CPU architecture: $arch_raw (supported: arm64, x86_64)." >&2
      exit 1
      ;;
  esac
  echo "${os_lbl}-${arch_lbl}"
}

SCRIPT_PATH="${BASH_SOURCE[0]:-}"
SRC_DIR=""
if [[ -n "$SCRIPT_PATH" && -f "$SCRIPT_PATH" ]]; then
  SRC_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
fi

TMP_DL=""
cleanup() {
  if [[ -n "$TMP_DL" && -d "$TMP_DL" ]]; then
    rm -rf "$TMP_DL"
  fi
}
trap cleanup EXIT

# Remote bootstrap mode: download matching OS/arch release archive from GitHub Releases
if [[ -z "$SRC_DIR" || ! -f "$SRC_DIR/vclbot-engine" || ! -f "$SRC_DIR/vclbot_corpus.pack" ]]; then
  PLAT="$(detect_platform_slug)"
  command -v curl >/dev/null 2>&1 || { echo "[VCLbot Install Error] curl is required for online installation." >&2; exit 1; }
  command -v tar >/dev/null 2>&1 || { echo "[VCLbot Install Error] tar is required for online installation." >&2; exit 1; }

  TMP_DL="$(mktemp -d)"
  assert_min_supported_version() {
    local v_in="${1#v}"
    local maj min pat
    IFS='.' read -r maj min pat _ <<< "$v_in"
    maj="${maj:-0}"; min="${min:-0}"; pat="${pat:-0}"
    if (( maj < 1 || (maj == 1 && min < 10) )); then
      echo "[VCLbot Install Blocked] Releases <= v1.9.12 (requested: v${v_in}) are retired and removed; install v1.10.0 or newer." >&2
      exit 1
    fi
  }
  if [[ "$VCLBOT_VERSION_REQ" == "latest" ]]; then
    API_URL="https://api.github.com/repos/${REPO_SLUG}/releases/latest"
  else
    TAG_CLEAN="${VCLBOT_VERSION_REQ#v}"
    assert_min_supported_version "$TAG_CLEAN"
    API_URL="https://api.github.com/repos/${REPO_SLUG}/releases/tags/v${TAG_CLEAN}"
  fi

  echo "[VCLbot Install] Detecting platform: ${PLAT} (fetching release metadata from ${REPO_SLUG})..."
  REL_JSON="$(curl -fsSL --retry 3 --retry-delay 2 -H 'Accept: application/vnd.github+json' "$API_URL")"
  TAG_NAME="$(printf '%s' "$REL_JSON" | tr ',' '\n' | grep -m1 '"tag_name"' | sed -E 's/.*"tag_name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')"
  if [[ -z "$TAG_NAME" ]]; then
    echo "[VCLbot Install Error] Could not resolve release tag from $API_URL." >&2
    exit 1
  fi
  VER_NUM="${TAG_NAME#v}"
  assert_min_supported_version "$VER_NUM"
  TAR_NAME="vclbot-v${VER_NUM}-${PLAT}.tar.gz"
  BASE_DL="https://github.com/${REPO_SLUG}/releases/download/${TAG_NAME}"

  echo "[VCLbot Install] Downloading ${TAR_NAME}..."
  curl -fL --retry 3 --retry-delay 2 --progress-bar -o "$TMP_DL/$TAR_NAME" "${BASE_DL}/${TAR_NAME}"
  if curl -fsSL --retry 3 --retry-delay 2 -o "$TMP_DL/${TAR_NAME}.sha256" "${BASE_DL}/${TAR_NAME}.sha256" 2>/dev/null; then
    (cd "$TMP_DL" && verify_sha256_file "${TAR_NAME}.sha256")
    echo "[VCLbot Install] Verified archive SHA-256 checksum."
  fi

  tar -xzf "$TMP_DL/$TAR_NAME" -C "$TMP_DL"
  ENGINE_FOUND="$(find "$TMP_DL" -maxdepth 2 -name 'vclbot-engine' -print | head -n 1)"
  SRC_DIR=""
  if [[ -n "$ENGINE_FOUND" ]]; then
    SRC_DIR="$(dirname "$ENGINE_FOUND")"
  fi
  if [[ -z "$SRC_DIR" || ! -f "$SRC_DIR/vclbot-engine" ]]; then
    echo "[VCLbot Install Error] Downloaded archive did not contain vclbot-engine." >&2
    exit 1
  fi
fi

HAD_EXISTING_ENGINE=0
[[ -x "$INSTALL_DIR/vclbot-engine" ]] && HAD_EXISTING_ENGINE=1

mkdir -p "$INSTALL_DIR" "$INSTALL_DIR/VCLfiles" "$INSTALL_DIR/models" "$INSTALL_DIR/bin" "$BIN_DIR"   "$HOME/.cache/vclbot/kv-cache" "$HOME/.local/state/vclbot"
chmod 700 "$HOME/.cache/vclbot" "$HOME/.cache/vclbot/kv-cache" "$HOME/.local/state/vclbot"

if [[ -f "$SRC_DIR/SHA256SUMS" ]]; then
  (cd "$SRC_DIR" && verify_sha256_file SHA256SUMS)
  echo "[VCLbot Install] Verified SHA256SUMS integrity."
fi

atomic_install_file() {
  local src="$1" dst="$2" mode="$3"
  local tmp="${dst}.new.$$"
  cp -f "$src" "$tmp"
  chmod "$mode" "$tmp"
  mv -f "$tmp" "$dst"
}

atomic_install_file "$SRC_DIR/vclbot_corpus.pack" "$INSTALL_DIR/vclbot_corpus.pack" 644
atomic_install_file "$SRC_DIR/vclbot-engine" "$INSTALL_DIR/vclbot-engine" 755

if [[ -f "$SRC_DIR/tune_rpi5_ubuntu.sh" ]]; then
  atomic_install_file "$SRC_DIR/tune_rpi5_ubuntu.sh" "$INSTALL_DIR/tune_rpi5_ubuntu.sh" 755
fi

if [[ -d "$SRC_DIR/VCLfiles" ]]; then
  for vf in "$SRC_DIR/VCLfiles"/*; do
    [[ -f "$vf" ]] || continue
    bn="$(basename "$vf")"
    [[ -e "$INSTALL_DIR/VCLfiles/$bn" ]] || cp "$vf" "$INSTALL_DIR/VCLfiles/$bn"
  done
fi

atomic_install_file "$SRC_DIR/vclbot" "$INSTALL_DIR/vclbot" 755
ln -sf "$INSTALL_DIR/vclbot" "$BIN_DIR/vclbot"

if [[ "${VCLBOT_UPGRADE_MODE:-0}" != "1" ]]; then
  # Generate anonymous local install_id (0600, skipped in CI or when VCLBOT_NO_TELEMETRY=1 / DO_NOT_TRACK=1) for 1-per-user deduplication
  if [[ "${CI:-}" != "true" && "${CI:-}" != "1" && "${GITHUB_ACTIONS:-}" != "true" && "${VCLBOT_NO_TELEMETRY:-0}" != "1" && "${DO_NOT_TRACK:-0}" != "1" ]]; then
    ID_FILE="$HOME/.local/state/vclbot/install_id"
    if [[ ! -s "$ID_FILE" ]]; then
      if command -v openssl >/dev/null 2>&1; then
        openssl rand -hex 16 > "$ID_FILE" 2>/dev/null || true
      elif [[ -r /dev/urandom ]] && command -v od >/dev/null 2>&1; then
        od -An -N16 -tx1 /dev/urandom | tr -d ' \n' > "$ID_FILE" 2>/dev/null || true
        echo "" >> "$ID_FILE" 2>/dev/null || true
      fi
      [[ -f "$ID_FILE" ]] && chmod 600 "$ID_FILE" || true
    fi
    if [[ -n "$EFF_TELEMETRY_URL" && -s "$ID_FILE" ]] && command -v curl >/dev/null 2>&1; then
      IID="$(tr -d '[:space:]' < "$ID_FILE")"
      PLAT_PING="$(detect_platform_slug 2>/dev/null || echo unknown)"
      curl -fsSL --max-time 2 -X POST -H 'Content-Type: application/json'         -d "{\"install_id\":\"${IID}\",\"os\":\"${PLAT_PING}\",\"version\":\"1.10.0\",\"event\":\"install\"}"         "${EFF_TELEMETRY_URL%/}/ping" >/dev/null 2>&1 || true
    fi
  fi

  echo ""
  HAS_LOCAL_GGUF=0
  if compgen -G "$INSTALL_DIR/models/*.gguf" >/dev/null 2>&1 || compgen -G "$HOME/local-ai/models/*.gguf" >/dev/null 2>&1; then
    HAS_LOCAL_GGUF=1
  fi
  if [[ "$HAD_EXISTING_ENGINE" == "1" && "$HAS_LOCAL_GGUF" == "1" ]]; then
    echo "[OK] 🚀 Upgraded VCLbot -> $BIN_DIR/vclbot (v1.10.0)"
    "$BIN_DIR/vclbot" restart --no-color || true
    "$BIN_DIR/vclbot" kv refresh-upgrade --warm-mode=auto --non-interactive || true
  else
    echo "[OK] Installed VCLbot -> $BIN_DIR/vclbot"
    case ":$PATH:" in
      *":$BIN_DIR:"*) ;;
      *)
        echo "     Add ~/.local/bin to your PATH first:"
        echo "       export PATH=\"$BIN_DIR:\$PATH\""
        ;;
    esac
    echo "     Next step (installs local llama-server + Qwen3.5-4B-Q4_K_M.gguf, 2.6 GiB):"
    echo "       vclbot setup"
    echo "     (Works locally on macOS Apple Silicon & Linux distros - no Raspberry Pi required!)"
  fi
fi
