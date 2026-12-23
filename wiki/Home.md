# VCLbot Engineering Wiki: Home

Technical reference for installing, configuring, and running **VCLbot (`v1.10.0`)** locally on macOS (Apple Silicon), Linux (`x86_64` / `ARM64`), Windows 11 (PowerShell / WSL 2), and optional Raspberry Pi 5 (`8 GB`) hardware.

> [!NOTE]
> **Local Execution**: VCLbot runs against a local `llama-server` (`127.0.0.1:8080`) and SHA-256 verified Qwen weights (`Qwen3.5-4B-Q4_K_M.gguf` default). Maintained by **Huy B.** (`vclbot about`). Independent open-source tool, not an official Fastly product or support channel.

---

## System Architecture

```mermaid
flowchart TD
    USER["CLI Prompt or .vcl File"] --> REFINE["4-Gear Prompt Optimizer (&lt;1ms)<br/>Clarify · Condense · Specify"]
    REFINE --> GATE["Scope &amp; Task-Mode Gate (&lt;1ms)<br/>GENERATE · EXPLAIN · REVIEW · DEBUG · TROUBLESHOOT"]
    GATE --> ROUTER["Pre-Compiled Router Index (&lt;2ms)<br/>15 Domains · 41 Guides · 335 Patterns"]
    ROUTER --> SLICE["Optional .vcl Attachment<br/>&lt;=350 lines: Full | &gt;350 lines: Subroutine Slicing"]
    ROUTER --> KVRESTORE["Local KV Snapshot Restore (&lt;1s)<br/>sk_*.bin (Brief) · skv_*.bin (Verbose)"]
    ROUTER --> EX["0-2 Matched Reference Patterns<br/>Compacted Executable VCL"]
    SLICE --> LLAMA["Local llama-server (127.0.0.1:8080)<br/>Apple Metal · Linux · Win11 · Pi 5 (--no-mmap)"]
    KVRESTORE --> LLAMA
    EX --> LLAMA
    LLAMA --> LINT["70+ Static &amp; Semantic Fastly Checks<br/>+ VCLbot Sentinel (&lt;10ms POP Engine)"]
    LINT -- "Clean" --> OUT["Scope-Aware Highlighted Stream<br/>Diff · Fiddle · Terraform · OSC-52 Copy"]
    LINT -- "Issue Caught" --> REPAIR["1-Shot KV-Cached Auto-Repair"]
    REPAIR --> OUT
```

---

## Wiki Chapters

| Chapter | Focus | Audience |
| :--- | :--- | :--- |
| **[01: CLI Reference & Parameters](./01-CLI-Reference-and-Parameters.md)** | Invocation forms, short/long flags (`-b`/`-c`, `-v`, `-r`, `-l`, `-f`, `-C`, `-e`, `-d`, `-y`, `-o`, `--refine`), `vclbot refine`, `vclbot shell`, `vclbot config`, subcommands, `VCLBOT_*` environment variables, and exit codes. | CLI users & automation authors |
| **[02: Architecture & KV-Cache Engine](./02-Architecture-and-KV-Cache-Engine.md)** | `<1ms` Prompt Refiner, pre-compiled `O(1)` routing, task-mode classification, `Qwen3.5` hybrid recurrent KV snapshots (`sk_*.bin` & `skv_*.bin`), subroutine slicing, and 3-stage KV auto-repair. | Engineers operating VCLbot |
| **[03: Fastly Mental Model for Better VCL](./03-Fastly-Mental-Model-for-Better-VCL.md)** | Varnish 2.1.5 state machine (`fastly_info.edge.is_tls`, `deliver_stale`), Intra-POP Clustering, Origin Shielding, NGWAF (`/ngwaf/v1`), ERL vs. ARL, ContentGuard/GeoIP/ACLs, Object Storage SigV4, Compute (Wasm), and Edge AI Gateway. | Fastly engineers & learners |
| **[05: Performance & Raspberry Pi 5 Tuning](./05-Performance-and-Raspberry-Pi-5-Tuning.md)** | Apple Silicon Metal (`64k`/`128k`, `q8_0/q8_0`, `-ub 256`, `--cache-ram 2048`), empirical `9b` M4 `24 GB` 6-tier `vclbot kv` benchmark (`2.65x-6.14x` speedup), and Raspberry Pi 5 `3.64 GiB` RSS tuning (`--no-mmap`, `3` checkpoints). | macOS, Linux, Win11 & Pi 5 operators |
| **[06: Testing, Validation & Troubleshooting](./06-Testing-Validation-and-Troubleshooting.md)** | **VCLbot Sentinel** (`<10ms` local POP EFSM, `--diagnose [-v]` loop/cascade/RPC auditor, `-a` CI assertions, `--concurrent`, `--wire`), **Sentinel vs. Fastly Fiddle vs. Staging** comparison, 70+ static checks, and `vclbot fiddle`. | Operators & CI/CD pipelines |
| **[07: Installation Guide & FAQ](./07-Installation-and-FAQ.md)** | Step-by-step installation for macOS Apple Silicon, Linux, Windows 11 / PowerShell, WSL 2, and optional Raspberry Pi 5, local GGUF model catalog, upgrades, uninstall, and FAQ. | New users & evaluators |

