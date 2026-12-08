# Wiki 02 — Architecture, Routing & Local KV-Cache Engine

[<- Back to Wiki Home](./Home.md) | [Previous: CLI Reference](./01-CLI-Reference-and-Parameters.md) | [Next: Fastly Mental Model ->](./03-Fastly-Mental-Model-for-Better-VCL.md)

This page explains how VCLbot achieves **cloud-grade Fastly VCL accuracy on an 8 GB Raspberry Pi 5 CPU** (`3.64 GiB` RSS, `<40ms` CLI startup, `<1s` KV restore) without context overflow, pretraining hallucinations, or multi-minute prompt re-evaluation.

---

## 1. Local Hardware-Aware Context Architecture

VCLbot runs **100% locally** on your machine via managed `llama-server` (`127.0.0.1:8080`), automatically adapting its memory and compute profile to your hardware:

| Dimension | macOS Apple Silicon / Desktop Linux (`>=16 GB` RAM) | Raspberry Pi 5 / Low-RAM Linux (`<=8.5 GB` RAM) |
| :--- | :--- | :--- |
| **System Specification** | Compact Fastly System Specification (~1,400 tok, pre-warmed in `sys_*.bin`) | Compact Fastly System Specification (~1,400 tok, pre-warmed in `sys_*.bin`) |
| **Domain Knowledge & Rules** | 1 matched Domain Skill + mapped Fastly guides (pre-warmed in `sk_*.bin`, `<1s` restore) + dynamic `VERBOSE_DEEP_DIVE` reference specs when `-v` is active | 1 matched Domain Skill + mapped Fastly guides (pre-warmed in `sk_*.bin`, `<1s` restore) + dynamic `VERBOSE_DEEP_DIVE` reference specs when `-v` is active |
| **Atomic Reference Patterns** | `0` patterns (`LEARN / EXPLAIN` or `-x`) or `1` compacted single-method VCL pattern (`~160–260` tok) | `0` patterns (`LEARN / EXPLAIN` or `-x`) or `1` compacted single-method VCL pattern (`~160–260` tok) |
| **Context & Acceleration** | Apple Silicon Metal (`64,536`–`131,072` ctx, `-ngl 99 -fa on`, `q8_0/q8_0` KV, P-cores, `-b 4096 -ub 2048`) or Desktop Linux (`32,768` ctx) -> **`<1.5s–8s` TTFT** | `16,384` ctx (auto-expands to `32,768` on `>40 KB` VCL), `--no-mmap` + `3` ckpts (`3.64 GiB` RSS) -> **`~5–16s` TTFT** |

---

## 2. Pre-Compiled O(1) Router Index & Guardrail Engine (`<2ms`)

Calling an LLM router just to pick documentation would cost 30–60 seconds on a Raspberry Pi CPU, and opening hundreds of files on startup would add disk latency. Instead, VCLbot loads a **pre-compiled router index** (`1` single parsed JSON structure covering all **15 domain skills**, **37 Fastly guides/runbooks**, and **299 verified patterns**) and routes in **`<2 milliseconds`**:

### Stage 1 — Domain Skill Selection (`15` Domains + `TROUBLESHOOT` Mode)
1. Combines weighted high-precision regex triggers (`6`–`10`) with domain keywords compiled from all **15 domain skills** and **37 Fastly architecture, product, and incident-troubleshooting guides** (`weight = 8`).
2. Detects live operational error symptoms (`503 Unknown wasm backend error`, `Error 54113`, `workspace.overflowed`, `421 Misdirected Request`, `_fs_ch_cp_*` challenge loops, `Fastly-Cookie-Overflow`, `HIT-PASS`) and activates **`TROUBLESHOOT`** mode (`15-troubleshooting-and-diagnostics`).
3. Selects the top `1` primary skill (`14-fastly-platform-compute-and-observability` for generic conceptual Fastly questions) and injects compact secondary cross-domain guardrails when a second Fastly domain scores `>= 24`.

### Stage 2 — Atomic Pattern Selection (`299` Static-Verified Fastly VCL Patterns)
1. Applies deterministic **precision pins** for high-stakes Fastly compiler traps and official patterns:
   - `20 req/min` / RPM rate limits -> `erl_020_rpm` (teaches the `<10 RPS` `ratecounter_increment` rule)
   - Country / GeoIP blocking -> `geo_acl_01` (separates IP-only `acl` from `client.geo.country_code`)
   - Banlist / CIDR negation -> `acl_ban_01`
   - NGWAF + JA3/JA4 / Credential stuffing -> `ngwaf_ja4_01`, `tf_erl_ja4_01`
   - Private S3 / GCS / Object Storage SigV4 -> `tf_s3_sign_01` (`bereq.awsv4_sign_with_keys`), `fsl_135` (`digest.awsv4_hmac`)
   - Stateless Virtual Waiting Room / Tarpit -> `fsl_140`, `fsl_116` (`resp.tarpit`)
   - Asymmetric JWT (`ES256` / `RS256`) & `AES-GCM` -> `tf_jwt_es256_01` (`digest.ecdsa_verify`), `fsl_071` (`digest.rsa_verify`), `tf_crypto_aes_01`
   - Compute Fanout chaining / Compression + ESI -> `tf_fanout_chain_01`, `tf_compress_esi_01`
   - Custom `director` + Origin Shielding -> `tf_shield_dir_01` (`fastly.try_select_shield`)
   - Semantic cache / ARC / AI Firewall -> `tf_ai_cache_01`, `tf_arc_01`, `tf_aifw_01`
