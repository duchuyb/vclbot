<div align="center">

<img src="./assets/vclbot-hero.svg" alt="VCLbot — Local Fastly VCL &amp; Edge Security Engineering Assistant" width="100%" />

<br />

[![Release](https://img.shields.io/badge/version-v1.8.7-FF282D?style=for-the-badge&logo=github&logoColor=white)](https://github.com/duchuyb/vclbot/releases/latest)
[![Platforms](https://img.shields.io/badge/macOS_Apple_Silicon_%7C_Linux_%7C_Pi_5-0F172A?style=for-the-badge&logo=apple&logoColor=white)](./wiki/07-Installation-and-FAQ.md)
[![Privacy](https://img.shields.io/badge/100%25_Local_%7C_Zero_Cloud_API-10B981?style=for-the-badge&logo=shield&logoColor=white)](./SECURITY.md)

<p>
  <strong>Local Fastly VCL &amp; Edge Security engineering CLI (<code>VCLbot (v1.8.7)</code>).</strong><br />
  Runs on <strong>macOS (Apple Silicon)</strong> and <strong>Linux (x86_64 / ARM64)</strong> via local <code>llama.cpp</code>, with an optional <strong>Raspberry Pi 5 (8 GB)</strong> profile.
</p>

<p>
  <a href="#why-vclbot">Why VCLbot</a> &nbsp;·&nbsp;
  <a href="#installation">Install</a> &nbsp;·&nbsp;
  <a href="#everyday-cli">CLI</a> &nbsp;·&nbsp;
  <a href="#shell--configuration">Shell &amp; Config</a> &nbsp;·&nbsp;
  <a href="#architecture">Architecture</a> &nbsp;·&nbsp;
  <a href="#fastly-domain-coverage">15 Domains</a> &nbsp;·&nbsp;
  <a href="#reporting-bugs">Bug Reports</a> &nbsp;·&nbsp;
  <a href="#wiki">Wiki</a>
</p>

<br />

<img src="./assets/vclbot-terminal-demo.svg" alt="VCLbot Terminal Output with Scope-Aware Fastly VCL Highlighting" width="100%" />

</div>

---

> [!IMPORTANT]
> **Local Execution &amp; Scope**: Inference runs strictly on loopback (`127.0.0.1:8080`) against a local `llama-server` and SHA-256 verified Qwen weights (`Qwen3.5-4B-Q4_K_M.gguf` default). **No cloud API keys, no telemetry, and no `.vcl` files leave your machine.** Created and maintained by **Huy B.**, Cyber Security Developer / Engineer (`vclbot about`). *Independent engineering tool — not an official Fastly product or Fastly Support channel.*

## Why VCLbot

General-purpose LLMs routinely generate VCL that looks plausible in code review yet fails Fastly's compiler or misbehaves across multi-node POPs:

| Common LLM Mistake | What Actually Happens on Fastly | How VCLbot Prevents It |
| :--- | :--- | :--- |
| **Emits Varnish 4–7 syntax** (`vcl 4.0;`, `import std;`, `vcl_synth`, `return(synth(...))`) | Fastly compiles an extended fork of **Varnish 2.1.5**; Varnish 4–7 headers and subroutines fail to compile immediately. | Grounds generation in Fastly's 9-subroutine state machine and blocks Varnish 3/4–7 directives statically. |
| **Violates subroutine scopes or POP cluster boundaries** (`beresp.*` in `vcl_deliver`, or `set req.http.*` in `vcl_fetch`) | `beresp.*` only exists in `vcl_fetch`, and cache-miss fetches run on a separate storage server (**Intra-POP Clustering**), so `req.http.*` edits in `vcl_miss`/`vcl_fetch` vanish before `vcl_deliver`. | Enforces per-hook read/write variable scopes and passes fetch-to-deliver metadata via `beresp.http.*`. |
| **Treats `ratelimit.check_rate` `limit` as requests/min** (`window=60, limit=20` for "20 req/min") | `limit` is measured in **requests per second (`>= 10` RPS)**, so `limit=20` permits **1,200 req/min** instead of 20 req/min. | Uses `ratelimit.ratecounter_increment` + `ratelimit.penaltybox_has` / `ratelimit.penaltybox_add` for sub-10-RPS quotas. |
| **Omits `fastly.ff.visits_this_service == 0` on IP/Geo/ERL rules** | With **Origin Shielding**, a cache miss traverses two Fastly POPs (`Edge POP -> Shield POP -> Origin`). On the Shield POP, `client.ip` is Fastly's Edge POP IP, so unguarded rules can rate-limit or `403`-block an entire POP. | Guards edge-only checks with `visits_this_service == 0` and flags unguarded `client.ip`/`client.geo.*` checks in `vclbot -l`. |

Under the hood, VCLbot pairs **37 Fastly guides and incident runbooks**, **15 domain routers**, and **299 verified VCL patterns** with **40+ static compiler/security checks** and **1-shot KV-cached auto-repair**.

---

## Installation

Install on **macOS (Apple Silicon M1–M4)**, **Linux (`x86_64` / `ARM64`)**, or **Windows WSL 2 (Ubuntu)**:

```bash
# 1. Install the SHA-256 verified CLI (~/.local/bin/vclbot):
curl -fsSL https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash

# 2. Install local llama-server + Qwen3.5-4B-Q4_K_M.gguf (2.6 GiB):
vclbot setup
```

| Hardware Profile | Command | Runtime Tuning | Typical Decode Speed |
| :--- | :--- | :--- | :--- |
| **macOS Apple Silicon** *(Default)* | `vclbot setup --local` | Metal GPU (`-ngl 99 -fa on`), P-core threads, `64k`–`128k` ctx, `q8_0/q8_0` KV | **`45–95 tok/s`** (`<1.5s` warm TTFT) |
| **Linux Desktop / Server** *(Default)* | `vclbot setup --local` | Prebuilt `llama.cpp` binary, auto CPU threads, `32k` ctx (`16k` on `<=8 GB`) | **`8–22 tok/s`** (`~3–8s` warm TTFT) |
| **Raspberry Pi 5 (8 GB)** *(Optional)* | `vclbot setup --rpi5` | Native KleidiAI + LTO build, `--no-mmap`, `3` checkpoints (`3.64 GiB` RSS) | **`6–9.6 tok/s`** VCL burst (Brief mode) |

**Local Model Catalog (`vclbot setup --list-models` / `vclbot switch <alias>`)**:
- **`4b`** *(Default)*: `Qwen3.5-4B-Q4_K_M.gguf` (`2.6 GiB`, SHA-256 `00fe7986...69ef11a4`)
- **`4b-q8`** *(8-bit, `>=16 GB` RAM)*: `Qwen3.5-4B-Q8_0.gguf` (`4.2 GiB`)
- **`9b`** *(Experimental, `>=16 GB` RAM)*: `Qwen3.5-9B-Q4_K_M.gguf` (`5.29 GiB`, SHA-256 `03b74727...daf52b7e8`)
- Coder/compact alternatives (`3b`, `1.5b`, `0.8b`, `7b`) are also supported with isolated KV caches. See **[Wiki 07](./wiki/07-Installation-and-FAQ.md)** for VPN/offline install steps.

---

## Everyday CLI

Run `vclbot --help` for core flags, or `vclbot --help-all` for advanced options and environment variables.

| Flag | Long Flag | Behavior |
| :---: | :--- | :--- |
| *(default)* / **`-b`** / **`-c`** | `--brief` / `--concise` | **Brief Mode (Default)**: Runnable VCL + one-sentence summary (recommended everyday mode, especially on CPU/Pi 5). |
| **`-v`** | `--verbose` *(alias: `-D`)* | **Verbose Mode**: Adds `Design & Fastly Caveats` and `Verification` sections (intended for Apple Silicon / desktop GPUs). |
| **`-r FILE`** | `--review FILE` | Review `.vcl` file in `VCLfiles/` (`<10ms` static pre-check + prioritized fixes). |
| **`-l [FILE]`** | `--lint [FILE]` | Offline `<20ms` 40+ rule Fastly compiler, subroutine-scope &amp; secret linter (`0` LLM calls). |
| **`-f FILE`** | `--file FILE` | Attach an existing `.vcl` file to refactor, debug, or `--audit` (slices files `>350` lines). |
| **`-C`** | `--continue` | Append a follow-up prompt onto the warm KV slot from the previous turn. |
| **`-e`** | `--explain` | Conceptual `LEARN / EXPLAIN` mode (zero fenced VCL code blocks). |
| **`-d`** | `--diff` | Append a colorized unified diff against the input `.vcl` file. |
| **`-y`** | `--copy` | Copy verified VCL to clipboard (SSH/`tmux` **OSC-52** + `pbcopy`/`wl-copy`/`xclip`). |
| **`-o FILE`** | `--output FILE` | Write VCL/Terraform/JSON to `FILE` only when static linting passes with zero errors. |

```bash
# Generate VCL (concise default vs. verbose -v on Mac/GPU):
vclbot -y "write an ERL of 20 req/min and block for 5 minutes"
vclbot "I want vcl to ban users who aren't from the UK"
vclbot -v "configure Fastly Object Storage eu-central SigV4 signing with Origin Shielding"
vclbot -C "also strip x-amz-* headers in vcl_fetch and serve stale on 5xx"
vclbot save object_storage_shield.vcl

# Troubleshoot production Fastly symptoms (Domain 15 runbooks):
vclbot "getting 503 Unknown wasm backend error after enabling NGWAF"
vclbot "why am I seeing Error 54113 loop detected between two Fastly services?"

# Offline (<20ms) inspection, formatting, linting & simulation on VCLfiles/:
vclbot files
vclbot outline sample_edge_service.vcl
vclbot fmt -w sample_edge_service.vcl
vclbot -l sample_edge_service.vcl
vclbot simulate sample_edge_service.vcl --url /admin --ip 198.51.100.9 --country DE
vclbot -r sample_edge_service -d

# Export to Fastly Fiddle panes, Terraform HCL, or raw pipeable VCL:
vclbot --fiddle -y "ban users outside the UK and allowlist 203.0.113.0/24"
vclbot --format terraform "sign private S3 origin requests with SigV4"
vclbot --raw "redirect HTTP to HTTPS on the edge" > VCLfiles/https_redirect.vcl
```

---

## Shell &amp; Configuration

```bash
# Multi-turn REPL (keeps llama-server KV state warm across turns):
vclbot shell                  # Commands: /mode, /review, /lint, /sim, /troubleshoot, /copy, /save, /help

# Persistent preferences (~/.local/state/vclbot/ui_prefs.json):
vclbot config show
vclbot config mode verbose    # Or 'brief' (default)
vclbot config model 4b-q8     # Persist default GGUF model
vclbot config theme tokyo-night

# Background user daemon (launchd on macOS, systemd --user on Linux/Pi 5):
vclbot service install        # Or manage manually: vclbot start | restart | stop | status | doctor
```

- **Standing Service Context ([`VCLfiles/custom_instructions.md`](./VCLfiles/custom_instructions.md))**: Uncomment bullets for your canonical `Host`, backend names, Origin Shielding setup, or entitlements. Commented `#` lines add `0` tokens, active bullets append after the KV snapshot boundary, and `VCLfiles/` is preserved across upgrades.

<img src="./assets/vclbot-themes-preview.svg" alt="VCLbot 25+ Scope-Aware Fastly VCL Themes" width="100%" />

---

## Architecture

```mermaid
flowchart LR
    U["Prompt / .vcl File"] --> G["O(1) Domain Router<br/>15 Domains · 299 Patterns"]
    G --> KV{"Local KV Snapshot<br/>~/.cache/vclbot/kv-cache/"}
    KV -->|"Warm Hit (&lt;1s)"| LLM["Local llama-server<br/>127.0.0.1:8080"]
    KV -->|"Cold Domain"| WARM["Build sk_*.bin Once"] --> LLM
    LLM --> LINT["40+ Fastly Compiler Checks<br/>+ 1-Shot KV Auto-Repair"]
    LINT --> OUT["Highlighted VCL Stream<br/>Diff · Fiddle · OSC-52 Copy"]
```

- **Local KV-Cache Snapshots (`vclbot kv`)**: Pre-warmed domain prefixes (`sk_*.bin` for Brief, `skv_*.bin` for `-v`) let `llama-server` skip re-evaluating static Fastly rules on warm queries (`vclbot kv status | warm-hot | warm-all | max <N> | prune | clear`). *Note: `vclbot kv` manages local LLM attention state on your machine, not Fastly Compute KV Store.*

---

## Fastly Domain Coverage (`15` Domains · `37` Guides · `299` Patterns)

| Domain | Scope |
| :---: | :--- |
| **`01`** | **Redirects, Rewrites &amp; Synthetics** — `301`/`308` redirects, `Host` validation, `{tag"..."tag}` heredocs, `synthetic.base64` |
| **`02`** | **Caching, Stale &amp; Purging** — `beresp.ttl`, `stale_while_revalidate`, `stale_if_error`, `Surrogate-Key` soft purge, `pci`/`hipaa` |
| **`03`** | **Cache Keys, `Vary` &amp; Normalization** — `querystring.*`, `accept.*_lookup`, `setcookie.*`, `url.normalize`, Device Detection |
| **`04`** | **Origins, Directors &amp; Object Storage** — Directors + `fastly.try_select_shield`, `bereq.awsv4_sign_with_keys` (`9` Object Storage regions, S3, GCS) |
| **`05`** | **Clustering, Shielding, Streaming &amp; ESI** — Delivery vs. Fetch nodes, Origin/Media Shielding, Request Collapsing, `do_stream`, Segmented Caching, `esi;` |
| **`06`** | **Next-Gen WAF (NGWAF) &amp; API Security** — SmartParse, Selective Mitigation, NLX, `waf.inspection.*`, `X-SigSci-*`, OpenAPI 3.0 Enforcement |
| **`07`** | **Edge Rate Limiting (ERL) &amp; Waiting Rooms** — Sub-10-RPS `ratecounter_increment` + `ratelimit.penaltybox_*`, `check_rate`, Waiting Rooms, `resp.tarpit` |
| **`08`** | **Bot Management, GeoIP, ACLs &amp; Network Protect** — ContentGuard (`fastly.bot.*`), `402` AI crawler gating, JA3/JA4, IP `acl` + `client.geo.*`, `AS394192` |
| **`09`** | **Client-Side Protection, PoW &amp; CSP** — `_fs_ch_cp_*` / PoW challenges, PCI DSS 4.0.1 script integrity, post-cache CSP nonces |
| **`10`** | **Edge Auth, mTLS, JWT, AES-GCM &amp; TLS/DNS** — mTLS, `RS256`/`ES256` JWTs, `crypto.{encrypt,decrypt}_base64`, Certainly TLS, Fastly DNS (`AXFR` + `TSIG`) |
| **`11`** | **Image Optimizer, Video OTFP, Fanout &amp; Logging** — IO (`50 MB`/`4,096px` AVIF/`c2pa`), OTFP, Compute Fanout (`Grip-*`), `h3.alt_svc()`, OTel `vcl_log` |
| **`12`** | **Unified Production Pipelines** — Multi-subroutine blueprints ordering mTLS/ACLs &rarr; ERL &rarr; Bot/WAF &rarr; Shielding &rarr; Stale &rarr; Logging |
| **`13`** | **Edge AI Gateway (ARC, Semantic Cache &amp; AIFW)** — Managed `arc.fastly.app` Virtual Keys, Bedrock/Vertex, `ai.fastly.app` Semantic Cache, `llms.txt` |
| **`14`** | **Fastly Compute (Wasm), Stores &amp; Observability** — `50 ms` vCPU / `128 MB` Wasm limits, `KV`/`Config`/`Secret` Stores, Precision Path, `fastly.is_staging` |
| **`15`** | **Troubleshooting &amp; Incident Diagnostics** — `503 Unknown wasm backend`, `503` `obj.response` matrix, `Error 54113`, `421` mTLS, `Fastly-Cookie-Overflow`, `HIT-PASS` |

---

## Reporting Bugs

Open an issue at **[github.com/duchuyb/vclbot/issues](https://github.com/duchuyb/vclbot/issues)** (or run `vclbot "how do I report a bug?"`) with four required fields:
1. **Goal** — Exact command/prompt run and expected behavior.
2. **Issue** — Actual output, compiler error, or inaccurate VCL observed.
3. **Logs** — Relevant `stderr`, `vclbot -l`, or `vclbot service logs` excerpt (redact proprietary domains/secrets).
4. **Environment** — Output of `vclbot -V` and `vclbot doctor` (OS, CPU/RAM, active `.gguf` model).

For drift or unverified edge cases, contact **Huy B.** via Slack or **[GitHub Issues](https://github.com/duchuyb/vclbot/issues)**. For security vulnerabilities, use **[Private Security Advisories](./SECURITY.md)**.

---

## Wiki

```bash
vclbot check-update          # Check latest SemVer release
vclbot upgrade               # SHA-256 verified binary + corpus upgrade (preserves VCLfiles/ & models)
vclbot upgrade --pack-only   # Fast corpus-only update when no binary changed
```

| Documentation | Contents |
| :--- | :--- |
| **[CHANGELOG.md](./CHANGELOG.md)** | Public release history (`v1.6.0` &ndash; `v1.8.6`) |
| **[Wiki Home](./wiki/Home.md)** | System architecture &amp; 15-domain map |
| **[01 — CLI Reference &amp; Parameters](./wiki/01-CLI-Reference-and-Parameters.md)** | Flags, subcommands, `vclbot shell`, `vclbot config`, env vars &amp; exit codes |
| **[02 — Architecture &amp; KV-Cache Engine](./wiki/02-Architecture-and-KV-Cache-Engine.md)** | Domain routing, `sk_*.bin` / `skv_*.bin` KV snapshots, Smart Slicing &amp; auto-repair |
| **[03 — Fastly Mental Model for Better VCL](./wiki/03-Fastly-Mental-Model-for-Better-VCL.md)** | Varnish 2.1.5 FSM, Clustering, Shielding, NGWAF, ERL, IO/OTFP, Compute &amp; AI Gateway |
| **[05 — Performance, Apple Silicon &amp; Pi 5 Tuning](./wiki/05-Performance-and-Raspberry-Pi-5-Tuning.md)** | Apple Silicon Metal (`64k`/`128k`, `q8_0/q8_0`) &amp; Pi 5 (`3.64 GiB` RSS `--no-mmap`) |
| **[06 — Testing, Validation &amp; Troubleshooting](./wiki/06-Testing-Validation-and-Troubleshooting.md)** | 40+ static compiler rules, `simulate`, `validate-fastly`, Fiddle &amp; Domain `15` diagnostics |
| **[07 — Installation Guide &amp; FAQ](./wiki/07-Installation-and-FAQ.md)** | macOS, Linux, WSL 2, optional Pi 5, local GGUF catalog &amp; FAQ |

<div align="center">

**[LICENSE](./LICENSE)** &nbsp;·&nbsp; **[SECURITY.md](./SECURITY.md)** &nbsp;·&nbsp; **[CHANGELOG.md](./CHANGELOG.md)** &nbsp;·&nbsp; **[VCLfiles/](./VCLfiles/README.md)**

<sub>Built &amp; Maintained by <strong>Huy B.</strong> · Independent Local Fastly VCL &amp; Edge Security Assistant</sub>

</div>