---

## 15 Fastly Domains (`41` Guides & `335` Verified Patterns)

End-user `.vcl` service files live inside **[`../VCLfiles/`](../VCLfiles/README.md)**. VCLbot routes prompts and file reviews across 15 domains:

| ID | Domain Router | Key Primitives |
| :---: | :--- | :--- |
| `01` | `01-redirects-and-synthetic` | `fastly_info.edge.is_tls`, redirects (`301`/`308`), `Host` validation, vanity rewrites, `{tag"..."tag}` & `synthetic.base64` |
| `02` | `02-caching-stale-and-purging` | TTLs, `stale_while_revalidate`, `stale_if_error` + `deliver_stale` (`vcl_fetch`/`vcl_error`), `Surrogate-Key` & `beresp.{pci,hipaa}` |
| `03` | `03-keys-vary-and-normalization` | Cache keys (`vcl_hash`), `querystring.*`, `Vary` normalization, `setcookie.*` & Device Detection |
| `04` | `04-origins-routing-and-resilience` | Backends, directors + `fastly.try_select_shield`, failover restarts & S3/GCS/Object Storage SigV4 |
| `05` | `05-clustering-shielding-and-streaming` | Intra-POP Clustering, Origin/Media Shielding, Service Chaining, Hit-for-Pass (`120s`), `do_stream`, Segmented Caching & `esi;` |
| `06` | `06-ngwaf-and-edge-waf` | Fastly Next-Gen WAF (`/ngwaf/v1` Workspace & Account rules, SmartParse, `/simulate`, `add_signal` canaries, `exclude_signal`, `X-SigSci-*`) |
| `07` | `07-edge-rate-limiting` | Edge Rate Limiting (`ratecounter_increment` + `ratelimit.penaltybox_*`, `check_rate`), Waiting Rooms, `resp.tarpit` & NGWAF ARL |
| `08` | `08-bot-management-and-acd-network` | Bot Management (`fastly.bot.*`), `402` AI crawler gating, Network Protect (`AS394192`), IP `acl`s, `client.geo.*` & JA3/JA4 |
| `09` | `09-acd-clientside-csp-and-beacons` | Client-Side Protection (`_fs_ch_cp_*`, PoW challenges), PCI DSS 4.0.1 script integrity & post-cache CSP nonces |
| `10` | `10-auth-mtls-jwt-and-hmac` | mTLS, `HS256`/`RS256`/`ES256` JWTs, `crypto.{encrypt,decrypt}_base64` (`AES-GCM`), signed URLs & CORS |
| `11` | `11-media-io-protocols-and-logging` | Image Optimizer, Video OTFP, Compute Fanout (`Grip-*`), WebSockets, gRPC, `h3.alt_svc()` & OpenTelemetry `vcl_log` |
| `12` | `12-unified-production-pipelines` | Multi-subroutine blueprints ordering mTLS/ACLs -> ERL -> Bot/WAF -> Shielding -> Stale -> Logging |
| `13` | `13-ai-gateway-arc-and-semantic-cache` | Managed ARC (`arc.fastly.app`), AI Accelerator Semantic Cache (`ai.fastly.app`), Bedrock/Vertex, `llms.txt` & AI Firewall |
| `14` | `14-fastly-platform-compute-and-observability` | Fastly Compute (Wasm), `KV`/`Config`/`Secret` Stores, Fastly Fiddle (`F_origin_0..4`, `Tests` DSL) & `Falco`, Fastly DNS (`AXFR` + `TSIG`), Certainly TLS & Observability |
| `15` | `15-troubleshooting-and-diagnostics` | Incident diagnostics (`503 Unknown wasm backend`, `CDN-Loop` `508`, Streaming Miss resets, `Error 54113`, `421` mTLS, CORS on WAF blocks, `Fastly-IO-Error`, `HIT-PASS`) |
