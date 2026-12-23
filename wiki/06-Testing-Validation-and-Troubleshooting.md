# Wiki 06: Testing, Static VCL Validation, Fastly Fiddle & Troubleshooting

[<- Back to Wiki Home](./Home.md) | [Previous: Performance & Pi 5 Tuning](./05-Performance-and-Raspberry-Pi-5-Tuning.md) | [Next: Installation & FAQ ->](./07-Installation-and-FAQ.md)

VCLbot verifies all 335 reference VCL and `/ngwaf/v1/rules` JSON patterns and generated responses statically, keeping a strict distinction between static syntax/schema checks (`SYNTAX-CHECKED`), **VCLbot Sentinel** (`<10ms` private local POP state-machine simulation & loop/hazard auditing), **Fastly Fiddle** (`fiddle.fastly.dev` public real-POP playground), and **Fastly Staging** (`FIDDLE-VALIDATED` / production rollout).

---

## 1. Enforced Static & Semantic Fastly VCL / NGWAF Checks (`70+` Rules) & 3-Stage Auto-Repair

Both `vclbot -l <file.vcl>` (`<20ms` offline CLI linter) and VCLbot's post-generation verification gate enforce 70+ Fastly VCL and `/ngwaf/v1/rules` invariants (paired with a **3-Stage Auto-Repair Engine**: Stage 1 fatal Varnish-4 stream breaker, Stage 2 `<2ms` deterministic AST & `%22` string healer, and Stage 3 Clean-Slate Slot-Preserving repair gated by a `"First, Do No Harm"` monotonic quality gate):

| Category | Checked / Rejected Pattern | Why It Matters on Fastly |
| :--- | :--- | :--- |
| **Varnish Version & 4-7 Syntax** | Any `vcl <ver>;` header (`vcl 2.1;`, `vcl 3.0;`, `vcl 4.0;`), `import <vmod>;`, `vcl_synth`, `return(synth(...))`, `return(pipe)`, `vcl_backend_fetch`, `vcl_backend_response`, `vcl_init`, `beresp.uncacheable`, `req.backend_hint`, `return(hash);` in `vcl_recv` | Fastly Custom VCL forbids explicit `vcl <ver>;` version headers and Varnish 3/4-7 directives. |
| **Protected Headers** | `set`/`unset`/`add`/`remove` on `Content-Length`, `Content-Range`, `Expect`, `Fastly-FF`, `Proxy-Authenticate`, `Proxy-Authorization`, `TE`, `Trailer`, `Transfer-Encoding`, `Upgrade` (plus reserved `Fastly-Fiddle-*` headers and `backend`/`probe` blocks in `--fiddle` mode) | Fastly's compiler rejects mutations on these 10 framing headers, and Fastly Fiddle forbids `backend` declarations in VCL (`F_origin_0..4` only) and `Fastly-Fiddle-*` headers. |
| **Subroutine Scopes, Exits & Stale Safety** | `beresp.*` outside `vcl_fetch`, `bereq.*` outside `vcl_miss`/`pass`/`fetch`, `resp.*` outside `vcl_deliver`/`log`, `synthetic` outside `vcl_error`, broken `5xx` `beresp.stale_if_error` without `return(deliver_stale)` (`deliver_stale` legal in `miss`/`fetch`/`error`), `beresp.ttl = 0s;` Hit-for-Pass serialization, unmapped `600-999` internal status codes in `vcl_error` without `set obj.status`, or `esi;` paired with `beresp.gzip`/`brotli = true` | Enforces per-hook struct visibility, valid state-machine transitions, Hit-for-Pass & stale outage safety, and safe ESI assembly. |
| **ERL, Tarpit, TLS & `/ngwaf/v1` Schemas** | Nonexistent `fastly.ssl` (canonical: `fastly_info.edge.is_tls`), `penaltybox.has`/`penaltybox.add`, `<600 req/min` prompts using `check_rate(..., delta=1, limit>=N)` (`20 RPS = 1,200 req/min` 60x trap), `check_rate` (`7` args, `window` in `{1,10,60}`, `limit` in `10..70,000,000` RPS), `resp.tarpit` missing `fastly.ff.visits_this_service == 0`, `/ngwaf/v1` `"requestheader"` (`400` UI filter syntax; canonical: `multival` `"request_header"` + `"value_string"`), `"ip"` matched against JA4 lists, or `site.*` lists in Account rules | Catches function/variable hallucinations, Shield-unsafe tarpitting, sub-10-RPS math errors, and `/ngwaf/v1` schema errors in `<15ms`. |
| **Declaration Order, Symbols & `acl`s** | Top-level `acl`/`table`/`backend`/`ratecounter`/`penaltybox` nested inside `sub`, placed after `sub`, or terminated with trailing `};`, missing or misplaced `#FASTLY <hook>`, unquoted IPs or country strings in `acl { "GB"; }`, invalid `/CIDR` masks, or `/24` country-subnet enumeration drift | Fastly's single-pass compiler requires clean top-level declarations before use, block-top `declare local`, and quoted IP/CIDR-only `acl` entries (`client.geo.country_code` for countries). |
| **Strings, Heredocs & Secret Hygiene** | Invalid C-style `\"` backslash escapes inside `"..."` (`%22` or `{tag"..."tag}` required), premature `"}` closure inside `{"..."}` JSON heredocs, swallowed `"} + expr + {"` inside `{tag"..."tag}`, non-deterministic `vcl_hash` (`now`, `req.xid`), or hardcoded `sk-proj-*`, `sk-ant-*`, `AKIA*`, `GOOG1*`, Bearer/HMAC secrets | Prevents `fastly-vclc` lexer syntax errors, corrupted JSON bodies, `0%` CHR storms, and leaked credentials. |
| **Mode & Fiddle Honesty** | Emitting ```` ```vcl ```` in `LEARN / EXPLAIN` mode, omitting `client.geo.*` on GeoIP requests, or claiming *"Fiddle test is verified"* | Prevents unsolicited code blocks on conceptual questions and false verification claims. |

---

## 2. VCLbot Sentinel (`<10ms` Local POP Simulator & Diagnostic Engine) vs. Fastly Fiddle vs. Staging

**VCLbot Sentinel** (`vclbot sentinel` / `vclbot simulate`) and **Fastly Fiddle** (`https://fiddle.fastly.dev`) serve complementary roles with clearly separated capabilities:

