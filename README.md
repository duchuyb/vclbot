<div align="center">

<img src="./assets/vclbot-hero.svg" alt="VCLbot — 100% Local Fastly VCL &amp; Edge Security Engineering Assistant" width="100%" />

<br />

[![Release](https://img.shields.io/badge/version-v1.7.5-FF282D?style=for-the-badge&logo=github&logoColor=white)](https://github.com/duchuyb/vclbot/releases/latest)
[![Platforms](https://img.shields.io/badge/macOS_Apple_Silicon_%7C_Linux_%7C_Pi_5-0F172A?style=for-the-badge&logo=apple&logoColor=white)](./wiki/07-Installation-and-FAQ.md)
[![Model](https://img.shields.io/badge/Qwen3.5--4B--Q4__K__M_(2.6_GiB)-F59E0B?style=for-the-badge&logo=huggingface&logoColor=white)](./wiki/07-Installation-and-FAQ.md#2-explicit-local-model-specification-qwen35-4b-q4_k_mgguf)
[![Privacy](https://img.shields.io/badge/100%25_Local_%7C_Zero_Cloud_API-10B981?style=for-the-badge&logo=shield&logoColor=white)](./SECURITY.md)

<p>
  <strong>Fast, deterministic, 100% local Fastly Edge Cloud, VCL &amp; Edge Security engineering assistant.</strong><br />
  Runs natively on <strong>macOS (Apple Silicon)</strong> and <strong>Linux (x86_64 / ARM64)</strong> — <em>no Raspberry Pi required</em>,<br />
  with an optional <strong>Raspberry Pi 5 (8 GB) Like-for-Like</strong> appliance profile built in.
</p>

<p>
  <a href="#-2-minute-installation-no-raspberry-pi-required">🚀 Install</a> &nbsp;·&nbsp;
  <a href="#-why-vclbot">✨ Features</a> &nbsp;·&nbsp;
  <a href="#-how-it-works--local-kv-cache-engine">🧠 Architecture</a> &nbsp;·&nbsp;
  <a href="#-scope-aware-syntax-highlighting--25-themes">🎨 Themes</a> &nbsp;·&nbsp;
  <a href="#-quickstart--everyday-workflows">⚡ Quickstart</a> &nbsp;·&nbsp;
  <a href="#-engineering-wiki--license">📚 Wiki</a> &nbsp;·&nbsp;
  <a href="#-deep-dive-reference--faq">❓ FAQ</a>
</p>

<br />

<img src="./assets/vclbot-terminal-demo.svg" alt="VCLbot Live Terminal Output with Scope-Aware Fastly VCL Highlighting" width="100%" />

</div>

<br />

> [!TIP]
> **100% Local &amp; Private (`VCLbot (v1.7.5)` · `Qwen3.5-4B-Q4_K_M.gguf`)**: Every inference request runs strictly on your machine via `llama.cpp` (`llama-server` on loopback `127.0.0.1:8080`). **No cloud LLM API keys, no subscriptions, and zero `.vcl` source code ever leaves your machine.**

> [!NOTE]
> **Author &amp; Support Scope**: Created and developed solely by **Huy B.**, Cyber Security Developer / Engineer (`vclbot about`). For bug reports or feature requests, open an issue on **[duchuyb/vclbot](https://github.com/duchuyb/vclbot/issues)**. *VCLbot is an independent engineering assistant and is not an official Fastly product or Fastly Support channel.*

---

## ✨ Why VCLbot?

Generic LLMs routinely emit broken Varnish 4–7 syntax (`vcl 4.0;`, `import std;`, `vcl_synth`), violate Fastly subroutine scopes, fall into the `ratelimit.check_rate` sub-1-RPS trap (`limit=20, window=60` = **1,200 req/min**, not 20 req/min!), or break Origin Shielding and Intra-POP Clustering. **VCLbot is engineered from the ground up for Fastly's Varnish 2.1.5 VCL dialect.**

<table>
  <tr>
    <td width="33%" valign="top">
      <h3>🔒 100% Local &amp; Air-Gap Safe</h3>
      Runs strictly against local <code>127.0.0.1:8080</code> with SHA-256 verified <code>Qwen3.5-4B-Q4_K_M.gguf</code>. Zero cloud calls, zero telemetry, safe for proprietary production VCL.
    </td>
    <td width="33%" valign="top">
      <h3>⚡ Sub-Second KV-Cache Restore</h3>
      Pre-computed local <code>q8_0/f16</code> KV snapshots hit <strong>90–96% prefix reuse</strong>, restoring Fastly domain context in <strong>&lt;1s</strong> without re-evaluating ~2,400 tokens on every prompt.
    </td>
    <td width="33%" valign="top">
      <h3>🛡️ 40+ Fastly Compiler Guards</h3>
      Deep offline static linter catches subroutine-scope bugs, Protected Headers, arity/bounds, heredoc delimiters, and hardcoded secrets — with <strong>1-shot auto-repair</strong>.
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <h3>💻 Mac &amp; Linux Native</h3>
      <strong>No Raspberry Pi needed.</strong> Apple Silicon runs on <strong>Metal GPU (<code>40–85 tok/s</code>)</strong>; Linux uses prebuilt <code>llama.cpp</code> binaries; optional Pi 5 profile uses <code>3.64 GiB</code> RSS.
    </td>
    <td width="33%" valign="top">
      <h3>🎨 25+ Scope-Aware Themes</h3>
      TrueColor streaming syntax highlighter color-codes <strong>Client/Ingress</strong>, <strong>Origin Fetch</strong>, and <strong>Egress/Local</strong> scopes distinctly so scope bugs jump out visually.
    </td>
    <td width="33%" valign="top">
      <h3>🧩 Offline Tools &amp; Exports</h3>
      Built-in <code>&lt;15ms</code> <code>outline</code>, heredoc-safe <code>fmt</code>, request-trace <code>simulate</code>, <code>diff</code>, SSH/<code>tmux</code> OSC-52 <code>copy</code>, plus <strong>Fiddle / Terraform / JSON</strong> export.
    </td>
  </tr>
</table>

---

## 🚀 2-Minute Installation (No Raspberry Pi Required!)

Install VCLbot in **two commands** on **macOS (Apple Silicon)**, **Linux (`x86_64` / `ARM64`)**, or **Windows WSL 2 (Ubuntu)**:

```bash
# Step 1 — Install the SHA-256 verified VCLbot CLI (~/.local/bin/vclbot):
curl -fsSL https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash

# Step 2 — Install local llama-server + Qwen3.5-4B-Q4_K_M.gguf (2.6 GiB):
vclbot setup
```

<details>
<summary><strong>🌐 Corporate VPN / DNS Troubleshooting (If <code>curl</code> reports <code>Could not resolve host</code>)</strong></summary>

<br />

- **IPv4 + DNS-over-HTTPS fallback**:
  ```bash
  curl -4 -fsSL --doh-url https://cloudflare-dns.com/dns-query https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash
  ```
- **Manual browser / offline archive install**: Download your platform's `.tar.gz` directly from **[GitHub Releases](https://github.com/duchuyb/vclbot/releases/latest)**, extract it, and run `./install.sh` inside the extracted folder.

</details>

### Choose Your Hardware Profile

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>💻 Option 1: Local Machine <em>(Default — No Pi Needed)</em></h3>
      <code>vclbot setup --local</code>
      <br /><br />
      <ul>
        <li><strong>macOS Apple Silicon (M1–M4)</strong>: Installs <code>llama.cpp</code> via Homebrew with full <strong>Metal GPU offload (<code>-ngl 99 -fa on</code>)</strong> &rarr; <strong><code>40–85 tok/s</code></strong>.</li>
        <li><strong>Linux (Ubuntu, Debian, Fedora, Arch, WSL 2)</strong>: Downloads official prebuilt <code>llama.cpp</code> binary (<em>zero C++ compile wait</em>) and auto-tunes CPU threads.</li>
        <li>Downloads &amp; SHA-256 verifies <strong><code>Qwen3.5-4B-Q4_K_M.gguf</code></strong> (<code>2.6 GiB</code>) into <code>~/.local/share/vclbot/models/</code>.</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>🍓 Option 2: Raspberry Pi 5 <em>(Optional Like-for-Like)</em></h3>
      <code>vclbot setup --rpi5</code>
      <br /><br />
      <ul>
        <li><strong>Dedicated 8 GB Edge Appliance</strong>: Compiles <code>llama.cpp</code> natively with <strong>ARMv8.2 KleidiAI + CPU_REPACK + LTO + <code>OPENMP=OFF</code></strong>.</li>
        <li>Downloads &amp; SHA-256 verifies <strong><code>Qwen3.5-4B-Q4_K_M.gguf</code></strong> (<code>2.6 GiB</code>).</li>
        <li>Applies low-RAM <strong><code>3.64 GiB</code> RSS</strong> profile (<code>--no-mmap</code>, 3 checkpoints), installs <code>systemd --user</code> service (<code>LimitMEMLOCK=infinity</code>), and offers optional OS tuning (<code>tune_rpi5_ubuntu.sh</code>).</li>
      </ul>
    </td>
  </tr>
</table>

> [!IMPORTANT]
> **Explicit Default Local Model (`Qwen3.5-4B-Q4_K_M.gguf`) &amp; Opt-In `[EXPERIMENTAL]` `9B`**
> - **Default Model**: `Qwen3.5-4B-Q4_K_M.gguf` (`2.6 GiB`, 4-bit Q4_K_M, SHA-256 `00fe7986ff5f6b463e62455821146049db6f9313603938a70800d1fb69ef11a4`)
> - **Download URL**: `https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/main/Qwen3.5-4B-Q4_K_M.gguf`
> - **Opt-In `[EXPERIMENTAL]` 9B (`>=16 GB` RAM)**: `Qwen3.5-9B-Q4_K_M.gguf` (`5.29 GiB`, SHA-256 `03b74727a860a56338e042c4420bb3f04b2fec5734175f4cb9fa853daf52b7e8`) via `vclbot setup --model 9b` (`~18–24 tok/s` on Apple Silicon Metal; `~3.5–7 tok/s` on CPU-only Linux). Switch back anytime via `vclbot switch 4b` — all `4b` KV caches stay isolated and intact!
> - **Preview first without downloading**: Run `vclbot setup --dry-run` or `vclbot setup --list-models` (`0.8b`, `1.5b`, `3b`, `4b`, `7b`, `9b`). See **[Wiki 07 — Installation &amp; FAQ](./wiki/07-Installation-and-FAQ.md)**.

### ⚡ Hardware &amp; Performance Matrix

| Platform | Hardware / Accelerator | Min RAM | Disk (CLI + Model + KV) | Typical Decode Speed |
| :--- | :--- | :---: | :---: | :--- |
| 🍎 **macOS Apple Silicon** | M1 / M2 / M3 / M4 (**Metal GPU**) | `8 GB` *(16 GB ideal)* | `~3.5 GiB` | **`40–85 tok/s`** (`<2s` TTFT) |
| 🐧 **Linux `x86_64`** | 4+ core Intel / AMD CPU | `8 GB` *(16 GB ideal)* | `~3.5 GiB` | **`8–22 tok/s`** (`~3–8s` TTFT) |
| 🐧 **Linux `ARM64`** | 4+ core ARMv8.2+ CPU | `8 GB` | `~3.5 GiB` | **`5–15 tok/s`** (`~4–10s` TTFT) |
| 🍓 **Raspberry Pi 5 *(Optional)*** | Cortex-A76 @ 2.4 GHz (**KleidiAI**) | `8 GB` (`3.64 GiB` RSS) | `~3.5 GiB` | **`6–9.6 tok/s`** burst (`~5–16s` TTFT) |

---

## 🧠 How It Works &amp; Local KV-Cache Engine

```mermaid
flowchart LR
    U["⌨️ Your Prompt / .vcl File"] --> R["🧭 5-Layer Anti-Drift Router<br/>O(1) Pre-Compiled Index"]
    R --> KV{"⚡ Local KV Snapshot<br/>~/.cache/vclbot/kv-cache/"}
    KV -->|"Hit (90–96%)"| LLM["🧠 Local llama-server<br/>127.0.0.1:8080 · Qwen3.5-4B"]
    KV -->|"First Run in Domain"| WARM["🔥 Auto-Build &amp; Save<br/>sk_*.bin (&lt;1s thereafter)"] --> LLM
    LLM --> LINT["🛡️ 40+ Fastly Compiler Guards<br/>Scopes · Arity · Heredoc · Security"]
    LINT -->|"Violation?"| FIX["🔁 1-Shot KV Self-Repair"] --> LINT
    LINT -->|"✓ PASS"| OUT["🎨 Highlighted VCL / Diff / Fiddle<br/>OSC-52 Clipboard · Save"]

    style U fill:#1E293B,stroke:#38BDF8,color:#F8FAFC
    style R fill:#1E293B,stroke:#A78BFA,color:#F8FAFC
    style KV fill:#1E293B,stroke:#F59E0B,color:#FDE68A
    style WARM fill:#1E293B,stroke:#F59E0B,color:#CBD5E1
    style LLM fill:#1E293B,stroke:#FF282D,color:#FFFFFF
    style LINT fill:#064E3B,stroke:#10B981,color:#D1FAE5
    style FIX fill:#451A03,stroke:#F59E0B,color:#FDE68A
    style OUT fill:#0C4A6E,stroke:#38BDF8,color:#E0F2FE
```

> [!NOTE]
> **Local LLM KV-Cache (`vclbot kv`) vs. Fastly Compute KV Store**:
> - **VCLbot's Local KV-Cache**: Pre-computed neural attention/recurrent state tensors stored locally in `~/.cache/vclbot/kv-cache/` (`0700`) so `llama-server` restores each Fastly domain in **`<1s`**. Auto-caches on first use — optionally pre-warm the top 5 domains via `vclbot kv warm-hot` (or manage with `vclbot kv status | max 8 | clear`).
> - **Fastly Compute KV Store**: Fastly's global edge key-value store for Wasm Compute services (covered conceptually under **Domain `14`**). They are unrelated.

---

## 🎨 Scope-Aware Syntax Highlighting &amp; 25+ Themes

<img src="./assets/vclbot-themes-preview.svg" alt="VCLbot 25+ Built-in Scope-Aware Fastly VCL Themes Preview" width="100%" />

```bash
vclbot theme                               # Interactive live-preview browser (arrow keys + Enter)
vclbot theme -f sample_edge_service.vcl    # Live-preview all 25 themes on your own .vcl file
vclbot theme tokyo-night                   # Save 'tokyo-night' as persistent default
vclbot view sample_edge_service.vcl        # View any .vcl file with line numbers & scope colors
```

- **100% Pipe &amp; CI Safe**: ANSI codes are never written to `-o FILE`, `vclbot save`, `--raw`, `NO_COLOR=1`, `--no-color`, or non-TTY pipes.
- **Custom Themes**: Drop any JSON palette into `VCLfiles/themes/*.json` to extend the 25 built-in themes (`fastly-dark`, `fastly-light`, `cyberpunk`, `matrix`, `catppuccin-mocha/macchiato/latte`, `tokyo-night`, `kanagawa`, `rose-pine/dawn`, `gruvbox-dark`, `onedark`, `github-dark/light`, `ayu-mirage`, `dracula`, `monokai`, `nord`, `solarized-dark/light`, `everforest-dark`, `synthwave-84`, `high-contrast`, `mono`).

---

## ⚡ Quickstart &amp; Everyday Workflows

> [!TIP]
> **Brief Mode is ON by default** (emits clean, comment-free runnable VCL + a 1–2 sentence summary; pass **`-D` / `--detailed`** anytime you want full multi-section prose). Context window defaults to `32768` on `>=16 GB` Macs/Linux hosts or `16384` + `--no-mmap` on `<=8 GB` hosts (auto-expanding to `32768` for `>40 KB` `.vcl` files).

```bash
# 1. Dashboard, environment health, creator info, KV cache & context (<0.2s):
vclbot                                     # Interactive status & quickstart dashboard
vclbot doctor                              # Check host platform, llama-server, Qwen3.5-4B & KV cache
vclbot about                               # Creator attribution, version & support scope
vclbot kv status                           # Inspect local KV snapshots ('vclbot kv warm-hot' for top 5)
vclbot ctx                                 # Inspect or switch context ('vclbot ctx 16k | 32k | auto')

# 2. Inspect, format, view, lint, simulate & review any .vcl file in VCLfiles/:
vclbot files
vclbot outline sample_edge_service.vcl     # <15ms subroutine, #FASTLY macro, Shielding & call-graph map
vclbot fmt -w sample_edge_service.vcl      # <10ms heredoc-safe 2-space VCL formatter (--check for CI)
vclbot view sample_edge_service.vcl        # Scope-aware syntax-highlighted Fastly VCL viewer
vclbot -l sample_edge_service.vcl          # <20ms offline 40+ rule Fastly compiler & security linter
vclbot simulate sample_edge_service.vcl --url /admin --ip 198.51.100.9 --country DE
vclbot -r sample_edge_service -d           # Review + colorized unified diff against original file!

# 3. Generate Fastly VCL, auto-copy to clipboard (-y, SSH OSC-52 safe!), iterate (-C), or save:
vclbot -y "write an ERL of 20req/per min - block for 5 minutes"
vclbot -x "redirect HTTP to HTTPS on the edge"
vclbot -C "also exempt 203.0.113.0/24 via an ACL and log blocked requests in vcl_log"
vclbot save erl_20rpm.vcl                  # Saves last verified VCL into VCLfiles/ in <10ms
vclbot copy                                # Copies last verified VCL (or 'vclbot copy <file.vcl>')

# 4. Export formats (--format {vcl,fiddle,terraform,json}), Raw Mode (--raw) & Live Fastly Docs:
vclbot --raw "redirect HTTP to HTTPS on the edge" > VCLfiles/https_redirect.vcl
vclbot --fiddle -y "ban users outside the UK while allowing 203.0.113.0/24 via ACL"
vclbot --format terraform "sign private S3 origin requests with SigV4"
vclbot docs "try_select_shield"            # Opt-in live Fastly Markdown docs search (--open-md 1)

# 5. Learn / Explain & Direct Niche Q&A (zero unsolicited VCL; add -D for a 4-section guide):
vclbot "teach me how NGWAF works"
vclbot "can vcl_deliver call error 403?"
vclbot "does Fastly VCL have a std.md5 function?"
vclbot -D -e "how does Fastly Fanout chain behind a VCL service?"

# 6. Switch local GGUF models live, enable shell completion, or install systemd service (Linux/Pi 5):
vclbot models && vclbot switch 4b
eval "$(vclbot completion zsh)"            # Or 'bash'
vclbot service install                     # Linux/Pi 5: auto-start llama-server (LimitMEMLOCK=infinity)
```

### 📁 Workspace (`VCLfiles/`) &amp; Standing Instructions

Place your `.vcl` files inside **[`VCLfiles/`](./VCLfiles/README.md)** (`./VCLfiles/` or `~/.local/share/vclbot/VCLfiles/`):
- **Safe Across Upgrades**: `vclbot upgrade` and `install.sh` never overwrite files inside `VCLfiles/`.
- **Standing Preferences ([`VCLfiles/custom_instructions.md`](./VCLfiles/custom_instructions.md))**: Uncomment short bullets (canonical domain, backends, Origin Shielding, licensed entitlements). Commented `#` lines cost **0 tokens**, active bullets never invalidate KV snapshots, and `--instructions FILE` / `--no-instructions` override per run.

---

## 📦 Deep-Dive Reference &amp; FAQ

<details>
<summary><strong>🗺️ Complete 14-Domain Fastly Edge Cloud Coverage (32 Guides · 292 Verified Patterns)</strong></summary>

<br />

| Domain | Fastly Topics &amp; Products Covered |
| :---: | :--- |
| **`01`** | **Redirects, Rewrites &amp; Synthetics** — Edge `301`/`308` HTTPS &amp; vanity redirects, `Host` validation, `{tag"..."tag}` heredocs, `synthetic.base64` |
| **`02`** | **Caching, Stale Resilience &amp; Purging** — `beresp.ttl`, `stale_while_revalidate`, `stale_if_error`, `Surrogate-Key` soft purge, `beresp.{pci,hipaa}` |
| **`03`** | **Cache Keys, `Vary` &amp; Normalization** — `querystring.*`, `accept.*_lookup`, `setcookie.*`, `url.normalize`, Device Detection (`client.platform.*`) |
| **`04`** | **Origins, Directors &amp; Cloud Storage** — Weighted/hash/fallback `director`s, `fastly.try_select_shield`, `bereq.awsv4_sign_with_keys` (S3/GCS/Object Storage), Dynamic Snippets |
| **`05`** | **Clustering, Shielding, Streaming &amp; ESI** — Delivery vs. Fetch nodes, Origin/Media Shielding, Request Collapsing, `do_stream`, Segmented Caching, `esi;` + `X-Compress-Hint` |
| **`06`** | **Next-Gen WAF (NGWAF) &amp; API Security** — SmartParse, `50/350/1800` Selective Mitigation, NLX, Deception, `X-SigSci-*` interlocks, OpenAPI 3.0 API Discovery &amp; Enforcement |
| **`07`** | **Edge Rate Limiting (ERL) &amp; Waiting Rooms** — Sub-1-RPS `ratecounter_increment` + `penaltybox`, `check_rate` math, stateless HMAC Waiting Rooms, `resp.tarpit` |
| **`08`** | **Bot Management, TLS/JA4 &amp; Network Protect** — ContentGuard (`fastly.bot.*`), `402` AI crawler monetization, JA3/JA4, IP `acl` + GeoIP, L3/L4 BGP `AS394192` DDoS |
| **`09`** | **Client-Side Protection (ACD), PoW &amp; CSP** — Headless `_fs_cd_cp_*` / Proof-of-Work challenges, PCI DSS 4.0.1 payment script integrity, CSP nonces &amp; beacons |
| **`10`** | **Edge Auth, mTLS, JWT, AES-GCM &amp; TLS/DNS** — mTLS (`tls.client.certificate.*`), `RS256`/`ES256` JWTs, `crypto.{encrypt,decrypt}_base64`, Signed URLs, Fastly DNS &amp; Certainly CA |
| **`11`** | **Media (IO), Fanout, HTTP/3 &amp; Logging** — Image Optimizer, Compute Fanout (`Grip-*`), WebSockets, gRPC, `0-RTT`, `early_hints`, `h3.alt_svc()`, W3C `traceparent` &amp; SIEM `vcl_log` |
| **`12`** | **Unified Defense-in-Depth Pipelines** — Full multi-subroutine production blueprints ordering mTLS/ACLs &rarr; ERL &rarr; Bot/WAF &rarr; Shielding &rarr; Stale &rarr; Logging |
| **`13`** | **Edge AI Gateway (ARC, Semantic Cache &amp; AIFW)** — Managed `arc.fastly.app` Virtual Keys, Bedrock SigV4 / Vertex WIF, `ai.fastly.app` Semantic Caching, `llms.txt` &amp; RSL |
| **`14`** | **Fastly Compute (Wasm), Stores &amp; Observability** — VCL vs. Compute boundaries, `KV`/`Config`/`Secret` Stores, `fastly.is_staging`, `workspace.bytes_free`, Origin/Domain Inspector |

</details>

<details>
<summary><strong>🏗️ How Fastly Platform Knowledge Shapes Safer VCL (8 Architecture Guards)</strong></summary>

<br />

| Fastly Mechanism | Common Pitfall Without Platform Context | How VCLbot Generates Safer Fastly VCL |
| :--- | :--- | :--- |
| **Intra-POP Clustering** | Setting `req.http.X-Tag` in `vcl_fetch` is lost in `vcl_deliver` because Fetch Nodes operate on a copy of `req`. | Passes internal state via `beresp.http.X-Internal-*` &rarr; reads `resp.http.*` in `vcl_deliver` &rarr; `unset`. |
| **Origin Shielding &amp; Directors** | Running IP `acl`s/ERL unguarded blocks Edge POP IPs; assigning a custom `director` in `vcl_recv` disables Shielding! | Wraps outer-edge checks in `if (fastly.ff.visits_this_service == 0)`, uses `fastly.try_select_shield(...)` with directors, and signs origins under `if (!req.backend.is_shield)`. |
| **Next-Gen WAF (NGWAF)** | Leaving `X-SigSci-*` headers unstripped allows signal spoofing; stacking Legacy Edge WAF adds PCRE latency. | Strips `X-SigSci-*` on outer ingress, tags `tls.client.ja4` telemetry cleanly, and respects Selective Mitigation. |
| **Edge Rate Limiting (ERL)** | Passing `window=60, limit=20` to `ratelimit.check_rate` enforces **20 RPS = 1,200 req/min** instead of 20 req/min. | Uses `penaltybox.has` + `ratelimit.ratecounter_increment(..., 1) > 20`, stateless HMAC waiting rooms, or `resp.tarpit(s, bytes)`. |
| **Private Cloud Origins &amp; Crypto** | Hand-rolling fragile HMAC chains for S3/Object Storage or assuming VCL lacks AES/RSA/ECDSA crypto. | Uses 1-call `bereq.awsv4_sign_with_keys` / `digest.awsv4_hmac`, `crypto.encrypt_base64`/`decrypt_base64` (`AES-GCM`), `digest.rsa_verify`, `digest.ecdsa_verify`, &amp; `digest.secure_is_equal`. |
| **Compression, ESI &amp; Fanout** | Enabling `beresp.gzip = true` alongside `esi;` / `beresp.do_esi = true` corrupts output; leaving `Grip-*` unstripped allows spoofing. | Pairs `resp.http.X-Compress-Hint = "on"` in `vcl_deliver` with uncompressed `esi;`, emits `early_hints` + `h3.alt_svc()`, and strips inbound `Grip-*` headers. |
| **AI Platform (ARC &amp; Semantic Cache)** | Including raw `Authorization` in `x-semantic-cache-key` leaks completions across tenants; misconfiguring `arc.fastly.app`. | Hashes `model + digest.hash_sha256(Authorization)`, routes OpenAI/Anthropic shapes to `arc.fastly.app` or signs Bedrock via `awsv4_sign_with_keys`, and streams SSE via `beresp.do_stream = true`. |
| **Compute (Wasm) &amp; Observability** | Guessing VCL functions for `KV Store`/`Ed25519` or trusting Fastly IP ranges on Service Chaining. | Explains Compute (`KV`/`Config`/`Secret` Stores, `HTMLRewritingStream`) accurately, chains services with `±2s` HMAC headers (`visits_this_pop`), and emits W3C `traceparent` + OTel JSON in `vcl_log`. |

</details>

<details>
<summary><strong>⌨️ Complete CLI Subcommands (22) &amp; Short-Flag Mnemonic Decoder (15)</strong></summary>

<br />

#### Subcommands

| Subcommand | Description |
| :--- | :--- |
| `vclbot setup` | Interactive / flag-driven local LLM &amp; `Qwen3.5-4B-Q4_K_M.gguf` installer (`--local` for macOS/Linux, `--rpi5` for Raspberry Pi 5, `--dry-run`, `--list-models`). |
| `vclbot upgrade` | Downloads and SHA-256 verifies the latest release (or `--pack-only` `~366 KiB` corpus update) from GitHub Releases. |
| `vclbot check-update` *(or `update`)* | Checks whether a newer SemVer release is available on GitHub Releases (plus non-blocking 24h TTY cache). |
| `vclbot about` *(or `author`)* | Displays creator attribution (**Huy B.**, Cyber Security Developer / Engineer), version, capabilities, and support scope. |
| `vclbot files` *(or `ls`)* | Lists `.vcl` files in `VCLfiles/` with line counts, block counts, `custom_instructions.md` status, and `<20ms` lint status. |
| `vclbot outline <file.vcl>` | `<15ms` offline structural &amp; call-graph inspector (`acl`/`table`/`backend`/`director`, `#FASTLY` macros, hook exits, Shielding guards &amp; custom `sub` call graph). |
| `vclbot fmt <file.vcl> [-w] [--check]` | `<10ms` deterministic 2-space Fastly VCL formatter preserving `{"..."}` and `{tag"..."tag}` heredocs byte-for-byte. |
| `vclbot view <file.vcl>` | Renders any `.vcl` file with line numbers and scope-aware Fastly VCL syntax highlighting. |
| `vclbot diff <old.vcl> [new.vcl]` | Displays a colorized unified diff between two `.vcl` files (defaults `new.vcl` to last generated VCL). |
| `vclbot copy [file.vcl]` | Copies last generated VCL (or `<file.vcl>`) to clipboard via SSH/`tmux`-safe **OSC-52** + native `pbcopy`/`wl-copy`/`xclip`/`xsel`. |
| `vclbot save [name.vcl]` | Saves the most recently generated, lint-verified VCL into `VCLfiles/<name.vcl>` in `<10ms`. |
| `vclbot kv [action]` | Manages local KV-cache snapshots: `status`, `warm-hot` *(top 5)*, `warm-all` *(all 14)*, `prune`, `clear`, or `max <N>`. |
| `vclbot docs <query> [--open-md [N]]` | Opt-in search &amp; Markdown viewer querying Fastly's official `api.fastly.com/public-search/docs` + `.md` pages. |
| `vclbot simulate <file.vcl> [opts]` | Offline `<15ms` Fastly VCL request trace simulator (`--url`, `--method`, `--host`, `--ip`, `--country`, `--header`, `--shield-hop`, `--bot`, `--staging`, `--hit`). |
| `vclbot validate-fastly <file.vcl>` | Opt-in live Fastly compiler validation via `FASTLY_API_TOKEN` + `FASTLY_SERVICE_ID` (clones scratch draft, validates, deletes draft). |
| `vclbot theme [cmd\|name]` | Interactive live-preview picker across **25+ themes**, or `list`, `gallery [cat]`, `preview <name>`, `<name>`. |
| `vclbot ctx [status\|16k\|32k\|auto]` | Views or switches default context window (`32768` on `>=16 GB` hosts, `16384` auto on `<=8 GB` hosts; `>40 KB` files auto-expand to `32768`). |
| `vclbot doctor` / `vclbot status` | `<0.2s` environment diagnostic (`doctor`) and live `llama-server` PID, RAM/GPU, CPU `°C`, and KV snapshot readiness (`status`). |
| `vclbot models` / `switch <spec>` | Lists installed `.gguf` models (`models`) or hot-swaps &amp; saves active local model (`0.8b`, `1.5b`, `3b`, `4b`, `7b`, `9b` *[experimental]*, `qwen3.5`). |
| `vclbot start \| stop \| restart` | Starts, stops, or restarts the managed local `llama-server` daemon on `127.0.0.1:8080`. |
| `vclbot service <action>` | Linux/Pi 5 `systemd --user` daemon manager (`install`, `status`, `logs`, `uninstall`, `print`) with `LimitMEMLOCK=infinity`. |
| `vclbot completion [bash\|zsh]` | Prints `bash` or `zsh` tab-completion script for subcommands, flags, themes, models, and `VCLfiles/*.vcl`. |

#### Short-Flag Mnemonic Decoder (All 15 Single-Letter Flags)

| Short Flag | Long Flag(s) | Mnemonic &amp; Behavior |
| :---: | :--- | :--- |
| **`-r FILE`** | `--review FILE` | **`r` = review**: Auto-finds `FILE` in `VCLfiles/`, runs `<10ms` static pre-check, and outputs prioritized findings + runnable VCL upgrades. |
| **`-l [FILE]`** | `--lint [FILE]` | **`l` = lint**: Offline `<20ms` static Fastly VCL compiler, subroutine-scope, symbol, `acl`, heredoc, and secret check (`0` LLM calls). |
| **`-C`** | `--continue` | **`C` = Continue**: Appends a follow-up prompt directly onto the warm KV slot from your last turn (`<2s` TTFT). |
| **`-d`** | `--diff` | **`d` = diff**: Appends a colorized unified diff comparing your input `.vcl` (`-r` / `-f`) against the suggested VCL. |
| **`-b`** / **`-c`** | `--brief` / `--concise` | **`b` = brief, `c` = concise** *(ON by default)*: Comment-free runnable VCL + 1–2 sentence summary, or 4–6 bullets in explain mode. |
| **`-D`** | `--detailed` (`--full`) | **`D` = Detailed**: Opts into full multi-section prose (`## Proposed Fastly VCL` + `## Validation Plan` + `## Summary`, or `<=400`-word guide). |
| **`-e`** | `--explain` | **`e` = explain**: Forces conceptual `LEARN / EXPLAIN` mode (zero fenced ```` ```vcl ```` blocks). |
| **`-f FILE`** | `--file FILE` | **`f` = file**: Attaches an existing `.vcl` file to merge into, refactor, debug, or `--audit` (auto-slices files `>350` lines). |
| **`-M SPEC`** | `--model-size SPEC` (`--size`) | **`M` = Model-size**: Selects/hot-switches local GGUF (`0.8b`, `1.5b`, `3b`, `4b`, `7b`, `9b`, `qwen3.5`). |
| **`-o FILE`** | `--output FILE` | **`o` = output**: Writes formatted VCL/Terraform/JSON cleanly to `FILE` **only** when static linting passes. |
| **`-t`** | `--think-brief` | **`t` = think-brief**: Enables minimal `<think>` reasoning capped at **192 tokens** before streaming output. |
| **`-v`** | `--verbose` | **`v` = verbose**: Shows routing/token diagnostics on `stderr` and live reasoning tokens. |
| **`-V`** | `--version` | **`V` = Version**: Instant `<40ms` version and active model/context profile printout. |
| **`-x`** | `--no-example` | **`x` = eXclude example**: Attaches `0` reference examples for minimal prefill latency. |
| **`-y`** | `--copy` | **`y` = yank / copy**: Automatically copies verified generated VCL to clipboard (SSH/`tmux` OSC-52 + native clipboard). |

*(See **[Wiki 01 — CLI Reference &amp; Parameters](./wiki/01-CLI-Reference-and-Parameters.md)** for all long options, `VCLBOT_*` environment variables, and exit codes `0`–`3`.)*

</details>

<details>
<summary><strong>❓ Frequently Asked Questions (FAQ)</strong></summary>

<br />

- **Do I need a Raspberry Pi to use VCLbot?**
  **No.** VCLbot runs natively and locally on **macOS (Apple Silicon)** and **Linux (x86_64 / ARM64)** laptops &amp; desktops (`vclbot setup --local`). Raspberry Pi 5 (`vclbot setup --rpi5`) is completely optional.
- **Which AI model does VCLbot use, and does any data leave my machine?**
  VCLbot defaults to **`Qwen3.5-4B-Q4_K_M.gguf`** (`2.6 GiB`, SHA-256 verified, stored locally in `~/.local/share/vclbot/models/`). All inference runs strictly on loopback (`127.0.0.1:8080`) via your local `llama-server` — **zero cloud LLM calls**, zero API keys, and zero VCL source leaves your machine.
- **Does VCLbot work completely offline?**
  **Yes.** After running `install.sh` and `vclbot setup`, every core feature (VCL generation, Fastly Q&amp;A, `-r` reviews, `-l` linting, `outline`, `fmt`, `simulate`) works 100% offline.
- **Why was my first prompt in a domain slower than follow-up prompts?**
  The first prompt in a Fastly domain builds and caches a local KV snapshot (`sk_*.bin`) in `~/.cache/vclbot/kv-cache/` (`0700`). Every subsequent query in that domain restores in **`<1s`**. Run `vclbot kv warm-hot` once to pre-warm the top 5 everyday domains.
- **Should I test generated VCL before deploying to Fastly production?**
  **Always.** VCLbot runs 40+ static Fastly compiler &amp; security checks (`SYNTAX-CHECKED`), but always validate generated VCL in **Fastly Fiddle** (`vclbot --fiddle -y "..."`) or **Fastly Staging** before production activation.

*(See **[Wiki 07 — Installation &amp; FAQ](./wiki/07-Installation-and-FAQ.md)** for the full FAQ, Windows WSL 2 guide, and troubleshooting.)*

</details>

---

## 🔄 Upgrading &amp; Uninstalling

```bash
# Upgrade to the latest release (automatic SHA-256 check; preserves VCLfiles/ & models):
vclbot upgrade

# Fast ~366 KiB knowledge/pattern-only upgrade (when no binary changed):
vclbot upgrade --pack-only

# Clean uninstall:
vclbot stop 2>/dev/null || true
vclbot service uninstall 2>/dev/null || true
rm -f ~/.local/bin/vclbot
rm -rf ~/.local/share/vclbot ~/.cache/vclbot ~/.local/state/vclbot
```

---

## 📚 Engineering Wiki &amp; License

| Guide | What You'll Find Inside |
| :--- | :--- |
| 🏠 **[Wiki Home](./wiki/Home.md)** | Architecture overview &amp; master map across all 14 Fastly domains (`32` guides / `292` verified patterns) |
| ⌨️ **[01 — CLI Reference &amp; Parameters](./wiki/01-CLI-Reference-and-Parameters.md)** | Every subcommand, short/long flag, `VCLBOT_*` env var &amp; exit codes `0`–`3` |
| 🧠 **[02 — Architecture &amp; KV-Cache Engine](./wiki/02-Architecture-and-KV-Cache-Engine.md)** | O(1) router, `Qwen3.5` hybrid DeltaNet KV snapshots, auto-caching &amp; 1-shot lint auto-repair |
| 🛡️ **[03 — Fastly Mental Model for Better VCL](./wiki/03-Fastly-Mental-Model-for-Better-VCL.md)** | Varnish 2.1.5 FSM, POP Clustering, Shielding, NGWAF, ERL/Waiting Rooms, SigV4, Fanout &amp; AI Gateway |
| 🍓 **[05 — Performance &amp; Raspberry Pi 5 Tuning](./wiki/05-Performance-and-Raspberry-Pi-5-Tuning.md)** | Optional Pi 5 `2.49 GiB` RAM savings (`--no-mmap` + 3 ckpts), KleidiAI/LTO `llama.cpp`, `vclbot service` &amp; OS tuning |
| 🧪 **[06 — Testing, Validation &amp; Troubleshooting](./wiki/06-Testing-Validation-and-Troubleshooting.md)** | Deep subroutine-scope linter, `outline`/`fmt`/`simulate`, `validate-fastly`, Fiddle workflow &amp; troubleshooting |
| 🚀 **[07 — Installation Guide &amp; Comprehensive FAQ](./wiki/07-Installation-and-FAQ.md)** | macOS Apple Silicon, Linux distros, WSL 2, optional Pi 5 Like-for-Like, `Qwen3.5-4B` catalog &amp; full FAQ |

<br />

<div align="center">

**[⚖️ LICENSE](./LICENSE)** &nbsp;·&nbsp; **[🔐 SECURITY.md](./SECURITY.md)** &nbsp;·&nbsp; **[📁 VCLfiles/](./VCLfiles/README.md)**

<sub>Free for personal and internal professional Fastly engineering use · Built by <strong>Huy B.</strong> · Independent Fastly VCL Engineering Assistant</sub>

</div>
