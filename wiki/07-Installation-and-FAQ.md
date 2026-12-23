# Wiki 07: Installation Guide & FAQ

[<- Back to Wiki Home](./Home.md) | [Previous: Testing & Troubleshooting](./06-Testing-Validation-and-Troubleshooting.md)

Step-by-step installation and model setup for macOS (Apple Silicon), Linux (`x86_64` & `ARM64`), Windows 11 (native PowerShell & WSL 2), and optional Raspberry Pi 5 (`8 GB`).

---

## 1. System Requirements

| Platform | Compute | Minimum RAM | Disk Space (CLI + `4b` Model + Hot KV) | Typical Decode Speed (`Qwen3.5-4B-Q4_K_M`) |
| :--- | :--- | :---: | :---: | :--- |
| **macOS Apple Silicon (`macos-arm64`)** | M1 / M2 / M3 / M4 (Metal GPU) | `8 GB` *(16 GB recommended)* | `~3.5 GiB` | `45-95 tok/s` (`<1.5s` warm TTFT) |
| **Windows 11 (`windows-x86_64` / ARM64)** | NVIDIA CUDA GPU or 4+ core x64/ARM64 CPU | `8 GB` *(16 GB recommended)* | `~3.5 GiB` | `40-90+ tok/s` CUDA / `10-24 tok/s` CPU |
| **Linux x86_64 (`linux-x86_64`)** | 4+ core Intel / AMD CPU | `8 GB` *(16 GB recommended)* | `~3.5 GiB` | `8-22 tok/s` (`~3-8s` warm TTFT) |
| **Linux ARM64 (`linux-arm64`)** | 4+ core ARMv8.2+ CPU | `8 GB` | `~3.5 GiB` | `5-15 tok/s` (`~4-10s` warm TTFT) |
| **Raspberry Pi 5 (`linux-arm64`, Optional)** | Cortex-A76 @ 2.4 GHz (KleidiAI) | `8 GB` (`3.64 GiB` RSS) | `~3.5 GiB` | `6-9.6 tok/s` VCL burst (Brief mode) |

---

## 2. Local GGUF Model Catalog (`vclbot setup --list-models`)

All models run locally on `127.0.0.1:8080` via `llama-server` and are stored in `~/.local/share/vclbot/models/` (`~/local-ai/models/` is also auto-detected).

| Alias (`vclbot switch ...`) | Filename | Size | Typical RAM | Notes & Verification |
| :--- | :--- | :---: | :---: | :--- |
| **`4b`** *(Default Pi 5 / CPU)* | `Qwen3.5-4B-Q4_K_M.gguf` | `2.6 GiB` | `~3.2-3.64 GiB` | Default recommended model (`unsloth/Qwen3.5-4B-GGUF`, SHA-256 `00fe7986...69ef11a4`). |
| **`4b-q8`** *(8-Bit, `16 GB` Metal)* | `Qwen3.5-4B-Q8_0.gguf` | `4.2 GiB` | `~5.8 GiB` | Near-FP16 quantized fidelity (`SHA-256 10cc391b...61e1`) for `>=16 GB` Apple Silicon Macs & Linux workstations. |
| **`9b`** *(`>=24 GB` Metal)* | `Qwen3.5-9B-Q4_K_M.gguf` | `5.29 GiB` | `~6.4-8.2 GiB` | Highest-capacity `Qwen3.5` model (`SHA-256 03b74727...daf52b7e8`) for `>=24 GB` Apple Silicon Macs. |

---

## 3. Installation

### Step 1: Install the VCLbot CLI

```bash
# macOS / Linux / WSL 2:
curl -fsSL https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash
```

```powershell
# Windows 11 PowerShell:
irm https://raw.githubusercontent.com/duchuyb/vclbot/main/install.ps1 | iex
```

