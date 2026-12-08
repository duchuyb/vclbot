# Wiki 01 — Complete CLI Reference, Parameters & Environment Variables

[<- Back to Wiki Home](./Home.md) | [Next: Architecture & KV-Cache Engine ->](./02-Architecture-and-KV-Cache-Engine.md)

This page documents **every single command, short flag, long flag, `VCLfiles/` workflow, `.vcl` input mechanism, environment variable, and exit code** in VCLbot (`./VCLbot` or `vclbot` on `PATH`).

---

## 1. CLI Invocation Forms

```bash
# Form 0: Interactive TTY Status Dashboard (zero arguments) or Persistent Multi-Turn REPL Shell
vclbot
vclbot shell                     # (or 'vclbot -i') — warm-slot REPL with /mode, /lint, /review, /sim, /troubleshoot

# Form 1: Review & suggest improvements on a .vcl file in VCLfiles/ (no extra prompt required!)
vclbot -r <file.vcl> [optional focus prompt] [-v] [-d] [-o upgraded.vcl]

# Form 2: Prompt execution (concise default, or pass -v / --verbose for comprehensive architectural & VCL guide)
vclbot [OPTIONS] "<Natural-Language Prompt>"
vclbot --help                    # Clean 10-flag core reference + 4 subcommand groups
vclbot --help-all                # Exhaustive advanced options & VCLBOT_* environment variables

# Form 3: Instant offline static Fastly VCL lint, structural outline & formatter (<20ms, zero LLM needed)
vclbot -l <file.vcl>
vclbot outline <file.vcl>
vclbot fmt -w <file.vcl>

# Form 4: Subcommand execution (setup, upgrade, shell, config, creator info, VCLfiles, view/diff/copy, kv, simulate, themes, daemon)
vclbot <setup | upgrade | shell | config | about | check-update | files | outline <f> | fmt <f> | view <f> | diff <f1> [f2] | copy [f] | save [f] | kv | docs <q> | simulate <f> | theme | ctx | doctor | status | start | stop | restart | models | switch <spec> | service | completion | validate-fastly <f>>
```

> **Tip**: Both `./VCLbot` (from the repository folder) and `vclbot` (from any directory via `~/.local/bin/vclbot`) invoke the exact same CLI, and `-V` / `--version` uses a `<40ms` fast-path.

---

## 2. Short-Flag Mnemonic Decoder (All 15 Single-Letter Flags)

Here is the exact mnemonic map for **all 15 single-letter flags** (with `-c` / `--concise` supported natively alongside `-b` / `--brief`):

