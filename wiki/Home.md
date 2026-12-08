# VCLbot Engineering Wiki — Home

Welcome to the **VCLbot (`v1.8.2`) Engineering Wiki** — the technical reference for installing, running, and tuning VCLbot **100% locally on macOS (Apple Silicon), Linux (x86_64 / ARM64), or an optional Raspberry Pi 5 (`llama.cpp` + `Qwen3.5-4B-Q4_K_M.gguf` / `Qwen3.5-4B-Q8_0.gguf`)**.

> **No Raspberry Pi Required**: VCLbot runs natively on standard Mac & Linux laptops/desktops (`vclbot setup --local`), with an optional Raspberry Pi 5 Like-for-Like appliance profile (`vclbot setup --rpi5`).
>
> **Creator & Support Scope**: VCLbot was created and developed solely by **Huy B.**, Cyber Security Developer / Engineer (`vclbot about`). VCLbot is an independent engineering assistant and is not an official Fastly Support channel.

---

## System Architecture at a Glance

```mermaid
flowchart TD
    USER["User CLI Prompt: vclbot [OPTIONS] '<Prompt>' (or zero-arg Dashboard)"] --> GATE["Layer 1-2 Gate (<1ms): Meta ('about') & Fastly Scope Check"]
    GATE --> ROUTER["Pre-Compiled O(1) Router Index (<2ms) & 5-Layer Anti-Drift Classifier"]
    ROUTER --> SLICE["Optional .vcl Attachment (<=350 lines: Full | >350 lines: Smart Subroutine Slicing)"]
    ROUTER --> KVRESTORE["<1s Local KV Snapshot Restore (sk_*.bin) or Automatic First-Use Caching"]
    ROUTER --> EX["0-1 Word-Boundary Matched Atomic VCL Pattern (299 Verified Patterns)"]
    SLICE --> LLAMA["Local llama-server (Apple Metal 64k/128k q8_0/q8_0 or Pi 5 --no-mmap 3.64 GiB RSS)"]
    KVRESTORE --> LLAMA
    EX --> LLAMA
    LLAMA --> LINT["40+ Deep Subroutine-Scope, Arity, Protected-Header & Security Checks + Optional Fastly API"]
    LINT -- "0 Warnings" --> OUT["Scope-Aware Theme Stream (25+ Themes) + Optional -d Diff / -y Copy / --format / -o FILE"]
    LINT -- "Compiler/Safety Issue" --> REPAIR["1-Shot KV-Cached Auto-Repair Turn"]
    REPAIR --> OUT
```

---

## Wiki Chapters

| Chapter | What It Covers | Who Should Read It |
| :--- | :--- | :--- |
| **[01 — CLI Reference & Parameters](./01-CLI-Reference-and-Parameters.md)** | Progressive `--help` vs `--help-all`, `vclbot shell` (`-i`), `vclbot config`, all subcommands (`about`, `check-update`, `files`, `outline`, `fmt`, `view`, `diff`, `copy`, `save`, `kv`, `docs`, `simulate`, `theme`, `ctx`, `service`, `completion`), **short-flag mnemonics (`-v` Verbose Mode, `-b`/`-c`, `-C`, `-d`, `-r`, `-l`, `-e`, `-f`, `-M`, `-o`, `-t`, `-V`, `-x`, `-y`)**, `--debug`, `VCLBOT_*` env vars, and exit codes. | Every CLI user & automation author |
| **[02 — Architecture & KV-Cache Engine](./02-Architecture-and-KV-Cache-Engine.md)** | Pre-compiled O(1) routing across 15 domains, 37 guides & 299 patterns, **Dual-Tier Verbose KV Engine** (`<1s` KV hits in both `-b` and `-v` modes), `Qwen3.5` 3:1 Hybrid DeltaNet KV snapshots, Smart Subroutine Slicing, guardrails, and 1-shot KV-cached auto-repair. | Engineers integrating or operating VCLbot |
| **[03 — Fastly Mental Model for Better VCL](./03-Fastly-Mental-Model-for-Better-VCL.md)** | How Fastly's Varnish 2.1.5 FSM, Intra-POP Clustering, Origin Shielding + Directors, Compression/ESI, Private Cloud/Object Storage SigV4, NGWAF, ERL/Waiting Rooms, ContentGuard, AES/RS256/ES256, Fanout, Compute/Stores, and AI Gateway (`arc.fastly.app`) shape safer VCL. | Fastly engineers & learners (`LEARN / EXPLAIN`) |
| **[05 — Performance & Raspberry Pi 5 Tuning](./05-Performance-and-Raspberry-Pi-5-Tuning.md)** | Empirical **`2.49 GiB` RAM reduction (`6.12 -> 3.64 GiB` RSS via `--no-mmap` + 3 checkpoints)**, ARMv8.2 KleidiAI/LTO `llama.cpp` build, `-ctk q8_0 -ctv f16 -fa off`, `ngram-simple (n=5, m=12)`, `vclbot service install`, and live model benchmarks (`0.8b`–`7b`). | Raspberry Pi 5 & local-LLM operators |
| **[06 — Testing, Validation & Troubleshooting](./06-Testing-Validation-and-Troubleshooting.md)** | Complete list of 40+ enforced Fastly compiler, subroutine-scope & symbol lint checks, `vclbot outline`, `vclbot fmt`, `vclbot simulate`, `validate-fastly`, Fastly Fiddle workflow, and troubleshooting. | Operators & CI/CD teams |
| **[07 — Installation Guide & Comprehensive FAQ](./07-Installation-and-FAQ.md)** | 2-minute install for macOS Apple Silicon, Linux distros & optional Raspberry Pi 5 Like-for-Like, explicit `Qwen3.5-4B-Q4_K_M.gguf` model catalog, upgrading/uninstalling, and complete FAQ. | New users & evaluators |

