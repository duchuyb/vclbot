# Wiki 07 — Installation Guide & FAQ

[<- Back to Wiki Home](./Home.md) | [Previous: Testing & Troubleshooting](./06-Testing-Validation-and-Troubleshooting.md)

Step-by-step installation and model setup for **macOS (Apple Silicon)**, **Linux (`x86_64` & `ARM64`)**, **Windows WSL 2**, and optional **Raspberry Pi 5 (`8 GB`)**.

---

## 1. System Requirements

| Platform | Compute | Minimum RAM | Disk Space (CLI + `4b` Model + Hot KV) | Typical Decode Speed (`Qwen3.5-4B-Q4_K_M`) |
| :--- | :--- | :---: | :---: | :--- |
| **macOS Apple Silicon (`macos-arm64`)** | M1 / M2 / M3 / M4 (Metal GPU) | `8 GB` *(16 GB recommended)* | `~3.5 GiB` | **`45–95 tok/s`** (`<1.5s` warm TTFT) |
| **Linux x86_64 (`linux-x86_64`)** | 4+ core Intel / AMD CPU | `8 GB` *(16 GB recommended)* | `~3.5 GiB` | **`8–22 tok/s`** (`~3–8s` warm TTFT) |
| **Linux ARM64 (`linux-arm64`)** | 4+ core ARMv8.2+ CPU | `8 GB` | `~3.5 GiB` | **`5–15 tok/s`** (`~4–10s` warm TTFT) |
| **Raspberry Pi 5 (`linux-arm64`, Optional)** | Cortex-A76 @ 2.4 GHz (KleidiAI) | `8 GB` (`3.64 GiB` RSS) | `~3.5 GiB` | **`6–9.6 tok/s`** VCL burst (Brief mode) |

---

## 2. Local GGUF Model Catalog (`vclbot setup --list-models`)

All models run locally on `127.0.0.1:8080` via `llama-server` and are stored in `~/.local/share/vclbot/models/` (`~/local-ai/models/` is also auto-detected).

| Alias (`vclbot switch ...`) | Filename | Size | Typical RAM | Notes & Verification |
| :--- | :--- | :---: | :---: | :--- |
| **`4b`** *(Default)* | `Qwen3.5-4B-Q4_K_M.gguf` | `2.6 GiB` | `~3.2–3.64 GiB` | Default recommended model (`unsloth/Qwen3.5-4B-GGUF`, SHA-256 `00fe7986...69ef11a4`). |
| **`4b-q8`** *(8-Bit)* | `Qwen3.5-4B-Q8_0.gguf` | `4.2 GiB` | `~4.8–5.5 GiB` | Near-FP16 quantized fidelity for `>=16 GB` Apple Silicon Macs & Linux workstations. |
| **`9b`** *(Experimental)* | `Qwen3.5-9B-Q4_K_M.gguf` | `5.29 GiB` | `~7.5–8.5 GiB` | Opt-in larger model (`>=16 GB` RAM; SHA-256 `03b74727...daf52b7e8`). |
| **`3b`** | `qwen2.5-coder-3b-instruct-q4_k_m.gguf` | `2.0 GiB` | `~2.3 GiB` | Fast single-subroutine edits on CPU laptops. |
| **`1.5b`** / **`0.8b`** | `qwen2.5-coder-1.5b` / `Qwen3.5-0.8B` | `1.1` / `0.5 GiB` | `~0.9–1.4 GiB` | Lightweight local drafting on low-RAM VMs (or opt-in `--draft`). |
| **`7b`** | `qwen2.5-coder-7b-instruct-q4_k_m.gguf` | `4.4 GiB` | `~5.1 GiB` | Offline whole-file reviews on `>=16 GB` hosts. |

---

## 3. Installation

### Step 1 — Install the VCLbot CLI

```bash
curl -fsSL https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash
```