| Capability / Boundary | VCLbot Sentinel (`vclbot sentinel`) | Fastly Fiddle (`fiddle.fastly.dev`) | Fastly Staging (`fastly.is_staging`) |
| :--- | :--- | :--- | :--- |
| **Execution & Privacy** | **100% local & private (`<10ms`, `0` network calls)** - safe for proprietary VCL, domains, and CI (`rc=1` on `-a` failure) | **Public browser sandbox (`~30-60s` sync)** on real Fastly POPs (`exec01..99+`) - **every permalink is public** (no headless REST API) | Private customer Fastly service version (`fastly service-version validate` + live POPs) |
| **Core POP Mechanics** | `fastly-vclc` lexer, `128 KB` bump arena, Cashier Delivery/Storage RPC (`MISS-CLUSTER`/`HIT-CLUSTER`), `\x00`-SHA256 `vcl_hash`, `120s->3600s` TTL, `Surrogate-*` strip, OpenSSL AES-GCM (`EBADDECRYPT`), SigV4, directors | Real `fastly-vclc` compilation, `F_origin_0..4`, `F_origin_unhealthy`, `https://self`, `http-me.fastly.dev`, `Tests` DSL, and **11 built-in `insights[]` slugs** | Full production VCL, real backends, live Edge Dictionaries, and Anycast routing |
| **Edge Rate Limiting (ERL)** | **Stateful** sliding-window counters & `1m`-quantized `penaltybox` bans (`--repeat N`) + `addr.extract_bits` IPv6 `/64` | **Non-stateful** (`ratecounter` lookups always evaluate as **`1`**; syntax check only) | Live POP-gossiped ratecounters & `200,000`-key penaltyboxes |
| **Request Collapsing (`OBJ_BUSY`)** | **Multi-worker concurrency simulator (`--concurrent N`)**: `HIT-WAIT`, `PASS-WAIT`, `MISS-WAIT` serialization, & `hash_ignore_busy` thrash | Single sequential client runner (does not simulate 10-worker `OBJ_BUSY` lock contention) | Live concurrent client load testing (`hey` / `vegeta`) |
| **mTLS, Bot Mgmt & NGWAF** | Simulates Viewer mTLS + H2 `421` SNI coalescing (`--mtls`, `--sni`) and `fastly.bot.*` (`--bot`) | `tls.client.certificate.*` is `NULL`; `fastly.bot.*` & NGWAF are unsupported | Full mTLS CA termination, ContentGuard, & inline NGWAF Wasm (`/simulate` API) |
| **Automated Loop & Root-Cause Diffs** | **Sentinel Exclusive (`--diagnose [-v]`)**: Static CFG + symbolic trigger synthesis, Floyd cycle detector (`Fastly-FF`/`CDN-Loop`, `503` restart cascades, RPC lost headers), re-simulated unified diff fixes, & `--trace-json` | Renders visual waterfall + 11 `insights[]` badges (no automated CFG loop prover or remediation diff generator) | Real-Time Logging (`vcl_log`), Origin/Domain Inspector |

