# Wiki 06 — Testing, Static VCL Validation, Fastly Fiddle & Troubleshooting

[<- Back to Wiki Home](./Home.md) | [Previous: Performance & Pi 5 Tuning](./05-Performance-and-Raspberry-Pi-5-Tuning.md) | [Next: Installation & FAQ ->](./07-Installation-and-FAQ.md)

VCLbot enforces **defense-in-depth verification** across its **299 reference patterns**, **37 Fastly architecture/product/troubleshooting guides**, and **every live LLM response**, while keeping a strict honesty boundary between static syntax checks (`SYNTAX-CHECKED`), offline request simulation (`vclbot simulate`), and live Fastly edge execution (`FIDDLE-VALIDATED` / `vclbot validate-fastly`).

---

## 1. Enforced Static Fastly VCL Compiler, Subroutine-Scope, Arity & Security Rules (`40+` Checks)

Both `vclbot -l <file.vcl>` (`<20ms` offline CLI linter) and VCLbot's live post-generation gate (+ automatic 1-shot KV-cached self-repair) enforce **40+ deterministic Fastly rules**:

| Category | Forbidden / Checked Pattern | Why It Fails in Fastly Production |
| :--- | :--- | :--- |
| **Varnish 4–7 Hallucinations** | `vcl 4.0;`, `import <vmod>;`, `sub vcl_synth`, `return(synth(...))`, `return(pipe)`, `sub vcl_backend_fetch`, `sub vcl_backend_response`, `sub vcl_init`, `beresp.uncacheable`, `req.backend_hint`, `return(hash);` in `vcl_recv` | Fastly VCL derives from Varnish 2.1.5; all of these fail Fastly VCL compilation immediately. |
| **Compile-Time Protected Headers** | `set`/`unset`/`add`/`remove` on `Content-Length`, `Content-Range`, `Expect`, `Fastly-FF`, `Proxy-Authenticate`, `Proxy-Authorization`, `TE`, `Trailer`, `Transfer-Encoding`, `Upgrade` | Fastly's VCL compiler rejects mutations on these 10 protected framing/hop-by-hop headers. |
| **Deep Subroutine Scope, Legal Exits & ESI** | `beresp.*` outside `vcl_fetch`, `bereq.*` outside `vcl_miss`/`pass`/`fetch`, `resp.*` outside `vcl_deliver`/`log`, `synthetic` outside `vcl_error`, illegal `return(...)`/`error`/`restart` per hook, or `esi;`/`beresp.do_esi` + `beresp.gzip`/`brotli = true` | Fastly compiles each `sub vcl_*` against strict per-hook C structs and FSM exits; combining ESI with pre-cache compression corrupts ESI assembly. |
| **Function Arity, Bounds & Read-Only Vars** | Wrong arg count or bounds on `ratelimit.check_rate` (`7` args, `window` in `{1,10,60}`, `limit >= 10`), `check_rates` (`11` args), `penaltybox.add` (`1m..1h`), `digest.awsv4_hmac` (`5` args), `bereq.awsv4_sign_with_keys` (`4` args in `miss`/`pass`), `resp.tarpit` (`2` args), or `set` on read-only vars | Catches signature hallucinations and invalid ERL windows/TTLs offline in `<10ms`. |
| **Undefined Symbols & Block-Top `declare local`** | Undeclared `var.<name>`, `call <custom_sub>`, `acl`, `table`, `backend`/`director`, `ratecounter`, `penaltybox`, or `declare local` placed after executable statements | Fastly requires `declare local var.<name> <TYPE>;` at the top of its `{ ... }` block and rejects undefined local/ACL/sub symbols. |
| **Top-Level Declarations & `acl` CIDRs** | Country codes/strings in `acl { "GB"; }`, invalid `/CIDR` prefix (`>32` IPv4 / `>128` IPv6), declarations nested inside `sub`, or unused `acl`s | Fastly `acl`s **only** accept IPv4/IPv6 addresses and valid `/CIDR` masks outside quotes at top-level. |
| **Heredoc & Brace Lexing** | Unescaped `"}` inside `{"..."}` JSON heredocs (`{"{"a":"b"}"}`) or unbalanced `{` / `}` across `{"..."}` and `{tag"..."tag}` | `"}` closes untagged VCL heredocs early; insert a space (`{"{"a":"b" }"}`) or use `{json"{"a":"b"}"json}`. |
| **Priority #1 Secret Hygiene** | Hardcoded `sk-proj-*`, `sk-ant-*`, `AKIA*`, `GOOG1*`, Bearer tokens, Basic-Auth base64 literals, HMAC keys, or salts | Secrets in VCL are readable in service versions; always store secrets in `write_only=true` Edge Dictionaries (`table.lookup`). |
| **Mode & Fiddle Honesty** | Emitting ```` ```vcl ```` in `LEARN / EXPLAIN` mode, omitting `client.geo.*` on geo prompts, or claiming *"Fiddle test is verified"* | Prevents unsolicited code dumps on conceptual questions and prevents hallucinated test verification. |

---

## 2. Offline Inspection, Formatting, Simulation & Live Fastly Validation

```bash
# 1. List VCLfiles/, inspect subroutine/macro/Shielding architecture, and enforce clean 2-space formatting:
vclbot files
vclbot outline sample_edge_service.vcl
vclbot fmt --check sample_edge_service.vcl    # CI check (rc=0 clean, rc=1 needs formatting; pass -w to write)

