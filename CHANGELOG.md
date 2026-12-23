# Changelog

All notable public releases of **VCLbot** are documented in this file. VCLbot follows Semantic Versioning (`MAJOR.MINOR.PATCH`).

---

## [1.10.0] - 2026-12-22

### VCLbot Sentinel Workbench (`sentinel web | shell`, `-S`, `-W`), Gemini/`agy` Interactive Cockpit, Zero-Credential Isolation & Supply-Chain Hardening
- **Zero Fastly Credentials or Account Access & Retirement of `<= v1.9.12` Releases**:
  - Removed the legacy `vclbot validate-fastly` / `--validate-fastly` command so VCLbot reads **zero** Fastly API tokens (`FASTLY_API_TOKEN` / `FASTLY_SERVICE_ID`) and has **zero** access to any Fastly customer account (users upgrading from `<= v1.9.12` should run `vclbot upgrade`, unset `FASTLY_API_TOKEN` / `FASTLY_SERVICE_ID`, and revoke/delete any tokens previously created for `validate-fastly`).
  - Retired all `<= v1.9.12` releases, enforced fail-closed SHA-256 verification on all Qwen3.5 GGUF models and pinned `llama.cpp` (`b13638`) prebuilt binaries, and added automatic `.zip.sha256` verification to Windows `install.ps1`.
- **Interactive Clickable CDN-Aligned Sentinel Workbench (`vclbot sentinel web | shell`, `-S` / `-vFS`, `-W`) & M4 `9b` Default**:
  - Added clickable 1:1 Fastly CDN lifecycle nodes (`init`, `vcl_recv`, `#FASTLY recv` NGWAF Wasm, `vcl_hash`, `vcl_hit`, `vcl_miss`, `vcl_pass`, `Origin`, `vcl_fetch`, `vcl_error`, `vcl_deliver`, `vcl_log`), side-by-side reactive request & custom header cards, inline `/ngwaf/v1` rule evaluation at `#FASTLY recv` (`200` vs. `403` JA3/JA4 proofs), sequential per-request `5x2` ASCII state-machine animations (`[r]`, `[p]`, `[s]` speed presets, `←`/`→` hop scrubbing), and restored `9b` auto-selection (`vclbot switch auto`) on `>=24 GB` Apple Silicon Macs.
- **Unified Gemini CLI & `agy` Interactive Shell Cockpit (`vclbot` / `vclbot shell`)**:
  - Added zero-arg interactive entry, `-i "<prompt>"`, `-p`, `--settings`, framed `ShellComposer` (`/` & `@` fuzzy menus, `?` shortcuts, `Tab` ghost prefill, `Ctrl+R` in-place Prompt Optimizer & `/artifact` picker, `<5ms` lint-badged Bracketed Paste), live `/config` (`/settings`) dialog, `/btw`, `/grill-me`, `/learn`, `/rewind`, `/fork`, `/resume`, `/compact`, Clean TTY Code Cards, `OSC 8` links, and `OSC 9;4` terminal progress.
- **VCLbot Sentinel - 100% Fastly POP & Fiddle Wire-Parity Baseline (`vclbot sentinel` / `vclbot simulate`)**:
  - Introduced **VCLbot Sentinel**, a zero-dependency, `<10ms` local Fastly POP Extended Finite-State Machine (EFSM) modeling Fastly's `fastly-vclc` lexer (`%XX` compile-time decoding in `"..."`, raw `{tag"..."tag}` heredocs), tri-state `NULL`/`""`/populated `STRING` semantics, RFC 1123 `TIME` coercion, inline CIDR matching, token-list (`Vary`) vs. key-value (`Cookie`, `Cache-Control:max-age`) `:subfield` serialization, `128 KB` (`131,072` B) non-reclaiming thread bump-arena workspaces (`ESESOOM` and `ERROR-LOSTHDR`), multi-instance case-preserving HTTP/1.1 vs. lowercased HTTP/2 and HTTP/3 headers, Cashier Delivery-to-Storage RPC state isolation (`MISS-CLUSTER`, `HIT-CLUSTER`), `\x00`-delimited SHA-256 `vcl_hash` digests, 6-tier TTL precedence (`120s -> 3600s` in `#FASTLY fetch`), automatic `Surrogate-Control` and `Surrogate-Key` stripping, `HIT-SYNTH` (`<400`) vs. `ERROR` (`>=400`) `X-Cache` mapping, `200`-variant `Vary` LRU eviction, `probe` rolling windows, `fallback`/`random`/`hash` directors, OpenSSL `EVP_aes_256_gcm` `crypto.*` (`16`-byte trailing GCM tag, `EBADDECRYPT`), and `bereq.awsv4_sign_with_keys` (`PUT`/`POST` `UNSIGNED-PAYLOAD` and query-string canonicalization).
  - Supports Fastly Fiddle's full input and test surface locally (`F_origin_0..4`, `F_origin_unhealthy`, `https://self` loopback chaining, composable `http-me.fastly.dev` `/cache=0,no-store` directives, `-L`/`--follow-redirects`, conditional `304 Not Modified` / `HIT-REFRESH`, `notMatches` assertions, microsecond `attribs.ttl`, and Fiddle's exact 11 `insights[]` slugs).
- **Beyond Fastly Fiddle - Exclusive VCLbot Sentinel Capabilities (`--diagnose`, `--concurrent`, `--wire`, `-a`)**:
  - Keeps a strict boundary between public `fiddle.fastly.dev` (`ratecounter=1`, null client certs, public permalinks) and Sentinel's private offline capabilities (`sentinelHazards` and `VCLbotSentinelDiagnosticTrace` via `--trace-json`):
    - **Stateful Subsystems Mocked or Absent in Fiddle**: Executes real sliding-window ERL bursts with 1-minute quantized `penaltybox` bans (`--repeat N`), `addr.extract_bits` IPv6 `/64` masking, multi-worker `OBJ_BUSY` concurrent request collapsing (`--concurrent N`: `HIT-WAIT`, `PASS-WAIT`, `MISS-WAIT` serialization, and `hash_ignore_busy` + `do_stream=false` cache-thrash detection), Viewer mTLS + HTTP/2 `421` SNI coalescing (`--mtls`, `--sni`), and Bot Management (`--bot`).
    - **Distributed Loop, Symbolic CFG & Remediation Engine (`--diagnose [-v]`)**: Static CFG + symbolic trigger synthesizer and Floyd state-vector cycle detector catching inter-POP `Fastly-FF`/`CDN-Loop` re-entrancy loops, unbounded `503` restart cascades, Cashier Storage-to-Delivery lost `req.http.*` mutations, Hit-for-Pass `vcl_miss` auth bypasses, and per-line `128 KB` workspace leaks - emitting Standard remediation diffs (re-linted and re-simulated automatically before display), `-v` forensic span timelines, and optional `--ai` 3-Gate sandboxed LLM patches.
    - **CLI & Shell Quality-of-Life**: Unified `vclbot simulate` and `vclbot sentinel`, added zero-argument last-VCL fallback and `-` (`stdin`) piping, inline CI assertions (`-a`/`--assert`, exiting `rc=1` on failure), `--spec <fiddle.json>`, `--advance <rtime>`, and `-w`/`--wire` HTTP cards with `[VCL]` badges on VCL-referenced headers.
- **1-Step Fastly Fiddle Sessions (`-F` / `-Fv`, `vclbot fiddle`, `vclbot config fiddle`) & Compiler Linter Hardening**:
  - Added `-F` (`--fiddle-verify`, `-Fv` for full PoC trace), `vclbot fiddle <url|open|verify|panes|tests|json|html|lint>`, and `vclbot config fiddle <off|url|open|verify>` with cluster-safe `isOneOf ["HIT", "HIT-CLUSTER"]` assertions and automatic private-hostname redaction to `https://http-me.fastly.dev`.
  - Added static compiler checks (and `<1ms` Stage-2 auto-healing) rejecting C-style `\"` backslash escapes inside Fastly `"..."` double-quoted strings (`%22` or `{tag"..."tag}` required), Compute-only `header.get_all(...)`, `vcl_recv` cookie reads after unconditional `unset req.http.Cookie;`, and non-deterministic `vcl_hash` inputs (`now`, `req.xid`).

---

## [1.9.12] - 2026-12-19