| Short Flag | Long Flag(s) | Mnemonic Word | Exact Effect |
| :---: | :--- | :--- | :--- |
| **`-r FILE`** | `--review FILE` | **`r` = review** | **Review & Suggest Mode**: Auto-resolves `FILE` inside `VCLfiles/` (even without `.vcl`), runs `<10ms` static pre-check, and outputs prioritized findings + runnable Fastly VCL optimization suggestions (no extra prompt required!). |
| **`-l [FILE]`** | `--lint [FILE]` | **`l` = lint** | **Instant Deep Static Linter**: Runs `<20ms` offline Fastly VCL compiler, subroutine-scope, undefined-symbol, `acl`, heredoc, and secret checks (`rc=0` pass, `rc=3` compiler errors). |
| **`-C`** | `--continue` | **`C` = Continue** *(uppercase)* | **Warm-Slot Multi-Turn Follow-Up**: Appends your follow-up prompt directly onto the warm KV slot from your last turn (`<2s` TTFT!). |
| **`-d`** | `--diff` | **`d` = diff** | **Unified VCL Diff**: Appends a colorized unified diff comparing your input `.vcl` (`-r` / `-f`) against the newly generated VCL. |
| **`-b`** | `--brief` *(alias: `-c`, `--concise`)* | **`b` = brief** | **Brief / Concise Mode (DEFAULT)**: Enabled automatically by default! Outputs **only** the comment-free runnable ```` ```vcl ```` block + a 1–2 sentence `**Summary:**` (`<=35` words), or 4–6 bullets in `LEARN / EXPLAIN` mode. |
| **`-c`** | `--concise` *(alias: `-b`, `--brief`)* | **`c` = concise** | **Concise / Brief Mode**: 100% identical alias for `-b` / `--brief`. |
| **`-v`** | `--verbose` *(aliases: `-D`, `--detailed`, `--full`)* | **`v` = verbose** | **Comprehensive Verbose Mode**: Produces full multi-section production Fastly VCL, architectural trade-offs, official Fastly platform limits, edge caveats, and validation plans (injecting deep-dive reference specs without invalidating `sk_*.bin` KV caches). Use `--debug` when you want internal `[VCLbot Router]` diagnostics on `stderr`. |
| **`-D`** | `--detailed`, `--full` *(alias for `-v`)* | **`D` = Detailed** | **Detailed / Verbose Alias**: Identical to `-v` / `--verbose` for backward compatibility. |
| **`-i`** | `--interactive` | **`i` = interactive** | **Interactive Shell**: Launches `vclbot shell` persistent multi-turn REPL. |
| **`-e`** | `--explain` | **`e` = explain** | **Explain Mode**: Shortcut for `--mode explain` (`LEARN / EXPLAIN`). Teaches Fastly architecture/products conceptually with **zero** fenced ```` ```vcl ```` blocks. |
| **`-f FILE`** | `--file FILE` | **`f` = file** | **File Input**: Reads an existing `.vcl` file from disk to inspect, merge into, refactor, or audit. |
| **`-M SPEC`** | `--model-size SPEC`, `--size SPEC` | **`M` = Model-size** *(uppercase)* | **Local GGUF Selector**: Uppercase `-M` distinguishes local physical GGUF switching (`0.8b`, `1.5b`, `3b`, `4b`, `7b`, `9b` *[experimental]*, `qwen3.5`) from `--model` (the API model-name string). |
| **`-o FILE`** | `--output FILE` | **`o` = output** | **Output VCL File**: Writes the formatted VCL/package output cleanly to `FILE` **only** when static VCL linting passes with zero warnings. |
| **`-t`** | `--think-brief` | **`t` = think-brief** | **Think Briefly**: Enables bounded `<think>` reasoning capped at **192 tokens** (3–5 short planning bullets) before streaming the response. |
| **`-V`** | `--version` | **`V` = Version** | **Version Info**: `<40ms` fast-path printing VCLbot version and default local model/context profile. |
| **`-x`** | `--no-example` | **`x` = eXclude example** | **Exclude Example**: Attaches **0** atomic examples—relying solely on the pre-warmed `sys_*.bin` + `sk_*.bin` KV snapshot for minimal uncached prefill (`~70–130` tokens). |
| **`-y`** | `--copy` | **`y` = yank / copy** | **Copy Verified VCL to Clipboard**: Automatically copies lint-verified VCL to your clipboard after generation (works over SSH & `tmux` via **OSC-52** as well as native `pbcopy` / `wl-copy` / `xclip` / `xsel`). |

---

## 3. Built-In Lifecycle, Inspection, QoL & Cache Subcommands