```bash
# 1. Inspect VCLfiles/, format, and run <20ms static compiler lint:
vclbot files && vclbot outline sample_edge_service.vcl && vclbot -l sample_edge_service.vcl

# 2. VCLbot Sentinel: wire cards ([VCL] header badges), inline CI assertions (-a), H1 vs H2 casing, & clock advance:
vclbot sentinel sample_edge_service.vcl --url /admin --ip 198.51.100.9 --wire -a "clientFetch.status is 403"
vclbot sentinel sample_edge_service.vcl --proto h1 --sequence --advance 30s
vclbot sentinel --url /api/login --repeat 25               # Zero-arg fallback: simulates last generated VCL!
cat VCLfiles/sample_edge_service.vcl | vclbot sentinel -   # Pipe VCL directly over stdin

# 3. Sentinel Exclusive (--diagnose [-v], --concurrent, --trace-json): catch CDN loops, restart cascades & RPC bugs:
vclbot sentinel sample_edge_service.vcl --diagnose         # Standard fault summary + re-simulated unified diff
vclbot sentinel sample_edge_service.vcl --diagnose -v      # Deep forensic span timeline + 128 KB workspace projection
vclbot sentinel sample_edge_service.vcl --concurrent 10    # Test 10-worker OBJ_BUSY request collapsing vs. thrashing
vclbot sentinel sample_edge_service.vcl --trace-json       # Export VCLbotSentinelDiagnosticTrace JSON telemetry
```

### Testing in Fastly Fiddle & Falco (`-F`, `vclbot config fiddle`, & `vclbot fiddle`)
**Fastly Fiddle** (`https://fiddle.fastly.dev`) is a standalone real-POP browser sandbox (decoupled from the `fastly` CLI). Fiddle forbids `backend` and `probe` blocks in VCL (`F_origin_0..F_origin_4` on `https://http-me.fastly.dev` are always proxy-healthy - use `F_origin_unhealthy` to test failed health checks), runs user tab code *before* fallthrough boilerplate, reserves `Fastly-Fiddle-*` telemetry headers, stores `attribs.ttl` in **microseconds (`1h = 3600000000`)**, evaluates ERL counters as `1`, and makes every permalink public. VCLbot handles these rules automatically and builds a realistic multi-request allow (`200`) + block (`403`/`429`) test harness (`--no-harness` for raw panes):
```bash
# 1. 1-Step Generate -> VCLbot Sentinel + Fastly Fiddle Verification -> Verified VCL + Fiddle URL (-F concise / -Fv full PoC trace):
vclbot -F "block hostile JA4 TLS fingerprints with a 403 JSON response"
vclbot -Fv "write an ERL of 20 req/min and block for 5 minutes"   # Bundles -F + -v full Sentinel PoC trace + burst bar!

# 2. Persist your preferred 1-step Fiddle mode (off default | url | open | verify):
vclbot config fiddle verify     # Or `url` (instant session link, SSH-safe), `open`, or `off` (100% local default)

# 3. 2-Step On-Demand Fiddle Session URLs, Live Bridge Verification & Falco AST Linting:
vclbot fiddle url sample_edge_service.vcl       # Prints verified https://fiddle.fastly.dev/fiddle/<id> link
vclbot fiddle open sample_edge_service.vcl      # Creates session and opens in browser
vclbot fiddle verify sample_edge_service.vcl    # Runs 3-stage Fiddle compiler + live POP embed.js verification
vclbot fiddle panes sample_edge_service.vcl --no-harness
vclbot fiddle lint sample_edge_service.vcl      # Offline Fiddle constraint + Falco AST lint (<50ms)
```