2. Scores all 292 candidate patterns by matching non-stopword prompt keywords against pre-indexed `title`, `summary`, `entitlements`, and `keywords` (`+5` per token) plus body matches (`+1` per token). If zero domain keywords match, VCLbot attaches **`0` patterns** rather than polluting context with an unrelated snippet—and because reference patterns attach *after* the pre-warmed skill prefix, having 292+ patterns adds **`0` tokens** to KV snapshots!
3. Packs patterns greedily only while `used_tokens + example_tokens <= input_budget`, guaranteeing **user-supplied `.vcl` is never truncated**.

### Stage 3 — 5-Layer Anti-Drift & Targeted Niche Q&A Engine
To guarantee small quantized local models (`Qwen3.5-4B` with `thinking=off`) never hallucinate unsolicited VCL blocks on conversational, niche, or off-topic prompts:
1. **Layer 1 (`vclbot about` & Meta Responder)**: Standalone authorship, version, and bug-reporting queries execute deterministically in Python (`<1ms`, `0` LLM calls).
2. **Layer 2 (Off-Topic Fastly Scope Gate)**: Rejects completely non-Fastly/non-edge prompts in `<1ms` before skill fallback.
3. **Layer 3 (`OVERVIEW` vs. `DIRECT_QA` + Targeted Stdlib Grounding)**: Routes all interrogatives and non-imperative `?` questions (including `-C` follow-ups) to `LEARN / EXPLAIN` (`0` attached VCL patterns). Pointed/niche questions use a topic-locked `DIRECT_QA` prompt and extract **only** the matching function signatures from the Fastly VCL standard library catalog (expanding shorthands like `digest.hash_{...,md5,...}` -> `digest.hash_md5` for `3.8x` faster Pi 5 prefill) alongside exact platform byte limits (`32 KB` `Cookie`, `8 KB` URL/body).
4. **Layer 4 (Zero-Overlap Pattern Suppression)**: Filters generic VCL syntax tokens (`set`, `req`, `resp`, `http`, `header`) so novel VCL tasks never copy unrelated examples.
5. **Layer 5 (Minimalist `[CONCISE MODE]`)**: Instructs the model to emit **only** the exact subroutines and declarations requested by the prompt without enumerating unrequested `acl`/`ratecounter` objects.

---

## 3. Two-Tier Hybrid KV-Cache Snapshot Engine (`vclbot kv`)

### Disambiguation: Local LLM Attention KV-Cache vs. Fastly Compute KV Store
Because *"KV"* appears in both AI inference and edge computing, keep the distinction crystal clear:
- **VCLbot's Local LLM KV-Cache (`vclbot kv`)**: Stores `llama.cpp` neural transformer `Key`/`Value` attention matrices and `Qwen3.5` Gated-DeltaNet recurrent layer states on your local machine so `llama-server` can skip re-evaluating static Fastly documentation tokens.
- **Fastly Compute KV Store**: Fastly's globally distributed edge key-value storage product accessed by WebAssembly Compute services via `fastly:kv-store` (covered conceptually in **Skill `14`**).

### Why `Qwen3.5-4B` Requires Exact Prefix Snapshots
`Qwen3.5-4B` uses a **3:1 Hybrid Architecture**: 24 Gated-DeltaNet linear-attention (recurrent state) layers interleaved with 8 standard Grouped-Query Attention (GQA) layers across 32 blocks.
- Standard GQA transformers (`Qwen2.5-Coder`) can truncate an in-RAM KV slot backwards to any Longest Common Prefix (LCP) in `0.0ms`.
- Hybrid recurrent layers (`Qwen3.5` DeltaNet) **cannot roll recurrent state backwards arbitrary tokens** beyond discrete `--ctx-checkpoints` (`3` checkpoints every `1,024` tokens on 8 GB Pi 5). Saving exact chat-template boundary snapshots (`sk_*.bin`) allows VCLbot to jump straight to token ~2,400 in `<1s`!

```text
|<-------------------- Pre-Warmed in sk_<model>_q8_0_f16_<skill>_<sha256>.bin (~2,000-2,600 tok) ------------------>|<-- Uncached (~80-350 tok) -->|
+--------------------------------------+-----------------------------------------------+----------------------------+------------------------------+
| <|im_start|>system                   | <|im_start|>user                              | ### Domain Rules: ...      | ### Reference Pattern (0..1) |
| Compact Fastly System Specification  | #### Fastly Architecture & Product Guides     | (Matched Domain Guardrails)| + Optional Attached VCL      |
| <|im_end|>                           |                                               | ---                        | + ## User Request            |
+--------------------------------------+-----------------------------------------------+----------------------------+------------------------------+
|<-- Tier 1: sys_*.bin (~1,350 tok) -->|
```

