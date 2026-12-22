# `VCLfiles/`: Fastly VCL and Standing Instructions Workspace

Place `.vcl` service files in `VCLfiles/` to inspect, format, lint, simulate, review, or diff them locally with **VCLbot (`v1.10.0`)**, configure optional standing service context in **[`custom_instructions.md`](./custom_instructions.md)**, and add optional per-line regression prompts in **[`debug_prompts.txt`](./debug_prompts.txt)**.

> [!NOTE]
> **Upgrade-Safe Workspace**: `vclbot upgrade`, `install.sh`, and `install.ps1` never overwrite files inside `VCLfiles/`. Brief Mode (`-b` / `-c`) is the default; pass `-v` / `--verbose` (or run `vclbot config mode verbose`) when you want detailed architectural and verification sections.

---

## Common Workspace Commands

| Action | Command | Execution |
| :--- | :--- | :---: |
| **List `.vcl` files and static hints** | `vclbot files` | `<20ms` offline |
| **Map subroutines, `#FASTLY` macros, and Shielding** | `vclbot outline sample_edge_service.vcl` | `<15ms` offline |
| **Heredoc-safe 2-space VCL formatter** | `vclbot fmt -w sample_edge_service.vcl` *(or `--check`)* | `<10ms` offline |
| **View with scope-aware syntax highlighting** | `vclbot view sample_edge_service.vcl` | `<10ms` offline |
| **70+ rule Fastly compiler and security linter** | `vclbot -l sample_edge_service.vcl` | `<20ms` offline |
| **Toggle or preview the 4-Gear Prompt Optimizer** | `vclbot refine <on \| off \| status \| "https redirect">` | `<1ms` offline |
| **VCLbot Sentinel POP simulator & `--diagnose` auditor** | `vclbot sentinel sample_edge_service.vcl --url /admin --wire -a "clientFetch.status is 403"` *(or `--diagnose -v`, `--concurrent 10`)* | `<10ms` offline |
| **System, drift & Auto-Repair diagnostic suite** | `vclbot diag` *(or `vclbot diag --offline` / `--save`)* | Offline + Live |
| **Review + colorized unified diff** | `vclbot -r sample_edge_service -d` *(add `-v` for deep audit)* | Local LLM |
| **Interactive multi-turn session** | `vclbot shell` *(then `/review sample_edge_service.vcl`)* | Local LLM |
| **Save or copy verified VCL** | `vclbot save my_rule.vcl` / `vclbot copy` *(SSH/`tmux` OSC-52)* | `<10ms` offline |

---

## Standing Service Instructions ([`custom_instructions.md`](./custom_instructions.md))

Uncomment or add short bullet points in **[`custom_instructions.md`](./custom_instructions.md)** (canonical `Host` domain, backend identifiers, Origin Shielding topology, or licensed Fastly entitlements):
- **Zero cost when commented**: Lines starting with `#` are ignored (`0` tokens).
- **No KV-cache invalidation**: Active bullets append after the pre-warmed domain KV snapshot boundary (`sk_*.bin`).
- **Per-invocation overrides**: Pass `--instructions FILE` or `--no-instructions`.

---

## Custom Regression & Feedback Suite ([`debug_prompts.txt`](./debug_prompts.txt))

Add 1 prompt per line in **[`debug_prompts.txt`](./debug_prompts.txt)** (supporting leading `-b` / `-v` / `-e` flags and optional `|| must: <regex>` / `|| forbid: <regex>` assertions) and run `vclbot diag --save` to generate a privacy-redacted OS, hardware, `tok/s`, drift, and Auto-Repair report in `VCLfiles/vclbot_diag_<timestamp>.md`.