| Command | Arguments | What It Does Under the Hood |
| :--- | :--- | :--- |
| `vclbot shell` *(or `vclbot -i`)* | `[--verbose \| --brief]` | Launches the persistent multi-turn interactive REPL with `readline` history, tab-completion, automatic warm-slot continuation, and `/mode`, `/lint`, `/review`, `/sim`, `/troubleshoot`, `/copy`, `/save`, `/fiddle`, `/theme`, `/ctx`, `/model`, `/status`, `/doctor`, `/clear`, `/help`, `/exit`. |
| `vclbot config` | `[show \| mode brief\|verbose \| ctx <val> \| model <spec> \| theme <name> \| reset]` | Reads or persists standing CLI preferences in `ui_prefs.json` (`0600`). |
| `vclbot setup` | `[--local \| --rpi5] [--model <size>] [--dry-run] [--list-models]` | Interactive or non-interactive installer setting up local `llama-server` + SHA-256 verified **`Qwen3.5-4B-Q4_K_M.gguf` (`2.6 GiB`)** (or `4b-q8` / `9b`) on macOS Apple Silicon, Linux distros (no Pi required), or optional Raspberry Pi 5 Like-for-Like. |
| `vclbot upgrade` | `[--pack-only] [--dry-run] [--force]` | Downloads and SHA-256 verifies the latest VCLbot release (or fast `~366 KiB` corpus-only hot-pack) from GitHub Releases while preserving `VCLfiles/` and models. |
| `vclbot about` *(or `author`)* | *(none)* | Prints VCLbot creator attribution (**Huy B.**, Cyber Security Developer / Engineer), version, Fastly domain coverage summary, and non-SLA support boundary (`<1ms`, `0` LLM calls). |
| `vclbot check-update` *(or `update`)* | `[--url URL] [--json]` | Checks whether VCLbot is on the latest published SemVer release via `VCLBOT_UPDATE_URL` / GitHub Releases `/releases/latest` (paired with a `<0.2ms` 24h non-blocking TTY cache). |
| `vclbot files` *(or `ls`)* | *(none)* | Scans `VCLfiles/*.vcl`, counts lines & top-level VCL declarations/subroutines, checks `custom_instructions.md` status, and runs `<20ms` static syntax + Fastly advisory checks. |
| `vclbot outline` | `<file.vcl>` | `<15ms` offline structural & call-graph inspector listing top-level objects (`acl`, `table`, `backend`, `director`, `ratecounter`, `penaltybox`), subroutines, `#FASTLY` macros, FSM exits, `visits_this_service == 0` guards, and custom `call <sub_name>;` edges (warning on unreferenced subroutines). |
| `vclbot fmt` | `<file.vcl> [-w \| --write] [--check]` | `<10ms` deterministic 2-space Fastly VCL formatter that keeps `#FASTLY <hook>` flush-left inside `sub vcl_*` and preserves multi-line `{"..."}` and `{tag"..."tag}` heredocs byte-for-byte (`-w` formats in-place; `--check` returns exit code `1` if unformatted). |
| `vclbot view` | `<file.vcl> [--no-numbers]` | Renders any `.vcl` file with line numbers and scope-aware Fastly VCL syntax highlighting. |
| `vclbot diff` | `<old.vcl> [new.vcl]` | Renders a colorized unified diff between two `.vcl` files (defaults `new.vcl` to the last generated VCL). |
| `vclbot copy` | `[file.vcl]` | Copies the last generated VCL (or `<file.vcl>`) to your system clipboard via SSH/`tmux`-aware OSC-52 + native OS clipboard utilities (`pbcopy`, `wl-copy`, `xclip`, `xsel`). |
| `vclbot save` | `[name.vcl]` | Copies the most recently generated, lint-verified VCL into `VCLfiles/<name.vcl>` in `<10ms` without re-running the LLM! |
| `vclbot kv` | `[status \| warm-hot \| warm-all \| prune \| clear \| max <N>]` | Inspects and manages local KV-cache `.bin` snapshots (`status` shows per-model snapshot counts & MiB; `warm-hot` pre-warms top 5 domains `01, 02, 04, 06, 07`; `warm-all` warms all 14; `max <N>` sets persistent LRU cap; `prune` / `clear` reclaims disk space). |
| `vclbot docs` | `<query\|url> [--open-md [N]] [--limit N]` | Opt-in search & Markdown viewer querying Fastly's official `api.fastly.com/public-search/docs` + `.md` endpoints (offline-first default preserved). |
| `vclbot simulate` | `<file.vcl> [--url .. --ip .. --country .. --bot .. --staging --hit]` | Offline `<15ms` Fastly VCL request trace simulator supporting multi-line/parenthesized conditions across `vcl_recv -> vcl_hash -> vcl_miss/hit -> vcl_fetch -> vcl_deliver/error`. |
| `vclbot validate-fastly` | `<file.vcl>` | Opt-in live Fastly compiler validation via `FASTLY_API_TOKEN` + `FASTLY_SERVICE_ID` (clones scratch draft, uploads VCL, runs `/validate`, deletes draft). |
| `vclbot theme` | `[list \| gallery [cat] \| preview <name> \| <name>] [-f FILE]` | Launches the interactive live-preview selector across **25 built-in themes** (+ `VCLfiles/themes/*.json`) on TTY, or lists/previews/saves your persistent theme preference. |
| `vclbot ctx` | `[status \| 16k \| 32k \| 64k \| 128k \| auto \| <N>]` | Shows or live-switches the persistent default context window (`64k`–`128k` on Apple Silicon Metal `>=16 GB`/`>=24 GB`, `32k` on desktop Linux, `16k` auto on `<=8.5 GiB` RAM; `.vcl` files `>40 KB` auto-expand). |
| `vclbot service` | `<install\|status\|logs\|uninstall\|print>` | Manages background user daemon: `launchd` LaunchAgent (`~/Library/LaunchAgents/com.vclbot.llm.plist`) on macOS, or `~/.config/systemd/user/vclbot-llm.service` (`LimitMEMLOCK=infinity`) on Linux/Pi 5. |
| `vclbot completion` | `[bash \| zsh]` | Emits `bash` or `zsh` tab-completion script covering subcommands, flags, themes, models, and `VCLfiles/*.vcl`. |
| `vclbot doctor` | `[--api-url URL]` | Runs a `<0.2s` environment checklist across Python, `PATH`, LLM server/binary, GGUFs, `14/14` KV snapshots, corpus counts, `VCLfiles/`, and Linux/Pi 5 OS tuning (`mlock`, governor). |
| `vclbot status` | `[--api-url URL]` | Probes `/health` & `/props`, inspects `/proc/<pid>/status` (`VmRSS`, `VmLck`, `VmSwap`), verifies how many of the `14/14` skill KV snapshots + `sys` snapshot exist on disk, and prints `VCLfiles/` + corpus counts. |
| `vclbot start \| stop \| restart` | `[-M <spec>] [--ctx N]` | Starts, stops, or restarts the managed `llama-server` daemon on `127.0.0.1:8080` (with `--no-mmap`, `ckpt=3`, `-lv 1`, and per-session `--api-key`). |
| `vclbot models` / `switch` | `[<spec>]` | Lists `.gguf` models (`models`) or hot-swaps & persists the active GGUF (`0.8b`, `1.5b`, `3b`, `4b`, `7b`, `9b` *[experimental]*, `qwen3.5`) and restores its isolated KV snapshot (`switch`). |

