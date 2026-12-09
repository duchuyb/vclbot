# Wiki 02 — Architecture, Routing & Local KV-Cache Engine

[<- Back to Wiki Home](./Home.md) | [Previous: CLI Reference](./01-CLI-Reference-and-Parameters.md) | [Next: Fastly Mental Model ->](./03-Fastly-Mental-Model-for-Better-VCL.md)

How VCLbot routes requests, manages `Qwen3.5` hybrid KV-cache snapshots locally, compacts reference VCL patterns, and verifies generated code.

---

## 1. Hardware-Tiered Local Runtime

VCLbot runs locally against `llama-server` on `127.0.0.1:8080` and selects parameters automatically from host hardware:

| Layer | macOS Apple Silicon (`>=16 GB` RAM) | Desktop Linux (`>=16 GB` RAM) | Raspberry Pi 5 / Compact Linux (`<=8.5 GB` RAM) |
| :--- | :--- | :--- | :--- |
| **System & Domain Prefix** | Pre-warmed in `sk_*.bin` (Brief) and `skv_*.bin` (`-v`) | Pre-warmed in `sk_*.bin` / `skv_*.bin` | Pre-warmed in `sk_*.bin` (`<1s` disk restore) |
| **Reference Pattern** | `0` (`LEARN / EXPLAIN` or `-x`) or `1` compacted VCL pattern | `0` or `1` compacted VCL pattern | `0` or `1` compacted VCL pattern (`~150–240` tok) |
| **Context & Compute** | Metal GPU (`-ngl 99 -fa on`), `64k` (`128k` on `>2,500`-line VCL), `q8_0/q8_0` KV, `-b 4096 -ub 2048` | Prebuilt CPU engine, `32k` ctx, `q8_0/f16` KV | `16k` ctx, `--no-mmap`, `3` checkpoints (`3.64 GiB` RSS), KleidiAI `sdot` |
| **Recommended Mode** | Brief (`-b`) and Verbose (`-v`) | Brief (`-b`) and Verbose (`-v`) | Brief (`-b`, default) |

---

## 2. Deterministic Request Routing (`<2ms`)

Instead of spending an extra LLM round-trip to classify prompts or scanning hundreds of Markdown files on startup, VCLbot loads a pre-compiled router index covering **15 domains**, **37 Fastly guides and troubleshooting runbooks**, and **299 verified VCL patterns**:

1. **Scope & Task-Mode Classification (`<1ms`)**:
   - Authorship, version, and bug-report template prompts resolve directly in Python (`0` LLM calls).
   - Off-topic prompts unrelated to Fastly, VCL, HTTP, TLS, CDN, or Edge Security return a brief scope notice rather than fabricating unrelated VCL.
   - Prompts are classified into `DESIGN / GENERATE`, `LEARN / EXPLAIN` (`OVERVIEW` vs. pointed `DIRECT_QA`), `REVIEW / SUGGEST`, `REVIEW / AUDIT`, `DEBUG`, or `TROUBLESHOOT` (for operational symptoms such as `503 Unknown wasm backend error`, `Error 54113`, `421 Misdirected Request`, `_fs_ch_cp_*` loops, `Fastly-Cookie-Overflow`, or `HIT-PASS`).
2. **Domain Selection (`15` Domains)**:
   - Scores weighted domain regexes alongside guide and skill keywords to select the primary domain (`14-fastly-platform-compute-and-observability` for general platform questions), appending compact secondary guardrails only when a second domain also scores strongly (`>= 24`).
3. **Reference Pattern Pinning & Compaction (`299` Patterns)**:
   - High-risk compiler traps pin directly to canonical verified patterns — e.g., sub-10-RPS per-minute limits (`erl_020_rpm`), country/GeoIP fencing (`me_07` for pure `client.geo.country_code` checks; `geo_acl_01` when combined with an IP/CIDR `acl` allowlist), NGWAF + JA4 (`ngwaf_ja4_01`), custom directors + Origin Shielding (`tf_shield_dir_01`), and S3/Object Storage SigV4 (`tf_s3_sign_01`).
   - Before attachment, non-executable prose and inline comments are stripped while preserving 100% of executable VCL, `#FASTLY <hook>` macros, heredocs, and concise `>` math/compiler callouts.

---

## 3. Local KV-Cache Snapshots (`vclbot kv`)

### Local LLM KV-Cache vs. Fastly Compute KV Store
- **`vclbot kv` (Local LLM State)**: Stores `llama.cpp` transformer `Key`/`Value` attention tensors and `Qwen3.5` Gated-DeltaNet recurrent state snapshots in `~/.cache/vclbot/kv-cache/` (`0700`) so `llama-server` skips re-evaluating static Fastly rules.
- **Fastly Compute KV Store**: Fastly's distributed edge key-value store for WebAssembly services (`fastly:kv-store`, covered in Domain `14`).

### Why `Qwen3.5` Uses Exact Prefix Snapshots
`Qwen3.5` uses a **3:1 hybrid architecture** (24 Gated-DeltaNet recurrent layers interleaved with 8 Grouped-Query Attention layers). Unlike pure attention models that can truncate KV slots to any arbitrary token boundary in `0ms`, recurrent DeltaNet layers can only roll back to discrete `--ctx-checkpoints`. VCLbot solves this with two snapshot tiers:

```text
Brief Mode:   |<-- sk_<model>_<kv>_<domain>_<sha256>.bin (~2,600-3,000 tok) -->|<-- Pattern + Prompt (~200-450 tok) -->|
Verbose (-v): |<-- skv_<model>_<kv>_<domain>_<sha256>.bin (~3,200-3,600 tok) ->|<-- Pattern + Prompt (~250-500 tok) -->|
```

- **First-Use Auto-Warming**: On the first query in a cold domain, VCLbot evaluates the domain prefix once at exact chat-template alignment, saves `sk_*.bin` (or `skv_*.bin` in `-v`) locally, and streams the answer. Subsequent queries in that domain restore the prefix in **`<1s`**.
- **Automatic Invalidation & Orphan Pruning**: Snapshot filenames include a SHA-256 digest of their exact prefix inputs; upgrades automatically ignore superseded hashes and prune stale `sys_*.bin`, `sk_*.bin`, and `skv_*.bin` files.
- **Cache Commands**: `vclbot kv status | warm-hot | warm-all | max <N> | prune | clear`.

---

## 4. Post-Generation Verification & 1-Shot Auto-Repair

Every LLM response passes through a deterministic post-processing and verification pipeline before completion:
1. **Deterministic Normalization (`<1ms`)**: Relocates misplaced top-level `#FASTLY <hook>` macros inside their matching `sub vcl_<hook> {` block and hoists trailing top-level declarations (`acl`, `table`, `backend`, `probe`, `director`, `ratecounter`, `penaltybox`) above `sub` blocks.
2. **40+ Static Fastly Compiler & Drift Checks**: Rejects Varnish 3/4–7 syntax (`vcl 3.0;`, `vcl 4.0;`, `vcl_synth`), invalid namespaces (`penaltybox.has`/`add`), Protected Header mutations, subroutine-scope violations, non-IP `acl` entries, `/24` GeoIP subnet-enumeration loops, broken JSON heredocs, unsolicited code blocks in `LEARN / EXPLAIN`, and hardcoded secrets.
3. **1-Shot KV-Cached Auto-Repair**: If any check fails (unless `--no-auto-fix` is set), VCLbot sends the exact error list back against the warm KV slot and replaces the draft with a verified fix.