# 2. Run <20ms deep static Fastly compiler & security lint:
vclbot -l sample_edge_service.vcl

# 3. Trace simulated edge requests across vcl_recv -> vcl_hash -> vcl_miss/hit -> vcl_fetch -> vcl_deliver/error:
vclbot simulate sample_edge_service.vcl --url /admin --ip 198.51.100.9 --country DE
vclbot simulate sample_edge_service.vcl --url /assets/logo.png --hit

# 4. Optional live Fastly compiler API check (requires FASTLY_API_TOKEN & FASTLY_SERVICE_ID):
vclbot validate-fastly sample_edge_service.vcl
```

---

## 3. Artefact Lifecycle & Fastly Fiddle Workflow (`--fiddle` & `-y`)

Every VCL draft progresses through three explicit states:
1. **`UNVERIFIED-DRAFT`**: Freshly written or LLM-generated VCL prior to live execution.
2. **`SYNTAX-CHECKED`**: Passed VCLbot's static Fastly compiler and security linter (`vclbot -l`).
3. **`FIDDLE-VALIDATED`**: Executed against a mock origin in **Fastly Fiddle** (`https://fiddle.fastly.dev`) with verified request/response headers and state transitions.

### Testing in Fastly Fiddle Quickly
Generate Fiddle-ready snippets and copy them straight to your clipboard (even over SSH/`tmux` via OSC-52!) using `--fiddle -y`:
```bash
vclbot --fiddle -y "ban users outside the UK while allowing 203.0.113.0/24 via ACL"
```
- Paste top-level `acl`, `table`, `ratecounter`, `penaltybox`, and `director` declarations into Fiddle's **`init`** pane.
- Paste subroutine bodies (without outer `sub vcl_recv { #FASTLY recv ... }` wrappers) into Fiddle's **`recv`**, **`hash`**, **`hit`**, **`miss`**, **`pass`**, **`fetch`**, **`deliver`**, **`error`**, and **`log`** panes.

---

## 4. Troubleshooting Playbook

| Symptom | Root Cause | Fix |
| :--- | :--- | :--- |
| **First query in a Fastly domain takes ~50–65s on Pi 5 before streaming** | That domain's local `sk_*.bin` KV snapshot was cold and is being built & saved automatically for the first time. | Subsequent queries in that domain restore in `<1s` (in both `-b` Brief and `-v` Verbose modes)! Run `vclbot kv warm-hot` (top 5) or `vclbot kv warm-all` (all 15) once to pre-warm ahead of time. |
| **Live Fastly `503 Unknown wasm backend error`, `Error 54113`, `421`, or challenge loop** | Operational Fastly service / NGWAF / Shielding / mTLS / CSP configuration issue. | Run `vclbot -v "<exact error or symptom>"` (or `/troubleshoot` inside `vclbot shell`) to trigger Domain `15` incident runbook triage + ACL-gated diagnostic VCL. |
| **Low disk space on microSD card** | Multiple `.gguf` models have cached 14 `sk_*.bin` snapshots (`~1.7 GiB` per model). | Run `vclbot kv status`, cap snapshots via `vclbot kv max 8`, or run `vclbot kv prune` / `vclbot kv clear`. |
| **`vclbot status` shows `mlock=0 kB` or high RAM usage** | `llama-server` was started externally without `--no-mmap` or OS `RLIMIT_MEMLOCK` was capped. | Run `vclbot service install` (sets `LimitMEMLOCK=infinity`) or `vclbot restart` so VCLbot manages `llama-server` with `--no-mmap` (`3.64 GiB` RSS). |
| **Conceptual question (`"how does X work?"`) emitted VCL code** | Prompt included an explicit implementation verb (`"write"`, `"configure"`, `"include an ACL"`). | Pass **`-e` / `--explain`** (`vclbot -e "how does X work?"`) to force `LEARN / EXPLAIN` mode with zero VCL blocks. |
| **`vclbot copy` over SSH did not update local clipboard** | Terminal emulator has OSC-52 clipboard writes disabled in preferences. | Enable *"Allow clipboard access (OSC 52)"* in iTerm2 / Windows Terminal / Kitty / Alacritty / Ghostty (`tmux` passthrough is handled automatically). |
| **`vclbot switch 3b` says cannot switch unmanaged server** | An external `llama-server` was launched manually outside VCLbot. | Stop the external `llama-server` process (`pkill llama-server`), then run `vclbot switch 3b` so VCLbot manages the PID cleanly. |
