# Wiki 03: Fastly Mental Model for Better VCL

[<- Back to Wiki Home](./Home.md) | [Previous: Architecture & KV Engine](./02-Architecture-and-KV-Cache-Engine.md) | [Next: Performance & Pi 5 Tuning ->](./05-Performance-and-Raspberry-Pi-5-Tuning.md)

Writing reliable Fastly VCL requires understanding both Fastly's Varnish 2.1.5 compiler rules and how requests move across Delivery Nodes, Fetch Nodes, and Shield POPs. This chapter summarizes the core architectural invariants enforced by VCLbot.

---

## 1. The Fastly VCL State Machine (Varnish 2.1.5 Dialect)

Fastly compiles VCL into native shared libraries (`.so`) from an extended fork of **Varnish 2.1.5**, not Varnish 4, 6, or 7. Version headers (`vcl 3.0;`, `vcl 4.0;`), `import <vmod>;`, `vcl_synth`, and `return(pipe)` do not exist in Fastly VCL.

```mermaid
flowchart LR
    C["Client Request"] --> RECV["vcl_recv<br/>(Delivery Node)"]
    RECV -- "return(lookup)" --> HASH["vcl_hash"]
    RECV -- "return(pass)" --> PASS["vcl_pass<br/>(Fetch Node)"]
    RECV -- "error NNN" --> ERR["vcl_error<br/>(Delivery Node)"]
    HASH -- "Cache HIT" --> HIT["vcl_hit<br/>(Fetch Node)"]
    HASH -- "Cache MISS" --> MISS["vcl_miss<br/>(Fetch Node)"]
    MISS --> FETCH["vcl_fetch<br/>(Fetch Node)"]
    PASS --> FETCH
    HIT --> DELIV["vcl_deliver<br/>(Delivery Node)"]
    FETCH -- "return(deliver)" --> DELIV
    FETCH -- "return(deliver_stale)" --> DELIV
    ERR -- "return(deliver)" --> DELIV
    ERR -- "return(deliver_stale)" --> DELIV
    DELIV --> LOG["vcl_log<br/>(Post-Delivery)"]
```

### Core Compiler & Scope Rules
- **`#FASTLY <hook>` macros**: Always include `#FASTLY recv`, `#FASTLY fetch`, etc. as the first line inside full Custom VCL subroutines so platform logic (Shielding, TLS, NGWAF, Image Optimizer, compression) executes.
- **Top-level declarations above `sub`**: Declare `acl`, `table`, `backend`, `probe`, `director`, `ratecounter`, and `penaltybox` at top-level *before* the subroutines that reference them; use `declare local var.<name> <TYPE>;` at block top for local variables.
- **Per-subroutine variable scopes & canonical TLS inspection**:
  - `fastly_info.edge.is_tls` (`BOOL`) is the canonical wire-level client-TLS variable across all subroutines (`req.is_ssl` is deprecated; `fastly.ssl` does not exist; `req.http.Fastly-SSL` is spoofable and Shield-unsafe).
  - `bereq.*` (including `bereq.first_byte_timeout`) is valid only in `vcl_miss`, `vcl_pass`, and `vcl_fetch`.
  - `beresp.*` is valid only in `vcl_fetch`.
  - `obj.*` is valid only in `vcl_hit` and `vcl_error` (`synthetic` is valid only in `vcl_error`; `return(deliver_stale)` is legal in `vcl_miss`, `vcl_fetch`, and `vcl_error`).
  - `resp.*` is writable in `vcl_deliver`, while in `vcl_log` `resp.http.*` is R/W and `resp.status` / `resp.*bytes_written` are read-only.
- **Empty-string `""` truthiness**: An allocated empty string `""` evaluates `true` in `if (var.s)`; test `std.strlen(var.s) > 0` or `var.s != ""`.
- **JSON heredocs**: Untagged `{"..."}` closes at the first `"}` pair; add a space before the closing brace (`{"{"status":429 }"}`) or use a tagged heredoc (`{json"{"status":429}"json}`).
- **10 Protected Headers**: Never `set`/`unset`/`add`/`remove` `Content-Length`, `Content-Range`, `Expect`, `Fastly-FF`, `Proxy-Authenticate`, `Proxy-Authorization`, `TE`, `Trailer`, `Transfer-Encoding`, or `Upgrade`.

---

## 2. Distributed POP & Shielding Mechanics

