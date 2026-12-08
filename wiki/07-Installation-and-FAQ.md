# Wiki 07 — Installation Guide (macOS, Linux & Raspberry Pi 5) & Comprehensive FAQ

[<- Back to Wiki Home](./Home.md) | [Previous: Testing & Troubleshooting](./06-Testing-Validation-and-Troubleshooting.md)

> **No Raspberry Pi Required!** Although VCLbot was originally engineered to run efficiently on an 8 GB Raspberry Pi 5, it runs natively and **100% locally on macOS (Apple Silicon M1–M4) and Linux (Ubuntu, Debian, Fedora, Arch, etc. — x86_64 & ARM64)**. Raspberry Pi 5 is completely optional.

---

## 1. System Requirements & Expected Performance

| Platform | CPU / GPU | Minimum RAM | Disk Needed (CLI + Model + Hot KV) | Typical Speed (`Qwen3.5-4B-Q4_K_M`) |
| :--- | :--- | :---: | :---: | :--- |
| **macOS Apple Silicon (`macos-arm64`)** | M1 / M2 / M3 / M4 (Metal GPU `-ngl 99`) | `8 GB` *(16 GB ideal)* | `~3.5 GiB` | **`40–85 tok/s`** (`<2s` TTFT) |
| **Linux x86_64 Desktop / Laptop (`linux-x86_64`)** | 4+ core Intel / AMD CPU | `8 GB` *(16 GB ideal)* | `~3.5 GiB` | **`8–22 tok/s`** (`~3–8s` TTFT with KV) |
| **Linux ARM64 Server / VM (`linux-arm64`)** | 4+ core ARMv8.2+ CPU | `8 GB` | `~3.5 GiB` | **`5–15 tok/s`** (`~4–10s` TTFT with KV) |
| **Raspberry Pi 5 — Optional Like-for-Like (`linux-arm64`)** | Quad-core Cortex-A76 @ 2.4 GHz (KleidiAI) | `8 GB` (`3.64 GiB` RSS) | `~3.5 GiB` (`~4.3 GiB` all 14 KV) | **`6–9.6 tok/s`** VCL burst (`~5–16s` TTFT with KV) |

---

## 2. Explicit Local Model Specification (`Qwen3.5-4B-Q4_K_M.gguf`)

VCLbot runs **100% locally** using open-weight Qwen models executed by `llama.cpp` (`llama-server`). No cloud API keys or subscriptions are needed, and none of your `.vcl` files leave your machine.

| Alias (`vclbot setup --model ...`) | Exact Filename | Download Size | Typical RAM | Source & Verification |
| :--- | :--- | :---: | :---: | :--- |
| **`4b`** *(Default & Recommended)* | **`Qwen3.5-4B-Q4_K_M.gguf`** | **`2.6 GiB`** | `~3.2–3.64 GiB` | `huggingface.co/unsloth/Qwen3.5-4B-GGUF` (SHA-256 `00fe7986...69ef11a4` verified by `vclbot setup`) |
| **`4b-q8`** *(High-Precision 8-bit)* | **`Qwen3.5-4B-Q8_0.gguf`** | **`4.2 GiB`** | `~5.0–5.8 GiB` | `huggingface.co/unsloth/Qwen3.5-4B-GGUF` (`>=16 GB` RAM recommended — near-FP16 quantized VCL fidelity on Apple Silicon & Desktop Linux) |
| **`0.8b`** | `Qwen3.5-0.8B-Q4_K_M.gguf` | `508 MiB` | `~0.9 GiB` | Ultra-fast lightweight snippets or opt-in `--draft` speculation |
| **`1.5b`** | `qwen2.5-coder-1.5b-instruct-q4_k_m.gguf` | `1.1 GiB` | `~1.4 GiB` | Fast VCL drafts on constrained laptops/VMs |
| **`3b`** | `qwen2.5-coder-3b-instruct-q4_k_m.gguf` | `2.0 GiB` | `~2.3 GiB` | Fast iterative VCL coding & quick single-subroutine edits |
| **`7b`** | `qwen2.5-coder-7b-instruct-q4_k_m.gguf` | `4.4 GiB` | `~5.1 GiB` | Deep whole-file audits on `>=16 GB` machines |
| **`9b`** *(`[EXPERIMENTAL]` Opt-in)* | **`Qwen3.5-9B-Q4_K_M.gguf`** | **`5.29 GiB`** | `~7.5–8.5 GiB` | `huggingface.co/unsloth/Qwen3.5-9B-GGUF` (SHA-256 `03b74727...daf52b7e8`; **`>=16 GB` RAM required** — `~18–24 tok/s` Apple Silicon Metal, `~3.5–7 tok/s` CPU-only Linux) |

- **Where models are stored locally**: `~/.local/share/vclbot/models/` *(VCLbot also automatically detects and reuses any `.gguf` files already placed in `~/local-ai/models/`)*.
- **Switch & persist models anytime**: Run `vclbot setup --model 9b` to opt into experimental `Qwen3.5-9B`, or swap back anytime via `vclbot switch 4b` (saves your default automatically in `ui_prefs.json` while keeping `4b` and `9b` KV-cache snapshots isolated!). Use `vclbot -M <alias> "..."` for a one-off prompt override.