### Why `.bin` Snapshots Are Generated Locally on Your Hardware (Never Downloaded)
1. **Payload Size (`~1.7 GiB` vs. `~300 KB`)**: Each `q8_0/f16` + DeltaNet recurrent state snapshot is `~110–130 MiB` (`~1.7 GiB` across 14 skills—almost as large as the LLM `.gguf` itself, and floating-point/quantized state tensors compress by `<7%`).
2. **Strict Local Hardware & Model Coupling**: `llama.cpp` slot state files are strictly bound to your active `.gguf` model (`Qwen3.5-4B`, `Qwen2.5-Coder-3B`, `1.5B`, `0.8B`, `7B`), KV quantization (`-ctk q8_0 -ctv f16`), and checkpoint geometry. Generating them on your local `llama-server` guarantees 100% binary compatibility across ARM64 Raspberry Pi 5, x86_64 Linux, and Apple Silicon.

### End-to-End User KV Lifecycle & `vclbot kv` Commands
1. **Automatic First-Use Caching (`VCLBOT_AUTO_SKILL_WARM=1`)**: If you query a Fastly domain whose `sk_*.bin` snapshot does not exist on disk yet, VCLbot evaluates the domain prefix once at exact chat-template alignment (`f_keep = 1.000`), saves `sk_<model>_q8_0_f16_<skill>_<sha256>.bin` locally (`chmod 0700` cache directory), and immediately streams your answer. Every subsequent query in that domain restores from disk in **`0.2–0.9s`**!
2. **Automatic Upgrade Invalidation**: Because every `.bin` filename embeds a 12-hex SHA-256 digest of its exact specification + domain rules, upgrading VCLbot automatically ignores stale `.bin` files, builds fresh ones only for domains that changed, and prunes superseded `.bin` files.
3. **Interactive Management (`vclbot kv`)**:
   - `vclbot kv status` — Shows active cache directory, per-model snapshot counts (`X/14`), disk MiB used, and your LRU cap.
   - `vclbot kv warm-hot` — Pre-warms the **top 5 most common Fastly skills** (`01` Redirects, `02` Caching, `04` Origins/S3, `06` NGWAF, `07` ERL — `~580 MiB` total).
   - `vclbot kv warm-all` — Pre-warms all `14/14` domain skills for your active model.
   - `vclbot kv max 8` — Caps retained skill snapshots per model to `8` (`~950 MiB`) via automatic LRU eviction (`vclbot kv prune` / `vclbot kv clear` to reclaim space immediately).

---

## 4. Lossless Pattern Compaction (`compact_example_body`)

Reference patterns carry full architectural notes and validation checklists, which would add ~400–600 uncached tokens (~30s on Pi 5) if sent verbatim. Before attaching a reference pattern locally, VCLbot strips non-executable prose and `#`/`//` comments (preserving `#FASTLY <hook>` macros, URLs with `#anchors`, and `{tag"..."tag}` / `{"..."}` heredocs) **while keeping two things 100% intact**:
1. Every line of executable Fastly VCL.
2. Single-line **`>` blockquote callouts** under `## Intent & Overview` (such as `> **Critical Fastly acl Rule**: Fastly acl blocks ONLY accept IPv4/IPv6 literals...` or `> **Critical ERL Math Rule**: 20 req/min = 0.33 RPS...`), keeping subtle compiler/math guardrails right beside the code!

---

## 5. Post-Generation Static Linter & 1-Shot KV-Cached Self-Repair

Every response returned by an LLM passes through VCLbot's deterministic static Fastly compiler & security gate:
1. **Task-Mode Gate**: Flags unsolicited ```` ```vcl ```` blocks if `task_mode == "LEARN / EXPLAIN"`.
2. **40+ Compiler, Scope, Arity & Security Checks**: Validates Varnish 2.1.5 syntax, 10 Compile-Time Protected Headers, per-subroutine variable scopes (`beresp.*`, `bereq.*`, `obj.*`, `resp.*`) and legal FSM exits, built-in function arity/bounds (`ratelimit.check_rate`, `digest.awsv4_hmac`, `resp.tarpit`), block-top `declare local var.<name> <TYPE>;`, IP-only top-level `acl` CIDRs, `{tag"..."tag}` / `"}` JSON heredocs, and secret hygiene.
3. **Fast 1-Shot Auto-Repair**: If any issue is found (and `--no-auto-fix` is not set), VCLbot appends the draft + exact compiler error bullets onto the **already-warm KV slot** (evaluating only the ~120-token repair turn, **not** the 2,400-token prefix again!) and streams a clean, verified fix.