---

## 4. Exhaustive Option-by-Option Parameter Reference

### 4.1 Output Style, Task Mode & Packaging Flags

#### `-b`, `-c`, `--brief`, `--concise` *(Default)* vs. `-v`, `--verbose` (`-D`, `--detailed`)
- **Default**: **`Brief Mode`** (configurable persistently via `vclbot config mode verbose` or `VCLBOT_BRIEF_DEFAULT=0`). Pass **`-v` / `--verbose`** (`-D` / `--detailed` / `--full`) whenever you want comprehensive multi-section Fastly VCL, architectural rationale, official platform limits, edge caveats, and validation checklists (use `--debug` to view `[VCLbot Router]` diagnostics on `stderr`).
- **When Brief Mode is active**:
  - In VCL modes (`DESIGN / GENERATE`, `DEBUG`): Emits **only** the runnable ```` ```vcl ```` code block (implementing strictly what the prompt requested) + a plain-English 1–2 sentence `**Summary:**`.
  - In `LEARN / EXPLAIN` (`OVERVIEW` mode): Emits a crisp 4–6 bullet executive overview (`<=220` words) with zero VCL code blocks.
  - In `LEARN / EXPLAIN` (`DIRECT_QA` niche question mode): Emits a direct, topic-locked 1–4 sentence/bullet answer (`<=120` words) with zero VCL code blocks.
- **Optimization impact**: Does **not** alter the cached `sk_*.bin` prefix; reduces generated output tokens by **35–55%** (saving **25–60 seconds** per query on Raspberry Pi 5 CPU) and sets tighter auto `max_tokens` (`3072` VCL / `768` explain).

#### `--mode {auto,generate,explain,review,audit,debug}`, `-e` (`--explain`), `--audit`
- **Default**: `--mode auto` (backed by VCLbot's **5-Layer Anti-Drift Classifier**):
  1. **Layer 1 — Deterministic Meta Handler (`<1ms`)**: Standalone prompts asking who created/maintains VCLbot or how to report bugs answer directly in Python (`0` LLM calls, `0` VCL blocks).
  2. **Layer 2 — Off-Topic Scope Gate (`<1ms`)**: Prompts with no `.vcl` attachment, no `-C` continuation, and zero Fastly/VCL/HTTP/CDN/TLS/Edge-Security concepts return a concise Fastly scope notice instead of generating unrelated VCL.
  3. **Explicit CLI flags & inline `MODE:` headers**: `-r` -> `REVIEW / SUGGEST`, `-e`/`--explain` -> `LEARN / EXPLAIN`, `--audit` -> `REVIEW / AUDIT`, `--mode <val>`.
  4. **Layer 3 — Intent & Interrogative Inspection**:
     - Attached VCL + review verbs (`audit`, `review`, `security review`, `find issues`) without write verbs -> `REVIEW / AUDIT`.
     - Attached VCL + failure verbs (`debug`, `why is`, `broken`, `fiddle error`, `fix bug`) -> `DEBUG`.
     - No VCL + any question form (`who`, `what`, `why`, `when`, `where`, `which`, `can`, `could`, `does`, `do`, `is`, `are`, `should`, `teach me`, `explain`, `compare`, or non-imperative `?` prompts) without explicit VCL-writing verbs -> **`LEARN / EXPLAIN`** (`0` VCL examples attached; automatically split into **`OVERVIEW`** for broad product tutorials vs. **`DIRECT_QA`** with targeted stdlib/limit grounding for specific/niche questions!).
     - Otherwise -> **`DESIGN / GENERATE`**.

#### `--fiddle`, `--format {vcl,fiddle,terraform,json}`, `-o FILE`, `--raw` (`--vcl-only`) & `-y` (`--copy`)
- **`--fiddle` / `--format fiddle`**: Formats generated VCL as **Fastly Fiddle pane snippets** (`# --- Fiddle pane: init ---`, `recv`, `error`, etc.) without outer `sub vcl_* { #FASTLY ... }` wrappers.
- **`--format terraform` / `--format json`**: Zero-token post-processor wrapping verified VCL into a `fastly_service_vcl` HCL resource or structured JSON payload.
- **`-o FILE`**: Writes clean, lint-verified VCL to `FILE` (refuses to write if static linting reports warnings).
- **`--raw` / `--vcl-only`**: Emits **only** pure verified Fastly VCL on `stdout` without Markdown fences or prose—ideal for pipes (`vclbot --raw "..." > VCLfiles/rule.vcl`).
- **`-y` / `--copy`**: Copies verified VCL directly to your clipboard (OSC-52 + native clipboard) right after linting passes.

