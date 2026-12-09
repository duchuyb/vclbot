# `VCLfiles/` — Fastly VCL &amp; Standing Instructions Workspace

Place `.vcl` service files inside `VCLfiles/` to inspect, format, lint, simulate, review, or diff them locally with **VCLbot (`v1.8.5`)**, and configure optional standing service context in **[`custom_instructions.md`](./custom_instructions.md)**.

> [!NOTE]
> **Upgrade-Safe Workspace**: `vclbot upgrade` and `install.sh` never overwrite files inside `VCLfiles/`. Brief Mode (`-b` / `-c`) is the default; pass **`-v` / `--verbose`** (or run `vclbot config mode verbose`) for comprehensive multi-section architectural output.

---

## Common Workspace Commands

| Action | Command | Execution |
| :--- | :--- | :---: |
| **List `.vcl` files &amp; static hints** | `vclbot files` | `<20ms` offline |
| **Map subroutines, `#FASTLY` macros &amp; Shielding** | `vclbot outline sample_edge_service.vcl` | `<15ms` offline |
| **Heredoc-safe 2-space VCL formatter** | `vclbot fmt -w sample_edge_service.vcl` *(or `--check`)* | `<10ms` offline |
| **View with scope-aware syntax highlighting** | `vclbot view sample_edge_service.vcl` | `<10ms` offline |
| **40+ rule Fastly compiler &amp; security linter** | `vclbot -l sample_edge_service.vcl` | `<20ms` offline |
| **Request-trace simulator** | `vclbot simulate sample_edge_service.vcl --url /admin --ip 198.51.100.9 --country DE` | `<15ms` offline |
| **Review + colorized unified diff** | `vclbot -r sample_edge_service -d` *(add `-v` for deep audit)* | Local LLM |
| **Interactive multi-turn session** | `vclbot shell` *(then `/review sample_edge_service.vcl`)* | Local LLM |
| **Save or copy verified VCL** | `vclbot save my_rule.vcl` / `vclbot copy` *(SSH/`tmux` OSC-52)* | `<10ms` offline |

---

## Standing Service Instructions ([`custom_instructions.md`](./custom_instructions.md))

Uncomment or add short bullet points in **[`custom_instructions.md`](./custom_instructions.md)** (canonical `Host` domain, backend identifiers, Origin Shielding topology, or licensed Fastly entitlements):
- **Zero cost when commented**: Lines starting with `#` are ignored (`0` tokens).
- **Zero KV-cache invalidation**: Active bullets append after the pre-warmed domain KV snapshot boundary (`sk_*.bin`).
- **Per-invocation overrides**: Pass `--instructions FILE` or `--no-instructions`.