### Step-by-Step Animated `vclbot upgrade` (+ Offline Rollback), Smart Non-Blocking KV-Cache Engine, Disk Budget Caps & `vclbot changelog`
- **5-Stage Theme-Colored & Animated `vclbot upgrade` & `vclbot setup` Experience**:
  - Upgraded `vclbot upgrade` and `vclbot setup` with a 5-stage visual checklist powered by your active VCLbot theme, shimmer 1/8th-block download progress bars (`MiB/s` + resume support), a framed "What's New" release highlights card, animated status spinners, Windows 11 `.zip` full-binary `.exe` upgrade support, graceful `Ctrl+C` protection around optional KV warming, and an animated `UPGRADED` completion banner.
  - Added automatic 1-version offline rollback snapshots (`vclbot upgrade --rollback` restores your previous binary and encrypted vault in `<0.1s`) and `--warm-mode <auto|bg|mru|hot|all|max|none>` post-upgrade cache control.
- **KV-Cache Memory, Disk & Latency Optimizations (Zero Context Loss)**:
  - Decoupled `vclbot kv warm-hot` and `vclbot kv warm-all` from eager verbose (`skv_*.bin`) snapshot generation on `full`-fidelity machines (`-53%` disk usage and `2x` faster warming; `vclbot kv warm-max` remains available for full dual-tier pre-warming), added byte-accurate disk budget caps (`vclbot kv budget <GiB|auto>`, defaulting to `2 GiB` on `<=8 GB`, `4 GiB` on `<=18 GB`, and `8 GiB` on `>=24 GB` hosts), and expanded cross-model and cross-quantization orphan pruning across all installed `.gguf` models.
  - Fixed post-idle-sleep (`--sleep-idle-seconds`) slot expiration so waking after idle restores `.bin` snapshots in `<0.5s` instead of running a cold prefill, right-sized `16 GB` Apple Silicon Metal steady-state context (`32k` default, auto-expanding to `64k` on large `.vcl` files, with `1024 MiB` in-RAM checkpoint cache saving `1.53 GiB` unified RAM), deduplicated redundant prefix rules, memoized template round-trips, and added anti-decay slot cleanup across multi-domain sessions.
- **Quality-of-Life Additions (`vclbot changelog`, `vclbot kv warm-mru` & Shell Slash Commands)**:
  - Added `vclbot changelog [N]` to view recent release highlights right in the terminal, `vclbot kv warm-mru` to pre-warm your personally most-used Fastly domains, cooperative background KV queue warming (auto-yielding whenever you run a live prompt), themed `vclbot kv status` disk-budget bars, and `/kv`, `/upgrade`, and `/changelog` slash commands inside `vclbot shell`.

---

## [1.9.11] - 2026-12-18

### Single-Instance Engine Lock & Idle Unload, Clause-Based Multi-Skill Synthesis & Structured `--debug` Telemetry
- **Host-Wide Single-Instance `llama-server` Mutex & Idle Memory Unload**:
  - Coordinated local engine lifecycle across runtime state directories with a host-wide `engine_owner.json` registry and orphan process sweep so multiple `llama-server` instances never compete for Apple Silicon Metal or system RAM, and enabled automatic `--sleep-idle-seconds 1800` idle GPU/RAM sleep by default (configurable via `VCLBOT_SLEEP_IDLE_SECONDS`).
- **Clause-Driven Multi-Skill Compositional Routing & Parameterized Recency Guards**:
  - Upgraded multi-domain routing to decompose compound Fastly prompts into independent functional clauses (`1..N` dynamic supporting domains with deduplicated cross-domain rules and compact code-only micro-snippets), parameterized ERL `Retry-After` seconds (`1m`/`2m`/`5m`/`10m`), hardened combined `Surrogate-Key` + authenticated `FASTLYPURGE`, `fastly.try_select_shield` legal subroutine exits, `KV Store`/`Config Store`/`Secret Store` deep-dive grounding, and canonical HTTPS + apex redirects.
- **Structured `--debug` Flight Recorder & Restrained Terminal Reporting**:
  - Upgraded `--debug` (and `vclbot diag --last`) with a privacy-redacted system, hardware, Metal GPU `IOAccelerator` memory, swap, multi-skill route, KV-cache, and Zero-Auto-Repair verification card (keeping internal `<think>` collapsed unless `--debug-think` is passed) and unified clean single-width typographic status glyphs across CLI and diagnostic outputs.

---

## [1.9.10] - 2026-12-18

### Smart Fastly Prompt Optimizer (`vclbot refine on | off`), Core Corpus & Router Hardening, Multi-Skill Context Assembly & Multi-Model KV Pruning
- **Smart, Zero-Symbol-Stuffing Fastly Prompt Optimizer (`vclbot refine <on|off|status|"<prompt>">`)**:
  - Simplified the `<0.05ms` Fastly Prompt Optimizer to `on` (default) | `off` (`vclbot refine on | off | status`, `vclbot config refine on | off`, and `/refine on | off | status` in `vclbot shell`), leaving already-clear Fastly requests and code/audit inputs (`sub vcl_*`, `-f`, `--audit`, `--fiddle`, `--raw`) untouched (`0` added tokens) while cleaning terminal/Slack paste wrappers, repairing CLI typos and shorthand (`redierct`, `blcok`, `whitleist`, `surrogate_key`, `staleiferror`, `vclfetch`, `fastly_info.edge.istls`), condensing rambling conversational prompts, expanding bare 1-3 word fragments (`"https redirect"`, `"hsts preload"`, `"s3 sigv4"`, `"early hints"`, `"cors credentials"`, `"ja4 block"`, `"soft purge"`), splitting unpunctuated multi-task prompts, and reframing legacy or conflicting phrasing neutrally in plain English without evicting KV caches.
  - Added a subtle 1-line TTY transparency notice (`[Cleaned]` / `[Optimized]`) on `stderr` when active (automatically suppressed in `--raw`, `-o`, and pipes), wired prompt optimization into `-C` / `--continue` follow-up turns, fixed stateless `/refine --llm` inside `vclbot shell`, and preserved explicit `--refine` / `--no-refine` overrides across automatic context-expansion retries.
- **Core Fastly Corpus, Heredoc, Multi-Skill & Incident Diagnostics Hardening (`334` Verified Reference Patterns)**:
  - Upgraded `36` reference patterns from untagged `synthetic {"{...}"}` JSON heredocs to canonical tagged `{json"..."json}` syntax across all `15` domains, moved natural-language synonym routing and canonical pattern pinning directly into VCLbot's core router (`vclbot_cli.py`), unlocked multi-skill guardrail and cross-domain reference assembly on compound multi-requirement prompts after the cached `sk_*.bin` prefix, hardened `Fastly-Debug-State: PASS` vs. `HIT-PASS` and `32 KB` `Fastly-Cookie-Overflow` diagnostics, and ran static pre-check linting automatically on inline broken VCL snippets in `DEBUG` mode without requiring `-f`.
  - Updated `vclbot kv prune` to purge superseded corpus hashes across all installed `.gguf` models in a single pass (`15`-domain default LRU ceiling per model, with per-model disk breakdown in `vclbot kv status`), and aligned CLI, Wiki, and terminal SVG references with `error 601` internal signaling and `36` built-in themes.

---

## [1.9.9] - 2026-12-17

### Configurable Prompt Refiner (`auto` / `rewrite` / `off`), `fastly_info.edge.is_tls` Canonicalization & Deep Semantic Linter Hardening
- **Configurable Prompt Refiner (`vclbot config refine <auto|rewrite|off>`)**:
  - Added persistent Prompt Refiner configuration (`auto` default for sub-millisecond hygiene + ontology routing anchors with zero KV-cache eviction, `rewrite` for automatic expansion of short prompts into full Fastly specifications, and `off` for raw verbatim pass-through), plus `--refine`, `--refine-llm`, `--no-refine`, `--refine-mode`, and `/refine-mode` inside `vclbot shell`.
- **Canonical `fastly_info.edge.is_tls`, `vcl_error` `deliver_stale` & `/ngwaf/v1` Variant A Enforcement (`334` Verified Reference Patterns)**:
  - Standardized all TLS edge checks across the `334`-pattern reference library and prompt builders on canonical `fastly_info.edge.is_tls` (blocking non-existent `fastly.ssl` and emitting deprecation advisories on legacy `req.is_ssl`), unlocked `return(deliver_stale)` inside `vcl_error` for network/timeout `503` recovery, locked `/ngwaf/v1` header matching to `multival` `"request_header"` + `"value_string"` (rejecting `"requestheader"` `400` search syntax), and documented `add_signal` `100%` canary retention and `100 KB` Wasm body limits.
- **Deep Semantic Production Linters & Zero-`<think>`-Leak / Anti-Loop Guards**:
  - Added static and semantic checks catching Shield-unsafe `resp.tarpit(...)` calls missing `fastly.ff.visits_this_service == 0` (`<= 4,000`-byte ceiling), broken `5xx` `beresp.stale_if_error` branches missing `return(deliver_stale)`, `beresp.saintmode` + `restart` loops missing `director` or `req.restarts` failover routing, `early_hints(...)` inside `vcl_deliver`, NGWAF `"field": "ip"` vs. non-IP list mismatches, legacy `waf.inspection.disabled` on Next-Gen WAF Wasm, and runaway paragraph/line repetition or leaked reasoning delimiters.

