# Wiki 01: CLI Reference, Parameters & Environment Variables

[<- Back to Wiki Home](./Home.md) | [Next: Architecture & KV-Cache Engine ->](./02-Architecture-and-KV-Cache-Engine.md)

Reference for every command, flag, `.vcl` input mode, environment variable, and exit code in VCLbot.

---

## 1. Invocation Forms

```bash
# Interactive status dashboard (no arguments) or multi-turn REPL shell:
vclbot
vclbot shell                     # Alias: vclbot -i (/mode, /refine, /rule, /lint, /review, /sim, /troubleshoot)

# Generate VCL or ask Fastly architecture questions (Brief default; add -v on Mac/GPU):
vclbot [OPTIONS] "<Prompt>"
vclbot --help                    # Everyday flags & subcommands
vclbot --help-all                # Full option & VCLBOT_* environment reference

# Review, lint, format, or inspect a .vcl file in VCLfiles/:
vclbot -r <file.vcl> [optional focus prompt] [-v] [-d] [-o upgraded.vcl]
vclbot -l <file.vcl>
vclbot outline <file.vcl>
vclbot fmt -w <file.vcl>
```

---

## 2. Short & Long Flag Reference

| Short | Long Flag(s) | Effect |
| :---: | :--- | :--- |
| **`-b`** / **`-c`** | `--brief`, `--concise` | **Brief Mode (Default)**: Emits runnable ```` ```vcl ```` + one plain-English summary sentence (or 4-6 bullets in `LEARN / EXPLAIN`). Recommended default mode, especially on CPU / Raspberry Pi 5. |
| **`-v`** | `--verbose` *(aliases: `-D`, `--detailed`, `--full`)* | **Verbose Mode**: Adds `Design & Fastly Caveats` and `Verification` sections using deep-dive reference specs. Intended for Apple Silicon Metal and desktop GPUs. |
| **`-r FILE`** | `--review FILE` | **Review & Suggest**: Resolves `FILE` in `VCLfiles/`, runs `<10ms` static pre-checks, and suggests prioritized fixes. |
| **`-l [FILE]`** | `--lint [FILE]` | **Static Linter**: Offline `<20ms` Fastly compiler, subroutine-scope, symbol, `acl`, heredoc, and secret verifier (`rc=0` clean, `rc=3` issues). |
| **`-f FILE`** | `--file FILE` | **Attach VCL File**: Reads an existing `.vcl` file to merge into, refactor, debug, or `--audit`. |
| **`-C`** | `--continue` | **Multi-Turn Continuation**: Appends a follow-up prompt onto the warm KV slot from the previous turn. |
| **`-d`** | `--diff` | **Unified Diff**: Prints a colorized unified diff between the input `.vcl` file and generated VCL. |
| **`-e`** | `--explain` | **Explain Mode**: Forces `LEARN / EXPLAIN` mode with zero fenced ```` ```vcl ```` code blocks. |
| **`-i`** | `--interactive` | **Interactive Shell**: Launches `vclbot shell`. |
| **`-M SPEC`** | `--model-size SPEC`, `--size SPEC` | **Local GGUF Selector**: One-off override for the local GGUF (`4b`, `4b-q8`, `9b`, or custom `.gguf` path). |
| **`-o FILE`** | `--output FILE` | **Verified File Output**: Writes output to `FILE` only if static Fastly linting passes with zero errors. |
| **`-t`** | `--think-brief` | **Brief Reasoning**: Enables bounded `<think>` planning capped at `192` tokens before streaming. |
| **`-V`** | `--version` | **Version**: Fast-path version and active default model/context summary. |
| **`-x`** | `--no-example` | **Exclude Example**: Skips attaching a reference VCL pattern, relying solely on the domain KV snapshot. |
| **`-y`** | `--copy` | **Clipboard Copy**: Copies verified VCL via SSH/`tmux`-compatible **OSC-52** plus native OS clipboard tools (`pbcopy`, `wl-copy`, `xclip`, `xsel`, `Set-Clipboard`). |

