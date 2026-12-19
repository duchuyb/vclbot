# Wiki 06: Testing, Static VCL Validation, Fastly Fiddle & Troubleshooting

[<- Back to Wiki Home](./Home.md) | [Previous: Performance & Pi 5 Tuning](./05-Performance-and-Raspberry-Pi-5-Tuning.md) | [Next: Installation & FAQ ->](./07-Installation-and-FAQ.md)

VCLbot verifies all 334 reference VCL and `/ngwaf/v1/rules` JSON patterns and generated responses statically, keeping a clear distinction between static syntax/schema checks (`SYNTAX-CHECKED`), offline control-flow simulation (`vclbot simulate`), and live Fastly compiler/Fiddle validation (`FIDDLE-VALIDATED`).

---

## 1. Enforced Static & Semantic Fastly VCL / NGWAF Checks (`65+` Rules) & 3-Stage Auto-Repair

Both `vclbot -l <file.vcl>` (`<20ms` offline CLI linter) and VCLbot's post-generation verification gate enforce 65+ Fastly VCL and `/ngwaf/v1/rules` invariants (paired with a **3-Stage Auto-Repair Engine**: Stage 1 fatal Varnish-4 stream breaker, Stage 2 `<2ms` 10-rule deterministic AST healer, and Stage 3 Clean-Slate Slot-Preserving repair gated by a `"First, Do No Harm"` monotonic quality gate):

| Category | Checked / Rejected Pattern | Why It Matters on Fastly |
| :--- | :--- | :--- |
| **Varnish Version & 4-7 Syntax** | Any `vcl <ver>;` header (`vcl 2.1;`, `vcl 3.0;`, `vcl 4.0;`), `import <vmod>;`, `vcl_synth`, `return(synth(...))`, `return(pipe)`, `vcl_backend_fetch`, `vcl_backend_response`, `vcl_init`, `beresp.uncacheable`, `req.backend_hint`, `return(hash);` in `vcl_recv` | Fastly Custom VCL forbids explicit `vcl <ver>;` version headers and Varnish 3/4-7 directives. |
| **Protected Headers** | `set`/`unset`/`add`/`remove` on `Content-Length`, `Content-Range`, `Expect`, `Fastly-FF`, `Proxy-Authenticate`, `Proxy-Authorization`, `TE`, `Trailer`, `Transfer-Encoding`, `Upgrade` | Fastly's compiler rejects mutations on these 10 framing and hop-by-hop headers. |
| **Subroutine Scopes, Exits & Stale Safety** | `beresp.*` outside `vcl_fetch`, `bereq.*` outside `vcl_miss`/`pass`/`fetch`, `resp.*` outside `vcl_deliver`/`log`, `synthetic` outside `vcl_error`, broken `5xx` `beresp.stale_if_error` without `return(deliver_stale)` (`deliver_stale` legal in `miss`/`fetch`/`error`), `beresp.ttl = 0s;` Hit-for-Pass serialization, unmapped `600-999` internal status codes in `vcl_error` without `set obj.status`, or `esi;` paired with `beresp.gzip`/`brotli = true` | Enforces per-hook struct visibility, valid state-machine transitions, Hit-for-Pass & stale outage safety, and safe ESI assembly. |
| **ERL, Tarpit, TLS & `/ngwaf/v1` Schemas** | Nonexistent `fastly.ssl` (canonical: `fastly_info.edge.is_tls`), `penaltybox.has`/`penaltybox.add`, `<600 req/min` prompts using `check_rate(..., delta=1, limit>=N)` (`20 RPS = 1,200 req/min` 60x trap), `check_rate` (`7` args, `window` in `{1,10,60}`, `limit` in `10..70,000,000` RPS), `resp.tarpit` missing `fastly.ff.visits_this_service == 0`, `/ngwaf/v1` `"requestheader"` (`400` UI filter syntax; canonical: `multival` `"request_header"` + `"value_string"`), `"ip"` matched against JA4 lists, or `site.*` lists in Account rules | Catches function/variable hallucinations, Shield-unsafe tarpitting, sub-10-RPS math errors, and `/ngwaf/v1` schema errors in `<15ms`. |
| **Declaration Order, Symbols & `acl`s** | Top-level `acl`/`table`/`backend`/`ratecounter`/`penaltybox` nested inside `sub`, placed after `sub`, or terminated with trailing `};`, missing or misplaced `#FASTLY <hook>`, unquoted IPs or country strings in `acl { "GB"; }`, invalid `/CIDR` masks, or `/24` country-subnet enumeration drift | Fastly's single-pass compiler requires clean top-level declarations before use, block-top `declare local`, and quoted IP/CIDR-only `acl` entries (`client.geo.country_code` for countries). |
| **Heredocs & Secret Hygiene** | Premature `"}` closure inside `{"..."}` JSON heredocs, unbalanced braces across `{tag"..."tag}`, or hardcoded `sk-proj-*`, `sk-ant-*`, `AKIA*`, `GOOG1*`, Bearer/HMAC secrets | Prevents lexer syntax errors and keeps credentials in `write_only=true` Edge Dictionaries (`table.lookup`). |
| **Mode & Fiddle Honesty** | Emitting ```` ```vcl ```` in `LEARN / EXPLAIN` mode, omitting `client.geo.*` on GeoIP requests, or claiming *"Fiddle test is verified"* | Prevents unsolicited code blocks on conceptual questions and false verification claims. |

---

## 2. Offline Inspection, Formatting, Simulation & Fastly API Validation

```bash
# List VCLfiles/, inspect call graph & Shielding guards, and check formatting:
vclbot files
vclbot outline sample_edge_service.vcl
vclbot fmt --check sample_edge_service.vcl    # rc=0 formatted, rc=1 needs fmt -w

