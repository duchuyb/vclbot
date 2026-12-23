<div align="center">

<img src="./assets/vclbot-hero.svg" alt="VCLbot - Local Fastly VCL and Edge Security CLI" width="100%" />

<br />

[![Release](https://img.shields.io/badge/version-v1.10.0-FF282D?style=for-the-badge&logo=github&logoColor=white)](https://github.com/duchuyb/vclbot/releases/latest)
[![Unique Users](https://img.shields.io/badge/unique_users-6-0EA5E9?style=for-the-badge&logo=github&logoColor=white)](https://github.com/duchuyb/vclbot/releases)
[![Platforms](https://img.shields.io/badge/macOS_%7C_Linux_%7C_Windows_11_%7C_Pi_5-0F172A?style=for-the-badge&logo=apple&logoColor=white)](./wiki/07-Installation-and-FAQ.md)
[![Privacy](https://img.shields.io/badge/100%25_Local_%7C_Zero_Cloud_API-10B981?style=for-the-badge&logo=shield&logoColor=white)](./SECURITY.md)

<p>
  <strong>Local Fastly VCL and Edge Security CLI (<code>VCLbot (v1.10.0)</code>).</strong><br />
  Runs natively on macOS (Apple Silicon), Linux (<code>x86_64</code> / <code>ARM64</code>), and Windows 11 / PowerShell via local <code>llama.cpp</code>, with an optional Raspberry Pi 5 (8 GB) profile.
</p>

<p>
  <a href="#installation">Install</a> &nbsp;·&nbsp;
  <a href="#why-vclbot">Why VCLbot</a> &nbsp;·&nbsp;
  <a href="#everyday-cli">CLI</a> &nbsp;·&nbsp;
  <a href="#shell-and-configuration">Shell &amp; Config</a> &nbsp;·&nbsp;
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
> **Local Execution**: Inference runs on loopback (`127.0.0.1:8080`) against a local `llama-server` and SHA-256 verified Qwen weights (`Qwen3.5-4B-Q4_K_M.gguf` default). No cloud API keys, telemetry, or `.vcl` files leave your machine. Maintained by **Huy B.** (`vclbot about`). Independent open-source tool, not an official Fastly product or support channel.

## Installation

Install natively on macOS (Apple Silicon `M1`-`M4`), Linux (`x86_64` / `ARM64`), Windows 11 (PowerShell / WSL 2), or Raspberry Pi 5:

```bash
# macOS / Linux / WSL 2 (~/.local/bin/vclbot):
curl -fsSL https://raw.githubusercontent.com/duchuyb/vclbot/main/install.sh | bash
vclbot setup
```

```powershell
# Windows 11 PowerShell (%LOCALAPPDATA%\vclbot):
irm https://raw.githubusercontent.com/duchuyb/vclbot/main/install.ps1 | iex
vclbot setup
```

| Hardware Profile | Command | Runtime Tuning | Typical Decode Speed |
| :--- | :--- | :--- | :--- |
| **macOS Apple Silicon** *(Default)* | `vclbot setup --local` | Metal GPU (`-ngl 99 -fa on`), P-core threads, `64k`-`128k` ctx, `q8_0/q8_0` KV, `-ub 256` | `45-95 tok/s` (`4b`) · `21-38 tok/s` (`9b`); `<0.2s` SSD KV load |
| **Linux / Windows 11 Desktop** *(Default)* | `vclbot setup --local` | Prebuilt `llama.cpp` binary (CUDA `-ngl 99` or auto CPU threads), `32k` ctx (`16k` on `<=8 GB`) | `12-80+ tok/s` (`~1.5-6s` warm TTFT) |
| **Raspberry Pi 5 (8 GB)** *(Optional)* | `vclbot setup --rpi5` | Native KleidiAI + LTO build, `--no-mmap`, `3` checkpoints (`3.64 GiB` RSS) | `6-9.6 tok/s` VCL burst (Brief mode) |

**Local Model Catalog (`vclbot setup --list-models` / `vclbot switch <alias>`)**:
- **`4b`** *(Default)*: `Qwen3.5-4B-Q4_K_M.gguf` (`2.6 GiB`, SHA-256 `00fe7986...69ef11a4`)
- **`4b-q8`** *(8-bit, `>=16 GB` RAM)*: `Qwen3.5-4B-Q8_0.gguf` (`4.2 GiB`, SHA-256 `10cc391b...61e1`)
- **`9b`** *(`>=24 GB` Metal Default / Opt-in)*: `Qwen3.5-9B-Q4_K_M.gguf` (`5.29 GiB`, SHA-256 `03b74727...daf52b7e8`)
- Custom `.gguf` weights are also supported via `-M /path/to/model.gguf` with isolated KV caches. See **[Wiki 07](./wiki/07-Installation-and-FAQ.md)** for corporate VPN and offline archive installs.

---

## Why VCLbot

General-purpose LLMs frequently emit VCL that looks valid in review but fails Fastly's compiler or misbehaves across multi-node POPs:

| Common LLM Failure | Fastly Platform Behavior | How VCLbot Handles It |
| :--- | :--- | :--- |
| **Varnish 4-7 syntax** (`vcl 4.0;`, `import std;`, `vcl_synth`, `return(synth(...))`) | Fastly compiles an extended fork of Varnish 2.1.5; Varnish 4-7 headers and subroutines fail compilation. | Grounds generation in Fastly's 9-subroutine state machine and rejects Varnish 3/4-7 directives statically. |
| **Subroutine scope or cluster bugs** (`beresp.*` in `vcl_deliver`, or `set req.http.*` in `vcl_fetch`) | `beresp.*` only exists in `vcl_fetch`, and cache-miss fetches run on a separate storage node (**Intra-POP Clustering**), so `req.http.*` edits in `vcl_miss`/`vcl_fetch` are discarded before `vcl_deliver`. | Enforces per-hook variable read/write scopes and passes fetch-to-deliver state through `beresp.http.*`. |
| **Treating `ratelimit.check_rate` `limit` as req/min** (`window=60, limit=20` for "20 req/min") | `limit` is evaluated in requests per second (`>= 10` RPS), so `limit=20` permits `1,200 req/min` rather than `20 req/min`. | Uses `ratelimit.ratecounter_increment` with `ratelimit.penaltybox_has` / `ratelimit.penaltybox_add` for sub-10-RPS quotas. |
| **Missing `fastly.ff.visits_this_service == 0` on IP/Geo/ERL checks** | With **Origin Shielding**, a cache miss traverses two POPs (`Edge POP -> Shield POP -> Origin`). On the Shield POP, `client.ip` is Fastly's Edge POP IP, so unguarded rules can rate-limit or `403` an entire POP. | Wraps outer-edge checks in `visits_this_service == 0` and flags unguarded `client.ip`/`client.geo.*` rules in `vclbot -l`. |

VCLbot combines an adaptive `<1ms` Fastly Prompt Optimizer (`vclbot refine`, active by default to clarify, condense, and sharpen messy or vague prompts without evicting KV caches), 41 Fastly reference guides and incident runbooks, 15 domain routers, and 335 verified VCL and Next-Gen WAF (`/ngwaf/v1`) patterns with **VCLbot Sentinel** (`<10ms` local Fastly POP simulator, loop/cascade/RPC diagnostic engine, and Fiddle `Tests` runner), 70+ static and semantic compiler/schema/security checks, and 3-stage KV-cached auto-repair.

---

## Everyday CLI

Run `vclbot --help` for core flags, or `vclbot --help-all` for the complete option and environment variable list.

| Flag | Long Flag | Behavior |
| :---: | :--- | :--- |
| *(default)* / **`-b`** / **`-c`** | `--brief` / `--concise` | **Brief Mode (Default)**: Runnable VCL plus a one-sentence summary (recommended default, especially on CPU/Pi 5). |
| **`-v`** | `--verbose` *(alias: `-D`)* | **Verbose Mode**: Adds `Design & Fastly Caveats` and `Verification` sections (best on Apple Silicon / desktop GPUs). |
| **`-r FILE`** | `--review FILE` | Review `.vcl` file in `VCLfiles/` (`<10ms` static pre-check + prioritized fixes). |
| **`-l [FILE]`** | `--lint [FILE]` | Offline `<20ms` Fastly compiler, subroutine-scope, and secret linter (`0` LLM calls). |
| **`-f FILE`** | `--file FILE` | Attach an existing `.vcl` file to refactor, debug, or `--audit` (slices files `>350` lines). |
| **`-C`** | `--continue` | Append a follow-up prompt onto the warm KV slot from the previous turn. |
| **`-e`** | `--explain` | Conceptual `LEARN / EXPLAIN` mode (zero fenced VCL code blocks). |
| **`-d`** | `--diff` | Print a colorized unified diff against the input `.vcl` file. |
| **`-y`** | `--copy` | Copy verified VCL to clipboard (SSH/`tmux` OSC-52 + `pbcopy`/`wl-copy`/`xclip`/`Set-Clipboard`). |
| **`-F`** | `--fiddle-verify` | Verify generated VCL via **VCLbot Sentinel** (`<10ms` local POP engine + JSON schema gate) and Fastly Fiddle (`-Fv` prints the full PoC execution trace), then output VCL + `https://fiddle.fastly.dev/fiddle/<id>`. |
| **`-o FILE`** | `--output FILE` | Write VCL/Terraform/JSON to `FILE` only when static linting passes with zero errors. |
| *(none)* | `--refine` / `--no-refine` | Enable (`--refine`) or bypass (`--no-refine`) the smart Fastly Prompt Optimizer per run (toggle persistently via `vclbot refine on \| off`). |

```bash
# Generate VCL (concise default vs. verbose -v on Mac/GPU):
vclbot -y "write an ERL of 20 req/min and block for 5 minutes"
vclbot "I want vcl to ban users who aren't from the UK"
vclbot -v "configure Fastly Object Storage eu-central SigV4 signing with Origin Shielding"
vclbot -C "also strip x-amz-* headers in vcl_fetch and serve stale on 5xx"
vclbot save object_storage_shield.vcl

# Clarify, condense & sharpen prompts (<1ms, ON by default; leaves clear prompts untouched):
vclbot refine status
vclbot refine "https redirect"
vclbot refine off             # Switch back anytime with: vclbot refine on (default)

# Synthesize Edge VCL vs. Next-Gen WAF (/ngwaf/v1) rules:
vclbot --mode rule -v "block AS14061 scrapers spoofing Chrome without Sec-CH-UA"
vclbot --mode rule "create an NGWAF signal exclusion for XSS on /admin/cms"

# Troubleshoot production Fastly symptoms (Domain 15 runbooks):
vclbot "getting 503 Unknown wasm backend error after enabling NGWAF"
vclbot "seeing 508 maximum_services_exceeded CDN-Loop error between services"

# Offline (<20ms) inspection, formatting, linting & VCLbot Sentinel POP simulation on VCLfiles/:
vclbot files
vclbot outline sample_edge_service.vcl
vclbot fmt -w sample_edge_service.vcl
vclbot -l sample_edge_service.vcl
vclbot sentinel sample_edge_service.vcl --url /admin --ip 198.51.100.9 --wire -a "clientFetch.status is 403"
vclbot sentinel sample_edge_service.vcl --diagnose -v       # Static CFG + distributed loop / restart / 128 KB arena audit + diff!
vclbot sentinel sample_edge_service.vcl --concurrent 10     # Simulate 10 concurrent workers (OBJ_BUSY collapsing vs. thrashing)
vclbot -r sample_edge_service -d

# Verify via VCLbot Sentinel + Fastly Fiddle (-F concise proof, -Fv full PoC trace), or export to Terraform/raw VCL:
vclbot -F "block hostile JA4 TLS fingerprints with a 403 JSON response"
vclbot -Fv "write an ERL of 20 req/min and block for 5 minutes"
vclbot fiddle url sample_edge_service.vcl     # Or `fiddle open`, `fiddle verify -v`, `fiddle lint`, `fiddle panes`
vclbot --format terraform "sign private S3 origin requests with SigV4"
vclbot --raw "redirect HTTP to HTTPS on the edge" > VCLfiles/https_redirect.vcl
```

---

## Shell and Configuration

```bash
# Multi-turn REPL (keeps llama-server KV state warm across turns):
vclbot shell                  # Clean 1-line prompt + /v, /refine, /ctx, /use 1, /edit, /style, /vibe, /banner, /icon off, ?

# Interactive Theme, ASCII Banner & Unified Style Studios:
vclbot style                  # 12 unified Theme + Mascot + Banner profiles (or `vclbot style save my-ops`)
vclbot theme                  # Live-preview 36+ syntax themes ([g] jumps to Banner Studio)
vclbot banner                 # Mix 36 animated left icons x 20 VCLBOT wordmarks x 20 shaders x 18 frames x 20 effects

# Persistent preferences (~/.local/state/vclbot/ui_prefs.json):
vclbot config show
vclbot config mode verbose    # Or 'brief' (default)
vclbot config refine on       # 'on' (smart default: optimizes unclear prompts, leaves clear ones untouched) | 'off'
vclbot config fiddle verify   # 1-step Fastly Fiddle mode: 'off' (default) | 'url' | 'open' | 'verify' (-F)
vclbot config model 4b-q8     # Persist default GGUF model
vclbot config icon theme-auto     # Auto-matches mascot to theme (or 'cyber-cat' | 'none' | 'random')
vclbot config cadence balanced    # Action-synced + intermittent cameos (or 'actions' | 'startup' | 'off')
vclbot config animations minimal  # Or 'on' (default) | 'off' (also --no-anim per run)

# Background user daemon (launchd on macOS, systemd --user on Linux/Pi 5, Task Scheduler on Windows 11):
vclbot service install        # Or manage manually: vclbot start | restart | stop | status | doctor
```

- **Standing Service Context ([`VCLfiles/custom_instructions.md`](./VCLfiles/custom_instructions.md))**: Uncomment bullets for your canonical `Host`, backend names, Origin Shielding setup, or entitlements. Commented `#` lines add `0` tokens, active bullets append after the KV snapshot boundary, and `VCLfiles/` is preserved across upgrades.

<img src="./assets/vclbot-themes-preview.svg" alt="VCLbot 36+ Scope-Aware Fastly VCL Themes" width="100%" />

---

## Architecture

```mermaid
flowchart LR
    U["Prompt / .vcl File"] --> R["&lt;1ms 4-Gear Prompt Optimizer<br/>Clarify · Condense · Specify"]
    R --> G["O(1) Domain Router<br/>15 Domains · 335 Patterns"]
    G --> KV{"Local KV Snapshot<br/>~/.cache/vclbot/kv-cache/"}
    KV -->|"Warm Hit (&lt;0.2s load)"| LLM["Local llama-server<br/>127.0.0.1:8080"]
    KV -->|"Minimal Base Default"| WARM["sys_*.bin + Optional Domain Tiers"] --> LLM
    LLM --> LINT["70+ Fastly Compiler &amp; API Checks<br/>+ VCLbot Sentinel (&lt;10ms POP Engine)<br/>+ 3-Stage Auto-Repair"]
    LINT --> OUT["Highlighted VCL Stream<br/>Diff · Fiddle · OSC-52 Copy"]
```

- **Local KV-Cache Snapshots (`vclbot kv` - Minimal Default, Optional Faster Tiers)**: Out of the box, VCLbot uses a minimal **`base-only`** snapshot (`1` `sys_*.bin` file, `0.27 GiB` on `9b`) to keep SSD usage small while already speeding up Brief responses by **`2.65x`** (`108.5s -> 41.0s`). Users with extra disk headroom can opt into higher tiers (`vclbot kv --help`) to cache domain prefixes (`sk_*.bin` for Brief, `skv_*.bin` for `-v`; separate from Fastly Compute's edge `KV Store`):

| KV Option (`vclbot kv ...`) | Files | KV Disk (`GiB` / `GB`) | SSD Load | Hot Brief (`-b`): TTFT -> Finish | Non-Hot Brief (`-b`): TTFT -> Finish | Verbose (`-v`): TTFT -> Finish | Speedup vs. Cold |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `none` (`VCLBOT_WARMUP=0`) | `0` | `0 GiB` | `0 ms` | `99.6s` -> **`108.5s`** | `107.0s` -> **`123.3s`** | `142.5s` -> **`201.3s`** | `1.00x` (baseline) |
| `base-only` *(Default)* | `1` | **`0.27 GiB`** (`0.29 GB`) | `121 ms` | `32.3s` -> **`41.0s`** | `32.5s` -> **`48.4s`** | `73.0s` -> **`132.0s`** | **`2.65x`** `-b` · **`1.53x`** `-v` |
| `warm-mru` (Top-3 MRU) | `4` | **`1.51 GiB`** (`1.63 GB`) | `141 ms` | `8.8s` -> **`17.7s`** | `32.5s` -> **`48.4s`** | `45.7s` -> **`105.1s`** | **`6.14x`** `-b` (`-90.8s`) |
| `warm-hot` (Top-6 Core) | `7` | **`2.75 GiB`** (`2.95 GB`) | `141 ms` | `8.8s` -> **`17.7s`** | `32.5s` -> **`48.4s`** | `45.7s` -> **`105.1s`** | **`6.14x`** `-b` · **`1.91x`** `-v` |
| `warm-all` (All 15 Brief) | `16` | **`6.45 GiB`** (`6.93 GB`) | `141 ms` | `8.8s` -> **`17.7s`** | `13.9s` -> **`27.5s`** | `45.7s` -> **`105.1s`** | **`6.14x`** `-b` (`4.49x` non-hot) |
| `warm-max` (All 15 Brief + `-v`) | `31` | **`13.74 GiB`** (`14.75 GB`) | `141 ms` | `8.8s` -> **`17.7s`** | `13.9s` -> **`27.5s`** | `25.0s` -> **`87.1s`** | **`6.14x`** `-b` · **`2.31x`** `-v` (`-114.2s`) |

> Measured on Apple M4 (`24 GB` RAM, `Qwen3.5-9B-Q4_K_M`, `64k` ctx, `q8_0/q8_0` Metal; consecutive in-session turns use `0 ms` disk load -> **`18.3s`** finish). See **[Wiki 05: KV-Cache Store Benchmark and Tier Guide](./wiki/05-Performance-and-Raspberry-Pi-5-Tuning.md#4-kv-cache-store-benchmark-and-tier-guide)** for stage-by-stage prefill, decode `tok/s`, and tier guidance.

---

## Fastly Domain Coverage

| ID | Domain | Coverage |
| :---: | :--- | :--- |
| `01` | **Redirects, Rewrites & Synthetics** | `fastly_info.edge.is_tls`, `301`/`308` redirects, `Host` validation, `{tag"..."tag}` heredocs, `synthetic.base64` |
| `02` | **Caching, Stale & Purging** | `beresp.ttl`, `stale_while_revalidate`, `stale_if_error` + `deliver_stale` (`vcl_fetch`/`vcl_error`), `Surrogate-Key` |
| `03` | **Cache Keys, `Vary` & Normalization** | `querystring.*`, `accept.*_lookup`, `setcookie.*`, `url.normalize`, Device Detection |
| `04` | **Origins, Directors & Object Storage** | Directors + `fastly.try_select_shield`, `bereq.awsv4_sign_with_keys` (`9` Object Storage regions, S3, GCS) |
| `05` | **Clustering, Shielding, Streaming & ESI** | Delivery vs. Fetch nodes, Origin/Media Shielding, Hit-for-Pass (`120s`), `do_stream`, Segmented Caching, `esi;` |
| `06` | **Next-Gen WAF (NGWAF) & API Security** | `/ngwaf/v1` Workspace & Account rules, SmartParse, Rule Simulator (`/simulate`), `add_signal` canaries, `X-SigSci-*`, OpenAPI 3.0 |
| `07` | **Edge Rate Limiting (ERL) & Waiting Rooms** | Sub-10-RPS `ratecounter_increment` + `ratelimit.penaltybox_*`, `check_rate`, Waiting Rooms, `resp.tarpit` |
| `08` | **Bot Management, GeoIP, ACLs & Network Protect** | ContentGuard (`fastly.bot.*`), `402` AI crawler gating, JA3/JA4, IP `acl` + `client.geo.*`, `AS394192` |
| `09` | **Client-Side Protection, PoW & CSP** | `_fs_ch_cp_*` / PoW challenges, PCI DSS 4.0.1 script integrity, post-cache CSP nonces |
| `10` | **Edge Auth, mTLS, JWT, AES-GCM & TLS/DNS** | mTLS, `RS256`/`ES256` JWTs, `crypto.{encrypt,decrypt}_base64`, Certainly TLS, Fastly DNS (`AXFR` + `TSIG`) |
| `11` | **Image Optimizer, Video OTFP, Fanout & Logging** | IO (`50 MB`/`4,096px` AVIF/`c2pa`), OTFP, Compute Fanout (`Grip-*`), `h3.alt_svc()`, OTel `vcl_log` |
| `12` | **Unified Production Pipelines** | Multi-subroutine blueprints ordering mTLS/ACLs -> ERL -> Bot/WAF -> Shielding -> Stale -> Logging |
| `13` | **Edge AI Gateway (ARC, Semantic Cache & AIFW)** | Managed `arc.fastly.app` Virtual Keys, Bedrock/Vertex, `ai.fastly.app` Semantic Cache, `llms.txt` |
| `14` | **Fastly Compute (Wasm), Fiddle, Stores & Observability** | `50 ms` vCPU / `128 MB` Wasm limits, `KV`/`Config`/`Secret` Stores, Fastly Fiddle (`F_origin_0..4`, `Tests` DSL, `embed.js`) & `Falco`, Precision Path, `fastly.is_staging` |
| `15` | **Troubleshooting & Incident Diagnostics** | `503 Unknown wasm backend`, `503` `obj.response` matrix, `Error 54113`, `421` mTLS, `Fastly-Cookie-Overflow`, `HIT-PASS` |

---

## Reporting Bugs

Open an issue at **[github.com/duchuyb/vclbot/issues](https://github.com/duchuyb/vclbot/issues)** (or run `vclbot "how do I report a bug?"`) with four fields:
1. **Goal**: Exact command/prompt run and expected behavior.
2. **Issue**: Actual output, compiler error, or inaccurate VCL observed.
3. **Logs**: Relevant `stderr`, `vclbot -l`, or `vclbot service logs` excerpt (redact proprietary domains/secrets).
4. **Environment**: Output of `vclbot diag --save` (or `vclbot -V` and `vclbot doctor` for OS, CPU/RAM, active `.gguf` model, `tok/s`, and Auto-Repair checks; add custom cases to `VCLfiles/debug_prompts.txt`).

For edge cases or suspected drift, contact **Huy B.** via Slack or **[GitHub Issues](https://github.com/duchuyb/vclbot/issues)**. Report security vulnerabilities privately via **[Security Advisories](./SECURITY.md)**.

---

## Wiki

```bash
vclbot check-update          # Check latest SemVer release
vclbot upgrade               # SHA-256 verified binary + corpus upgrade (preserves VCLfiles/ & models)
vclbot upgrade --pack-only   # Fast corpus-only update when no binary changed
```

| Documentation | Contents |
| :--- | :--- |
| **[CHANGELOG.md](./CHANGELOG.md)** | Public release history |
| **[Wiki Home](./wiki/Home.md)** | System architecture and 15-domain map |
| **[01: CLI Reference & Parameters](./wiki/01-CLI-Reference-and-Parameters.md)** | Flags, subcommands, `vclbot shell`, `vclbot config`, env vars, and exit codes |
| **[02: Architecture & KV-Cache Engine](./wiki/02-Architecture-and-KV-Cache-Engine.md)** | Domain routing, `sk_*.bin` / `skv_*.bin` KV snapshots, subroutine slicing, and auto-repair |
| **[03: Fastly Mental Model for Better VCL](./wiki/03-Fastly-Mental-Model-for-Better-VCL.md)** | Varnish 2.1.5 FSM, Clustering, Shielding, NGWAF, ERL, IO/OTFP, Compute, and AI Gateway |
| **[05: Performance, Apple Silicon & Pi 5 Tuning](./wiki/05-Performance-and-Raspberry-Pi-5-Tuning.md)** | Apple Silicon Metal (`64k`/`128k`, `q8_0/q8_0`, `-ub 256`) and Pi 5 (`3.64 GiB` RSS `--no-mmap`) |
| **[06: Testing, Validation & Troubleshooting](./wiki/06-Testing-Validation-and-Troubleshooting.md)** | VCLbot Sentinel (`<10ms` local POP engine & `--diagnose` loop auditor), Sentinel vs. Fastly Fiddle vs. Staging matrix, 70+ static rules, and Domain `15` diagnostics |
| **[07: Installation Guide & FAQ](./wiki/07-Installation-and-FAQ.md)** | macOS, Linux, Windows 11 / PowerShell, WSL 2, optional Pi 5, local GGUF catalog, and FAQ |

<div align="center">

**[LICENSE](./LICENSE)** &nbsp;·&nbsp; **[SECURITY.md](./SECURITY.md)** &nbsp;·&nbsp; **[CHANGELOG.md](./CHANGELOG.md)** &nbsp;·&nbsp; **[VCLfiles/](./VCLfiles/README.md)**

<sub>Built and maintained by <strong>Huy B.</strong> · Local Fastly VCL &amp; Edge Security CLI</sub>

</div>