### Additional Long Flags
- **`--refine` / `--refine-llm` / `--no-refine` / `--refine-mode {on,off,llm}` / `--show-refined`**: Controls the `<1ms` smart Fastly Prompt Optimizer (`on` default cleans paste noise/typos, condenses rambling phrasing, clarifies 1-4 word fragments, and rescues imprecise Fastly quota/scope/security requests without evicting KV caches while leaving already-clear and code-bearing prompts untouched; `off` / `--no-refine` passes raw input verbatim). Toggle persistently via `vclbot refine on | off | status`.
- **`--debug`**: Prints internal `[VCLbot Router]` diagnostics, prefill latency, and speculative draft acceptance on `stderr`.
- **`--audit`**: Runs `REVIEW / AUDIT` mode (prioritized `CRITICAL` / `HIGH` / `MEDIUM` security and architecture findings).
- **`--mode {auto,generate,rule,explain,review,audit,debug,troubleshoot}`**: Overrides automatic task-mode detection (`rule` selects the optimal Fastly Edge VCL vs. `/ngwaf/v1/rules` JSON enforcement plane).
- **`-F` / `--fiddle-verify` (`-Fv` verbose PoC), `--fiddle-url`, `--fiddle-open` & `--no-fiddle-url`**: Controls 1-step **VCLbot Sentinel** + Fastly Fiddle verification (`-F` validates VCL through VCLbot Sentinel's `<10ms` POP engine + JSON payload schema check + `fiddle.fastly.dev`'s remote compiler + optional desktop `embed.js` bridge, rendering a concise proof card + `https://fiddle.fastly.dev/fiddle/<id>` link; `-Fv` / `-vF` renders the full subroutine flow pipeline, signal-only mutations, verified JSON body preview, and stateful ERL burst bar; persist via `vclbot config fiddle <off|url|open|verify>`).
- **`--fiddle` / `--format {vcl,fiddle,fiddle-json,terraform,json}`**: Formats output as Fastly Fiddle panes (`init`, `recv`, `error`, ...), `application/json+fiddle` spec, Terraform HCL (`fastly_service_vcl` or `fastly_ngwaf_workspace_rule`), or JSON.
- **`--raw` / `--vcl-only`**: Emits raw verified VCL on `stdout` with no Markdown fences or prose.
- **`--slice-threshold N` (default `350`) & `--full-vcl`**: Controls when Smart Subroutine Slicing activates on large `.vcl` files.
- **`--instructions FILE` & `--no-instructions`**: Loads an alternate standing-instructions file or skips `VCLfiles/custom_instructions.md`.
- **`--think` (`768` tok) & `--think-budget N`**: Controls extended `<think>` token ceilings.
- **`--ctx N|16k|32k|64k|128k`**, **`--max-tokens N`**, **`--temp FLOAT` (default `0.15`)**, **`--animations auto|on|minimal|off`** / **`--no-anim`**, **`--no-auto-fix`**.

---

## 3. Subcommands

