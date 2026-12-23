# Wiki 02: Architecture, Routing & Local KV-Cache Engine

[<- Back to Wiki Home](./Home.md) | [Previous: CLI Reference](./01-CLI-Reference-and-Parameters.md) | [Next: Fastly Mental Model ->](./03-Fastly-Mental-Model-for-Better-VCL.md)

How VCLbot routes requests, manages `Qwen3.5` hybrid KV-cache snapshots locally, compacts reference VCL patterns, and verifies generated code.

---

## 1. Hardware-Tiered Local Runtime

VCLbot runs locally against `llama-server` on `127.0.0.1:8080` and selects parameters automatically from host hardware:

| Layer | macOS Apple Silicon (`>=16 GB` RAM) | Desktop Linux / Windows 11 (`>=16 GB` RAM) | Raspberry Pi 5 / Compact Host (`<=8.5 GB` RAM) |
| :--- | :--- | :--- | :--- |
| **System & Domain Prefix** | Pre-warmed in `sk_*.bin` (Brief) and `skv_*.bin` (`-v`) | Pre-warmed in `sk_*.bin` / `skv_*.bin` | Pre-warmed in `sk_*.bin` (`<1s` disk restore) |
| **Reference Pattern** | `0` (`LEARN / EXPLAIN` or `-x`) or `1-2` compacted patterns | `0` or `1-2` compacted patterns | `0` or `1` compacted pattern (`~150-240` tok) |
| **Context & Compute** | Metal GPU (`-ngl 99 -fa on`), `64k` (`128k` on `>2,500`-line VCL), `q8_0/q8_0` KV, `-b 4096 -ub 256`, `--cache-ram 2048` | Prebuilt CUDA (`-ngl 99`) or CPU engine, `32k` ctx, `q8_0/f16` KV | `16k` ctx, `--no-mmap`, `3` checkpoints (`3.64 GiB` RSS), KleidiAI `sdot` |
| **Recommended Mode** | Brief (`-b`) and Verbose (`-v`) | Brief (`-b`) and Verbose (`-v`) | Brief (`-b`, default) |

---

## 2. `<1ms` 4-Gear Prompt Optimizer & Deterministic Request Routing (`<2ms`)

Instead of spending an extra LLM round-trip to classify prompts or scanning hundreds of Markdown files on startup, VCLbot runs a `<1ms` smart Fastly Prompt Optimizer (`on` default | `off`, zero KV-cache prefix eviction) and loads a pre-compiled router index covering **15 domains**, **41 Fastly guides and troubleshooting runbooks**, and **335 verified VCL and NGWAF patterns**:

1. **Smart Clarity Detector & Prompt Optimizer (`<1ms`)**:
   - **Untouched Pass-Through**: A 5-signal clarity check leaves already-clear Fastly requests and code/audit inputs untouched (`0` added tokens).
   - **Cleaned (Paste & Typo Hygiene)**: Strips pasted shell/PowerShell wrappers, Slack `>` quotes, ANSI codes, and smart quotes, repairs typos and shorthand (`redierct` -> `redirect`, `20req/per min` -> `20 req/min`, `sigsci` -> `Next-Gen WAF (SigSci)`), maps everyday phrasing (`origin down`, `cache busting`, `private s3`) to Fastly primitives, and flags unspecified parameters as configurable placeholders in `-v` mode.
   - **Optimized (Concise Clarification & Trap Rescue)**: Condenses rambling conversational phrasing, clarifies 1-4 word fragments (`"https redirect"`, `"s3 sigv4"`, `"hsts preload"`), vague incident symptoms, pasted Fastly debug headers, and multi-requirement prompts, and resolves imprecise Fastly quota/scope/security requests (`check_rate` `<10 RPS`, `Set-Cookie` Hit-for-Pass, country codes in `acl`, `OPTIONS` preflight challenges, `>8 KB` request bodies, Protected Headers, and misplaced `early_hints`/`bereq.*_timeout`/`resp.tarpit`) into concise Fastly specifications, displaying a 1-line TTY indicator when active.
   - Authorship, version, and bug-report template prompts resolve directly in Python (`0` LLM calls), off-topic prompts return a brief scope notice, and requests classify into `DESIGN / GENERATE`, `LEARN / EXPLAIN` (`OVERVIEW` vs. `DIRECT_QA`), `REVIEW / SUGGEST`, `REVIEW / AUDIT`, `DEBUG` (including inline broken VCL snippets), or `TROUBLESHOOT`.
2. **Domain Selection (`15` Domains)**:
   - Scores weighted domain regexes alongside guide and skill keywords to select the primary domain (`14-fastly-platform-compute-and-observability` for general platform questions), appending compact secondary guardrails only when a second domain also scores strongly (`>= 24`).
3. **Reference Pattern Pinning & Compaction (`335` Patterns)**:
   - High-risk compiler traps pin directly to canonical verified patterns (for example, sub-10-RPS per-minute limits via `erl_020_rpm`, country/GeoIP fencing via `me_07` or `geo_acl_01` with an IP/CIDR `acl` allowlist, NGWAF + JA4 via `ngwaf_ja4_01`, custom directors + Origin Shielding via `tf_shield_dir_01`, and S3/Object Storage SigV4 via `tf_s3_sign_01`).
   - Before attachment, non-executable prose and inline comments are stripped while preserving executable VCL, `#FASTLY <hook>` macros, heredocs, and concise `>` math/compiler notes.

---

## 3. Local KV-Cache Snapshots (`vclbot kv`)

