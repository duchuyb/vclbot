# 📁 `VCLfiles/` — Your Fastly VCL &amp; Custom Instructions Workspace

Drop any `.vcl` service file into `VCLfiles/` to **outline, format, view, review, diff, lint, simulate, or optimize** it locally with **VCLbot (`v1.7.4`)** — and optionally configure your standing service preferences in **[`custom_instructions.md`](./custom_instructions.md)**.

> [!TIP]
> **Upgrade-Safe Workspace**: `vclbot upgrade` and `install.sh` **never** overwrite your files inside `VCLfiles/`. Brief Mode is ON by default (pass `-D` / `--detailed` anytime for full multi-section prose).

---

## ⚡ Quick Workspace Commands

| Goal | Command | Speed |
| :--- | :--- | :---: |
| 📂 **List `.vcl` files &amp; lint hints** | `vclbot files` | `<20ms` |
| 🗺️ **Map subroutines, `#FASTLY` macros &amp; Shielding** | `vclbot outline sample_edge_service.vcl` | `<15ms` |
| 🧹 **Heredoc-safe 2-space VCL formatter** | `vclbot fmt -w sample_edge_service.vcl` *(or `--check`)* | `<10ms` |
| 🎨 **View with 3-scope syntax highlighting** | `vclbot view sample_edge_service.vcl` | `<10ms` |
| 🛡️ **Offline 40+ rule compiler &amp; security linter** | `vclbot -l sample_edge_service.vcl` | `<20ms` |
| 🧪 **Offline request-trace simulator** | `vclbot simulate sample_edge_service.vcl --url /admin --ip 198.51.100.9 --country DE` | `<15ms` |
| 🔍 **AI Review + colorized unified diff** | `vclbot -r sample_edge_service -d` | Local LLM |
| 💾 **Save review output or last generated VCL** | `vclbot -r sample_edge_service -o VCLfiles/sample.optimized.vcl` / `vclbot save my_rule.vcl` | `<10ms` |
| 📋 **Copy verified VCL (SSH/`tmux` OSC-52 safe)** | `vclbot copy` *(or `vclbot copy sample_edge_service.vcl`)* | `<10ms` |

---

## 📝 Optional Standing Instructions ([`custom_instructions.md`](./custom_instructions.md))

Uncomment or add short bullet points in **[`custom_instructions.md`](./custom_instructions.md)** (such as your canonical `Host` domain, backend names, Origin Shielding status, or licensed Fastly entitlements):
- **Zero cost when unused**: Commented `#` lines are stripped automatically (`0` tokens).
- **Zero KV-cache penalty**: Active instructions append after the pre-warmed Fastly skill prefix, so editing them never triggers KV re-warming.
- **Per-run overrides**: Pass `--instructions FILE` or `--no-instructions`.