#### `--instructions FILE` & `--no-instructions` (`VCLfiles/custom_instructions.md`)
- By default, VCLbot checks [`../VCLfiles/custom_instructions.md`](../VCLfiles/custom_instructions.md) (ignoring `#` comment lines; `0` tokens added until uncommented, capped at `1,200` chars / `~300` tok via `VCLBOT_MAX_CUSTOM_CHARS`).
- Appended at the tail of the user message so editing custom instructions **never invalidates KV-cache snapshots**. Pass `--instructions FILE` to load an alternate file or `--no-instructions` to skip custom instructions for one run.

---

### 4.2 `.vcl` Input Attachment & Smart Slicing Flags

VCLbot supports **4 interchangeable ways** to supply existing VCL:
1. **Explicit file flag**: `vclbot -f path/to/service.vcl "merge an ERL rule"` (or `vclbot -r sample_edge_service -d`)
2. **Inline `@` or path link inside the prompt**: `vclbot "merge an ERL rule into @path/to/service.vcl"` (also detects `./service.vcl`, `~/service.vcl`, and `file:///abs/path/service.vcl`)
3. **Standard input (`stdin`) pipe**: `cat service.vcl | vclbot "audit this VCL for cache poisoning"`
4. **Interactive multi-line terminal paste**: `vclbot --paste "fix the broken JSON heredoc in this snippet"` (press `Ctrl-D` on a new line).

#### `--slice-threshold N` (Default: `350` lines) & `--full-vcl`
- When an attached `.vcl` file has **`<= 350` lines** (or `--full-vcl` is set), VCLbot attaches the **entire file verbatim**.
- When an attached `.vcl` file exceeds **`350` lines**, **Smart Subroutine Slicing** parses every top-level `acl`, `table`, `backend`, `probe`, `director`, `ratecounter`, `penaltybox`, and `sub` block, builds a **Full-File Symbol & Line Map** (preventing identifier collisions), and attaches **only** top-level state declarations, custom helper subroutines, and the lifecycle `vcl_*` hooks targeted by the matched skill—cutting attached VCL tokens by **60–80%**!

---

### 4.3 Reasoning (`<think>`), Context Budget & Prefill Speed Flags