---

## [1.9.8] - 2026-12-16

### Prompt Refiner (`vclbot refine`), Fastly SME `10/10` NGWAF/ERL Alignment, Native Windows 11 & PowerShell Support & `333`-Pattern Corpus
- **Deterministic `<1ms` Prompt Sanitizer & Intent Canonicalizer (`vclbot refine` & `/refine`)**:
  - Added sub-millisecond input hygiene (stripping shell/CLI paste wrappers, ANSI sequences, and smart quotes while normalizing rate/protocol units), colloquial-to-Fastly ontology routing expansion across short real-user prompts, and assumption-transparent placeholder analysis (preventing silent hardcoding of unrequested paths or domains while preserving `100%` of `llama-server` KV-cache prefixes).
  - Added `vclbot refine "<prompt>"` (`--raw`, `--json`, `--llm`), `--show-refined`, and `/refine` inside `vclbot shell` to transform basic prompts into thorough, concise Fastly VCL and Next-Gen WAF engineering specs.
- **Authoritative Fastly SME `10/10` Next-Gen WAF & Edge Rate Limiting Upgrades (`333` Verified Reference Patterns)**:
  - Upgraded JA3/JA4 and Next-Gen WAF rule synthesis to present both **Option A** (Priority `10` outer-edge VCL bridge using `fastly.ssl` + Workspace `/ngwaf/v1/workspaces/{workspace_id}/rules` rule with `not_in_list` `site.trusted_partner_ips` partner bypass and configurable path scoping) and **Option B** (zero-NGWAF-cost line-rate Edge VCL `table` blocking), alongside Fastly Bot Management Edge `v2.10.0+` native JA4 coverage, strict Workspace (no `scope`) vs. Account (`scope` + `corp.*` lists) schema separation, and pre-deployment testing via the NGWAF Rule Simulator (`POST /ngwaf/v1/workspaces/{workspace_id}/simulate`) + 48-72h `add_signal` canary monitoring.
  - Added `14` new verified reference patterns (`319 -> 333` total across all `15` domains) covering regional GeoIP storefront redirects, Account-level `corp.*` NGWAF rules, GraphQL SmartParse hybrid gates, Bot Management `v2.10.0+` + `/llms.txt` `402` licensing, Fintech mTLS/ERL and Live HLS/VOD pipelines, AI Accelerator streaming SSE auto-bypass, TCP/QUIC socket RTT observability, Compute Fanout `Grip-*` anti-spoofing, and cluster-safe Fetch-to-Delivery `restart` failover.
- **Native Windows 11 & PowerShell Tier-1 Support**:
  - Added native `VCLbot.ps1`, `VCLbot.cmd`, and remote `install.ps1` launchers, Windows 11 OpenSSL DLL discovery, PE `.exe` binary verification, `%LOCALAPPDATA%\vclbot` runtime directories with owner-only NTFS ACLs, `GlobalMemoryStatusEx` RAM and NVIDIA CUDA GPU offload (`-ngl 99`), UTF-8 Virtual Terminal TrueColor + `msvcrt` interactive pickers, `Set-Clipboard` / `clip.exe` integration, `vclbot completion powershell` (`Register-ArgumentCompleter`), Windows Scheduled Task `vclbot service` management, and automated Windows `llama.cpp` `.zip` installation in `vclbot setup`.

---

## [1.9.7] - 2026-12-16

### Multi-Source IDF Retrieval, Adaptive Bounded Thinking, Semantic/Prose-Code Verifiers & Smart Post-Upgrade KV Refresh
- **Global Multi-Source IDF Retrieval & Adaptive Bounded `<think>` Planning**:
  - Upgraded the retrieval engine to score all `319` reference patterns globally across all `15` domains using inverse-document-frequency (IDF) weighting and facet-diverse multi-source selection (`up to 2-3` complementary references + cross-domain guardrails appended after the cached `sk_*.bin` / `skv_*.bin` prefix on `32K-64K` hosts, preserving `<0.2s` KV snapshot hits while keeping `16K` Raspberry Pi 5 builds compact).
  - Added `resolve_adaptive_thinking()` (`0s` delay on simple single-source `-b` snippets and Pi 5 CPU; automatic `96-128` token silent `<think>` planning on multi-source synthesis, cross-seam VCL/NGWAF/SigV4/Saintmode/Director patterns, `--fiddle` pane conversion, `REVIEW / AUDIT`, `DEBUG`, and `TROUBLESHOOT`), plus `--fiddle` reference-pattern pane conversion and strict file-only `REVIEW / AUDIT` isolation.
- **Deep ERL Semantic, Arithmetic & Cross-Artifact Prose-to-Code Verification**:
  - Added deterministic static and semantic checks catching redundant `ratelimit.penaltybox_has` calls before `ratelimit.check_rate` / `check_rates`, degenerate or inverted dual-window `check_rates` thresholds, `Retry-After` header vs. `penaltybox` TTL mismatches, `RPS * 60 = req/min` prose arithmetic errors, hallucinated Fastly UI dashboard metrics for VCL-internal `ratecounter.*` variables, promised-but-omitted multi-path implementations, unbacked compound condition claims in NGWAF caveats, and inverted `!req.backend.is_shield` explanations.
  - Upgraded conceptual RPS routing (`50 RPS` `1s` burst + `10 RPS` `60s` sustained = `600 req/min` via `ratelimit.check_rates` with `Retry-After = "600"` and zero redundant `penaltybox_has`) and compound-scoped `/ngwaf/v1/workspaces/{workspace_id}/rules` JA3/JA4 templates (`path` + `group` `any` over `Fastly-Client-JA3` and `Fastly-Client-JA4`, covering both TCP `t13d` and HTTP/3 QUIC `q13d` list entries).
- **Smart Post-Upgrade KV-Cache Lifecycle & Cold-Prefill Discoverability (`vclbot upgrade` & `install.sh`)**:
  - Replaced the short-lived `daemon=True` warmup thread on `vclbot start` / `restart` with a detached background worker so base `sys_*.bin` (`~5k` shared tokens) saves reliably after CLI exit, preventing post-upgrade prefill from dropping to `0`.
  - Persisted the user's `kv_warm_tier` (`hot`, `all`, or `max`) across `vclbot upgrade` (`--warm` / `--no-warm`) and `install.sh` upgrades to automatically prune superseded `.bin` files, warm base `sys_*.bin`, and delta-refresh invalidated domain snapshots, plus added a 1-line cold-prefill tip when `0` domain caches exist on disk.

---

## [1.9.6] - 2026-12-15

### Authoritative Fastly SME Ground-Truth Hardening, Curated `Qwen3.5` Model Catalog (`4b`, `4b-q8`, `9b`), Corpus Hygiene & Faster Startup
- **Fastly SME Architectural Hardening Across Core Guides & `319` Verified Patterns**:
  - Separated Out-of-Band `waf.inspection.{disabled,decision_ms,tags}` variables from Signal Sciences inline Edge WAF Wasm (`x-sigsci-edgemodule`), anchored custom VCL bridges to macro-relative hook positions (`before #FASTLY recv` and `after #FASTLY miss`/`pass` under `if (!req.backend.is_shield)`) instead of assuming fixed managed snippet priority integers, and added request-body inspection window and `req.restarts == 0` duplicate-inspection guardrails.
  - Replaced all `beresp.ttl = 0s` Hit-for-Pass annihilation patterns in `vcl_fetch` with non-zero Hit-for-Pass tombstones (`set beresp.cacheable = false; set beresp.ttl = 120s;`), moved ContentGuard `fastly.bot.*` checks strictly after `#FASTLY recv` with `is_verified` SEO crawler protection, documented L4 ECMP + asynchronous intra-POP multicast/gossip (`~10-50ms`) microburst dilution in ERL, and clarified fatal unrecoverable `workspace.overflowed` `503` semantics (`workspace.bytes_free` pre-allocation gating), `bereq.awsv4_sign_with_keys` header-finalization ordering, and `fastly.ddos_detected` anti-flapping discipline.