---

## Complete 15-Domain Fastly Knowledge Architecture (`37` Guides & `299` Verified Patterns)

End users work directly inside **`../VCLfiles/`** (`vclbot files`, `vclbot outline <file.vcl>`, `vclbot fmt -w <file.vcl>`, `vclbot view <file.vcl>`, `vclbot -r <file.vcl> -d`, `vclbot -l <file.vcl>`, `vclbot simulate <file.vcl>`, `vclbot shell`). Under the hood, VCLbot routes every prompt across **15 specialized Fastly Edge Cloud domains**:

1. **`01-redirects-and-synthetic`** — Edge Redirects (`301`/`308`), `Host` Validation, Vanity URLs & `{tag"..."tag}` / `synthetic.base64` Responses
2. **`02-caching-stale-and-purging`** — TTLs, `stale_while_revalidate`, `stale_if_error`, `Surrogate-Key` Soft Purging & `beresp.{pci,hipaa}`
3. **`03-keys-vary-and-normalization`** — Cache Keys (`vcl_hash`), `querystring.*`, `Vary` Normalization, `setcookie.*` & Device Detection
4. **`04-origins-routing-and-resilience`** — Backends, Weighted/Fallback Directors, `fastly.try_select_shield`, Failover Restarts, S3/GCS/Object Storage SigV4 & Dynamic Snippets
5. **`05-clustering-shielding-and-streaming`** — Intra-POP Clustering, Origin/Media Shielding, Service Chaining, Request Collapsing, `do_stream`, Segmented Caching & `esi;` + `X-Compress-Hint`
6. **`06-ngwaf-and-edge-waf`** — Fastly Next-Gen WAF (SmartParse, Selective Mitigation, NLX, Deception, `X-SigSci-*`), API Discovery/Enforcement & Virtual Patching
7. **`07-edge-rate-limiting`** — Edge Rate Limiting (`ratecounter_increment` + `penaltybox` vs. `check_rate`), Stateless Virtual Waiting Rooms, `resp.tarpit` & NGWAF ARL
8. **`08-bot-management-and-acd-network`** — Bot Management (`fastly.bot.*` ContentGuard), `402` AI Monetization, Network Protect (`AS394192`), IP `acl`s, GeoIP & JA3/JA4
9. **`09-acd-clientside-csp-and-beacons`** — Client-Side Protection, Headless Detection, Stateless Proof-of-Work, PCI DSS 4.0.1 Payment Script Integrity & CSP Nonces
10. **`10-auth-mtls-jwt-and-hmac`** — Edge Authentication: mTLS, `HS256`/`RS256`/`ES256` JWTs, `crypto.{encrypt,decrypt}_base64` (`AES-GCM`), Signed URLs & Strict CORS
11. **`11-media-io-protocols-and-logging`** — Image Optimizer, Compute Fanout (`Grip-*`), WebSockets, gRPC, `0-RTT`, `early_hints`, `h3.alt_svc()` & OpenTelemetry `vcl_log`
12. **`12-unified-production-pipelines`** — Multi-Stage Defense-in-Depth Production Edge Blueprints (SaaS, E-Commerce, High-Security APIs)
13. **`13-ai-gateway-arc-and-semantic-cache`** — Edge AI Platform: Managed ARC (`arc.fastly.app`), AI Accelerator Semantic Caching (`ai.fastly.app`), Bedrock/Vertex, `llms.txt`/RSL & AI Firewall
14. **`14-fastly-platform-compute-and-observability`** — Fastly Compute (Wasm), Edge Data Stores (`KV`/`Config`/`Secret`), Fastly DNS (`AXFR` + `TSIG`) / Certainly TLS, Precision Path, `fastly.is_staging` & Observability
15. **`15-troubleshooting-and-diagnostics`** — Production Fastly Incident Diagnostics (`503 Unknown wasm backend error`, `503` `obj.response` matrix, `workspace.overflowed`, `Error 54113` loops, `421` mTLS coalescing, `_fs_ch_cp_*` bot loops, `Fastly-Cookie-Overflow`, post-cache CSP soft-purge & `HIT-PASS` debugging)