| Mode | CLI Flag | `<think>` Token Cap | Speed vs. Depth Tradeoff |
| :--- | :--- | :---: | :--- |
| **Direct Stream (Default)** | *(no flag)* | `0` (`enable_thinking=false`) | **Fastest** — streams VCL or explanation immediately after prompt prefill (`0s` spent generating hidden reasoning tokens). Best for 90% of single-skill tasks. |
| **Minimal Thinking** | `-t` / `--think-brief` | `192` tokens | Adds ~35–75s on Pi 5 `4B` (`~19s` on `0.8B`) for a 3–5 bullet planning outline before VCL. Great when combining 2–3 conditions. |
| **Full Capped Thinking** | `--think` | `768` tokens | Deeper multi-subroutine planning (`vcl_recv` -> `vcl_fetch` -> `vcl_deliver` -> `vcl_error`) while bounded against reasoning loops. |
| **Custom Budget** | `--think-budget N` | `N` tokens | Sets exact token cap (e.g., `--think-budget 320`). Passing `N > 0` automatically activates thinking. |

- **`-x` / `--no-example`**: Skips attaching the 1 reference example and relies solely on the pre-warmed domain KV snapshot, cutting uncached prompt tokens down to **`~70–130` tokens** (`~4–6s` TTFT on Pi 5!).
- **`--ctx N|16k|32k` (Default: `auto` — `16384` on `<=8.5 GiB` RAM, `32768` on larger hosts / `>40 KB` VCL)**, **`--max-tokens N` (Mode-tuned)**, **`--temp FLOAT` (Default: `0.15`)**: Automatically clamps `max_tokens` so `llama-server` never allocates beyond `n_ctx`.
- **`--no-auto-fix`**: Skips the automatic 1-shot KV-cached repair request if static compiler linting flags an issue (exits immediately with code `3`).

---

### 4.4 Local Model Selection Flags

| Flag | Default | Purpose |
| :--- | :---: | :--- |
| `-M SPEC`, `--model-size SPEC`, `--size SPEC` | `4b` (`Qwen3.5-4B-Q4_K_M.gguf`) | Selects or hot-switches the local GGUF in `~/.local/share/vclbot/models` or `~/local-ai/models` (`0.8b`, `1.5b`, `3b`, `4b`, `7b`, `9b` *[experimental]*, `qwen3.5`, substring, or `/path/file.gguf`). |
| `--backend {auto,llama-server}` | `auto` | Executes strictly against VCLbot's managed local `llama-server` on loopback `127.0.0.1:8080` (`--api-key-file` `0600`). |

---

## 5. Complete `VCLBOT_*` Environment Variables Reference

Restart managed `llama-server` via `vclbot restart` after changing server-level variables marked `[Server]`:

| Environment Variable | Scope | Default | Description |
| :--- | :---: | :---: | :--- |
| `VCLBOT_MODEL_SIZE` | Client+Server | `4b` | Default local GGUF size alias (`0.8b`, `1.5b`, `3b`, `4b`, `7b`, `9b`, `qwen3.5`; overrides saved `ui_prefs.json` `default_model`). |
| `VCLBOT_GGUF_PATH` | `[Server]` | `""` | Explicit absolute path to a `.gguf` file (overrides `VCLBOT_MODEL_SIZE` unless `-M` / `switch` is passed). |
| `VCLBOT_LOCAL_AI_DIR` | `[Server]` | `~/local-ai` | Root directory containing `models/*.gguf` and `llama.cpp/build/bin/llama-server`. |
| `VCLBOT_LLAMA_SERVER` | `[Server]` | `$VCLBOT_LOCAL_AI_DIR/llama.cpp/build/bin/llama-server` | Override path to `llama-server` binary. |
| `VCLBOT_BACKEND` / `VCLBOT_API_URL` / `VCLBOT_API_KEY` | Client | `auto` / `""` / `""` | Remote OpenAI/Ollama backend selection, URL, and `Bearer` API token. |
| `VCLBOT_NUM_CTX` *(or `VCLBOT_CTX`)* | Client+Server | `auto` (`16384` <=8.5GB / `32768`) | Default context window (`--ctx` / `llama-server -c`; supports shorthands like `16k`/`32k`). |
| `VCLBOT_NO_MMAP` | `[Server]` | `auto` (`1` on `<=8.5 GiB` RAM) | Passes `--no-mmap` on `<=8.5 GiB` hosts so `GGML_CPU_REPACK` + `--mlock` do not double-allocate `~2.5 GiB` of `.gguf` file pages in physical RAM! |
| `VCLBOT_CTX_CHECKPOINTS` / `VCLBOT_CHECKPOINT_MIN_STEP` | `[Server]` | `auto` (`3` <=8.5GB / `8`) / `1024` | Recurrent DeltaNet state checkpoints (`3` checkpoints every `1,024` tok covers `sys` + `skill` + `-C` turn while saving `~425 MiB` RAM on Pi 5). |
| `VCLBOT_SPEC_TYPE` (`_NGRAM_N`, `_NGRAM_M`) | `[Server]` | `ngram-simple` (`5`, `12`) | Lossless self-speculative decoding (`n=5, m=12`)—delivering `6–9.6 tok/s` VCL bursts with zero false-positive prose drag on `LEARN / EXPLAIN`! |
| `VCLBOT_LOG_VERBOSITY` | `[Server]` | `1` | Passes `-lv 1` to `llama-server` (suppressing verbose request dumps, paired with `2 MiB` log rotation and `0600` permissions). |
| `VCLBOT_BRIEF_DEFAULT` | Client | `1` | Brief Mode automatic default (`1` = brief by default; set `0` to default to `-D`/`--detailed`). |
| `VCLBOT_WARMUP` / `VCLBOT_AUTO_SKILL_WARM` | Client+Server | `1` / `1` | Restores disk KV snapshots (`VCLBOT_WARMUP=1`) and automatically builds & caches cold domain `sk_*.bin` snapshots on first use (`VCLBOT_AUTO_SKILL_WARM=1`). |
| `VCLBOT_MAX_SKILL_CACHES` | Client | `20` | Max LRU `sk_*.bin` snapshots retained per model (also configurable persistently via `vclbot kv max <N>`). |
| `VCLBOT_KV_TYPE_K` / `VCLBOT_KV_TYPE_V` / `VCLBOT_FLASH_ATTN` | `[Server]` | `q8_0` / `f16` / `off` | Near-lossless KV quantization + faster ARM CPU matmul (`16.5+ tok/s` prefill vs. `11.2 tok/s` with `-fa on`). |
| `VCLBOT_BATCH_SIZE` / `VCLBOT_UBATCH_SIZE` | `[Server]` | `2048` / `512` | Logical (`-b 2048`) and physical (`-ub 512`) KleidiAI GEMM prefill batch sizes (`512` saves ~240 MiB & emits live SSE progress). |
| `VCLBOT_CACHE_RAM` / `VCLBOT_MLOCK` | `[Server]` | `0` / `auto` | Frees `512 MiB` duplicate RAM cache (`--cache-ram 0`) and locks weights in physical RAM (`--mlock`) when `ulimit -l` permits. |
| `VCLBOT_POLL` / `VCLBOT_PRIO` / `VCLBOT_CPU_STRICT` | `[Server]` | `50` / `2` / `1` | Native `ggml` C11 threadpool spin-poll level, scheduling priority, and Cortex-A76 core pinning (`0-3`). |
| `VCLBOT_STATE_DIR` / `VCLBOT_CACHE_DIR` | Client+Server | *auto* | Optional custom directories for runtime preferences/logs (`VCLBOT_STATE_DIR`) and KV-cache `.bin` snapshots (`VCLBOT_CACHE_DIR`). |
| `VCLBOT_UPDATE_URL` / `VCLBOT_NO_UPDATE_CHECK` | Client | `""` / `0` | Update manifest / GitHub `/releases/latest` URL for `vclbot check-update` and toggle to disable 24h (`VCLBOT_UPDATE_TTL=86400`) TTY notices. |

---

## 6. CLI Exit Codes

| Exit Code | Meaning |
| :---: | :--- |
| `0` | Success (valid response generated and static Fastly VCL lint checks passed, or subcommand/`-l`/`fmt --check` succeeded). |
| `1` | Operational / runtime error (`.vcl` file not found, empty `--paste`, unreachable LLM backend, or unknown model spec). |
| `2` | CLI argument validation error (mutually exclusive flags like `-e --audit`, `-b -D`, or `-t --think`, or invalid numeric bounds). |
| `3` | Static Fastly VCL compiler/security linter or `vclbot fmt --check` flagged 1 or more errors/formatting diffs. |