- **Curated SHA-256-Verified `Qwen3.5` Catalog (`4b`, `4b-q8`, `9b`) & Corpus Token Reduction**:
  - Streamlined the built-in local GGUF catalog strictly to the three SHA-256-verified, parity-tested `Qwen3.5` tiers (`4b`, `4b-q8`, and `9b`, while preserving custom `.gguf` path support via `-M`), removing the slower `0.8B` companion drafter (`--draft`) to save `508 MiB` of disk and `850 MiB` of unified RAM in favor of zero-RAM `ngram-simple(10, 12)`.
  - Compressed Next-Gen WAF core guide overhead by `~2,100` prompt tokens with zero technical loss, streamlined sprawling multi-subroutine reference patterns, and enforced permanent static hygiene gates against unused declarations, `beresp.ttl = 0s` in `vcl_fetch`, `!req.http.Fastly-FF`, and pre-`#FASTLY recv` `fastly.bot.*` reads.
- **Modern Python `3.12+` / `3.14` Resolution, Preserved Lazy Imports & Hardware-Aware Parity Testing**:
  - Preserved lazy module loading inside compiled `vclbot-engine` binaries, enabled the zero-decrypt fast path on `vclbot -V` / `--version`, removed Python subprocess overhead from the public shell launcher, and added automatic 4-tier hardware/RAM detection (`Pi 5 8 GB`, `Apple Silicon 16 GB`, `Apple Silicon 24 GB+`, `Linux CPU`) with live memory-pressure OOM guards to the Zero-Auto-Repair test suite.

---

## [1.9.5] - 2026-12-15

### Apple Silicon M4 Empirical Optimization (`5.4x-13.9x` Prefill, `100%` Turn-1 Pass), `vclbot kv warm-max` & Shield-Safe NGWAF Bridge
- **Symmetric `q8_0/q8_0` Metal FlashAttention & `-ub 256` Restoration (`5.4x` Faster Prefill, `3.3x` Faster Decode)**:
  - Restored symmetric `-ctk q8_0 -ctv q8_0 -fa on` and `-ub 256 --checkpoint-min-step 256` on Apple Silicon Metal (`M1`-`M5`), validated across a 4-stage M4 (`24 GB`) empirical sweep (`10` Metal engine configs, `13` speculative algorithms + ABBA tiebreakers, and `48` multi-domain `9b` / `4b-q8` / `4b` runs): avoids `ggml-metal`'s asymmetric `q8_0/f16` K-cache dequantization cliff (`27.6 -> 162.9 tok/s` prefill and `6.6 -> 21-43 tok/s` decode on `9b`, saving `1.24 GiB` of wired GPU + KV RAM) while keeping `-ctk q8_0 -ctv f16 -fa off` on CPU/Pi 5 hosts.
  - Added automatic `kv=` and `ub=` daemon spec tracking so existing background `llama-server` daemons seamlessly restart onto the faster Metal flags on upgrade, pinned SHA-256 verification on `4b-q8` (`Qwen3.5-4B-Q8_0.gguf`), and extended `vclbot kv prune` to reclaim orphaned snapshots across superseded KV quantizations.
- **All-Mode `skv_*.bin` Alignment (`13.9x` Faster `-v -e` / `TROUBLESHOOT` Prefill) & `vclbot kv warm-max`**:
  - Added `vclbot kv warm-max` (plus automatic `skv_*.bin` pre-warming in `warm-all` and `warm-hot` on full-fidelity / verbose-configured hosts) and aligned `skv_*.bin` deep-dive prefixes across all 5 task modes (`DESIGN / GENERATE`, `LEARN / EXPLAIN`, `TROUBLESHOOT`, `DEBUG`, and `REVIEW`), eliminating `Qwen3.5` recurrent-checkpoint eviction and cutting warm `-v -e` / `TROUBLESHOOT` prefill from `87.4s` down to `6.3s` (`13.9x` faster).
  - Eliminated duplicate `extract_targeted_guide_facts` injections (`-816` duplicate uncached chars) and tightened `[VERBOSE NGWAF RULE MODE]` framing (`~1,800 -> ~900` tokens with zero technical loss).
- **Zero-Token Turn-1 AST Healers (`16/16` `9b` Turn-1 Clean) & Origin-Shield-Safe NGWAF Bridge**:
  - Added `<1ms` Stage-2 deterministic healers for quoted `/CIDR` masks inside `acl` blocks (`"10.0.0.0/8";` -> `"10.0.0.0"/8;`), unreferenced stub `acl` cleanup, and missing `declare local var.*` block-top declarations, plus `>=10 RPS` `ratelimit.check_rate` hinting and quoted-CIDR loop protection.
  - Hardened the `Priority: 990` pre-origin `bereq.http.Fastly-Client-JA3` / `Fastly-Client-JA4` strip in `vcl_miss` and `vcl_pass` with `if (!req.backend.is_shield)` so client TLS fingerprints survive Edge-POP-to-Shield-POP hops while never leaking to origin servers.

---

## [1.9.4] - 2026-12-15

### Fastly SME Alignment, Cold `-v` Prefill Speed, Single-Pass Streaming & Atomic Upgrade UX
- **Authoritative Fastly Next-Gen WAF & Edge VCL Alignment (`40` Guides & `319` Verified Patterns)**:
  - Aligned Next-Gen WAF and Edge VCL guidance with Fastly production Edge WAF mechanics: inline Layer-7 Wasm sandboxes have zero raw OS socket / TLS `ClientHello` visibility, so **both** `JA3` (`tls.client.ja3_md5`) and `JA4` (`tls.client.ja4`) (alongside exact routing `ASN`, detailed GeoIP, and `fastly.bot.*` telemetry) bridge via `Fastly-Client-*` / `X-Edge-*` headers at **Snippet `Priority: 10`** (above `#FASTLY recv` on `fastly.ff.visits_this_service == 0 && req.restarts == 0`, preserving client fingerprints across Origin Shield POPs) and strip before origin only at **`Priority: 990`** (after `#FASTLY miss` / `#FASTLY pass`).
  - Standardized hands-off `X-SigSci-*` Wasm plumbing (never `unset req/bereq.http.X-SigSci-*` prior to Priority `900`, preserve `X-SigSci-*` inside `header.filter_except(...)`, rely on `ngwaf_config_deliver` for automatic egress cleanup, and prefer `waf.inspection.{disabled,decision_ms,tags}`), documented NGWAF's 4-stage execution pipeline (`Allow -> Signal Exclusion -> Request -> Rate Limit`), dual API schemas (`/ngwaf/v1/workspaces/{workspace_id}/rules` vs. legacy `/api/v0`), `table.contains` (`BOOL`), TCP `t13d` + HTTP/3 QUIC `q13d` JA4 parity, 2-subfield JA4 prefix matching, compound anti-collision rules, Service-Chaining `visits_this_service` reset (`visits_this_pop > 0` + `Edge-Auth` HMAC), and the 4-step `add_signal` canary workflow.
  - Hardened closed-world `/ngwaf/v1/rules` and VCL validators: rejects invented single fields (`"ja4"`, `"asn"`, `"protocol"`), invalid workspace `applies_to: ["*"]`, duplicate rule conditions, nonexistent `/simulate` API endpoints, `cdf_escape_json(...)`, `unset req/bereq.http.X-SigSci-*`, premature `bereq` bridge stripping before `#FASTLY miss`/`pass`, and missing `JA3` + `JA4` parity, while adding `# Subroutine: vcl_<hook>` VCL Snippet validation.
- **Zero-Stall Cold `-v` Prefill, Grounded Zero-Wait Generation & Single-Pass Streaming (`0` Duplicate Output)**:
  - Eliminated synchronous pre-query disk KV snapshot builds (`sys_*.bin -> sk_*.bin -> skv_*.bin`) and background Slot-0 warmup contention during inline CLI queries, raised Apple Silicon Metal `ubatch_size` and `checkpoint_min_step` (`256 -> 512`), trimmed multi-guide verbose deep-dive bloat, and kept grounded code generation at `0s` thinking delay when a verified reference pattern matches.
  - Added inline `#FASTLY <hook>` subroutine completion to `StreamingHighlighter` and removed the post-stream `Instant AST Fix` duplicate full-response reprint on `stdout`.
- **Crash-Free Atomic `vclbot upgrade` & Explicit Daemon Auto-Restart Reporting**:
  - Replaced in-place `cp -f` binary overwrites in `install.sh` with atomic temporary staging + `mv -f` rename (preventing XNU Mach-O `SIGKILL` crashes when upgrading an active installation on macOS Apple Silicon), protected the currently running unpacked `bin-v*` runtime directory during cache cleanup, suppressed first-time setup onboarding banners under `VCLBOT_UPGRADE_MODE=1`, and added explicit running-vs-idle background LLM engine status messages (`no manual restart needed`).

---

## [1.9.3] - 2026-12-14

