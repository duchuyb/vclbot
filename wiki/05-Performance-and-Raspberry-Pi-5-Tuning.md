# Wiki 05: Performance Engineering, Apple Silicon & Raspberry Pi 5 Tuning

[<- Back to Wiki Home](./Home.md) | [Previous: Fastly Mental Model](./03-Fastly-Mental-Model-for-Better-VCL.md) | [Next: Testing & Troubleshooting ->](./06-Testing-Validation-and-Troubleshooting.md)

VCLbot (`v1.10.0`) tunes `llama-server` and prompt grounding automatically across macOS Apple Silicon (`M1`-`M5`), Linux desktops/servers, Windows 11 (CUDA GPU & multi-core CPU), and optional Raspberry Pi 5 (`8 GB`) hardware.

---

## 1. Apple Silicon Metal GPU Tuning (`M1`-`M5`, `16 GB`-`128 GB`)

On macOS Apple Silicon, VCLbot detects your chip, Performance-core (`P-core`) count, and unified memory to run both Brief (`-b`) and Verbose (`-v`) modes at full grounding fidelity on Metal:
- **Steady `64k` Context (`128k` for Large Files & Full Fastly VCL Specification Grounding)**: Defaults to `65,536` (`64k`) across Brief and `-v` so switching modes never restarts `llama-server`, expanding to `131,072` (`128k`) when an attached `.vcl` file exceeds `2,500` lines (`2,200`-line full-file attachment ceiling on `16 GB` Macs and `3,500` lines on `>=24 GB` Macs). On `>=16 GB` hosts, VCLbot automatically activates `fidelity=full`, caching the complete Fastly VCL specification, markdown quota tables, and multi-guide deep dives into `sk_*.bin` / `skv_*.bin` snapshots (`0.0s` warm reuse).
- **Symmetric `q8_0/q8_0` FlashAttention & `-ub 256` Scratch Compaction**: Pairs `-ngl 99 -ctk q8_0 -ctv q8_0 -fa on` (activating native symmetric `ggml-metal` SIMD-group FlashAttention kernels across Qwen3.5's 8 full-attention KV layers without asymmetric K-dequantization stalls) with `-b 4096 -ub 256` (saving `785 MiB` of wired Metal scratch memory and boosting 15k prefill by `+32%`), in-RAM recurrent checkpoint reuse (`--cache-ram 2048 --ctx-checkpoints 6 --checkpoint-min-step 256`), and P-core threading (`-t` / `-tb`).
- **Native `ngram-simple` (`n=10, m=12`) & Silent Micro-Planning (`2A+`)**: Pure `ngram-simple` with a strict `10`-token trigger (`n=10, m=12`, `>96%` VCL acceptance) accelerates multi-token VCL idioms without recurrent checkpoint rollback stalls, while silent internal `<think>` planning (`96-128` tok, with the animated ASCII companion icon active) automatically engages on multi-source synthesis, `--fiddle`, `-r` Review, `--audit`, `DEBUG`, and `TROUBLESHOOT` while keeping `-b` VCL snippets instant (`0` inline comments in `-b`; explanatory `#` comments in `-v`).
- **Hardware-Aware Model Defaults (`4b-q8` & `9b`)**: `vclbot setup` recommends `Qwen3.5-4B-Q8_0.gguf` (`4b-q8`, `4.2 GiB`) on `16 GB` Apple Silicon Macs and `Qwen3.5-9B-Q4_K_M.gguf` (`9b`, `5.29 GiB`) on `>=24 GB` Apple Silicon Macs, gracefully falling back to `4b` (`2.6 GiB`) if only `4b` is installed.

---

## 2. Raspberry Pi 5 (`8 GB`) Memory & CPU Tuning

> [!NOTE]
> **Everyday Mode on Raspberry Pi 5**: Brief Mode (the default) is recommended on Raspberry Pi 5 CPU, keeping most VCL responses to ~150-280 tokens with high `ngram-simple` VCL burst rates. Verbose (`-v`) remains available when needed, though it is designed primarily for Apple Silicon and desktop GPUs.

### Native ARMv8.2 KleidiAI `llama.cpp` Build
`vclbot setup --rpi5` compiles `llama-server` natively for Cortex-A76 (`ARMv8.2-A + dotprod + fp16`):

```bash
cmake -B ~/local-ai/llama.cpp/build -S ~/local-ai/llama.cpp \
  -DCMAKE_BUILD_TYPE=Release \
  -DGGML_NATIVE=ON \
  -DGGML_CPU_KLEIDIAI=ON \
  -DGGML_CPU_REPACK=ON \
  -DGGML_OPENMP=OFF \
  -DGGML_LTO=ON \
  -DLLAMA_BUILD_SERVER=ON
cmake --build ~/local-ai/llama.cpp/build --config Release -j 4 --target llama-server
```

- **`-DGGML_CPU_KLEIDIAI=ON` + `-DGGML_CPU_REPACK=ON`**: Repacks quantized tensors into cache-aligned blocks for Cortex-A76 NEON `sdot` microkernels.
- **`-DGGML_OPENMP=OFF`**: Uses `ggml`'s C11 atomic threadpool instead of `libgomp`, enabling strict core pinning (`--cpu-range 0-3 --cpu-strict 1 --prio 2 --poll 50`).

### Reclaiming `2.49 GiB` Physical RAM (`--no-mmap` + `3` Checkpoints)
With `GGML_CPU_REPACK=ON`, `llama-server` repacks weights into anonymous RAM; without `--no-mmap`, `--mlock` also locks `2.57 GiB` of unused `.gguf` file pages in RAM. On `<=8.5 GiB` Linux hosts, VCLbot automatically enables `--no-mmap` and `--ctx-checkpoints 3 --checkpoint-min-step 1024`:

| Metric (`Qwen3.5-4B-Q4_K_M` on 8 GB Pi 5) | Default (`mmap` + `8` ckpts) | Tuned (`--no-mmap` + `3` ckpts) | Delta |
| :--- | :---: | :---: | :--- |
| **`llama-server` Physical `VmRSS`** | `6.12 GiB` | **`3.64 GiB`** | `-2.49 GiB` (`-40.6%`) |
| **Duplicate `.gguf` `RssFile` Pages** | `2,571 MiB` | **`15 MiB`** | `-2,556 MiB` |
| **Swap Usage (`VmSwap`)** | `19.5 MiB` | **`0 kB`** | Zero swap |
| **Available Host RAM** | `554 MiB` | **`~3.0 GiB`** | `5.5x` headroom |

### Key Pi 5 Runtime Flags

| Flag | Setting | Rationale |
| :--- | :---: | :--- |
| `-ctk q8_0 -ctv f16 -fa off` | `q8_0` / `f16`, Flash-Attn off | Faster ARM CPU prefill (`13-17 tok/s`) than `-fa on` when no GPU tensor cores are present. |
| `-b 2048 -ub 512` | `2048` / `512` | Feeds 4 Cortex-A76 threads while saving `~240 MiB` scratch RAM and streaming SSE progress every `512` tokens. |
| `--cache-ram 0 --no-cache-idle-slots` | `0 MiB` | Eliminates `512 MiB` duplicate prompt cache on single-slot (`-np 1`) operation. |
| `--spec-type ngram-simple` (`n=10, m=12`) | `10`-gram / `12`-tok draft | Accelerates multi-token VCL lines (`>96%` accept, `5.5-9.6 tok/s`) while preventing false-positive recurrent checkpoint rollbacks. |

---

## 3. Background Service & Local Model Tradeoffs

Register the user daemon so `llama-server` stays warm across terminal sessions (`launchd` on macOS; `systemd --user` with `LimitMEMLOCK=infinity` on Linux/Pi 5; Task Scheduler `schtasks` on Windows 11). By default, VCLbot uses a minimal **`base-only`** KV cache (`1` `sys_*.bin` snapshot, `0.27 GiB` on `9b`) to respect disk space; you can optionally step up to higher tiers (`vclbot kv --help`):

```bash
vclbot service install
vclbot kv status              # Minimal base-only cache active by default (0.27 GiB on 9b, 2.65x faster than cold)
vclbot kv warm-hot            # Optional: pre-warm 6 core Brief domains (2.75 GiB on 9b -> 6.14x faster Brief finish)
# Or: vclbot kv warm-mru | warm-all | warm-max (see Section 4 below)
vclbot doctor
```

| Alias (`vclbot switch ...`) | GGUF Model | RAM Footprint (`M4 64k`) | M4 Metal Decode (`Brief` / `-v`) | Best Fit |
| :--- | :--- | :---: | :---: | :--- |
| **`9b`** *(Default `>=24 GB` Metal)* | `Qwen3.5-9B-Q4_K_M.gguf` | `~6.4-6.9 GiB` | `24-44 tok/s` / `18-24 tok/s` | Highest Turn-1 multi-artifact accuracy (`NGWAF JSON` + `VCL` + whole-file audits) on `>=24 GB` Apple Silicon Macs. |
| **`4b-q8`** *(Default `16 GB` Metal)* | `Qwen3.5-4B-Q8_0.gguf` | `~5.8 GiB` | `35-70 tok/s` / `25-34 tok/s` | Near-FP16 8-bit `4B` speed/precision balance (`1.5x` faster than `9b`) on `>=16 GB` Apple Silicon & Linux workstations. |
| **`4b`** *(Default Pi 5 / CPU)* | `Qwen3.5-4B-Q4_K_M.gguf` | `~3.6-4.2 GiB` | `40-65 tok/s` / `29-38 tok/s` | Fastest `Qwen3.5` throughput (`1.7x` faster than `9b`) across Mac, Linux & Raspberry Pi 5 (`8 GB`). |

---

## 4. KV-Cache Store Benchmark and Tier Guide

### Why VCLbot Defaults to a Minimal KV Cache (`base-only`) & When to Step Up

Out of the box, VCLbot keeps its local KV-cache footprint **intentionally minimal** (`base-only` = `1` `sys_*.bin` snapshot, **`0.27 GiB` / `0.29 GB` on `9b`**) so setup stays fast and never writes multi-gigabyte cache files onto your SSD without consent. Even at `0.27 GiB`, `base-only` already caches `70%-72%` of Brief prompts (`7,677` static Fastly VCL specification tokens), cutting `9b` Brief finish time from **`108.51s` -> `40.97s` (`2.65x` faster, `-67.5s` saved)** across every domain.

If you have free SSD space and want faster prefill (`TTFT`) and faster overall Enter-to-finish response times, run `vclbot kv <tier>` (or `vclbot kv --help` anytime) based on your workflow:

| KV Option | Disk on `9b` (`GiB` / Finder `GB`) | Who Should Use It & What Changes vs. Default (`base-only`) |
| :--- | :---: | :--- |
| **`base-only`** *(Default)* | **`0.27 GiB`** (`0.29 GB`) | **Minimal out-of-the-box default**: Zero extra setup, tiny SSD footprint, saves `67.5s-74.9s` vs. cold (`41.0s` `-b` finish, `132.0s` `-v` finish), leaving `~32.3s` of domain-guide prefill before streaming starts on `9b`. |
| **`vclbot kv warm-mru`** | **`1.51 GiB`** (`1.63 GB`) | **Tight-SSD upgrade (`<2 GiB`)**: Pre-warms your 3 most-used Fastly domains (`+1.24 GiB`), cutting their Brief prefill from `32.25s -> 8.75s` and overall finish from `40.97s -> 17.68s` (**`6.14x` vs. cold, `-23.3s` faster than default**). |
| **`vclbot kv warm-hot`** | **`2.75 GiB`** (`2.95 GB`) | **Balanced everyday upgrade (`34%` of `8 GiB` auto cap)**: Pre-warms the 6 core Fastly domains (`01,02,04,06,07,08`), delivering **`8.75s` prefill -> `17.68s` Brief finish (`6.14x`)** right away **plus** cutting `-v` finish from `131.95s -> 105.14s` (`-26.8s` vs. default) via `71%` `sk_*.bin` prefix sharing. |
| **`vclbot kv warm-all`** | **`6.45 GiB`** (`6.93 GB`) | **Full 15-domain Brief upgrade (fits `8 GiB` auto cap)**: Extends domain snapshots to all 15 Fastly domains (`AI Gateway`, `Compute`, `mTLS/JWT`, `IO/OTFP`, `Troubleshooting`), cutting Non-Hot Brief from `48.42s -> 27.45s` (**`4.49x` vs. cold, `-21.0s` faster than `base-only`/`warm-hot`**). |
| **`vclbot kv warm-max`** | **`13.74 GiB`** (`14.75 GB`) | **Dedicated Verbose (`-v`) power-user tier**: Adds 15 `skv_*.bin` deep-dive snapshots (bypasses the `8 GiB` auto cap; **`0.0s` Brief `-b` difference** vs. `warm-all`). Cuts `-v` prefill in half again (`45.72s -> 24.97s`), finishing `1,280`-token deep dives in **`87.12s`** (`2.31x` vs. cold, `-44.8s` faster than default; total `-v` time is bounded by `~60s` of `1,280`-token decode). |

Manage or reclaim KV disk space anytime via `vclbot kv status`, `vclbot kv budget <GiB|auto>` (defaults: `2 GiB` on `<=8 GB`, `4 GiB` on `<=18 GB`, `8 GiB` on `>=24 GB`), `vclbot kv prune`, or `vclbot kv clear`.

### Empirical End-to-End KV-Cache Store Benchmark (`Apple M4 24 GB`, Model `9b`)

- **Recorded UTC**: `2026-12-20T04:45:19Z`
- **Testbed Hardware**: `Apple M4` (`macos-arm64`, `10` cores, `24.0 GiB` RAM, Metal=`True`, CUDA=`False`)
- **Model `9b` Profile**: `Qwen3.5-9B-Q4_K_M.gguf` (Weights: `5.29 GiB` / `5.68 GB`, `ctx=65536`, `kv=q8_0_q8_0`, `RSS=6503.0 MiB`)
- **Per-Snapshot Disk Size (`9b`)**: `sys_*.bin` = `278.4 MiB` · `sk_*.bin` (Brief) = `421.9 MiB` · `skv_*.bin` (`-v`) = `497.5 MiB` *(note: `4b` and `4b-q8` use proportionately smaller `.bin` snapshots and `1.5x-1.7x` faster prefill/decode)*
- **In-Session Turn 2 (`vclbot shell` / `-C` / Same-Domain Follow-Up, `--cache-ram 2048`)**: `0 ms` disk load · `10081` tok in-RAM reuse · `7.94s` prefill (`85.6 tok/s`) · `10.37s` decode (`28.1 tok/s`) -> **`18.32s` overall finish (`15.9 eff. tok/s`, `RAW-PASS`)**

> [!IMPORTANT]
> **Benchmark Caveats**:
> 1. **Hardware & Fidelity Profile**: Measured on **Apple M4 (`24 GB` RAM)**. Apple Silicon `>=16 GB` hosts run `fidelity=full` (`~10.4k` Brief / `~12.6k` `-v` prefix tokens, symmetric `q8_0/q8_0` Metal FlashAttention), whereas `<=8 GB` CPU / Raspberry Pi 5 hosts run `fidelity=constrained` (`~2.7k`-`3.5k` prefix tokens, `q8_0/f16`).
> 2. **Binary `GiB` vs. Decimal `GB` Reporting**: `vclbot kv status` reports binary **`GiB`** (`1 GiB = 1,073,741,824 B`), whereas macOS Finder / Disk Utility reports decimal **`GB`** (`1 GB = 1,000,000,000 B` -> `1.40 GiB` displays as `1.50 GB` in Finder). Both are listed separately from the one-time `.gguf` model weight file.
> 3. **How KV Snapshots Affect `tok/s` vs. Overall Response Time**: KV snapshots eliminate static prompt **prefill** (`prompt_s`), cutting Time-To-First-Token (`TTFT`) and **overall Enter-to-finish time (`total_wall_s`)**, which dramatically boosts **effective user-perceived `tok/s` (`output_tokens / total_wall_s`)** while keeping raw post-prefill streaming decode `tg_tps` steady.
> 4. **Scope**: `vclbot kv` caches local `llama.cpp` attention/recurrent state in `~/.cache/vclbot/kv-cache/` (`0700`), completely separate from Fastly Compute's edge `KV Store`.

#### Table A: Executive Summary Across All 6 KV Options (Disk, Load Time, Overall Finish & Speedup)

| KV Option (`vclbot kv ...`) | Files | KV Disk (`GiB` / `GB`) | 1-Time Warm | Disk Load (`ms`) | Hot Brief (`-b`): TTFT -> Finish | Non-Hot Brief (`-b`): TTFT -> Finish | Verbose (`-v`): TTFT -> Finish | Overall Finish Speedup (Time Saved) | Response Quality |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `none` - Disabled (`VCLBOT_WARMUP=0`) | `0` | 0 GiB | `0s` | `0 ms` | `99.59s` -> **`108.51s`** | `107.01s` -> **`123.31s`** | `142.48s` -> **`201.28s`** | 1.00x (baseline) | 3/3 Verified |
| `base-only` - Base Only (`auto` idle default) | `1` | **0.27 GiB** (`0.29 GB`) | `44s` | `121 ms` | `32.25s` -> **`40.97s`** | `32.52s` -> **`48.42s`** | `73.02s` -> **`131.95s`** | **`2.65x`** `-b` (`-67.5s`) · **`1.53x`** `-v` (`-69.3s`) | 3/3 Verified |
| `warm-mru` - Top-3 MRU (`vclbot kv warm-mru`) | `4` | **1.51 GiB** (`1.63 GB`) | `102s` | `141 ms` | `8.75s` -> **`17.68s`** | `32.52s` -> **`48.42s`** | `45.72s` -> **`105.14s`** | **`6.14x`** `-b` (`-90.8s`) · **`1.91x`** `-v` (`-96.1s`) | 3/3 Verified |
| `warm-hot` - Top-6 Hot (`vclbot kv warm-hot`) | `7` | **2.75 GiB** (`2.95 GB`) | `157s` | `141 ms` | `8.75s` -> **`17.68s`** | `32.52s` -> **`48.42s`** | `45.72s` -> **`105.14s`** | **`6.14x`** `-b` (`-90.8s`) · **`1.91x`** `-v` (`-96.1s`) | 3/3 Verified |
| `warm-all` - All 15 Brief (`vclbot kv warm-all`) | `16` | **6.45 GiB** (`6.93 GB`) | `336s` | `141 ms` | `8.75s` -> **`17.68s`** | `13.90s` -> **`27.45s`** | `45.72s` -> **`105.14s`** | **`6.14x`** `-b` (`4.49x` non-hot) · **`1.91x`** `-v` (`-96.1s`) | 3/3 Verified |
| `warm-max` - All 15 Brief + `-v` (`vclbot kv warm-max`) | `31` | **13.74 GiB** (`14.75 GB`) | `546s` | `141 ms` | `8.75s` -> **`17.68s`** | `13.90s` -> **`27.45s`** | `24.97s` -> **`87.12s`** | **`6.14x`** `-b` (`-90.8s`) · **`2.31x`** `-v` (`-114.2s`) | 3/3 Verified |

#### Table B: Stage-by-Stage Response Breakdown (Load `ms` · Prefill `s` & `tok/s` · Decode `tok/s` · Effective E2E `tok/s` · Parity vs. Cold)

| Workload | KV Tier | Snapshot Loaded | Load (`ms`) | Cached / Uncached Tok | Prefill (`s` @ `pp tok/s`) | Decode (`tok` @ `tg tok/s`, `s`) | Overall Finish (`s`) | Eff. E2E `tok/s` | Response Verification & Parity vs. Cold |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| Hot Brief (-b · 07 ERL) | `none` | `none (cold)` | `0` | `0` / `10908` (`0%`) | `99.59s` (`109.5` t/s) | `293` tok @ **`32.8` t/s** (`8.91s`, 95% draft) | **`108.51s`** (`1.00x`) | **`2.7` t/s** | RAW-PASS · baseline (cold) |
| Hot Brief (-b · 07 ERL) | `base-only` | `sys_*.bin` | `121` | `7677` / `3231` (`70%`) | `32.13s` (`100.6` t/s) | `293` tok @ **`33.6` t/s** (`8.70s`, 95% draft) | **`40.97s`** (`2.65x`) | **`7.2` t/s** | RAW-PASS · 100% identical |
| Hot Brief (-b · 07 ERL) | `warm-mru` | `sk_*.bin` | `141` | `10085` / `823` (`92%`) | `8.61s` (`95.6` t/s) | `293` tok @ **`32.8` t/s** (`8.91s`, 95% draft) | **`17.68s`** (`6.14x`) | **`16.6` t/s** | RAW-PASS · 100% identical |
| Hot Brief (-b · 07 ERL) | `warm-hot` | `sk_*.bin` | `141` | `10085` / `823` (`92%`) | `8.61s` (`95.6` t/s) | `293` tok @ **`32.8` t/s** (`8.91s`, 95% draft) | **`17.68s`** (`6.14x`) | **`16.6` t/s** | RAW-PASS · 100% identical |
| Hot Brief (-b · 07 ERL) | `warm-all` | `sk_*.bin` | `141` | `10085` / `823` (`92%`) | `8.61s` (`95.6` t/s) | `293` tok @ **`32.8` t/s** (`8.91s`, 95% draft) | **`17.68s`** (`6.14x`) | **`16.6` t/s** | RAW-PASS · 100% identical |
| Hot Brief (-b · 07 ERL) | `warm-max` | `sk_*.bin` | `141` | `10085` / `823` (`92%`) | `8.61s` (`95.6` t/s) | `293` tok @ **`32.8` t/s** (`8.91s`, 95% draft) | **`17.68s`** (`6.14x`) | **`16.6` t/s** | RAW-PASS · 100% identical |
| Non-Hot Brief (-b · 13 AI) | `none` | `none (cold)` | `0` | `0` / `10604` (`0%`) | `107.01s` (`99.1` t/s) | `512` tok @ **`31.4` t/s** (`16.30s`, 84% draft) | **`123.31s`** (`1.00x`) | **`4.2` t/s** | RAW-PASS · baseline (cold) |
| Non-Hot Brief (-b · 13 AI) | `base-only` | `sys_*.bin` | `92` | `7677` / `2927` (`72%`) | `32.43s` (`90.3` t/s) | `467` tok @ **`29.3` t/s** (`15.89s`, 80% draft) | **`48.42s`** (`2.55x`) | **`9.6` t/s** | RAW-PASS · verified variant (-45 tok) |
| Non-Hot Brief (-b · 13 AI) | `warm-mru` | `sys_*.bin` | `92` | `7677` / `2927` (`72%`) | `32.43s` (`90.3` t/s) | `467` tok @ **`29.3` t/s** (`15.89s`, 80% draft) | **`48.42s`** (`2.55x`) | **`9.6` t/s** | RAW-PASS · verified variant (-45 tok) |
| Non-Hot Brief (-b · 13 AI) | `warm-hot` | `sys_*.bin` | `92` | `7677` / `2927` (`72%`) | `32.43s` (`90.3` t/s) | `467` tok @ **`29.3` t/s** (`15.89s`, 80% draft) | **`48.42s`** (`2.55x`) | **`9.6` t/s** | RAW-PASS · verified variant (-45 tok) |
| Non-Hot Brief (-b · 13 AI) | `warm-all` | `sk_*.bin` | `139` | `9245` / `1359` (`87%`) | `13.76s` (`98.8` t/s) | `512` tok @ **`37.7` t/s** (`13.54s`, 84% draft) | **`27.45s`** (`4.49x`) | **`18.7` t/s** | RAW-PASS · 100% identical |
| Non-Hot Brief (-b · 13 AI) | `warm-max` | `sk_*.bin` | `139` | `9245` / `1359` (`87%`) | `13.76s` (`98.8` t/s) | `512` tok @ **`37.7` t/s** (`13.54s`, 84% draft) | **`27.45s`** (`4.49x`) | **`18.7` t/s** | RAW-PASS · 100% identical |
| Verbose (-v · 06 NGWAF) | `none` | `none (cold)` | `0` | `0` / `14537` (`0%`) | `142.48s` (`102.0` t/s) | `1280` tok @ **`21.8` t/s** (`58.79s`, 80% draft) | **`201.28s`** (`1.00x`) | **`6.4` t/s** | RAW-PASS · baseline (cold) |
| Verbose (-v · 06 NGWAF) | `base-only` | `sys_*.bin` | `127` | `7677` / `6860` (`53%`) | `72.89s` (`94.1` t/s) | `1280` tok @ **`21.7` t/s** (`58.92s`, 80% draft) | **`131.95s`** (`1.53x`) | **`9.7` t/s** | RAW-PASS · 100% identical |
| Verbose (-v · 06 NGWAF) | `warm-mru` | `sk_*.bin` | `200` | `10366` / `4171` (`71%`) | `45.52s` (`91.6` t/s) | `1280` tok @ **`21.5` t/s** (`59.41s`, 80% draft) | **`105.14s`** (`1.91x`) | **`12.2` t/s** | RAW-PASS · 100% identical |
| Verbose (-v · 06 NGWAF) | `warm-hot` | `sk_*.bin` | `200` | `10366` / `4171` (`71%`) | `45.52s` (`91.6` t/s) | `1280` tok @ **`21.5` t/s** (`59.41s`, 80% draft) | **`105.14s`** (`1.91x`) | **`12.2` t/s** | RAW-PASS · 100% identical |
| Verbose (-v · 06 NGWAF) | `warm-all` | `sk_*.bin` | `200` | `10366` / `4171` (`71%`) | `45.52s` (`91.6` t/s) | `1280` tok @ **`21.5` t/s** (`59.41s`, 80% draft) | **`105.14s`** (`1.91x`) | **`12.2` t/s** | RAW-PASS · 100% identical |
| Verbose (-v · 06 NGWAF) | `warm-max` | `skv_*.bin` | `195` | `12307` / `2230` (`85%`) | `24.77s` (`90.0` t/s) | `1280` tok @ **`20.6` t/s** (`62.15s`, 79% draft) | **`87.12s`** (`2.31x`) | **`14.7` t/s** | RAW-PASS · VCL/JSON identical (+0 tok) |
