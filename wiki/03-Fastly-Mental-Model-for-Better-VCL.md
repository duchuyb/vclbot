# Wiki 03 — Fastly Mental Model: How Platform Knowledge Shapes Better VCL

[<- Back to Wiki Home](./Home.md) | [Previous: Architecture & KV Engine](./02-Architecture-and-KV-Cache-Engine.md) | [Next: Performance & Pi 5 Tuning ->](./05-Performance-and-Raspberry-Pi-5-Tuning.md)

A core design principle of VCLbot is that **you cannot write production-grade Fastly VCL in isolation from Fastly's distributed POP architecture and security subsystems**. This page synthesizes the foundational mental model captured across VCLbot's Fastly VCL core specification and all **37 modular platform, product, architecture, and troubleshooting guides**.

---

## 1. The Fastly VCL State Machine (Varnish 2.1.5 Dialect)

Fastly VCL is compiled to native machine code (`.so`) from a heavily extended fork of **Varnish 2.1.5**—**never** Varnish 4, 6, or 7.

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
    DELIV --> LOG["vcl_log<br/>(Post-Delivery)"]
```

### Non-Negotiable Dialect & Scope Rules
- **Always include `#FASTLY <hook>`** (`#FASTLY recv`, `#FASTLY fetch`, etc.) inside full Custom VCL subroutines so Fastly's platform macros (Shielding, TLS, NGWAF, Image Optimizer, gzip) execute.
- **Strict variable scopes**:
  - `bereq.*` exists **only** in `vcl_miss`, `vcl_pass`, `vcl_fetch` (setting `req.first_byte_timeout` in `vcl_recv` is a compile error!).
  - `beresp.*` exists **only** in `vcl_fetch`.
  - `obj.*` exists **only** in `vcl_hit` and `vcl_error` (`synthetic {"..."};` is legal **only** in `vcl_error`).
  - `resp.*` exists **only** in `vcl_deliver` and `vcl_log`.
- **Empty-string `""` truthiness trap**: `set var.s = ""; if (var.s)` evaluates **TRUE** in VCL because `""` is allocated (non-null). Always test `std.strlen(var.s) > 0`.
- **JSON Heredoc `"}` lexer rule**: `{"..."}` closes on the very first `"}` character pair. In synthetic JSON, either place a space before the final brace (`synthetic {"{"status":403,"error":"denied" }"};`) or use a tagged heredoc (`synthetic {json"{"status":403,"error":"denied"}"json};`).
- **10 Compile-Time Protected Headers**: Fastly's VCL compiler rejects `set`/`unset`/`add`/`remove` on `Content-Length`, `Content-Range`, `Expect`, `Fastly-FF`, `Proxy-Authenticate`, `Proxy-Authorization`, `TE`, `Trailer`, `Transfer-Encoding`, and `Upgrade`.

---

## 2. Distributed CDN Mechanics (`arch_05a` – `arch_05d`)

### 2.1 Intra-POP Clustering: Delivery Node vs. Fetch Node (`arch_05a`)
When `return(lookup)` hashes an object inside a Fastly POP, Fastly routes the cache lookup to a deterministic storage server (**Fetch Node**):
- **Delivery Node**: Runs `vcl_recv`, `vcl_deliver`, `vcl_error`, `vcl_log`.
- **Fetch Node**: Runs `vcl_hit`, `vcl_miss`, `vcl_pass`, `vcl_fetch` on a **serialized copy** of `req`.
- **VCL Rule**: Any `set req.http.X-Foo = "bar";` performed in `vcl_miss` or `vcl_fetch` is **discarded** when the Fetch Node returns the object to the Delivery Node! To pass metadata to `vcl_deliver`, write `set beresp.http.X-Internal-Foo = "bar";` in `vcl_fetch`, read `resp.http.X-Internal-Foo` in `vcl_deliver`, and `unset resp.http.X-Internal-Foo;` before sending to the client.