### Accuracy, Hardware Fidelity, Efficiency & Diagnostics
- **Turn-1 Enforcement-Plane Precision, 36-Namespace Closed-World Verifier & 3-Tier Surgical Auto-Repair (`40` Guides & `319` Verified Patterns)**:
  - Added dedicated pure Next-Gen WAF JA3/JA4 enforcement + Edge `X-Client-JA4` header-bridge guidance (`319th` verified pattern) and plane-aware routing so explicit `- as NGWAF rule` prompts synthesize active `/ngwaf/v1/rules` blocking with a clean non-blocking `X-Client-JA4` bridge instead of aborting requests in `vcl_recv` via `error 601`.
  - Added a **36-Namespace Closed-World Fastly VCL Symbol Verifier** (rejecting invented stdlib functions and struct fields with fuzzy typo suggestions), cross-artifact `VCL <-> NGWAF JSON` header-bridge dataflow and active-block intent checks, **Stage 1.5 Fence-Close Early Stream Abort** (`-60%` wasted tokens on Turn-1 code faults), and **3-Tier Surgical Auto-Repair** (`<2ms` zero-token AST healing, code-locked prose repair, and Clean-Slate 1-shot KV repair preserving already-verified JSON blocks).
- **Apple Silicon (`M1`-`M5`) Full-Fidelity Profile vs. Raspberry Pi 5 (`16K`) Split & `-b` / `-v` Comment Contract**:
  - Decoupled prompt grounding and KV precision by host capability (`VCLBOT_FIDELITY=auto|full|constrained`): Raspberry Pi 5 (`<=8.5 GiB` RAM) preserves its lean `16K` profile, while `>=16 GB` Apple Silicon Macs and workstations automatically unlock full Fastly VCL specification grounding, preserved Markdown quota/header tables, multi-guide verbose deep dives, `2,200`-`3,500`-line `.vcl` subroutine slices, hardware-aware default GGUF selection (`4b-q8` on `16 GB` Macs, `9b` on `>=24 GB` Macs with graceful `4b` fallback), `-ctv f16` lossless KV Value caching, and companion-animated silent reasoning on `-v` / complex tasks.
  - Enforced a strict `-b` vs. `-v` code-comment boundary: Brief Mode (`-b`) strips 100% of prose `#` / `//` comments inside VCL blocks (retaining only `#FASTLY <hook>` macros), while Verbose Mode (`-v`) preserves explanatory `#` comments.
- **`66x` Faster Inverted-Prefix Router, Lossless Corpus Compaction (`-15.4%` Vault Size) & Turn `zdict` Sessions**:
  - Removed `261 KiB` (`24.5%`) of redundant metadata echoes and generic boilerplate across reference patterns (`100%` code and technical-note fidelity, locked by a 5-layer anti-duplication CI gate), encoded sealed vault router indexes with ULEB128 delta-varints + Base85, and cached turn-scoped `zdict` buffers with cryptographic zero-wiping on exit, shrinking `vclbot_corpus.pack` by `15.4%` (`786.1 KiB` -> `664.7 KiB`) and cutting warm router latency by `66x` (`63.6 ms` -> `<1.0 ms`).
- **Built-In Diagnostic, Drift & Custom Regression Suite (`vclbot diag` & `VCLfiles/debug_prompts.txt`)**:
  - Added `vclbot diag` (`vclbot selftest` / `vclbot --debug-suite` / `/diag` in `vclbot shell`): outputs a privacy-redacted OS, hardware, thermal, engine, GGUF, fidelity, and KV fingerprint header followed by `<0.5s` offline core/router/linter/AST-heal self-tests, live `tok/s` + AI-drift probes, Auto-Repair verification, and a 1-prompt-per-line custom regression runner (`VCLfiles/debug_prompts.txt` + `--prompts <file>` + `--save`).

---

## [1.9.2] - 2026-12-14

### Security, Accuracy & Reliability
- **Per-Entry Encrypted Memory Vault, OS Anti-Dump & Private Unix Socket IPC**:
  - Upgraded the runtime corpus container so individual reference entries remain encrypted in memory until needed for a single turn (using per-entry subkeys, authenticated encryption tags, and immediate buffer zeroing rather than holding the full corpus unpacked in heap memory), paired with hashed router indexing (`0.0%` latency overhead).
  - Enabled OS process memory protections (`RLIMIT_CORE=0`, Linux `PR_SET_DUMPABLE=0`, macOS `PT_DENY_ATTACH`, and `mlock` key pinning) and private `0600` `AF_UNIX` domain socket transport (`llama.sock`) for managed local `llama-server` instances where supported.
- **Fastly Error Codes (`100-999`) & Next-Gen WAF Custom Agent Response Codes (`40` Guides & `318` Verified Patterns)**:
  - Added dedicated architectural coverage and an edge orchestration pattern for **Fastly Next-Gen WAF Agent Response Codes** (default `406 Not Acceptable` isolation rationale, the Professional/Premier **5 unique custom response codes per workspace** limit across up to **1,000 rules**, `301`/`302`/`400-599` support, rule-over-workspace and **oldest-created-first** multi-rule collision precedence, and `-1`/`-2`/`0` fail-open agent timeouts) alongside **Fastly VCL's 4-band status allocation** (`100-599` RFC wire, `600-699` customer-reserved exclusive, `700-899` Fastly internal platform signaling, `900-999` UI/API Response Objects, bare `error;` -> `503`, and `max 3` `req.restarts`).
- **JA3 / JA4 Verbose (`-v`) Precision, Edge Dictionary API Validation, English-Only Runtime Lock & Auto-Repair Hardening**:
  - Hardened JA3/JA4 verbose (`-v`) generation, static linting, and Stage 2/3 Auto-Repair: deterministically heals block-wrapped multi-line `synthetic { ... }` heredocs and self-keyed `table` placeholders, enforces Fastly Edge Dictionary API `{"item_key": "<raw_key>", "item_value": "block"}` payloads (rejecting `"key"`/`"value"` and `<table_name>:` key prefixes), verifies `fastly.ff.visits_this_service == 0` outer-Edge-POP vs. Shield-POP explanations, and eliminates false-positive `dry-run` warnings on valid Phase 1 vs. Phase 2 contrast prose.
  - Added a multi-layer English-only output lock across runtime prompts, real-time SSE token streaming (normalizing fullwidth punctuation and stripping stray bilingual CJK/foreign-script tokens before terminal display), and Stage 2/3 Auto-Repair.

---

## [1.9.1] - 2026-12-13

### Added, Improved & Fixed
- **JA3 / JA4 Dual-Plane Accuracy (`Edge VCL` vs. `Next-Gen WAF`), Dry-Run Semantics & Control-Plane API Guardrails**:
  - Upgraded TLS fingerprint blocking patterns and rule synthesis to cover both **Edge VCL** (`tls.client.ja4` / `tls.client.ja3_md5` with top-level `table` declarations, `error 601` internal synthetic status codes, `{json"..."json}` tagged JSON heredocs, and `unset resp.http.X-SigSci-*` in `vcl_deliver`) and **Fastly Next-Gen WAF** (`/ngwaf/v1/rules` `ja3` `in_list` conditions plus `X-Client-JA4` `request_header` bridging and `add_signal` dry-runs).
  - Enforced Fastly Control Plane API URLs (`https://api.fastly.com/service/{service_id}/dictionary/{dictionary_id}/item`, blocking CDN delivery hostnames such as `*.dns.fastly.com`), prevented describing `error 6xx` blocks as passive dry-runs, and clarified that Fastly DDoS Protection Event Rules are autonomously generated rather than manually authored for custom JA3/JA4 hashes.
- **3-Stage Auto-Repair Pipeline & Faster Linux / Verbose (`-v`) Prefill**:
  - Fixed task-mode detection so natural question-mark rule requests (`"suggest a rule that would accomplish this?"`) always route to `DESIGN / GENERATE` with grounded examples instead of `LEARN / EXPLAIN`.
  - Upgraded Auto-Repair into a 3-stage pipeline: (1) mid-stream early abort when fatal Varnish-4 body constructs (`return(synth(...))`, `vcl_synth`, `vcl_backend_*`, `import`, `req.backend_hint`, `beresp.uncacheable`) appear inside a VCL fence (while suppressing interactive TTY `stdin` `ECHO` so stray keystrokes never bleed into streamed VCL), (2) `<2ms` 10-rule deterministic AST healing for `vcl <version>;` headers, trailing `;` on top-level `{}` declarations, missing `#FASTLY <hook>` macros, `penaltybox.has/add` -> `ratelimit.penaltybox_has/add`, omitted `ratelimit.penaltybox_has` checks before `ratecounter_increment`, unmapped `6xx` wire statuses and `return(synth);` in `vcl_error`, `vcl_deliver` `unset req.http.*` -> `resp.http.*`, tagged heredoc delimiters, and missing `table`/`ratecounter`/`penaltybox` stubs, and (3) Clean-Slate Slot-Preserving 1-shot KV repair (`temp=0.05`, zero broken-draft context pollution, issue-isolated rules, and a buffered `"First, Do No Harm"` monotonic quality gate).
  - Hardened sub-10-RPS Edge Rate Limiting (`ratelimit.penaltybox_has` checked first, `error 601 -> obj.status = 429` + `{json"..."json}` isolation, and `<600 req/min` `check_rate` 60x math detection), unquoted ACL IP detection, constant-time `digest.secure_is_equal` HMAC checks, and precision routing across `>=10 RPS` ERL, static cookie stripping, CORS, mTLS, and Image Optimizer prompts.
  - Enabled in-RAM checkpoint caching (`--cache-ram 1024/2048`, `6x256` checkpoints) and full physical-core batch prefill (`-tb`) on Linux workstations, made verbose `skv_*.bin` snapshots deterministic per domain/mode, and compacted NGWAF JSON example whitespace to cut uncached prefill tokens.