### Local LLM KV-Cache vs. Fastly Compute KV Store
- **`vclbot kv` (Local LLM State)**: Stores `llama.cpp` transformer `Key`/`Value` attention tensors and `Qwen3.5` Gated-DeltaNet recurrent state snapshots in `~/.cache/vclbot/kv-cache/` (`0700`) so `llama-server` skips re-evaluating static Fastly rules.
- **Fastly Compute KV Store**: Fastly's distributed edge key-value store for WebAssembly services (`fastly:kv-store`, covered in Domain `14`).

### Why `Qwen3.5` Uses Exact Prefix Snapshots
`Qwen3.5` uses a **3:1 hybrid architecture** (24 Gated-DeltaNet recurrent layers interleaved with 8 Grouped-Query Attention layers). Unlike pure attention models that can truncate KV slots to any arbitrary token boundary in `0ms`, recurrent DeltaNet layers can only roll back to discrete `--ctx-checkpoints`. VCLbot solves this with exact prefix snapshot tiers tailored to host RAM fidelity:

```text
Full Fidelity (>=16 GB Apple Silicon / Desktop, e.g. Qwen3.5-9B at 64k ctx):
  Base Default: |<-- sys_*.bin (~7,677 tok, ~278 MiB on 9B) -->|<-- Domain + Pattern + Prompt (~2,900-6,860 tok) -->|
  Brief (-b)  : |<-- sk_*.bin  (~9,245-10,366 tok, ~422 MiB) ->|<-- Pattern + Prompt (~820-1,360 tok) ------------->|
  Verbose (-v): |<-- skv_*.bin (~12,307 tok, ~498 MiB) ------->|<-- Pattern + Prompt (~2,230 tok) ----------------->|

Constrained Fidelity (<=8.5 GB Raspberry Pi 5 / Compact CPU):
  Brief (-b)  : |<-- sk_*.bin  (~2,600-3,000 tok) ------------>|<-- Pattern + Prompt (~200-450 tok) --------------->|
  Verbose (-v): |<-- skv_*.bin (~3,200-3,600 tok) ------------>|<-- Pattern + Prompt (~250-500 tok) --------------->|
```

- **Minimal Default (`base-only`) & Optional Higher Tiers**: By default, VCLbot maintains only the `sys_*.bin` base snapshot (`0.27 GiB` on `9b`, cutting Brief finish time by `2.65x` without writing multi-GB files unprompted). SSD-to-RAM/Metal snapshot restoration takes **`92-200 ms`** (`0 ms` on consecutive in-RAM turns with `--cache-ram 2048`), leaving only the uncached dynamic suffix to prefill. Users who want faster prefill can opt into `vclbot kv warm-mru` (`1.51 GiB` on `9b`), `vclbot kv warm-hot` (`2.75 GiB` -> **`6.14x`** Brief finish in `17.7s`), `vclbot kv warm-all` (`6.45 GiB`, all 15 Brief domains), or `vclbot kv warm-max` (`13.74 GiB`, all 15 Brief + `-v` domains). See **[Wiki 05: KV-Cache Store Benchmark and Tier Guide](./05-Performance-and-Raspberry-Pi-5-Tuning.md#4-kv-cache-store-benchmark-and-tier-guide)** for the full stage-by-stage benchmark.
- **Automatic Invalidation & Multi-Model Orphan Pruning**: Snapshot filenames include a SHA-256 digest of their exact prefix inputs; upgrades and `vclbot kv prune` automatically purge superseded `sys_*.bin`, `sk_*.bin`, and `skv_*.bin` hashes across all installed `.gguf` models.
- **Cache Commands**: `vclbot kv status | warm-mru | warm-hot | warm-all | warm-max | budget [GiB|auto] | max <N> | prune | clear | --help`.

---

## 4. Post-Generation Verification & 3-Stage Auto-Repair

Every LLM response passes through a deterministic post-processing and verification pipeline before completion:
1. **Stage 1 Streaming Guard & Stage 2 AST Normalization (`<2ms`)**: Aborts fatal Varnish-4 syntax mid-stream, relocates misplaced `#FASTLY <hook>` macros inside `sub vcl_<hook> {`, and hoists trailing top-level declarations (`acl`, `table`, `backend`, `probe`, `director`, `ratecounter`, `penaltybox`) above `sub` blocks.
2. **70+ Static & Semantic Fastly Compiler, `/ngwaf/v1` & Security Checks + VCLbot Sentinel Gate**: Rejects Varnish 3/4-7 syntax (`vcl 3.0;`, `vcl 4.0;`, `vcl_synth`), invalid C-style `\"` escapes inside Fastly `"..."` strings, nonexistent `fastly.ssl` / `header.get_all`, Protected Header mutations, subroutine-scope violations, Shield-unsafe `resp.tarpit` calls, broken `5xx` `stale_if_error` blocks without `deliver_stale`, invalid `/ngwaf/v1` schemas (`"requestheader"`, `"ip"` vs. non-IP lists, `site.*` in Account rules), non-IP `acl` entries, broken JSON heredocs, and hardcoded secrets. When `-F` (`--fiddle-verify`) or `vclbot sentinel --diagnose` is active, VCLbot also executes generated VCL through **VCLbot Sentinel**'s `<10ms` two-tier POP EFSM (`128 KB` bump-arena tracker + Cashier Delivery/Storage RPC + stateful ERL & JSON schema gates) before completing.
3. **Stage 3 Clean-Slate KV-Cached Auto-Repair**: If any check fails (unless `--no-auto-fix` is set), VCLbot executes a Clean-Slate Turn-2 repair against the warm KV slot gated by a monotonic quality check.