| Subcommand | Arguments | Purpose |
| :--- | :--- | :--- |
| `vclbot shell` | `[--verbose \| --brief]` | Interactive Fastly cockpit with 1-line adaptive `vclbot ▸ ` prompt, live `/ctx` gauge, `/refine` & `/refine-mode`, inline `-v`/`-y`/`-d` flags, `/edit` (`$EDITOR` + auto-lint), `/retry -v`, `/style`, `/vibe`, `/cadence`, numbered `/use 1` pinning, `<5ms` `/tf` + `/fiddle` + `/json`, `/banner`, `/icon`, `/theme`, and typo hints. |
| `vclbot refine` | `<on \| off \| status \| "<prompt>"> [-b] [--raw \| --json \| --llm]` | Toggles the persistent smart Fastly Prompt Optimizer (`on` default, `off`, `status`) or previews how an unclear prompt is clarified in `<1ms` (`--llm` polishes further via stateless `llama-server`). |
| `vclbot config` | `[show \| mode \| refine \| fiddle \| ctx \| model \| theme \| banner \| icon \| icon_anim \| shader \| frame \| effect \| animations \| cadence \| hud \| reset]` | Reads or persists CLI defaults in `ui_prefs.json` (`0600`). |
| `vclbot setup` | `[--local \| --rpi5] [--model <size>] [--dry-run] [--list-models]` | Installs `llama-server` and SHA-256 verified `Qwen3.5` models (`4b`, `4b-q8`, `9b`). |
| `vclbot upgrade` | `[--pack-only] [--rollback] [--warm-mode <auto\|bg\|mru\|hot\|all\|max\|none>] [--dry-run] [--force]` | Step-by-step themed & SHA-256 verified VCLbot / corpus-pack updater with release highlights, shimmer progress, offline `--rollback`, daemon refresh, cross-model orphan pruning, and non-blocking MRU KV sync while preserving `VCLfiles/` and models. |
| `vclbot changelog` | `[N] [--online] [--no-color]` | Renders recent VCLbot release notes and feature highlights in the terminal. |
| `vclbot check-update` | `[--url URL] [--json]` | Checks GitHub Releases `/releases/latest` for newer SemVer versions. |
| `vclbot about` | *(none)* | Prints authorship, version, 15-domain summary, and non-SLA support scope (`0` LLM calls). |
| `vclbot files` | *(none)* | Lists `VCLfiles/*.vcl` with line/block counts and static syntax/advisory checks. |
| `vclbot outline` | `<file.vcl>` | Prints top-level declarations, subroutines, `#FASTLY` macros, return transitions, Shielding guards, and `call` graph edges. |
| `vclbot fmt` | `<file.vcl> [-w \| --write] [--check]` | Heredoc-safe 2-space VCL formatter keeping `#FASTLY <hook>` flush-left inside `sub vcl_*`. |
| `vclbot view` / `diff` | `<file.vcl>` / `<old.vcl> [new.vcl]` | Renders syntax-highlighted VCL or a colorized unified diff. |
| `vclbot copy` / `save` | `[file.vcl]` / `[name.vcl]` | Copies verified VCL to clipboard or saves the last generated VCL into `VCLfiles/<name.vcl>`. |
| `vclbot sentinel` / `simulate` | `[file.vcl \| -] [--diagnose [-v] [--ai]] [-a "<DSL>"] [--wire] [--url .. --ip .. --country .. --proto h1\|h2\|h3 --no-cluster --shield -L --repeat N --sequence --advance RTIME --concurrent N --dict T:K=V --mtls --sni HOST --bot NAME --spec JSON --json --trace-json]` | **VCLbot Sentinel**: `<10ms` local Fastly POP EFSM simulator (defaults to last generated VCL if `[file]` omitted, or `-` for `stdin`). Supports Fiddle `Tests` assertions (`-a`, `rc=1` on failure), `[VCL]`-badged HTTP wire cards (`-w`/`--wire`), stateful ERL bursts (`--repeat`), `OBJ_BUSY` concurrent collapsing (`--concurrent`), and Beyond-Fiddle Distributed Loop / Cashier RPC / `128 KB` Arena diagnostics + verified remediation diffs (`--diagnose [-v]`, `--trace-json`). |
| `vclbot fiddle` | `[url \| open \| verify \| panes \| tests \| json \| html \| lint \| --help] [file.vcl]` | Creates pre-populated `https://fiddle.fastly.dev/fiddle/<id>` session URLs (`url \| open`), runs 3-stage remote compiler + live POP verification (`verify`), exports realistic multi-request `F_origin_0..4` panes + microsecond `Tests` (`--no-harness` for raw), or runs offline `falco` AST `lint`. |
| `vclbot docs` | `<query\|url> [--open-md [N]]` | Opt-in search and Markdown reader for official Fastly documentation (`api.fastly.com`). |
| `vclbot kv` | `[status \| warm-mru \| warm-hot \| warm-all \| warm-max \| budget [GiB\|auto] \| prune \| clear \| max <N> \| --help]` | Manages local KV-cache snapshots (`base-only` `0.27 GiB` minimal default on `9b`; opt into `warm-mru` `1.51 GiB`, `warm-hot` `2.75 GiB`, `warm-all` `6.45 GiB`, or `warm-max` `13.74 GiB` - see **[Wiki 05](./05-Performance-and-Raspberry-Pi-5-Tuning.md#4-kv-cache-store-benchmark-and-tier-guide)**). |
| `vclbot theme` / `banner` / `style` | `[list \| <name>]` / `[gallery \| icons \| play]` / `[list \| <profile> \| save <name>]` | Live 36-theme Studio, 6-layer ASCII Studio (`36` 4-frame icons x `20` wordmarks x `20` shaders x `18` frames x `20` effects), and unified Style Profiles. |
| `vclbot ctx` | `[status \| 16k..128k \| auto \| N]` | Views or persists context window defaults. |
| `vclbot service` | `<install \| status \| logs \| uninstall \| print>` | Registers or inspects the user daemon (`launchd` on macOS, `systemd --user` on Linux/Pi 5, `schtasks` on Windows 11). |
| `vclbot start\|stop\|restart` | `[-M <spec>] [--ctx N]` | Manages the local `llama-server` loopback daemon (`127.0.0.1:8080`). |
| `vclbot models` / `switch` | `[<spec>]` | Lists installed `.gguf` weights or switches and persists the active local model. |
| `vclbot doctor` / `status` | *(none)* | Verifies binaries, models, `15/15` domain KV snapshot status, memory (`VmRSS`/`VmLck`), and OS settings. |
| `vclbot completion` | `[bash \| zsh \| powershell]` | Emits shell tab-completion scripts. |

---

## 4. Supplying `.vcl` Input & Smart Slicing

Supply existing VCL via any of four methods:
1. **File flag**: `vclbot -f service.vcl "merge a 20 req/min ERL"` or `vclbot -r sample_edge_service -d`
2. **Inline `@` reference**: `vclbot "audit @VCLfiles/sample_edge_service.vcl"`
3. **Standard input**: `cat service.vcl | vclbot "check subroutine scopes"`
4. **Interactive paste**: `vclbot --paste "fix this JSON heredoc"` (`Ctrl-D` to finish)

Files up to `350` lines (`1,200`-`2,500` lines on `16 GB`-`24 GB+` Apple Silicon) attach in full. Larger files use subroutine slicing, preserving a top-level symbol and line map plus the declarations and `vcl_*` hooks relevant to the matched domain (override anytime with `--full-vcl`).

---

## 5. `VCLBOT_*` Environment Variables

Restart `llama-server` (`vclbot restart`) after changing `[Server]` variables:

| Variable | Scope | Default | Description |
| :--- | :---: | :---: | :--- |
| `VCLBOT_MODEL_SIZE` | Client+Server | `4b` | Default local GGUF alias (`4b`, `4b-q8`, `9b`). |
| `VCLBOT_GGUF_PATH` | `[Server]` | `""` | Explicit path to a local `.gguf` file. |
| `VCLBOT_LOCAL_AI_DIR` / `VCLBOT_LLAMA_SERVER` | `[Server]` | *auto* | Override model/engine root directory or `llama-server` binary path. |
| `VCLBOT_NUM_CTX` *(or `VCLBOT_CTX`)* | Client+Server | `auto` | Context window (`64k`/`128k` on Apple Silicon Metal, `32k` on desktop Linux, `16k` on `<=8.5 GiB` RAM). |
| `VCLBOT_BRIEF_DEFAULT` | Client | `1` | `1` = Brief Mode by default; `0` = Verbose (`-v`) by default. |
| `VCLBOT_REFINE` | Client | `on` | Default smart Prompt Optimizer setting (`on` or `off`). |
| `VCLBOT_FIDDLE_AUTO` | Client | `off` | Default 1-step Fastly Fiddle workflow (`off`, `url`, `open`, or `verify`). |
| `VCLBOT_SPEC_TYPE` (`_NGRAM_N`, `_NGRAM_M`) | `[Server]` | `ngram-simple` (`10`, `12`) | High-precision self-speculative VCL drafting window (`n=10, m=12`). |
| `VCLBOT_THREADS` / `VCLBOT_THREADS_BATCH` | `[Server]` | *hardware-tiered* | Independent decode (`-t`) and batch prefill (`-tb`) thread counts (`4`/`4` P-core default on Apple Silicon). |
| `VCLBOT_KV_TYPE_K` / `VCLBOT_KV_TYPE_V` / `VCLBOT_FLASH_ATTN` | `[Server]` | *hardware-tiered* | `q8_0`/`q8_0` + `-fa on` on Apple Silicon Metal; `q8_0`/`f16` + `-fa off` on ARM/x86 CPU. |
| `VCLBOT_BATCH_SIZE` / `VCLBOT_UBATCH_SIZE` | `[Server]` | *hardware-tiered* | `4096`/`256` on Metal (`-785 MiB` scratch RAM); `2048`/`512` on CPU/Pi 5. |
| `VCLBOT_NO_MMAP` / `VCLBOT_MLOCK` | `[Server]` | `auto` | Enables `--no-mmap` (`--load-mode none` on `llama.cpp >= 1.1.0`) on `<=8.5 GiB` Linux hosts; uses `--mlock` when `ulimit -l` permits. |
| `VCLBOT_CTX_CHECKPOINTS` / `VCLBOT_CHECKPOINT_MIN_STEP` | `[Server]` | `3`-`6` / `256`-`1024` | Recurrent DeltaNet state checkpoint count (`6` / `256` with `--cache-ram 2048` on Metal & desktop Linux; `3` / `1024` on Pi 5). |
| `VCLBOT_ANIMATIONS` | Client | `on` | Terminal animation and shimmer mode (`on`, `minimal`, or `off`; also respects `REDUCE_MOTION=1` and `NO_COLOR=1`). |
| `VCLBOT_WARMUP` / `VCLBOT_AUTO_SKILL_WARM` / `VCLBOT_MAX_SKILL_CACHES` | Client+Server | `1` / `0` / `15` | Controls disk KV snapshot restoration (`1`), opt-in cold-query `.bin` auto-saving (`0`; pre-warm via `vclbot kv warm-hot\|warm-all\|warm-max`), and per-model LRU snapshot retention (`15`, or `6` on `<=8.5 GiB` RAM). |
| `VCLBOT_STATE_DIR` / `VCLBOT_CACHE_DIR` | Client+Server | *auto* | Custom paths for state/preferences and KV-cache `.bin` files. |
| `VCLBOT_NO_UPDATE_CHECK` | Client | `0` | Set `1` to disable the 24-hour GitHub release version check (`VCLBOT_NO_TELEMETRY=1` opts out of anonymous `install_id` deduplication). |

---

## 6. Exit Codes

| Code | Meaning |
| :---: | :--- |
| `0` | Clean execution (generation passed static Fastly linting, or offline subcommand succeeded). |
| `1` | Runtime error (missing `.vcl` file, unreachable local `llama-server`, or connection timeout). |
| `2` | CLI validation or policy refusal (mutually exclusive flags, or disallowed external flag/prompt). |
| `3` | Static Fastly VCL linter (`vclbot -l`) or formatter check (`vclbot fmt --check`) reported issues. |