- **`vclbot shell` 2.0 Interactive Cockpit Overhaul**:
  - Redesigned `vclbot shell` (`vclbot -i`) with a whisper-clean 1-line adaptive `vclbot ▸ ` prompt (surfacing only changed state such as `[verbose]`, `@file.vcl`, and `[turn N · XX% ctx]`, customizable via `/hud <compact|minimal|full>` with zero per-prompt HTTP polling lag), a live `/ctx` context usage bar and instant resizing (`/ctx <16k|32k|64k|128k|auto|24k>`), inline CLI flag support (`-v`, `-b`, `-y`, `-d`, `--fiddle`, `-o`), `/edit` (`$EDITOR` with instant post-save Fastly lint), `/v`, `/retry -v`, `/last`, `/vibe`, `/style`, `/cadence`, `/cls`, numbered `/files` + `/use 1` file picking, transparent Smart Topic-Shift Auto-Reset (`/followup` override), `/paste`, `<5ms` zero-LLM `/tf` + `/fiddle` + `/json` converters, and command typo suggestions.
- **36 Built-In Themes, Decoupled 36-Icon x 20-Wordmark ASCII Studio, Action-Synced Companion & Cadence Controls**:
  - Expanded built-in syntax themes from `25` to `36` across `6` categories (`fastly-ruby`, `soc-midnight`, `stealth-ops`, `vesper`, `oxocarbon`, `poimandres`, `night-owl`, `amber-crt`, `aurora-borealis`, `sunset-horizon`, and Okabe-Ito colorblind-safe `deuteranopia-safe`) with 36/36 `theme-auto` mascot pairings and **`12` Unified Style Profiles** (`vclbot style` / `/style`, plus custom user profile saving).
  - Added the interactive **`vclbot banner` (`/banner`, `/icon`) 6-Layer Modular ASCII Studio** (`[g]`/`[T]` cross-studio jump with `vclbot theme`) decoupling **`36` 4-frame animated left ASCII icons/mascots** from **`20` complete 6-letter `VCLBOT` wordmarks**, combinable across **`20` mathematical & material shaders**, **`18` border frames**, **`12` independent icon motion modes**, and **`20` zero-flicker TTY entrance & demoscene animations**.
  - Added **Action-Synced & Intermittent Companion Animations** (`cadence`: `balanced` default, `actions`, `intermittent <N>`, `startup`, `off`): renders your 5-line animated mascot alongside the shimmer progress bar during prefill/thinking (erased cleanly in `0` lines when VCL streams), plays `<120ms` verified shimmer glints and shaded topic-shift rules, and plays gentle milestone/idle-return cameos in `vclbot shell`, alongside explicit motion controls (`vclbot config animations <on|minimal|off>`, `--animations` / `--no-anim`, `/anim`, `/icon off`, and `VCLBOT_ANIMATIONS` / `REDUCE_MOTION=1`).

---

## [1.9.0] - 2026-12-12

### Added & Changed
- **Edge VCL vs. Fastly Next-Gen WAF (`/ngwaf/v1`) Rule Synthesis & `--mode rule` (`/rule`)**:
  - Added first-class enforcement-plane selection and synthesis across **Fastly Edge VCL**, **Next-Gen WAF (`/ngwaf/v1/rules` wire JSON)**, **NGWAF Virtual Patches (`auto_enable_new_virtual_patches` & RFC3339 `expires_at`)**, and **Layered Hybrid** defenses (`--mode rule` on the CLI and `/rule` inside `vclbot shell`).
  - Added static `/ngwaf/v1/rules` JSON schema verification (`type` in `request|signal|rate_limit|templated_signal`, typed `single|group|multival` conditions, `snake_case` operators and actions, `rate_limit.interval` in `{60, 600, 3600}`, rejecting legacy camelCase keys) plus `--format terraform` export to `fastly_ngwaf_workspace_rule` HCL, `vclbot save <name.json>`, and JSON-aware `vclbot view`.
  - Expanded Domain `06` with an architectural rule-creation guide and `10` new verified rule patterns (`JA4 + ASN + User-Agent` hybrid block, SmartParse `post_parameter` JSON pointer rules, ARL `401` login-failure velocity + deception, scoped `exclude_signal` false-positive tuning, emergency CVE virtual patching, `Sec-CH-UA` Client Hints verification, `KNOWN_BOT` rDNS verification, honeypot sticky challenges, OFAC geofencing, and Edge-to-NGWAF header enrichment).
- **Expanded Fastly Incident Diagnostics (`39` Guides & `317` Verified Patterns)**:
  - Added a 4-step Fastly diagnostic elimination runbook and `8` new Domain `15` production patterns covering RFC 8586 `CDN-Loop` JSON loop exhaustion (`maximum_services_exceeded`, `maximum_hops_exceeded`, `bad_cdn_loop_header`), Streaming Miss (`beresp.do_stream = true`) mid-flight resets (`resp.completed == false`), Request Collapsing single-leader mutex amplification, CORS preservation on synthetic `403`/`406`/`429` blocks, cached upstream error bleed (`resp.is_locally_generated`), `workspace.overflowed` circuit breakers, `Fastly-IO-Error` fallbacks, and `421` SNI/`Host` alignment.
- **Official Fastly VCL Reference Hardening & Linter Checks (`50+` Rules)**:
  - Audited and aligned all 15 domains against official Fastly VCL Reference specs: fixed `crypto.encrypt_*/decrypt_*` block padding (`nopad` / `pkcs7`) and `fastly.error` codes (`EBADDECRYPT` / `EINVAL`), clarified `req.protocol` (`http`/`https`) vs. `req.proto` (`HTTP/1.1`), documented URL-decoded `"..."` vs. raw `{"..."}` regex strings and `Fastly-No-Shield` intra-POP clustering semantics, allowed read-only `bereq.{bytes_written,header_bytes_written,body_bytes_written}` in `vcl_log`, fixed multi-fence Markdown stripping, and added static bans on `~*` / `!~*` operators and non-existent rate-limit/priority symbols.
- **Deduplicated Unique-User Release Analytics**:
  - Upgraded release telemetry to separate `vclbot_corpus.pack` hot-pack upgrades from binary installs, exclude `>=3`-asset mirror-bot sweeps, and compute Per-OS High-Water Cohort unique users (`badge/unique_users-<N>`), with optional opt-out-aware (`VCLBOT_NO_TELEMETRY=1`, `DO_NOT_TRACK=1`, skipped in CI) local `install_id` deduplication.

---

## [1.8.7] - 2026-12-09

### Optimized & Fixed
- **Apple Silicon Metal Memory Efficiency (`-785 MiB` Wired RAM) & Recurrent Checkpoint Reuse (`-37%` Latency)**:
  - Lowered the default Apple Silicon Metal micro-batch size (`-ub`) from `2048` to `256` while preserving full `65,536` (`64k`) steady-state and `131,072` (`128k`) large-file context windows and `4`-P-core threading (`-t 4`), saving `784.6 MiB` of wired unified scratch memory.
  - Enabled in-RAM recurrent checkpoint caching (`--cache-ram 2048 --ctx-checkpoints 6 --checkpoint-min-step 256`) and in-slot prefix preservation on `>=16 GB` Apple Silicon Macs, cutting prefill latency by `48.6%` (`2.96s` -> `1.52s`) on sibling prompts in the same Fastly domain (`36.7%` faster wall time) and `96.3%` (`2.73s` -> `0.10s`) on repeat prompts, while automatically migrating running managed daemons.