The installer detects your OS/CPU (`macos-arm64`, `linux-x86_64`, or `linux-arm64`), downloads the release archive and `.sha256` checksum from **[GitHub Releases](https://github.com/duchuyb/vclbot/releases/latest)**, verifies SHA-256 integrity, installs into `~/.local/share/vclbot/`, links `~/.local/bin/vclbot`, and leaves existing `VCLfiles/` untouched. *(Add `export PATH="$HOME/.local/bin:$PATH"` to `~/.zshrc` or `~/.bashrc` if `~/.local/bin` is not yet on `PATH`.)*

> **Corporate VPN / DNS Fallback**: If `raw.githubusercontent.com` is blocked by split-DNS, run `curl -4 -fsSL --doh-url https://cloudflare-dns.com/dns-query https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash`, or download your platform `.tar.gz` from **[GitHub Releases](https://github.com/duchuyb/vclbot/releases/latest)**, extract it (`tar -xzf vclbot-v*.tar.gz`), and run `./install.sh`.

### Step 2 — Install the Local LLM Engine & Model

```bash
# Standard macOS Apple Silicon or Linux laptop/server setup:
vclbot setup --local

# Preview URLs, paths, and checksums without downloading:
vclbot setup --local --dry-run
```

- **macOS (Apple Silicon)**: Installs `llama.cpp` via Homebrew (`brew install llama.cpp`) with Metal acceleration (`-ngl 99 -fa on`), downloads and verifies `Qwen3.5-4B-Q4_K_M.gguf`, and runs `vclbot doctor`.
- **Linux (`x86_64` / `ARM64`)**: Installs the prebuilt `llama.cpp` release binary into `~/.local/share/vclbot/bin/` (no C++ build required) and downloads `Qwen3.5-4B-Q4_K_M.gguf`.
- **Optional Raspberry Pi 5 (`8 GB`)**: Install build tools (`sudo apt-get update && sudo apt-get install -y build-essential cmake git libcurl4-openssl-dev`) and run `vclbot setup --rpi5` to compile `llama.cpp` natively with Cortex-A76 KleidiAI + LTO, apply the `3.64 GiB` RSS `--no-mmap` profile (`ngram-simple n=10, m=12`), and optionally register `vclbot service install`.

---

## 4. Upgrading & Uninstalling

```bash
# Upgrade binary + corpus (preserves VCLfiles/, models, and valid KV snapshots):
vclbot check-update
vclbot upgrade
vclbot upgrade --pack-only    # Fast corpus-only update when no binary changed

# Clean uninstall (back up ~/.local/share/vclbot/VCLfiles/ first if needed):
vclbot stop 2>/dev/null || true
vclbot service uninstall 2>/dev/null || true
rm -f ~/.local/bin/vclbot
rm -rf ~/.local/share/vclbot ~/.cache/vclbot ~/.local/state/vclbot
```

---

## 5. FAQ

**Do I need a Raspberry Pi 5 to run VCLbot?**
No. VCLbot runs natively on macOS Apple Silicon (`M1`–`M4`) and Linux (`x86_64` / `ARM64`); Windows users can run the Linux `x86_64` build inside WSL 2 (Ubuntu 24.04). Raspberry Pi 5 (`vclbot setup --rpi5`) is an optional low-memory appliance profile.

**Does VCLbot send `.vcl` files or prompts to any external server?**
No. Inference runs strictly on loopback (`127.0.0.1:8080`) with a per-session `0600` `--api-key-file`. Once `install.sh` and `vclbot setup` complete, generation, Q&A, `-r` reviews, `-l` linting, `outline`, `fmt`, and `simulate` work offline (`export VCLBOT_NO_UPDATE_CHECK=1` disables the 24-hour GitHub version check).

**Why is `vclbot_corpus.pack` encrypted?**
VCLbot packages its 37 Fastly guides/runbooks, 15 domain routers, and 299 verified VCL patterns inside an AES-256-GCM archive decrypted strictly in process memory so public releases remain tamper-checked and single-binary portable. See [`SECURITY.md`](../SECURITY.md).

**When should I use Brief Mode vs. `-v` (`--verbose`)?**
Brief Mode (`-b` / `-c`) is enabled by default and is recommended for everyday VCL generation and Raspberry Pi 5 CPU hosts. Pass `-v` (`--verbose`) on Apple Silicon or desktop GPUs when you want `Design & Fastly Caveats` and `Verification` sections alongside the VCL (`vclbot config mode verbose` persists it).

**Is VCLbot an official Fastly product?**
No. VCLbot is an independent engineering tool created and maintained by **Huy B.** (`vclbot about`), not an official Fastly Support channel. Always test generated VCL in Fastly Fiddle (`vclbot --fiddle -y "..."`) or Fastly Staging before production activation. Report bugs at **[github.com/duchuyb/vclbot/issues](https://github.com/duchuyb/vclbot/issues)** with **Goal**, **Issue**, **Logs**, and **Environment**.
