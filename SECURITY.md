# Security Policy

## Local-First Privacy & Execution Model

VCLbot is engineered from the ground up to keep **your Fastly VCL configurations 100% private on your local machine**:

- **Zero Cloud LLM Transmission**: All inference runs strictly against VCLbot's managed local `llama-server` process bound to loopback (`127.0.0.1:8080`) using local Qwen weights (`Qwen3.5-4B-Q4_K_M.gguf` default). Your `.vcl` files, prompts, and `VCLfiles/custom_instructions.md` are **never** sent to external LLM APIs.
- **Per-Session Loopback Authentication**: The managed `llama-server` binds a cryptographically random per-session token passed via a `0600` `--api-key-file` (never exposed in `ps aux` command-line arguments) with `--no-webui` and quiet rotated logs (`-lv 1`, `0600`).
- **Owner-Only Local State & Cache Directories**: `~/.local/state/vclbot/` and `~/.cache/vclbot/kv-cache/` are created with `chmod 0700` so other OS accounts on shared hosts cannot inspect cached state or `last_generated.vcl`.
- **Opt-In Network Calls Only**: VCLbot only accesses the network when you explicitly invoke `vclbot setup`, `vclbot upgrade`, `vclbot check-update`, `vclbot docs <query>`, or `vclbot validate-fastly <file.vcl>` (plus the non-blocking 24-hour GitHub release version check, which you can disable anytime via `VCLBOT_NO_UPDATE_CHECK=1`).
- **Static VCL Secret Hygiene**: VCLbot's offline linter (`vclbot -l`) and post-generation gate automatically flag hardcoded API keys, Bearer tokens, Basic-Auth literals, HMAC keys, and unsafe header/ACL patterns before writing output.

---

## Verifying Release Integrity

Every official release on **[GitHub Releases](https://github.com/duchuyb/vclbot/releases)** publishes SHA-256 checksums (`SHA256SUMS` and per-archive `.sha256` files). Both `install.sh` and `vclbot upgrade` verify checksums automatically before installing. To verify manually:

```bash
# Linux:
sha256sum -c vclbot-v1.8.3-linux-x86_64.tar.gz.sha256

# macOS:
shasum -a 256 -c vclbot-v1.8.3-macos-arm64.tar.gz.sha256
```

Default `Qwen3.5-4B-Q4_K_M.gguf` downloads are also verified by `vclbot setup` against the pinned SHA-256 digest (`00fe7986ff5f6b463e62455821146049db6f9313603938a70800d1fb69ef11a4`).

---

## Supported Versions

| Version | Supported |
| :--- | :---: |
| `1.8.x` (Latest) | Yes |
| `< 1.8.0` | Upgrade to latest release (`vclbot upgrade`) |

---

## Reporting a Security Issue

- **Private Disclosure**: Please use **GitHub Private Security Advisories** (`Security` tab -> `Report a vulnerability`) on **[duchuyb/vclbot](https://github.com/duchuyb/vclbot/security/advisories/new)** so issues can be fixed before public disclosure.

*Note: VCLbot is an independent engineering assistant and is not an official Fastly Support or Fastly PSIRT channel. For Fastly platform security issues, use Fastly's official security reporting process.*