### Intra-POP Clustering (Delivery Node vs. Fetch Node)
After `vcl_hash`, Fastly routes cache lookups to a storage server (**Fetch Node**) inside the POP:
- **Delivery Node** executes `vcl_recv`, `vcl_deliver`, `vcl_error`, and `vcl_log`.
- **Fetch Node** executes `vcl_hit`, `vcl_miss`, `vcl_pass`, and `vcl_fetch` on a serialized copy of `req`.
- **Implication**: Mutating `req.http.*` inside `vcl_miss` or `vcl_fetch` does **not** carry back to `vcl_deliver`. Pass internal state via `set beresp.http.X-Internal-State = "...";` in `vcl_fetch`, read `resp.http.X-Internal-State` in `vcl_deliver`, and `unset` it before delivery.

### Origin Shielding (`fastly.ff.visits_this_service == 0`)
With Origin Shielding enabled, a cache miss runs **your exact same VCL twice** (`Client -> Edge POP -> Shield POP -> Origin`):
- On the outer **Edge POP**, `fastly.ff.visits_this_service == 0` and `client.ip` is the real end user.
- On the **Shield POP**, `fastly.ff.visits_this_service > 0` and `client.ip` is **Fastly's Edge POP IP**.
- **Implication**: Always guard IP `acl` checks, `client.geo.*` geofencing, untrusted header stripping, and Edge Rate Limiting with `if (fastly.ff.visits_this_service == 0)`. When routing to a custom `director` in `vcl_recv`, call `fastly.try_select_shield(shield_backend, my_director)` so Origin Shielding stays active.

### Request Collapsing, Hit-for-Pass, Streaming & Segmented Caching
- **Hit-for-Pass**: Return `return(pass)` in `vcl_recv` on known uncacheable requests, and in `vcl_fetch` mark unexpected `Set-Cookie` or `private` responses with `set beresp.cacheable = false; set beresp.ttl = 120s; return(deliver);` (never `set beresp.ttl = 0s;`, which zeroes the Hit-for-Pass tombstone and serializes collapsed queues!).
- **`beresp.do_stream` vs. `req.enable_segmented_caching`**: Use `beresp.do_stream = true;` (`vcl_fetch`) for SSE/LLM token streams and live HLS/DASH segments; use `req.enable_segmented_caching = true;` (`vcl_recv`) for large byte-range VOD/ISO assets (`> 20 MB` non-segmented cache cap). Never enable both on the same request.

---

## 3. Edge Security Subsystems & VCL Interlocks

### Next-Gen WAF (NGWAF)
- Uses **SmartParse** lexical analysis and **Selective Mitigation** velocity thresholds rather than brittle regex signatures; Legacy ModSecurity Edge WAF (`waf.logged`, `waf.executed`, `waf.inspection.*`) is separate and has zero effect on Next-Gen WAF Edge Wasm.
- Never `unset` internal `X-SigSci-*` Wasm headers inside custom VCL (`ngwaf_config_*` manages them automatically); instead, `unset` untrusted custom bridge headers (`Fastly-Client-JA4`, `X-Edge-*`) inside `if (fastly.ff.visits_this_service == 0 && req.restarts == 0)` above `#FASTLY recv`, strip them after `#FASTLY miss`/`#FASTLY pass` under `if (!req.backend.is_shield)`, and match headers in `/ngwaf/v1/workspaces/{id}/rules` using `multival` `"request_header"` + `"value_string"` (pre-testing via `/simulate` + `add_signal` canaries, which promote flagged requests to `100%` retention even under `"request_logging": "sampled"`).

### Edge Rate Limiting (ERL) vs. NGWAF Advanced Rate Limiting (ARL)
- **ERL (`vcl_recv`, pre-cache)** sheds volumetric floods at POP memory speed (`penaltybox` holds up to `200,000` keys/POP, evicting shortest remaining TTL first, with `ttl` in `1m..1h` quantized to `1m` buckets and entry keys `<= 256` bytes; subject to Anycast ECMP multi-node dilution in large POPs).
- **RPS vs. req/min rule**: `ratelimit.check_rate(entry, rc, delta, window, limit, pb, ttl)` evaluates **requests per second (`limit` in `10..70,000,000` RPS, `window` in `{1, 10, 60}`)**: passing `window=60, limit=20` allows `1,200 req/min`.
- **Sub-10-RPS pattern (`20 req/min`) & `resp.tarpit`**: Check `ratelimit.penaltybox_has(pb, client.ip)` first, then test `if (ratelimit.ratecounter_increment(rc, client.ip, 1) > 20) { ratelimit.penaltybox_add(pb, client.ip, 5m); error 601 "Rate Limited"; }` (never `penaltybox.has`/`penaltybox.add`). Guard `resp.tarpit(interval_s, bytes)` strictly inside `vcl_deliver` with `if (fastly.ff.visits_this_service == 0)` (applies to payloads `<= 4,000` bytes).
- **NGWAF ARL (post-cache)** tracks L7 application signals, low-RPS (`< 10` RPS) ATO/credential stuffing, and compound non-IP identifiers globally across POPs.