### 2.2 Origin Shielding: Double VCL Execution (`arch_05b`)
With Origin Shielding enabled, a cache miss travels **Client -> Edge POP -> Shield POP -> Origin**. Both POPs run the **exact same VCL service**:
- On the Edge POP: `fastly.ff.visits_this_service == 0` (`client.ip` is the real end user).
- On the Shield POP: `fastly.ff.visits_this_service > 0` (`client.ip` is the **Fastly Edge POP's egress IP**!).
- **VCL Rule**: Always wrap IP `acl` bans, GeoIP restrictions, untrusted header stripping (`unset req.http.X-Forwarded-User`), and Edge Rate Limiting inside `if (fastly.ff.visits_this_service == 0)`—otherwise the Shield POP will rate-limit or 403 an entire Fastly Edge POP!

### 2.3 Request Collapsing & Hit-for-Pass (`arch_05c`)
Concurrent misses for the same `vcl_hash` key queue on a waiting list behind the single origin fetch. If the origin returns an uncacheable response (`Set-Cookie`, `Cache-Control: private`), failing to mark it **Hit-for-Pass** (`return(pass)` in `vcl_fetch`) forces queued callers to execute **serially one-by-one**! Always `return(pass)` in `vcl_recv` on authenticated requests and `return(pass)` in `vcl_fetch` on uncacheable responses.

### 2.4 Streaming Miss vs. Segmented Caching (`arch_05d`)
- `set beresp.do_stream = true;` (`vcl_fetch`): Flushes chunks to the client immediately as they arrive from origin—essential for **LLM SSE token streams**, live HLS/DASH manifests, and low-TTFB chunked responses.
- `set req.enable_segmented_caching = true;` (`vcl_recv`): Splits multi-gigabyte VOD/ISOs into independently cached byte-range chunks (`Range` requests)—**incompatible** with `do_stream` on the same request.

---

## 3. Fastly Security Products & VCL Interlocks (`prod_06a` – `prod_10b`)

### 3.1 Fastly Next-Gen WAF — NGWAF (`prod_06a`)
- **What It Is**: Signal Sciences-derived application/API WAF replacing brittle PCRE signature rules with **SmartParse** (contextual lexical AST analysis of SQL, HTML/JS, JSON, XML, command injection) and **threshold-based decisioning**.
- **3-Component Architecture**:
  1. **Module / Edge Hook**: Intercepts HTTP/HTTPS traffic and communicates with the Agent over low-latency IPC (**fail-open** by default if timeout/error occurs).
  2. **Agent**: Runs SmartParse locally, evaluates workspace/corp rules & signal velocity thresholds, redacts sensitive fields (passwords, tokens, PII) in memory, and polls/reports redacted telemetry every **30 seconds**.
  3. **Cloud Engine & Network Learning Exchange (NLX)**: Control plane distributing rules/configs and sharing verified attacker IP intelligence across the Fastly customer network.
- **Signals & Selective Mitigation**: Categorizes traffic into **Attack** (`SQLI`, `XSS`, `CMDEXE`), **Anomaly** (`404`/`429`/`5xx` spikes, scanner UAs), **ATO / Business Logic** (`login-attempt`, `login-failure`), **Bot/Rate**, and **Custom** signals. Instead of blocking a whole corporate/university NAT IP on 1 false positive, default **Selective Mitigation** (`50` attack signals/`1m`, `350`/`10m`, `1,800`/`1h`) blocks **only requests carrying attack payloads** from flagged IPs while letting clean requests pass!
- **5 Deployment Models**: **Fastly Edge WAF** (zero-infrastructure, runs post-cache just before origin fetch), **Web Server + Agent**, **Application In-Process / RASP**, **Container / Kubernetes Sidecar**, and **Cloud Reverse-Proxy / Envoy / API Gateway**.
- **How This Shapes VCL**:
  1. Always `unset req.http.X-SigSci-Tags; unset req.http.X-SigSci-Decision;` inside `if (fastly.ff.visits_this_service == 0)` in `vcl_recv` so attackers cannot spoof WAF signals or poison cache keys.
  2. Enrich NGWAF rules with edge-only telemetry (`set req.http.X-SigSci-Tags = "JA4-SUSPECT";`) and strip internal `resp.http.X-SigSci-*` headers in `vcl_deliver`.
  3. **Legacy ModSecurity Edge WAF is retired/sunset**: Never emit legacy `waf.logged` / `waf.executed` / `call waf_debug_log`; use NGWAF (`waf.inspection.{disabled,decision_ms,tags}` in Out-of-Band/Edge deployments and `X-SigSci-*` headers).

### 3.2 Edge Rate Limiting (ERL) vs. NGWAF Advanced Rate Limiting (ARL) (`prod_07`)
- **ERL (`ratecounter` + `penaltybox` in `vcl_recv`)**: Runs **pre-cache** in POP RAM at wire speed (`0ms` origin load).
  - **Critical Math Rule**: `ratelimit.check_rate(entry, rc, delta, window, limit, pb, ttl)` compares an estimated **RPS** rate (`limit >= 10` RPS; `window` in `{1, 10, 60}`). Passing `window=60, limit=20` allows **20 RPS = 1,200 req/min**!
  - For any sub-10-RPS quota (like **20 req/min**), always check `penaltybox.has(pb, key)` first, then `if (ratelimit.ratecounter_increment(rc, key, 1) > 20) { penaltybox.add(pb, key, 5m); error 849; }`.
  - Key login/ATO rate limits on `digest.hash_sha256(Account + ":" + tls.client.ja4)` so 10,000-IP residential proxy pools rotating IPs per request are still caught!
- **NGWAF ARL**: Runs **post-cache** inside the NGWAF Agent on rich Layer-7 parsed signals (JSON body fields, cookies, GraphQL operations, response codes). Use ERL for volumetric outer-edge shedding and ARL for business-logic abuse.

### 3.3 IP `acl`s, GeoIP, ContentGuard & ACD (`prod_08a`, `prod_08b`, `prod_09`)
- **Fastly `acl` Compiler Rule**: Top-level `acl name { "203.0.113.0"/24; ! "203.0.113.9"; }` blocks **only** compile IPv4/IPv6 literals and `/CIDR` masks—never country codes (`"GB"`) or hostnames! Always combine IP allowlists with `client.geo.country_code` inside `vcl_recv`:
  `if (fastly.ff.visits_this_service == 0 && client.ip !~ trusted_ips && client.geo.country_code !~ "^(GB|GG|JE|IM)$") { error 403; }`
- **ContentGuard (`fastly.bot.*`)**: Never trust `req.http.User-Agent ~ "Googlebot"`; require `fastly.bot.category.is_verified` (FCrDNS verified) and block `"Deceitful User-Agent"` (`403`) or unlicensed AI scrapers (`402 Payment Required` / `403`).
- **ACD Client-Side PoW & PCI DSS 4.0.1**: Stateless Proof-of-Work challenges in `vcl_recv` must verify **both** IP-bound HMAC authenticity (`digest.hmac_sha256`) **and** real client SHA-256 CPU work (`digest.hash_sha256(nonce + ":" + counter) ~ "^0000"`), serving JSON `428` to `fetch()`/XHR APIs and HTML challenges only to browser navigations.

---

## 4. Edge AI Platform: ARC (`arc.fastly.app`), Semantic Caching, Bedrock/Vertex & `llms.txt` (`prod_13`, `prod_13b`)

1. **Managed AI Runtime Control (`https://arc.fastly.app`)**: Fastly's managed LLM gateway accepts Virtual Keys directly via standard OpenAI (`/v1/chat/completions`, `/v1/responses` with `Authorization: Bearer <vk>`) and Anthropic (`/v1/messages` with `x-api-key: <vk>`) API shapes — supporting BYO endpoints, keyless AWS Bedrock IAM role assumption, Google Vertex AI Workload Identity Federation, ordered provider failover, monthly USD spend caps (`Alert` / `Alert & Block`), RPM + TPM (`1..10M`) rate limits, and per-key AI Firewall (`Log` / `Block`). When fronting ARC or direct providers (`Bedrock` via `bereq.awsv4_sign_with_keys`, `Vertex` Gemini, `OpenAI`, `Anthropic`) with a Fastly VCL service, set `bereq.first_byte_timeout = 120s;` + `beresp.do_stream = true;` (with `beresp.gzip = false;` / `beresp.brotli = false;`) for SSE token streaming.
2. **AI Accelerator (`https://ai.fastly.app` Semantic Caching)**: Authenticates with `Fastly-Key`, sets `x-semantic-threshold` (default `0.75`, e.g. `"0.88"`), and **always namespaces `x-semantic-cache-key` (default `"_default_"`) with `model + ":" + digest.hash_sha256(req.http.Authorization)`** so Tenant A never receives Tenant B's cached completion.
3. **AI Crawler Governance (`llms.txt`, RSL, TollBit & Skyfire)**: Serve machine-readable `llms.txt` + `Link: <...>; rel="license"` RSL headers while monetizing or gating unlicensed `fastly.bot.category.is_ai_crawler` / `is_ai_fetcher` bots via TollBit, Skyfire KYAPay, or `402 Payment Required` / `403`.

---

## 5. Cloud Storage Signing, Waiting Rooms, Crypto & Real-Time Edge (`prod_04b`, `prod_04c`, `arch_05e`, `arch_07b`, `prod_10b`, `prod_11b`, `prod_11c`)

1. **Fastly Object Storage & Private S3 / GCS (`prod_04b`, `arch_04c`)**: Fastly Object Storage provides **9 GA regional endpoints** (`us-west-1`, `us-central-1`, `us-east-1`, `uk-east-1`, `eu-west-1`, `eu-central`, `eu-south-1`, `jp-central-1`, `au-east-1` at `<region>.object.fastlystorage.app`) and requires **path-style addressing** (`/<bucket>/<key>`) when signing with Fastly's 1-call `bereq.awsv4_sign_with_keys(access_key, secret_key, region, "s3")` (checking `fastly.error == "EAWSSIGN"`) or 5-arg `digest.awsv4_hmac(...)` inside `vcl_miss`/`vcl_pass` guarded by `if (!req.backend.is_shield)`. Strip `beresp.http.x-amz-*` / `x-goog-*` metadata in `vcl_fetch`.
2. **Dynamic Compression, Image Optimizer (`IO`), Video OTFP, ESI & `103 Early Hints` (`arch_05e`, `prod_11a`)**: Prefer `set resp.http.X-Compress-Hint = "on"` in `vcl_deliver` over pre-cache `beresp.gzip = true`, **never** combine `esi;` / `beresp.do_esi = true` with `beresp.gzip`/`beresp.brotli = true`, advertise HTTP/3 via `h3.alt_svc()` in `vcl_recv` + `early_hints("link: ...")`, and route Image Optimizer (`X-Fastly-Imageopto-Api: fastly`, `50 MB` source limit, `4,096x4,096` AVIF ceiling, `c2pa` v2.4) and live LL-HLS `.m4s` segments through Origin/Media Shielding.
3. **Stateless Virtual Waiting Rooms & `resp.tarpit` (`arch_07b`)**: Smooth flash-crowd surges with zero origin load via HMAC-signed jittered admission cookies (`digest.secure_is_equal` + `synthetic.base64` `private, no-store` refresh pages), or stall abusive scanners via `resp.tarpit(1, 300);` in `vcl_deliver` and `set client.socket.pace = 64;`.
4. **Native Asymmetric JWT (`RS256` / `ES256`), `crypto.*` AES-GCM & Timing-Safe Digests (`prod_10b`)**: Fastly VCL natively verifies `RS256`/`RS512` via `digest.rsa_verify(...)`, `ES256` (P-256) via `digest.ecdsa_verify(...)`, encrypts/decrypts payloads via `crypto.encrypt_base64`/`decrypt_base64` (`aes256, gcm, nopad` — never reuse IVs!), and compares HMAC digests via `digest.secure_is_equal(a, b)` (while live remote `JWKS` fetching and `Ed25519` belong on Fastly Compute).
5. **Real-Time Logging & Compute Fanout Chaining (`prod_11b`, `prod_11c`)**: Emit W3C `traceparent` + structured JSON/CEF logs in `vcl_log` (redacting PII via `addr.is_ipv4`/`is_ipv6` CIDR masking). Remember **Fastly Fanout** (GRIP Pub/Sub) runs on **Fastly Compute**, not VCL—when chaining VCL in front of a Compute Fanout backend, always `unset` spoofed client `Grip-*` headers on outer ingress (`visits_this_service == 0`).

---

## 6. Fastly Platform, Compute (Wasm), Service Chaining & Observability (`plat_14a` – `plat_14e`, `arch_05f`)

1. **VCL Services vs. Fastly Compute (Wasm)**: VCL compiles declarative HTTP/caching state machines to `.so` shared libraries, whereas **Fastly Compute** instantiates a fresh per-request WebAssembly sandbox (`JS`/`Rust`/`Go`) in microseconds with SDK access to **KV Store**, **Config Store**, **Secret Store**, **`HTMLRewritingStream`**, dynamic backends, and `Ed25519` / live `JWKS` caching.
2. **Service Chaining Security (`arch_05f`)**: Never trust Fastly public IP allowlists between Service 1 and Service 2 (all Fastly customer services share egress POP IPs!). Authenticate chained hops using a `±2s` time-windowed HMAC signature (`server.datacenter` + `digest.time_hmac_sha256` / `digest.secure_is_equal`) and track intra-POP hops via `fastly.ff.visits_this_pop`.
3. **Custom `director` + Shielding & Live Media (`arch_05b`, `prod_11d`)**: Assigning a custom `director` in `vcl_recv` disables automatic Origin Shielding unless paired with `fastly.try_select_shield(ssl_shield_..., dir)` or switched in `vcl_miss`/`vcl_pass`. Enable Media Shielding for **live HLS/DASH streams** (`do_stream` on segments only), bypassing Shielding only for cold multi-GB VOD.
4. **Platform Limits & Boundaries**: **API Discovery & API Enforcement** (OpenAPI 3.0, VCL services only), **Fastly DNS** (secondary `AXFR`-only over IPv4 with `TSIG`; no `IXFR`, `DNSSEC`, or apex `ALIAS`), **Certainly TLS** (CAA `issue "certainly.com"`), **Fastly Compute** (`50 ms` vCPU, `128 MB` Wasm heap, `32` backend fetches, `200` dynamic backends, `KV Store` `if-generation-match`), **Fastly Staging** (`fastly.is_staging`), and **Precision Path** (`beresp.used_alternate_path_to_origin`) operate natively across the Fastly platform.
