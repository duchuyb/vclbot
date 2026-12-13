# Security Policy

## Local Execution Model

VCLbot keeps Fastly VCL configurations, prompts, and workspace files local to your machine:

- **No Cloud LLM Calls**: Inference runs against VCLbot's managed local `llama-server` process bound to loopback (`127.0.0.1:8080`) using local Qwen weights (`Qwen3.5-4B-Q4_K_M.gguf` default). `.vcl` files, prompts, and `VCLfiles/custom_instructions.md` are never sent to external LLM APIs.
- **Per-Session Loopback Auth**: Managed `llama-server` instances use a random per-session token stored in a `0600` `--api-key-file` (kept out of `ps aux` command-line arguments), with `--no-webui` and rotated `0600` logs.
- **Owner-Only State and Cache Directories**: `~/.local/state/vclbot/` and `~/.cache/vclbot/kv-cache/` are created with `chmod 0700` so other OS accounts on shared hosts cannot read cached state or `last_generated.vcl`.
- **Explicit Network Calls Only**: VCLbot only makes network requests when you run `vclbot setup`, `vclbot upgrade`, `vclbot check-update`, `vclbot docs <query>`, or `vclbot validate-fastly <file.vcl>` (plus the non-blocking 24-hour GitHub release version check, disabled via `VCLBOT_NO_UPDATE_CHECK=1`; if a release telemetry deduplication endpoint is configured, `VCLBOT_NO_TELEMETRY=1` or `DO_NOT_TRACK=1` disables anonymous `install_id` deduplication).
- **Static VCL Secret Checks**: `vclbot -l` and post-generation verification flag hardcoded API keys, Bearer tokens, Basic-Auth literals, HMAC secrets, and unsafe header/ACL patterns before writing output.

---

## Verifying Release Integrity

Every release on **[GitHub Releases](https://github.com/duchuyb/vclbot/releases)** includes SHA-256 checksums (`SHA256SUMS` and per-archive `.sha256` files). Both `install.sh` and `vclbot upgrade` verify checksums automatically before installing. To verify manually:

```bash
# Linux:
sha256sum -c vclbot-v1.9.0-linux-x86_64.tar.gz.sha256

# macOS:
shasum -a 256 -c vclbot-v1.9.0-macos-arm64.tar.gz.sha256
```

Default `Qwen3.5-4B-Q4_K_M.gguf` downloads are verified by `vclbot setup` against pinned SHA-256 digest `00fe7986ff5f6b463e62455821146049db6f9313603938a70800d1fb69ef11a4`.

---

## Supported Versions

| Version | Supported |
| :--- | :---: |
| `1.9.x` (Latest) | Yes |
| `< 1.9.0` | Upgrade to latest release (`vclbot upgrade`) |

---

## Reporting a Security Issue

- **Private Disclosure**: Report vulnerabilities via **GitHub Private Security Advisories** (`Security` tab -> `Report a vulnerability`) on **[duchuyb/vclbot](https://github.com/duchuyb/vclbot/security/advisories/new)** so fixes can ship prior to public disclosure.

*VCLbot is an independent open-source tool and is not an official Fastly Support or Fastly PSIRT channel. Report Fastly platform vulnerabilities through Fastly's official security process.*