- **`llama.cpp v1.1.0+` `--load-mode` Compatibility, Independent `-tb` Threading & `vclbot upgrade` Hygiene**:
  - Auto-detected `llama.cpp >= 1.1.0` `--load-mode` (`none` / `mmap+mlock`) when `--no-mmap` / `--mlock` are replaced, exposed `VCLBOT_THREADS_BATCH` (`-tb`) independently of `VCLBOT_THREADS` (`-t`), restored concise `info` server logging (`-lv 3`), and surfaced `prefill` / `draft` metrics in `--debug` footers.
  - Synchronized legacy `"default_model"` preferences in `vclbot config show`, resolved a Python `3.9` f-string compatibility issue on macOS system Python, added Low Power Mode and Rosetta `x86_64` checks to `vclbot doctor`, and taught `vclbot upgrade` to prune superseded `~/.cache/vclbot/bin-v*` directories and auto-restart active managed daemons.

---

## [1.8.6] - 2026-12-09

### Fixed & Optimized
- **Native `ngram-simple` (`n=10, m=12`) Throughput & Verbose (`-v`) Speed Recovery**:
  - Disabled automatic `0.8B` neural draft loading on hybrid `Qwen3.5` models (`--draft` remains explicit opt-in) while keeping high-precision `ngram-simple` (`n=10, m=12`, `>96%` VCL acceptance), eliminating recurrent checkpoint rollback stalls and uncached drafter prefill overhead on Apple Silicon Verbose (`-v`) queries and automatically migrating running managed daemons.
  - Tightened Brief and `-v` post-prompt framing, added `skv_*.bin` orphan snapshot pruning and busy-slot KV restore retries, upgraded multi-OS native release builds to **Python `3.15`** with **PEP 810 lazy imports (`__lazy_modules__`)**, reduced `vclbot -V` cold-start latency below `120ms`, and capped file-less Brief output budgets with streaming loop protection.
- **Canonical Fastly ERL (`ratelimit.penaltybox_*`), Declaration Hoisting & GeoIP Accuracy**:
  - Updated sub-10-RPS Edge Rate Limiting patterns and static linting to enforce `ratelimit.penaltybox_has` and `ratelimit.penaltybox_add` (rejecting non-existent `penaltybox.has`/`penaltybox.add`), block all `vcl <version>;` headers (`vcl 3.0;`, `vcl 4.0;`), and hoist/verify top-level declarations before subroutines.
  - Expanded natural-language country/GeoIP routing (such as UK/US/EU exclusion prompts) to `client.geo.country_code` with anti-subnet-enumeration loop checks.
- **Documentation & Terminal SVG Overhaul**:
  - Rewrote the public README and Engineering Wiki (`Home`, `01`–`03`, `05`–`07`) for clarity, conciseness, and self-contained Fastly explanations, updated terminal demo SVGs, and removed inflated raw release-asset badges.

---

## [1.8.5] - 2026-12-09

### Added & Changed
- **Lossless Dual Speculative Decoding (`draft-simple,ngram-simple`) & Auto `0.8B` Metal GPU Drafter**:
  - Combined `0.0ms` `ngram-simple` VCL pattern drafting (`n=10, m=12` -> `99%` Brief draft acceptance) with automatic SHA-256-verified `Qwen3.5-0.8B-Q4_K_M.gguf` (`508 MiB`, `-ngld 99`, `-ctkd q8_0 -ctvd q8_0`) neural GPU drafting on `>=16 GiB` Apple Silicon Macs (opt-out anytime via `--no-draft` or `VCLBOT_USE_DRAFT=0`).
  - Accelerates Verbose (`-v`) architectural & verification prose (`~85%` neural draft acceptance) while keeping **100% lossless target-model accuracy** (every token verified against exact `9B` / `4B` logits with untouched sampling parameters) and **preserving the full `65,536` (`64k`) Apple Silicon context window**.
  - Automatically upgrades an already-running local `llama-server` daemon on the next query and surfaces `+ 0.8B-draft` in the framed `VCLBOT` lifecycle banner.
- **Apple Silicon Metal Threading & Repeat-Prompt `Qwen3.5` KV Snapshot Fix**:
  - Split Metal decode dispatch threads (`-t`) from batch prefill threads (`-tb`) and reduced single-slot recurrent checkpoint churn on Metal.
  - Fixed repeat-prompt `skv_*.bin` / `sk_*.bin` restoration on hybrid `Qwen3.5` models so re-running an identical prompt restores the exact KV snapshot in `<0.5s` instead of rolling back to a `1,024`-token checkpoint.

---

## [1.8.4] - 2026-12-09

### Added & Changed
- **Pre-Release Performance & KV-Cache Regression Gate**:
  - Added automated pre-release verification across all 15 Fastly VCL engineering domains in both Brief and Verbose (`-v`) modes: locking prompt/uncached token budgets, warm `sk_*.bin` / `skv_*.bin` KV-cache snapshot hits (zero redundant `/completion` re-warms), steady `65,536` Apple Silicon Metal context, `ngram-simple` (`n=5, m=12`) speculative decoding flags, and CPU router/highlighter micro-latency budgets across macOS and Linux CI runners.
- **Faster In-Process Domain Routing & Corpus Memoization**:
  - Added short-TTL router-index stat caching, pre-compiled domain regex matching, and compact domain-rule memoization, cutting prompt-assembly CPU overhead by ~20% in interactive `vclbot shell` and multi-turn sessions.
- **Public Release Downloads Badge**:
  - Added a live GitHub Releases download badge alongside platform architecture shields in the project README while keeping the CLI local-first with zero client-side prompt or usage telemetry.

---

## [1.8.3] - 2026-12-08

### Added & Changed
- **Framed Theme-Gradient `VCLBOT` ASCII Art Banners (`start` · `restart` · `switch` · `shell` · Dashboard)**:
  - Unified `vclbot start`, `vclbot restart`, `vclbot switch`, `vclbot shell`, and the zero-arg `vclbot` dashboard under a 74-column rounded-frame (`╭───╮`) multi-role theme-gradient `VCLBOT` ASCII Art hero card (plus a framed offline card for `vclbot stop`), paired with the smooth transient Braille spinner during engine wake/restart.
- **`skv_*.bin` Verbose Domain KV-Cache Snapshots & `n=5, m=12` Speed Recovery**:
  - Restored `ngram-simple` `n=5, m=12` speculative drafting (recovering `53+ tok/s` Brief VCL burst decode speed and preventing short 4-gram false drafts on `-v` prose).
  - Added dedicated `skv_*.bin` Verbose KV-cache snapshots (`system + domain rules + deep-dive reference`) so warm `-v` runs restore all `~3,200` prefix tokens from SSD in `~0.15s` instead of re-prefilling `~580` static deep-dive tokens on every query.
  - Tightened `-v` output framing (`1` crisp opening sentence `<=25 words` + concise non-overlapping bullets), eliminated redundant `/props` loopback HTTP calls, and normalized deprecated `Compute@Edge` -> `Fastly Compute`.

---

## [1.8.2] - 2026-12-08

### Changed & Fixed
- **Full-Spectrum Semantic Prose Color Scheme (`vcl_theme`)**:
  - Upgraded Markdown prose before and after VCL blocks across all 25 themes: mapped `**Bold Labels**` to distinct theme accents (`decl_name` gold/royal-blue instead of plain `text_fg`), expanded inline `` `backtick` `` lexing to color standalone VCL keywords/declarations (`` `ratecounter` ``, `` `penaltybox` ``), unprefixed stdlib functions (`` `ratecounter_increment` ``), HTTP headers (`` `Retry-After: 300` ``), and RTIME/status literals (`` `5m` ``, `` `429` ``), and added restrained plain-prose accents for numeric quotas/durations/status codes and Fastly architecture terms (`Edge POPs`, `Shield POPs`, `VCL`, `ERL`, `NGWAF`, `LRU`).
- **Terminal Breathing Room & Two-Tone Telemetry Footer**:
  - Added clean blank-line separation immediately beneath the shell prompt before token #1 streams and above a two-tone `✓ VCL syntax verified` telemetry footer (emerald theme checkmark + dim throughput stats).
- **Faster `-v` Prefill & Hybrid `Qwen3.5` Speculative Tuning**:
  - Stripped duplicate boilerplate prose headers from attached reference examples in `-v` mode (cutting uncached prefill tokens by ~40% and preventing unrelated `resp.tarpit` notes from bleeding into `error`-based ERL explanations), fixed YAML keyword scoring in deep-dive guide selection, and tuned speculative n-gram drafting (`n=4, m=6`) to halve rejected-draft overhead during `-v` prose generation.

---

## [1.8.1] - 2026-12-08