### Full Diagnostic, Drift & Custom Regression Suite (`vclbot diag`)
Run `vclbot diag` (aliases: `vclbot selftest` or `vclbot --debug-suite`) to output a privacy-redacted system/OS/hardware/model/KV header followed by deterministic offline checks, live `tok/s` + AI-drift probes, Auto-Repair verification, and any uncommented per-line prompts in `VCLfiles/debug_prompts.txt`:
```bash
vclbot diag --offline                     # <0.5s offline core, router, 36-ns linter & AST-heal check
vclbot diag --save                        # Full live probe + save report to VCLfiles/vclbot_diag_<ts>.md
vclbot diag --full --prompts my_cases.txt # Include -v multi-plane probe + custom 1-prompt-per-line file
vclbot --no-auto-fix "Prompt..."          # Strict raw Turn-1 mode (verifies zero-auto-repair output directly)
```

> **Zero-Auto-Repair ("Right the First Time") Testing**: Pass `--no-auto-fix` alongside custom prompts (or compare models via `vclbot -M 9b`, `vclbot -M 4b-q8`, and `vclbot -M 4b`) whenever benchmarking raw Turn-1 model accuracy independent of VCLbot's post-generation repair layers.

---

## 3. Troubleshooting

| Symptom | Cause | Resolution |
| :--- | :--- | :--- |
| **First query in a domain takes longer before streaming** | VCLbot uses a minimal `base-only` (`sys_*.bin`, `0.27 GiB` on `9b`) KV cache by default to save SSD space (`~32.3s` domain prefill on `9b`). | Opt into `vclbot kv warm-mru` (`1.51 GiB`), `vclbot kv warm-hot` (`2.75 GiB` -> `8.8s` TTFT / `17.7s` finish = `6.14x`), `warm-all` (`6.45 GiB`), or `warm-max` (`13.74 GiB` for `-v` `25.0s` TTFT). See **[Wiki 05](./05-Performance-and-Raspberry-Pi-5-Tuning.md#4-kv-cache-store-benchmark-and-tier-guide)**. |
| **Production Fastly `503 Unknown wasm backend`, `Error 54113`, `421`, or challenge loop** | Service chaining, NGWAF backend attachment, HTTP/2 mTLS coalescing, or cookie-overflow issue. | Run `vclbot "<exact symptom>"` (or `/troubleshoot` inside `vclbot shell`) to route to Domain `15` incident diagnostics. |
| **Disk space used by KV snapshots** | Higher KV warm tiers or multiple `.gguf` models store per-domain `.bin` files in `~/.cache/vclbot/kv-cache/`. | Check `vclbot kv status` (`vclbot kv --help`), set a total disk cap via `vclbot kv budget <GiB\|auto>` (`2` / `4` / `8 GiB` defaults) or `vclbot kv max 8`, or run `vclbot kv prune` / `vclbot kv clear` (see **[Wiki 05](./05-Performance-and-Raspberry-Pi-5-Tuning.md#4-kv-cache-store-benchmark-and-tier-guide)**). |
| **High RAM usage (`>5 GiB`) on an 8 GB Linux host** | An external `llama-server` was launched manually without `--no-mmap`. | Run `vclbot restart` or `vclbot service install` so VCLbot manages `llama-server` with `--no-mmap` (`3.64 GiB` RSS). |
| **`vclbot copy` over SSH did not update clipboard** | Terminal emulator blocks OSC-52 clipboard writes by default. | Enable OSC-52 clipboard access in iTerm2, Ghostty, Kitty, Alacritty, or Windows Terminal (`tmux` passthrough is automatic). |
