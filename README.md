<div align="center">

<img src="./assets/vclbot-hero.svg" alt="VCLbot — Local Fastly VCL &amp; Edge Security Engineering Assistant" width="100%" />

<br />

[![Release](https://img.shields.io/badge/version-v1.8.5-FF282D?style=for-the-badge&logo=github&logoColor=white)](https://github.com/duchuyb/vclbot/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/duchuyb/vclbot/total?style=for-the-badge&logo=github&logoColor=white&color=0EA5E9)](https://github.com/duchuyb/vclbot/releases)
[![Changelog](https://img.shields.io/badge/Changelog-v1.8.5-38BDF8?style=for-the-badge&logo=readthedocs&logoColor=white)](./CHANGELOG.md)
[![Platforms](https://img.shields.io/badge/macOS_Apple_Silicon_%7C_Linux_%7C_Pi_5-0F172A?style=for-the-badge&logo=apple&logoColor=white)](./wiki/07-Installation-and-FAQ.md)
[![Privacy](https://img.shields.io/badge/100%25_Local_%7C_Zero_Cloud_API-10B981?style=for-the-badge&logo=shield&logoColor=white)](./SECURITY.md)

<p>
  <strong>Deterministic, 100% local Fastly Edge Cloud, VCL &amp; Edge Security engineering assistant (<code>VCLbot (v1.8.5)</code>).</strong><br />
  Runs natively on <strong>macOS (Apple Silicon)</strong> and <strong>Linux (x86_64 / ARM64)</strong> via local <code>llama.cpp</code> — with an optional <strong>Raspberry Pi 5 (8 GB)</strong> appliance profile.
</p>

<p>
  <a href="#installation">Install</a> &nbsp;·&nbsp;
  <a href="#core-cli-flags--workflows">Core CLI</a> &nbsp;·&nbsp;
  <a href="#interactive-shell--configuration">Shell &amp; Config</a> &nbsp;·&nbsp;
  <a href="#architecture--local-kv-cache">Architecture</a> &nbsp;·&nbsp;
  <a href="#fastly-domain-coverage">15 Domains</a> &nbsp;·&nbsp;
  <a href="#reporting-bugs--feedback">Bug Reports</a> &nbsp;·&nbsp;
  <a href="#engineering-wiki">Wiki</a>
</p>

<br />

<img src="./assets/vclbot-terminal-demo.svg" alt="VCLbot Terminal Output with Scope-Aware Fastly VCL Highlighting" width="100%" />

</div>

---

> [!IMPORTANT]
> **Local Execution &amp; Authorship**: Every inference request runs strictly on loopback (`127.0.0.1:8080`) against your local `llama-server` and SHA-256 verified Qwen weights (`Qwen3.5-4B-Q4_K_M.gguf` default). **Zero cloud API keys, zero telemetry, and zero `.vcl` source code leaves your machine.** Created and maintained solely by **Huy B.**, Cyber Security Developer / Engineer (`vclbot about`). *Independent engineering tool — not an official Fastly product or Fastly Support channel.*

## Why VCLbot

General-purpose LLMs frequently emit Varnish 4–7 syntax (`vcl 4.0;`, `import std;`, `vcl_synth`) that fails to compile on Fastly's Varnish 2.1.5 engine, violate per-subroutine variable scopes (`bereq.*`, `beresp.*`, `obj.*`, `resp.*`), miscalculate sub-10-RPS `ratelimit.check_rate` windows (`window=60, limit=20` = `1,200 req/min`), or break Origin Shielding and Intra-POP Clustering.

VCLbot pairs **37 Fastly architecture, product, and incident-troubleshooting guides**, **15 domain routers**, and **299 static-verified VCL patterns** with **40+ deterministic compiler/security lint checks** and **1-shot KV-cached auto-repair**.

---

## Installation

Install on **macOS (Apple Silicon M1–M4)**, **Linux (`x86_64` / `ARM64`)**, or **Windows WSL 2 (Ubuntu)**:

```bash
# 1. Install the SHA-256 verified CLI (~/.local/bin/vclbot):
curl -fsSL https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash

# 2. Install local llama-server + Qwen3.5-4B-Q4_K_M.gguf (2.6 GiB):
vclbot setup
```

| Hardware Profile | Command | Runtime &amp; Memory Tuning | Typical Decode Speed |
| :--- | :--- | :--- | :--- |
| **macOS Apple Silicon** *(Default)* | `vclbot setup --local` | Metal GPU (`-ngl 99 -fa on`), P-core threads, `64k`–`128k` ctx, `q8_0/q8_0` KV | **`45–95 tok/s`** (`<1.5s` TTFT) |
| **Linux Desktop / Server** *(Default)* | `vclbot setup --local` | Prebuilt `llama.cpp` binary, auto CPU threads, `32k` ctx (`16k` on `<=8 GB`) | **`8–22 tok/s`** (`~3–8s` TTFT) |
| **Raspberry Pi 5 (8 GB)** *(Optional)* | `vclbot setup --rpi5` | Native KleidiAI + LTO build, `--no-mmap`, `3` checkpoints (`3.64 GiB` RSS) | **`6–9.6 tok/s`** VCL burst |

**Available Local Models (`vclbot setup --list-models` / `vclbot switch <alias>`)**:
- **`4b`** *(Default)*: `Qwen3.5-4B-Q4_K_M.gguf` (`2.6 GiB`, SHA-256 `00fe7986ff5f6b463e62455821146049db6f9313603938a70800d1fb69ef11a4`)
- **`4b-q8`** *(High-Precision 8-bit, `>=16 GB` RAM)*: `Qwen3.5-4B-Q8_0.gguf` (`~4.2 GiB`, near-FP16 quantized fidelity)
- **`9b`** *(`[EXPERIMENTAL]`, `>=16 GB` RAM)*: `Qwen3.5-9B-Q4_K_M.gguf` (`5.29 GiB`, SHA-256 `03b74727a860a56338e042c4420bb3f04b2fec5734175f4cb9fa853daf52b7e8`)
- Lighter coder models (`3b`, `1.5b`, `0.8b`) and `7b` are also supported with isolated per-model KV caches.

*(Corporate VPN / DNS fallback and offline archive instructions: **[Wiki 07 — Installation &amp; FAQ](./wiki/07-Installation-and-FAQ.md)**.)*

---

## Core CLI Flags &amp; Workflows

Run `vclbot --help` for the 10 everyday flags, or `vclbot --help-all` for all advanced options and environment variables.

| Core Flag | Long Flag | Behavior |
| :---: | :--- | :--- |
| **`-v`** | `--verbose` *(alias: `-D`, `--detailed`)* | **Comprehensive Verbose Mode**: Full multi-section production VCL, architectural rationale, Fastly platform limits, edge caveats, and validation steps (`-b` / `-c` Brief Mode is the fast default). |
| **`-b`** / **`-c`** | `--brief` / `--concise` | **Brief Mode (Default)**: Comment-free runnable VCL + 1–2 sentence summary (or concise bullets for Q&amp;A). |
| **`-r FILE`** | `--review FILE` | Review `.vcl` file in `VCLfiles/` (`<10ms` static pre-check + prioritized upgrades). |
| **`-l [FILE]`** | `--lint [FILE]` | Offline `<20ms` 40+ rule Fastly VCL compiler, subroutine-scope &amp; secret linter (`0` LLM calls). |
| **`-f FILE`** | `--file FILE` | Attach an existing `.vcl` file to refactor, debug, or `--audit` (auto-slices files `>350` lines). |
| **`-C`** | `--continue` | Append a follow-up prompt onto the warm KV slot from your previous turn (`<2s` TTFT). |
| **`-e`** | `--explain` | Force conceptual `LEARN / EXPLAIN` mode (guarantees zero fenced VCL code blocks). |
| **`-d`** | `--diff` | Append a colorized unified diff against your input `.vcl` file. |
| **`-y`** | `--copy` | Copy verified VCL to clipboard automatically (SSH/`tmux` **OSC-52** + `pbcopy`/`wl-copy`/`xclip`). |
| **`-o FILE`** | `--output FILE` | Write verified VCL/Terraform/JSON to `FILE` only when static linting passes with zero errors. |

```bash
# Generate VCL (concise default vs. comprehensive verbose -v):
vclbot -y "write an ERL of 20req/per min - block for 5 minutes"
vclbot -v "configure Fastly Object Storage eu-central SigV4 signing with Origin Shielding"
vclbot -C "also strip x-amz-* headers in vcl_fetch and serve stale on 5xx"
vclbot save object_storage_shield.vcl

# Troubleshoot live Fastly production symptoms (Domain 15 incident runbooks):
vclbot -v "getting 503 Unknown wasm backend error after enabling NGWAF"
vclbot "why am I seeing Error 54113 loop detected between two Fastly services?"

# Offline (<20ms) inspection, formatting, linting & simulation on VCLfiles/:
vclbot files
vclbot outline sample_edge_service.vcl
vclbot fmt -w sample_edge_service.vcl
vclbot view sample_edge_service.vcl
vclbot -l sample_edge_service.vcl
vclbot simulate sample_edge_service.vcl --url /admin --ip 198.51.100.9 --country DE
vclbot -r sample_edge_service -d

# Export to Fastly Fiddle panes, Terraform HCL, or raw pipeable VCL:
vclbot --fiddle -y "ban users outside the UK while allowing 203.0.113.0/24 via ACL"
vclbot --format terraform "sign private S3 origin requests with SigV4"
vclbot --raw "redirect HTTP to HTTPS on the edge" > VCLfiles/https_redirect.vcl
vclbot docs "try_select_shield"
```

---

## Interactive Shell &amp; Configuration

### Multi-Turn Interactive REPL (`vclbot shell` / `vclbot -i`)
Keep `llama-server` KV state warm across an entire engineering session without retyping `vclbot -C`:

```bash
vclbot shell
# Inside REPL: /mode verbose | /review sample_edge_service.vcl | /lint sample_edge_service.vcl
#              /sim sample_edge_service.vcl --url /api | /troubleshoot <symptom> | /copy | /save <name> | /help
```

### Persistent Preferences (`vclbot config`) &amp; Workspace (`VCLfiles/`)
- **Persistent CLI Config**:
  ```bash
  vclbot config show
  vclbot config mode verbose          # Make -v comprehensive verbose output your standing default (or 'brief')
  vclbot config ctx 64k               # Set default context ('auto', '16k', '32k', '64k', '128k')
  vclbot config model 4b-q8           # Persist default local GGUF model
  vclbot config theme tokyo-night     # Or run 'vclbot theme' for the interactive 25-theme live previewer
  ```
- **Standing Service Context ([`VCLfiles/custom_instructions.md`](./VCLfiles/custom_instructions.md))**: Uncomment bullets for your canonical `Host`, backend names, Origin Shielding topology, or entitlements. Commented `#` lines cost `0` tokens, active bullets append after the KV snapshot boundary (never invalidating `sk_*.bin`), and `VCLfiles/` is never overwritten by `vclbot upgrade`.
- **Background Daemon (`vclbot service`)**: Run `vclbot service install` to register a persistent user daemon (`launchd` LaunchAgent on macOS; `systemd --user` with `LimitMEMLOCK=infinity` on Linux/Pi 5), or manage manually via `vclbot start | restart | stop | status | doctor`.

<img src="./assets/vclbot-themes-preview.svg" alt="VCLbot 25+ Scope-Aware Fastly VCL Themes" width="100%" />

---

## Architecture &amp; Local KV-Cache

```mermaid
flowchart LR
    U["Prompt / .vcl File"] --> G["Guardrails &amp; O(1) Router<br/>15 Domains · 299 Patterns"]
    G --> KV{"Local KV Snapshot<br/>~/.cache/vclbot/kv-cache/"}
    KV -->|"Hit (&lt;1s)"| LLM["Local llama-server<br/>127.0.0.1:8080"]
    KV -->|"Cold Domain"| WARM["Auto-Build sk_*.bin"] --> LLM
    LLM --> LINT["40+ Fastly Compiler Guards<br/>+ 1-Shot KV Auto-Repair"]
    LINT --> OUT["Semantic VCL &amp; Prose Stream<br/>Diff · Fiddle · OSC-52 Copy"]
```

- **Dual-Tier Verbose KV Architecture**: Compact domain specifications stay pre-warmed inside `~/.cache/vclbot/kv-cache/sk_*.bin` (`0700`), while `-v` / `--verbose` deep-dive reference tables attach dynamically after the prefix split—preserving **`<1s` KV cache hits** in both Brief and Verbose modes (`vclbot kv status | warm-hot | warm-all | max <N> | clear`).
- **Disambiguation**: `vclbot kv` manages local `llama.cpp` attention/DeltaNet state tensors on your machine; it is unrelated to **Fastly Compute KV Store** (covered in Domain `14`).

---

## Fastly Domain Coverage (`15` Domains · `37` Guides · `299` Patterns)

| Domain | Scope |
| :---: | :--- |
| **`01`** | **Redirects, Rewrites &amp; Synthetics** — `301`/`308` redirects, `Host` normalization, `{tag"..."tag}` heredocs, `synthetic.base64` |
| **`02`** | **Caching, Stale Resilience &amp; Purging** — `beresp.ttl`, `stale_while_revalidate`, `stale_if_error`, `Surrogate-Key` soft purge, `pci`/`hipaa` |
| **`03`** | **Cache Keys, `Vary` &amp; Normalization** — `querystring.*`, `accept.*_lookup`, `setcookie.*`, `url.normalize`, Device Detection |
| **`04`** | **Origins, Directors &amp; Object Storage** — Directors + `fastly.try_select_shield`, `bereq.awsv4_sign_with_keys` (`9` Object Storage regions, S3, GCS) |
| **`05`** | **Clustering, Shielding, Streaming &amp; ESI** — Delivery vs. Fetch nodes, Origin/Media Shielding, Request Collapsing, `do_stream`, Segmented Caching, `esi;` |
| **`06`** | **Next-Gen WAF (NGWAF) &amp; API Security** — SmartParse, Selective Mitigation, NLX, `waf.inspection.*`, `X-SigSci-*`, OpenAPI 3.0 Enforcement |
| **`07`** | **Edge Rate Limiting (ERL) &amp; Waiting Rooms** — Sub-10-RPS `ratecounter_increment` + `penaltybox`, `check_rate`, HMAC Waiting Rooms, `resp.tarpit` |
| **`08`** | **Bot Management, JA4 &amp; Network Protect** — ContentGuard (`fastly.bot.*`), `402` AI crawler gating, JA3/JA4, IP `acl` + GeoIP, BGP `AS394192` |
| **`09`** | **Client-Side Protection, PoW &amp; CSP** — `_fs_ch_cp_*` / PoW challenges, PCI DSS 4.0.1 script integrity, post-cache CSP nonces &amp; soft-purge rules |
| **`10`** | **Edge Auth, mTLS, JWT, AES-GCM &amp; TLS/DNS** — mTLS, `RS256`/`ES256` JWTs, `crypto.{encrypt,decrypt}_base64`, Certainly TLS, Fastly DNS (`AXFR` + `TSIG`) |
| **`11`** | **Image Optimizer, Video OTFP, Fanout &amp; Logging** — IO (`50 MB`/`4,096px` AVIF/`c2pa` v2.4), OTFP, Compute Fanout (`Grip-*`), `h3.alt_svc()`, OTel `vcl_log` |
| **`12`** | **Unified Production Pipelines** — Multi-subroutine defense-in-depth blueprints ordering mTLS/ACLs &rarr; ERL &rarr; Bot/WAF &rarr; Shielding &rarr; Stale &rarr; Logging |
| **`13`** | **Edge AI Gateway (ARC, Semantic Cache &amp; AIFW)** — Managed `arc.fastly.app` Virtual Keys, Bedrock/Vertex, `ai.fastly.app` tenant-hashed Semantic Cache, `llms.txt` |
| **`14`** | **Fastly Compute (Wasm), Stores &amp; Observability** — `50 ms` vCPU / `128 MB` Wasm limits, `KV`/`Config`/`Secret` Stores, Precision Path, `fastly.is_staging` |
| **`15`** | **Troubleshooting &amp; Incident Diagnostics** — `503 Unknown wasm backend`, `503` reason matrix, `Error 54113`, `421` mTLS, `Fastly-Cookie-Overflow`, `HIT-PASS` |

---

## Reporting Bugs &amp; Feedback

To report a bug, VCL lint false positive, or corpus drift, open an issue at **[github.com/duchuyb/vclbot/issues](https://github.com/duchuyb/vclbot/issues)** (or run `vclbot "how do I report a bug?"` to print the template locally). Every bug report requires four fields:
1. **Goal** — Exact command/prompt run and what you expected VCLbot to produce.
2. **Issue** — Actual output, compiler error, or inaccurate behavior observed.
3. **Logs** — Relevant `stderr` output, `vclbot -l` messages, or `vclbot service logs` excerpt (redact proprietary domains/secrets).
4. **Environment** — Output of `vclbot -V` and `vclbot doctor` (OS, CPU/RAM, active `.gguf` model).

If VCLbot ever drifts off-topic or flags an unverified edge case, reach out to **Huy B.** via Slack or **[GitHub Issues](https://github.com/duchuyb/vclbot/issues)**. For security vulnerabilities, use **[Private Security Advisories](./SECURITY.md)**.

---

## Upgrading &amp; Engineering Wiki

```bash
vclbot check-update          # Check latest SemVer release
vclbot upgrade               # Full SHA-256 verified binary + corpus upgrade (preserves VCLfiles/ & models)
vclbot upgrade --pack-only   # Fast corpus-only update when no binary changed
```

| Documentation | Contents |
| :--- | :--- |
| **[CHANGELOG.md](./CHANGELOG.md)** | Full public release history (`v1.6.0` &ndash; `v1.8.4`) |
| **[Wiki Home](./wiki/Home.md)** | System architecture &amp; 15-domain map |
| **[01 — CLI Reference &amp; Parameters](./wiki/01-CLI-Reference-and-Parameters.md)** | Progressive `--help` vs `--help-all`, `vclbot shell`, `vclbot config`, env vars &amp; exit codes |
| **[02 — Architecture &amp; KV-Cache Engine](./wiki/02-Architecture-and-KV-Cache-Engine.md)** | O(1) router, Dual-Tier verbose KV engine, `Qwen3.5` DeltaNet snapshots &amp; auto-repair |
| **[03 — Fastly Mental Model for Better VCL](./wiki/03-Fastly-Mental-Model-for-Better-VCL.md)** | Varnish 2.1.5 FSM, Clustering, Shielding, NGWAF, ERL, IO/OTFP, Compute &amp; AI Gateway |
| **[05 — Performance, Apple Silicon &amp; Pi 5 Tuning](./wiki/05-Performance-and-Raspberry-Pi-5-Tuning.md)** | Apple Silicon Metal (`64k`/`128k`, `q8_0/q8_0`, `4b-q8`) &amp; Pi 5 (`3.64 GiB` RSS `--no-mmap`) |
| **[06 — Testing, Validation &amp; Troubleshooting](./wiki/06-Testing-Validation-and-Troubleshooting.md)** | 40+ static compiler rules, `simulate`, `validate-fastly`, Fiddle &amp; Domain `15` diagnostics |
| **[07 — Installation Guide &amp; FAQ](./wiki/07-Installation-and-FAQ.md)** | macOS, Linux, WSL 2, optional Pi 5, local GGUF catalog &amp; FAQ |

<div align="center">

**[LICENSE](./LICENSE)** &nbsp;·&nbsp; **[SECURITY.md](./SECURITY.md)** &nbsp;·&nbsp; **[CHANGELOG.md](./CHANGELOG.md)** &nbsp;·&nbsp; **[VCLfiles/](./VCLfiles/README.md)**

<sub>Built &amp; Maintained by <strong>Huy B.</strong> · Independent Local Fastly VCL &amp; Edge Security Assistant</sub>

</div>
