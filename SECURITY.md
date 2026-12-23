# Security Policy

## Local Execution Model

VCLbot keeps Fastly VCL configurations, prompts, and workspace files local to your machine:

- **No Cloud LLM Calls**: Inference runs against VCLbot's managed local `llama-server` process bound to a private `0600` Unix domain socket (`~/.local/state/vclbot/llama.sock`, falling back to `127.0.0.1:8080` loopback where Unix sockets are unavailable) using local Qwen weights (`Qwen3.5-4B-Q4_K_M.gguf` default). `.vcl` files, prompts, and `VCLfiles/custom_instructions.md` are never sent to external LLM APIs.
- **Process Memory & Per-Session Auth Hardening**: Public builds enable OS non-dumpable / anti-attach process protections (`RLIMIT_CORE=0`, Linux `PR_SET_DUMPABLE=0`, macOS `PT_DENY_ATTACH`, Windows `VirtualLock`), decrypt only per-turn reference entries on demand with immediate buffer zeroing, and authenticate `llama-server` via a random `0600` `--api-key-file` (kept out of process arguments) with `--no-webui` and rotated `0600` logs.
- **Owner-Only State and Cache Directories**: `~/.local/state/vclbot/` and `~/.cache/vclbot/kv-cache/` (`%LOCALAPPDATA%\vclbot` on Windows 11 with NTFS `icacls` owner-only ACLs) are created with `chmod 0700` so other OS accounts on shared hosts cannot read cached state or `last_generated.vcl`.
- **Zero Fastly Credentials or Account Access & Explicit Network Calls Only**: VCLbot never reads Fastly API tokens (`FASTLY_API_TOKEN`) or accesses Fastly customer accounts. It only makes network requests when you explicitly run `vclbot setup`, `vclbot upgrade`, `vclbot check-update`, `vclbot docs <query>` (unauthenticated public documentation search), or `vclbot fiddle` / `-F` (optional public `fiddle.fastly.dev` session), plus the non-blocking 24-hour GitHub release version check (disabled via `VCLBOT_NO_UPDATE_CHECK=1`; if a release telemetry deduplication endpoint is configured, `VCLBOT_NO_TELEMETRY=1` or `DO_NOT_TRACK=1` disables anonymous `install_id` deduplication).
- **Static VCL Secret Checks**: `vclbot -l` and post-generation verification flag hardcoded API keys, Bearer tokens, Basic-Auth literals, HMAC secrets, and unsafe header/ACL patterns before writing output.

---

## Verifying Release Integrity

Every release on **[GitHub Releases](https://github.com/duchuyb/vclbot/releases)** includes SHA-256 checksums (`SHA256SUMS` and per-archive `.sha256` files) and GitHub Sigstore SLSA build provenance attestations. `install.sh`, `install.ps1`, and `vclbot upgrade` verify SHA-256 checksums automatically before installing. To verify manually:

```bash
# Linux:
sha256sum -c vclbot-v1.10.0-linux-x86_64.tar.gz.sha256

# macOS:
shasum -a 256 -c vclbot-v1.10.0-macos-arm64.tar.gz.sha256

# Windows PowerShell:
Get-FileHash .\vclbot-v1.10.0-windows-x86_64.zip -Algorithm SHA256
```

`vclbot setup` enforces fail-closed SHA-256 verification on all Qwen3.5 GGUF downloads (default `Qwen3.5-4B-Q4_K_M.gguf` digest `00fe7986ff5f6b463e62455821146049db6f9313603938a70800d1fb69ef11a4`) and pinned `llama.cpp` (`b13638`) prebuilt engine archives.

---

## Supported Versions

| Version | Supported |
| :--- | :---: |
| `1.10.x` (Latest) | Yes |
| `<= 1.9.12` | No (Retired and removed - upgrade via `vclbot upgrade` to `v1.10.0+` and unset/revoke any `FASTLY_API_TOKEN` previously exported for legacy `validate-fastly`) |

---

## Reporting a Security Issue

- **Private Disclosure**: Report vulnerabilities via **GitHub Private Security Advisories** (`Security` tab -> `Report a vulnerability`) on **[duchuyb/vclbot](https://github.com/duchuyb/vclbot/security/advisories/new)** so fixes can ship prior to public disclosure.

*VCLbot is an independent open-source tool and is not an official Fastly Support or Fastly PSIRT channel. Report Fastly platform vulnerabilities through Fastly's official security process.*