---

## 3. Step-by-Step Installation

### Step 1 — Install the VCLbot CLI (All Platforms — 10 Seconds)

```bash
curl -fsSL https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash
```

What this installer does:
1. Detects your OS and CPU (`macos-arm64`, `linux-x86_64`, or `linux-arm64`).
2. Downloads the matching release tarball and `.sha256` checksum from **[GitHub Releases](https://github.com/duchuyb/vclbot/releases/latest)**.
3. Verifies SHA-256 integrity (`sha256sum` on Linux, `shasum -a 256` on macOS).
4. Installs VCLbot into `~/.local/share/vclbot/`, links `~/.local/bin/vclbot`, and preserves any existing `VCLfiles/`.

*(If `~/.local/bin` is not yet in your `PATH`, add `export PATH="$HOME/.local/bin:$PATH"` to `~/.zshrc` or `~/.bashrc` and open a new terminal.)*

> **Corporate VPN / DNS Fallback (`Could not resolve host`)**:
> - Try IPv4 + DNS-over-HTTPS: `curl -4 -fsSL --doh-url https://cloudflare-dns.com/dns-query https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash`
> - Or download your platform's `.tar.gz` directly from **[GitHub Releases](https://github.com/duchuyb/vclbot/releases/latest)** in a browser, extract it (`tar -xzf vclbot-v*.tar.gz`), and run `./install.sh` inside the extracted directory.

### Step 2 — Run `vclbot setup` (Choose Local Machine or Raspberry Pi 5)

Run the interactive setup wizard — or pass `--local` / `--rpi5` directly:

```bash
vclbot setup
```

#### Option A: Local Machine — macOS Apple Silicon or Linux Distro *(Default — No Raspberry Pi Required)*

```bash
vclbot setup --local
```

- **On macOS (Apple Silicon M1–M4)**: Installs `llama.cpp` via Homebrew (`brew install llama.cpp`) with automatic **Metal GPU acceleration (`-ngl 99 -fa on`)**, downloads and SHA-256 verifies `Qwen3.5-4B-Q4_K_M.gguf` (`2.6 GiB`), and runs `vclbot doctor`.
- **On Linux (Ubuntu, Debian, Fedora, Arch, etc.)**: Downloads the official prebuilt `llama.cpp` Linux release binary into `~/.local/share/vclbot/bin/` (**zero C++ compilation wait**), downloads and verifies `Qwen3.5-4B-Q4_K_M.gguf`, and auto-tunes thread count and RAM profile for your machine.
- **Preview before downloading**: Run `vclbot setup --local --dry-run` anytime to see the exact file paths, URLs, and SHA-256 checksum without writing anything.

#### Option B: Raspberry Pi 5 — Optional "Like-for-Like" Appliance Mode

```bash
# Prerequisites for native ARMv8.2 KleidiAI C++ compilation on Ubuntu/Debian Pi 5:
sudo apt-get update && sudo apt-get install -y build-essential cmake git libcurl4-openssl-dev

# Run the Like-for-Like Raspberry Pi 5 setup:
vclbot setup --rpi5
```

What `--rpi5` reproduces 1:1:
1. Compiles `llama.cpp` natively for Cortex-A76 with `-DGGML_NATIVE=ON -DGGML_CPU_KLEIDIAI=ON -DGGML_CPU_REPACK=ON -DGGML_OPENMP=OFF -DGGML_LTO=ON`.
2. Downloads and SHA-256 verifies `Qwen3.5-4B-Q4_K_M.gguf` (`2.6 GiB`).
3. Applies VCLbot's `3.64 GiB` RSS low-RAM profile (`--no-mmap`, `--ctx-checkpoints 3`, `ngram-simple n=5,m=12`).
4. Installs the persistent `systemd --user` service (`vclbot service install` with `LimitMEMLOCK=infinity`), offers optional OS tuning (`tune_rpi5_ubuntu.sh`, only with explicit confirmation), and offers `vclbot kv warm-hot`.

---

## 4. Upgrading & Uninstalling

### Upgrading VCLbot
Your `VCLfiles/` directory, `custom_instructions.md`, installed `.gguf` models, and unchanged KV snapshots are **always preserved**:

```bash
# Check if a newer release is available:
vclbot check-update

# Upgrade to the latest release (automatic SHA-256 verification):
vclbot upgrade

# Fast ~366 KiB knowledge/pattern-only update (when no engine binary changed):
vclbot upgrade --pack-only
```

### Clean Uninstall

```bash
vclbot stop 2>/dev/null || true
vclbot service uninstall 2>/dev/null || true
rm -f ~/.local/bin/vclbot
rm -rf ~/.local/share/vclbot ~/.cache/vclbot ~/.local/state/vclbot
```
*(Back up `~/.local/share/vclbot/VCLfiles/` first if you stored custom `.vcl` files there!)*

---

## 5. Frequently Asked Questions (FAQ)

### General & Hardware

**Q: Do I need a Raspberry Pi 5 to run VCLbot?**
**A: No!** VCLbot runs natively and locally on **macOS (Apple Silicon M1–M4)** and **Linux (x86_64 and ARM64)** laptops and desktops — in fact, an Apple Silicon MacBook runs VCLbot 20–40x faster via Metal GPU. Raspberry Pi 5 is purely an optional "Like-for-Like" setup profile (`vclbot setup --rpi5`).

**Q: What about Windows?**
**A:** Run VCLbot cleanly inside **WSL 2 (Ubuntu 24.04 on Windows)** using the standard Linux `x86_64` 2-command install (`curl ... | bash` + `vclbot setup --local`).

**Q: Which LLM model does VCLbot use, and where is it stored?**
**A:** VCLbot defaults to **`Qwen3.5-4B-Q4_K_M.gguf`** (`2.6 GiB`, 4-bit Q4_K_M quantization from `huggingface.co/unsloth/Qwen3.5-4B-GGUF`, SHA-256 verified). It is downloaded directly to `~/.local/share/vclbot/models/` on your machine (`~/local-ai/models/` is also auto-detected). You can switch to `0.8b`, `1.5b`, `3b`, or `7b` anytime with `vclbot setup --model <size>` + `vclbot switch <size>`.

**Q: How much RAM and disk space do I need?**
**A:** **8 GB RAM** is the minimum (`3.2–3.64 GiB` used while generating); **16 GB RAM** is ideal for macOS/Linux multitasking. Plan for **`~3.5 GiB` of disk space** (`~2.6 GiB` for `Qwen3.5-4B-Q4_K_M.gguf`, `~10 MiB` for VCLbot, and `~600 MiB` for hot KV snapshots, configurable via `vclbot kv max <N>`).

### Privacy, Security & Offline Operation

**Q: Does VCLbot send my `.vcl` files or prompts to OpenAI, Anthropic, or any cloud server?**
**A: Never.** All LLM inference runs strictly against VCLbot's managed local `llama-server` on loopback (`127.0.0.1:8080`) authenticated with a per-session `0600` `--api-key-file`. Your `.vcl` configs, prompts, and `custom_instructions.md` never leave your machine.

**Q: Can VCLbot run completely offline (air-gapped / on a flight)?**
**A: Yes!** Once `install.sh` and `vclbot setup` finish downloading the local model, VCLbot runs **100% offline** — VCL generation, conceptual Fastly Q&A, `-r` reviews, `-l` static linting, `outline`, `fmt`, and `simulate` require zero internet access. (Set `export VCLBOT_NO_UPDATE_CHECK=1` to silence the 24h GitHub version check completely.)

**Q: Why is `vclbot-engine` compiled and `vclbot_corpus.pack` encrypted?**
**A:** VCLbot's curated Fastly architecture guides, prompt engineering, and 292 verified patterns are packaged in an AES-256-GCM encrypted `vclbot_corpus.pack` decrypted strictly in process RAM so the public distribution stays clean, tamper-verified, and single-command installable without exposing maintainer internals. See [`SECURITY.md`](../SECURITY.md) and [`LICENSE`](../LICENSE).

### Fastly VCL & Performance

**Q: Why was my first query in a Fastly domain slower than my second query?**
**A:** On the very first query in a domain (e.g., NGWAF or ERL), VCLbot evaluates that domain's Fastly specification prefix once on your local `llama-server` and saves a local KV-cache snapshot (`sk_*.bin`) in `~/.cache/vclbot/kv-cache/` (`0700`). Every subsequent query in that domain restores in **`<1 second`**! You can pre-warm the top 5 domains upfront with `vclbot kv warm-hot`.

**Q: Is VCLbot's local KV-Cache the same thing as Fastly Compute KV Store?**
**A: No!** `vclbot kv` manages your local LLM's neural Key/Value attention state files on your computer for fast prompt prefill. Fastly Compute KV Store is Fastly's global edge storage product for WebAssembly services (covered conceptually by VCLbot Q&A).

**Q: Is VCLbot an official Fastly product or Support channel? Can I deploy generated VCL straight to production?**
**A:** No — VCLbot is an **independent engineering assistant created solely by Huy B.** (Cyber Security Developer / Engineer) and is not an official Fastly Support channel. Even though every VCL response passes VCLbot's 40+ static Fastly compiler & security checks (`SYNTAX-CHECKED`), **always test generated VCL in Fastly Fiddle (`vclbot --fiddle -y "..."`) or Fastly Staging** before activating in production.

**Q: How do I get concise vs. detailed answers, use the interactive REPL, or report a bug?**
**A:** Brief mode (`-b` / `-c`) is ON by default. Pass **`-v` / `--verbose`** (`-D` alias) for comprehensive multi-section architectural & VCL guides, or persist verbose mode via `vclbot config mode verbose`. Run **`vclbot shell`** (`vclbot -i`) for a persistent multi-turn REPL. To report bugs or drift, open an issue at **[github.com/duchuyb/vclbot/issues](https://github.com/duchuyb/vclbot/issues)** with the four required fields (**Goal**, **Issue**, **Logs**, **Environment**) or contact **Huy B.** via Slack.