### Changed & Fixed
- **Frontier CLI Streaming UX & Transient Prefill Indicator**:
  - Replaced permanent pre-stream engine, KV-cache, and prompt-processing log lines with a single transient in-place `120ms` Braille status indicator (`⠋ Reading prompt · 84% (3,120/3,715 tok · 2,635 cached) · 0.6s`) that clears automatically as soon as the first output token streams (`--debug` preserves full engine/router diagnostics).
  - Replaced the duplicate post-response `[VCLbot Summary]` paragraph with a compact single-line telemetry footer (`✓ VCL syntax verified · ~350 tok · 49.8 tok/s · 9.5s`).
- **Steady `65,536` Apple Silicon Context Window Across Brief & `-v` Modes**:
  - Kept `65,536` (`64k`) steady on `>=16 GB` Apple Silicon Macs across both Brief and `-v` / `--verbose` runs, auto-expanding to `131,072` (`128k`) only when an attached `.vcl` file exceeds `2,500` lines (or via `--ctx 128k` / `vclbot config ctx 128k`), eliminating mid-session `llama-server` restarts and preserving `~50 tok/s` Metal decode throughput on `-v`.
- **Non-Redundant Frontier Verbose (`-v`) & Brief Output Structure**:
  - Refined `-v` output into a natural architectural lead-in, clean production VCL (sparse comments on non-obvious invariants only), `### Design & Fastly Caveats` (never repeating inline code comments), and `### Verification`, while preventing unrequested URL path filters (`^/api/`) when not specified by the prompt.
- **`#FASTLY <hook>` Subroutine Placement Enforcement & Normalizer**:
  - Added static compiler verification ensuring `#FASTLY <hook>` macros sit strictly inside their matching `sub vcl_<hook> { ... }` block, plus deterministic top-level `#FASTLY` relocation before post-stream packaging.
- **Drift-Banner False-Positive Fix**:
  - Eliminated false-positive feedback banners previously triggered by `UNVERIFIED-DRAFT` badges in healthy `-v` validation sections while keeping true uncertainty and static lint warnings covered.

---

## [1.8.0] - 2026-12-08

### Added
- **Comprehensive Verbose Mode (`-v` / `--verbose`)**:
  - Remapped `-v` / `--verbose` (`-D` / `--detailed` / `--full` retained as aliases) to **Comprehensive Verbose Answer Mode**, delivering multi-section production Fastly VCL blueprints, architectural trade-offs, platform limits, edge caveats, and verification steps without invalidating local KV-cache snapshots (`--debug` now controls internal router diagnostics on `stderr`).
- **Expanded Fastly Public-Documentation Corpus (`37` Guides · `15` Domains · `299` Verified Patterns)**:
  - Deepened all architecture and product guides against official Fastly documentation, including Image Optimizer (`50 MB` source cap, `12,000px` input / `4,096px` AVIF output, `c2pa` v2.4 Content Credentials, transformation pipeline order), Video On-The-Fly Packaging (`OTFP`), Fastly Object Storage (`9` GA regions, path-style `awsv4_sign_with_keys` rules), Fastly Compute (`50 ms` vCPU / `128 MB` Wasm heap / `32` backend fetches / `200` dynamic backends / `KV Store` `if-generation-match`), Fastly DNS (`AXFR` over IPv4 + `TSIG` boundaries), Certainly TLS, Precision Path, and NGWAF out-of-band `waf.inspection.*` variables.
  - Added **Domain `15` (`15-troubleshooting-and-diagnostics`)** with dedicated Fastly incident runbooks and `TROUBLESHOOT` routing (`503 Unknown wasm backend error`, `503` `obj.response` matrix, `workspace.overflowed`, `Error 54113` loop protection, `421 Misdirected Request` mTLS coalescing, `_fs_ch_cp_*` bot challenge loops, `Fastly-Cookie-Overflow`, post-cache CSP soft-purge rules, and cache `MISS`/`HIT-PASS` diagnostics).
- **Interactive Shell (`vclbot shell` / `vclbot -i`)**:
  - Persistent multi-turn REPL maintaining warm `llama-server` KV state across turns with `readline` history, tab completion, and slash commands (`/mode`, `/lint`, `/review`, `/sim`, `/troubleshoot`, `/copy`, `/save`, `/fiddle`, `/theme`, `/ctx`, `/model`, `/status`, `/doctor`, `/clear`, `/help`, `/exit`).
- **Persistent CLI Configuration (`vclbot config`)**:
  - Manage standing defaults via `vclbot config [show | mode brief|verbose | ctx auto|16k|32k|64k|128k | model <alias> | theme <name> | reset]` (`0600` local preferences).
- **Apple Silicon Metal & `Qwen3.5-4B-Q8_0` (`4b-q8`) Support**:
  - Tiered Apple Silicon context and batch tuning (`64,536` default context on `>=16 GB` Macs, auto-scaling up to `131,072` on `>=24 GB` Macs in verbose/large-file runs, `-ctk q8_0 -ctv q8_0` quantized KV cache on Metal, P-core thread sizing, `-b 4096 -ub 2048`, and `launchd` `vclbot service` support on macOS).
  - Added `vclbot setup --model 4b-q8` (`Qwen3.5-4B-Q8_0.gguf`, `~4.2 GiB`) for near-FP16 local fidelity on `>=16 GB` hosts.
- **Semantic Terminal Rendering & Lifecycle Banners**:
  - Scope-colored inline VCL identifiers inside Markdown prose, severity/status/HTTP code badges, formatted Markdown tables and callout blocks, and clean single-banner status frames on `vclbot start`, `vclbot restart`, and `vclbot stop`.

### Changed & Fixed
- **Progressive `--help` vs. `--help-all`**: `vclbot --help` now presents a focused 10-flag core reference and 4 subcommand groups, while `vclbot --help-all` prints the exhaustive option and environment variable catalog.
- **Prompt & Workspace Security Hardening**: Added prompt-extraction refusal guards, custom-instruction sanitization, tightened off-topic scope classification, structured GitHub Issue bug reporting (`Goal`, `Issue`, `Logs`, `Environment`), and traversal-safe archive extraction in `vclbot setup` / `vclbot upgrade`.
- **Nuitka Onefile Startup Caching**: Standalone `vclbot-engine` builds now cache their extracted runtime directory per version for faster CLI startup.

---

## [1.7.5] - 2026-12-01
- Hardened macOS Nuitka TLS certificate verification (`CERT_REQUIRED` with system Keychain fallback, never `--insecure`).
- Added opt-in `[EXPERIMENTAL]` `Qwen3.5-9B-Q4_K_M.gguf` (`9b`, `5.29 GiB`) support in `vclbot setup --model 9b` and `vclbot switch 9b` with low-RAM OOM warnings and isolated per-model KV snapshots.

## [1.7.4] - 2026-12-01
- Refined hybrid `Qwen3.5` `llama-server` slot flag compatibility across `4b` and `9b` local models and persisted model selection in `ui_prefs.json` (`0600`).

## [1.7.3] - 2026-12-01
- Added Retina vector SVG diagrams (`assets/*.svg`) and refreshed documentation layout and `SECURITY.md` checksum examples.

## [1.7.2] - 2026-12-01
- **Cross-Platform Local-First Installation**:
  - Universal installer (`install.sh`) for **macOS Apple Silicon (`macos-arm64`)**, **Linux x86_64 (`linux-x86_64`)**, and **Linux ARM64 / Raspberry Pi 5 (`linux-arm64`)** with SHA-256 verification.
  - Added `vclbot setup` (`--local` default for macOS/Linux; `--rpi5` optional appliance profile) and `vclbot upgrade` (`--pack-only` hot updates).
  - Hardened loopback `llama-server` authentication via `--api-key-file` (`0600`) and owner-only state/cache directories (`0700`).

## [1.7.0] - 2026-11-30
- Enforced strict local loopback inference (`127.0.0.1:8080`), native executable verification for `llama-server`, and multi-OS release packaging.

## [1.6.1] - 2026-11-30
- Compiled native standalone `vclbot-engine` binary paired with AES-256-GCM verified `vclbot_corpus.pack` and `vclbot check-update` (24-hour non-blocking TTY cache).

## [1.6.0] - 2026-11-29
- Reduced Raspberry Pi 5 physical RAM usage by **`2.49 GiB` (`6.12 -> 3.64 GiB` RSS)** via automatic `--no-mmap` + `--ctx-checkpoints 3` on `<=8.5 GiB` hosts.
- Added `vclbot outline`, heredoc-safe `vclbot fmt`, SSH/`tmux` OSC-52 `vclbot copy` / `-y`, `vclbot kv` snapshot manager, `vclbot ctx`, and pre-compiled O(1) router index (`<40ms` `-V` startup).