The installer detects your OS/CPU (`macos-arm64`, `linux-x86_64`, `linux-arm64`, or `windows-x86_64`), downloads the release archive and `.sha256` checksum from **[GitHub Releases](https://github.com/duchuyb/vclbot/releases/latest)**, verifies SHA-256 integrity, installs into `~/.local/share/vclbot/` (`%LOCALAPPDATA%\vclbot` on Windows 11), links `~/.local/bin/vclbot` (`vclbot.ps1` / `vclbot.cmd` on Windows), and leaves existing `VCLfiles/` untouched. *(Add `export PATH="$HOME/.local/bin:$PATH"` to `~/.zshrc` or `~/.bashrc` if `~/.local/bin` is not yet on `PATH`.)*

> **Corporate VPN / DNS Fallback**: If `raw.githubusercontent.com` is blocked by split-DNS, run `curl -4 -fsSL --doh-url https://cloudflare-dns.com/dns-query https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash`, or download your platform `.tar.gz` from **[GitHub Releases](https://github.com/duchuyb/vclbot/releases/latest)**, extract it (`tar -xzf vclbot-v*.tar.gz`), and run `./install.sh`.

### Step 2: Install the Local LLM Engine & Model

```bash
# Standard macOS Apple Silicon or Linux laptop/server setup:
vclbot setup --local

# Preview URLs, paths, and checksums without downloading:
vclbot setup --local --dry-run
```

- **macOS (Apple Silicon)**: Installs `llama.cpp` via Homebrew (`brew install llama.cpp`) with Metal acceleration (`-ngl 99 -fa on`), downloads and verifies `Qwen3.5-4B-Q4_K_M.gguf`, and runs `vclbot doctor`.
- **Linux (`x86_64` / `ARM64`) & Windows 11 (`x64` / `ARM64`)**: Installs the prebuilt `llama.cpp` release binary into `~/.local/share/vclbot/bin/` (`%LOCALAPPDATA%\vclbot\bin\` on Windows, auto-selecting NVIDIA CUDA `-ngl 99` when `nvidia-smi` is detected) and downloads `Qwen3.5-4B-Q4_K_M.gguf`.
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
No. VCLbot runs natively on macOS Apple Silicon (`M1`-`M4`), Linux (`x86_64` / `ARM64`), and Windows 11 (native PowerShell or WSL 2 Ubuntu). Raspberry Pi 5 (`vclbot setup --rpi5`) is an optional low-memory appliance profile.

**Does VCLbot send `.vcl` files or prompts to any external server?**
No. Inference runs on loopback (`127.0.0.1:8080`) with a per-session `0600` `--api-key-file`. Once `install.sh` / `install.ps1` and `vclbot setup` complete, generation, Q&A, `refine`, `-r` reviews, `-l` linting, `outline`, `fmt`, and `simulate` work offline (`export VCLBOT_NO_UPDATE_CHECK=1` disables the 24-hour GitHub version check).

**Why is `vclbot_corpus.pack` encrypted?**
VCLbot packages its 41 Fastly guides/runbooks, 15 domain routers, and 335 verified VCL and NGWAF patterns inside a per-entry AES-256-GCM memory vault so public releases remain tamper-checked and single-binary portable. See [`SECURITY.md`](../SECURITY.md).

**Why is the default KV cache minimal, and when should I run `vclbot kv warm-hot`, `warm-all`, or `warm-max`?**
VCLbot defaults to `base-only` (`1` `sys_*.bin` snapshot = `0.27 GiB` / `0.29 GB` on `9b`) so setup stays fast and never consumes multi-gigabyte SSD space without your permission, while already cutting cold Brief responses by `2.65x` (`108.5s -> 41.0s` on Apple M4 `24 GB`). If you want faster prefill (`<0.2s` SSD load + `8.8s` TTFT -> **`17.7s` finish = `6.14x` faster**), opt into `vclbot kv warm-mru` (`1.51 GiB`), `vclbot kv warm-hot` (`2.75 GiB`, top 6 core domains), `vclbot kv warm-all` (`6.45 GiB`, all 15 Brief domains within the `8 GiB` auto cap), or `vclbot kv warm-max` (`13.74 GiB`, adds `-v` `skv_*.bin` snapshots cutting `-v` finish to `87.1s`). Run `vclbot kv --help` or see **[Wiki 05: KV-Cache Store Benchmark and Tier Guide](./05-Performance-and-Raspberry-Pi-5-Tuning.md#4-kv-cache-store-benchmark-and-tier-guide)**.

**When should I use Brief Mode vs. `-v` (`--verbose`)?**
Brief Mode (`-b` / `-c`) is enabled by default and is recommended for everyday VCL generation and Raspberry Pi 5 CPU hosts. Pass `-v` (`--verbose`) on Apple Silicon or desktop GPUs when you want `Design & Fastly Caveats` and `Verification` sections alongside the VCL (`vclbot config mode verbose` persists it).

**Is VCLbot an official Fastly product?**
No. VCLbot is an independent engineering tool created and maintained by **Huy B.** (`vclbot about`), not an official Fastly Support channel. Always test generated VCL in Fastly Fiddle (`vclbot --fiddle -y "..."`) or Fastly Staging before production activation. Report bugs at **[github.com/duchuyb/vclbot/issues](https://github.com/duchuyb/vclbot/issues)** with **Goal**, **Issue**, **Logs**, and **Environment**.