### GeoIP, IP `acl`s, ContentGuard & Client-Side Protection
- **Country checks vs. IP `acl`s**: Fastly `acl` blocks only compile IPv4/IPv6 literals and `/CIDR` masks, never ISO country codes (`"GB"`), hostnames, or enumerated country subnet lists. Use `client.geo.country_code` (e.g., `"GB"` for the UK) inside `if (fastly.ff.visits_this_service == 0)`, combining `client.ip !~ trusted_ips` when an IP allowlist is needed.
- **ContentGuard (`fastly.bot.*`)**: Evaluate **after** `#FASTLY recv`, verify crawlers via `fastly.bot.category.is_verified` (never raw `User-Agent` alone), block `"Deceitful User-Agent"`, exempt `is_page_preview` and `is_platform_integrations`, and gate unlicensed `is_ai_crawler` / `is_ai_fetcher` traffic with `402` or `403`.
- **Client Challenges & CORS Preflights**: `_fs_ch_cp_*` challenge cookies are host-scoped by default (requiring domain sharing across SPA `www` -> `api` subdomains), fail if `req.http.Fastly-Cookie-Overflow == "1"`, and must never challenge `OPTIONS` CORS preflight requests.

---

## 4. Storage Signing, Media, Compute (Wasm) & Edge AI

- **Object Storage & Private S3/GCS**: Fastly Object Storage exposes 9 regional `<region>.object.fastlystorage.app` endpoints and requires path-style URLs (`/<bucket>/<key>`) when signing with `bereq.awsv4_sign_with_keys(access_key, secret_key, region, "s3")` in `vcl_miss`/`vcl_pass` guarded by `if (!req.backend.is_shield)`.
- **Compression, ESI & Image Optimizer**: Prefer `set resp.http.X-Compress-Hint = "on";` in `vcl_deliver` over pre-cache `beresp.gzip = true`, and never combine `esi;` / `beresp.do_esi = true` with `beresp.gzip` or `beresp.brotli`. Image Optimizer (`X-Fastly-Imageopto-Api: fastly`) supports sources up to `50 MB`, AVIF outputs up to `4,096x4,096`, and `c2pa` v2.4 metadata preservation.
- **Edge Crypto & Service Chaining**: VCL supports `digest.rsa_verify`, `digest.ecdsa_verify` (`ES256`), `crypto.{encrypt,decrypt}_base64` (`aes256, gcm, nopad`), and `digest.secure_is_equal`. Authenticate VCL Service Chaining with short-lived HMAC headers (`fastly.ff.visits_this_pop`), never shared Fastly POP IP allowlists.
- **Edge AI Gateway (`arc.fastly.app` & `ai.fastly.app`)**: Fronting AI Runtime Control Virtual Keys or LLM origins requires `bereq.first_byte_timeout = 120s;` and `beresp.do_stream = true;` (`beresp.gzip = false;`). On AI Accelerator Semantic Cache (`ai.fastly.app`), always namespace `x-semantic-cache-key` with `model + ":" + digest.hash_sha256(req.http.Authorization)` to isolate tenants.
- **VCL vs. Fastly Compute Boundaries**: `KV Store` (`if-generation-match`), `Config Store`, `Secret Store`, `HTMLRewritingStream`, Fanout (`Grip-*`; strip spoofed `Grip-*` on outer VCL ingress), `Ed25519`, and live remote `JWKS` fetches run on **Fastly Compute** (`50 ms` vCPU, `128 MB` Wasm heap, `32` backend fetches), while **Fastly DNS** supports secondary `AXFR` over IPv4 with `TSIG`.