# Run <20ms offline Fastly compiler & security lint:
vclbot -l sample_edge_service.vcl

# Simulate request flow across vcl_recv -> vcl_hash -> vcl_miss/hit -> vcl_fetch -> vcl_deliver/error:
vclbot simulate sample_edge_service.vcl --url /admin --ip 198.51.100.9 --country DE
vclbot simulate sample_edge_service.vcl --url /assets/logo.png --hit

# Optional live Fastly REST API compiler check (requires FASTLY_API_TOKEN & FASTLY_SERVICE_ID):
vclbot validate-fastly sample_edge_service.vcl
```

### Testing in Fastly Fiddle (`--fiddle -y`)
```bash
vclbot --fiddle -y "ban users outside the UK and allowlist 203.0.113.0/24"
```
Paste `# --- Fiddle pane: init ---` declarations (`acl`, `table`, `ratecounter`, `penaltybox`) into Fiddle's **`init`** pane and each subroutine body into its matching **`recv`**, **`fetch`**, **`deliver`**, or **`error`** pane at `https://fiddle.fastly.dev`.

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
| **First query in a domain takes longer before streaming** | That domain's `sk_*.bin` (or `skv_*.bin`) KV snapshot was cold on your local hardware. | Pre-warm the top 6 domains via `vclbot kv warm-hot`, all 15 Brief domains via `vclbot kv warm-all`, or all 15 Brief + `-v` domains via `vclbot kv warm-max` so warm queries restore in `<1s`. |
| **Production Fastly `503 Unknown wasm backend`, `Error 54113`, `421`, or challenge loop** | Service chaining, NGWAF backend attachment, HTTP/2 mTLS coalescing, or cookie-overflow issue. | Run `vclbot "<exact symptom>"` (or `/troubleshoot` inside `vclbot shell`) to route to Domain `15` incident diagnostics. |
| **Disk space used by KV snapshots** | Multiple `.gguf` models each store per-domain `.bin` files in `~/.cache/vclbot/kv-cache/`. | Check `vclbot kv status`, set an LRU ceiling via `vclbot kv max 8`, or run `vclbot kv prune` / `vclbot kv clear`. |
| **High RAM usage (`>5 GiB`) on an 8 GB Linux host** | An external `llama-server` was launched manually without `--no-mmap`. | Run `vclbot restart` or `vclbot service install` so VCLbot manages `llama-server` with `--no-mmap` (`3.64 GiB` RSS). |
| **`vclbot copy` over SSH did not update clipboard** | Terminal emulator blocks OSC-52 clipboard writes by default. | Enable OSC-52 clipboard access in iTerm2, Ghostty, Kitty, Alacritty, or Windows Terminal (`tmux` passthrough is automatic). |
