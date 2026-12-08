# Wiki 05 — Performance Engineering & Raspberry Pi 5 Tuning

[<- Back to Wiki Home](./Home.md) | [Previous: Fastly Mental Model](./03-Fastly-Mental-Model-for-Better-VCL.md) | [Next: Testing & Troubleshooting ->](./06-Testing-Validation-and-Troubleshooting.md)

VCLbot (`v1.8.1`) runs natively on **macOS Apple Silicon** (with tiered `64,536` / `131,072` Metal GPU context, `-ctk q8_0 -ctv q8_0` KV quantization, P-core thread sizing, `-b 4096 -ub 2048`, and `4b-q8` `Qwen3.5-4B-Q8_0.gguf` support) and **Linux laptops/desktops** (no Raspberry Pi required!), and is **also** engineered to run `Qwen3.5-4B-Q4_K_M.gguf` (`~2.6 GiB` weights) on an optional **Raspberry Pi 5 (8 GB RAM, quad-core ARM Cortex-A76 @ 2.4 GHz)** at just **`3.64 GiB` physical RSS** (**`2.49 GiB` lower RAM** than standard `llama-server` defaults, leaving **`~3.0 GiB` free RAM** for your OS) with **zero model-weight accuracy loss**, **`<40ms` CLI startup**, and **`<1s` KV snapshot restoration**.

---

## 0. Apple Silicon Metal GPU Tuning (`M1`–`M4`, `16 GB`–`128 GB` Unified Memory)

On macOS Apple Silicon, VCLbot automatically detects your Apple Silicon chip, Performance-core (`P-core`) count, and unified memory to unlock desktop-class throughput:
- **Tiered Context Window**: Defaults to **`65,536` (`64k`)** on `>=16 GB` Macs, and automatically scales to **`131,072` (`128k`)** on `>=24 GB` Macs when running `-v` / `--verbose` or reviewing large `.vcl` files (`vclbot config ctx 128k` to pin permanently).
- **8-Bit Metal KV Quantization (`-ctk q8_0 -ctv q8_0`)**: Cuts KV memory bandwidth in half on unified memory with `-ngl 99 -fa on` and `-b 4096 -ub 2048` batching (`45–95 tok/s` decode, `<1.5s` TTFT).
- **Optional 8-Bit Model (`vclbot setup --model 4b-q8`)**: Installs `Qwen3.5-4B-Q8_0.gguf` (`~4.2 GiB`) for near-FP16 VCL precision on `>=16 GB` Macs, alongside `launchd` background daemon support (`vclbot service install`).

---

## 1. Custom ARMv8.2 `llama.cpp` Build Configuration

VCLbot's local `llama-server` (`~/local-ai/llama.cpp/build/bin/llama-server`) is compiled specifically for Cortex-A76 (`ARMv8.2-A + dotprod + fp16`):

```bash
cmake -B ~/local-ai/llama.cpp/build -S ~/local-ai/llama.cpp \
  -DCMAKE_BUILD_TYPE=Release \
  -DGGML_NATIVE=ON \
  -DGGML_CPU_KLEIDIAI=ON \
  -DGGML_CPU_REPACK=ON \
  -DGGML_OPENMP=OFF \
  -DGGML_LTO=ON \
  -DLLAMA_BUILD_SERVER=ON \
  -DLLAMA_BUILD_EXAMPLES=ON
cmake --build ~/local-ai/llama.cpp/build --config Release -j 4 \
  --target llama-server llama-bench llama-cli llama-lookup-create llama-quantize
```

### Why Each Build Flag Matters on Raspberry Pi 5
1. **`-DGGML_CPU_KLEIDIAI=ON` + `-DGGML_CPU_REPACK=ON`**: Activates ARM KleidiAI microkernels and online weight tensor repacking into cache-line-aligned int4/int8 blocks for Cortex-A76 NEON `sdot` instructions.
2. **`-DGGML_OPENMP=OFF` (Crucial!)**: Replaces GNU `libgomp` barrier stalls with `ggml`'s native C11 atomic threadpool, unlocking `--cpu-range 0-3 --cpu-strict 1 --prio 2 --poll 50` (eliminates thread migration across cores between tokens).
3. **`-DGGML_LTO=ON` + `-DGGML_NATIVE=ON`**: Full link-time optimization and native Cortex-A76 instruction scheduling.

---

## 2. Live Raspberry Pi 5 Memory Breakthrough: Reclaiming `2.49 GiB` Physical RAM

Inspecting `/proc/<pid>/smaps` on an 8 GB Raspberry Pi 5 revealed a subtle interaction in `llama.cpp` ARM builds:
- With `-DGGML_CPU_REPACK=ON`, `llama-server` repacks `Qwen3.5-4B` tensors into **`3,470 MiB` of anonymous `[anon]` RAM**.
- Without `--no-mmap`, passing `--mlock` *simultaneously* locked **`2,571 MiB` of unused original `.gguf` `mmap` file pages (`RssFile`)** in physical RAM—double-allocating the entire LLM! Combined with `8` DeltaNet checkpoints (`~680 MiB`), `VmRSS` hit **`6.12 GiB`** (`7.35 GiB` peak), leaving only `554 MiB` of free system RAM.

In `v1.6.0`, VCLbot automatically detects `<=8.5 GiB` hosts and passes **`--no-mmap`** + **`--ctx-checkpoints 3 --checkpoint-min-step 1024`**:

| Metric (Measured Live on 8 GB Raspberry Pi 5) | Before (`mmap` + `8` ckpts) | `v1.6.0` (`--no-mmap` + `3` ckpts) | Improvement |
| :--- | :---: | :---: | :--- |
| **`llama-server` Physical `VmRSS`** | `6.12 GiB` (`6,420,848 kB`) | **`3.64 GiB` (`3,814,928 kB`)** | **`-2.49 GiB` (`-40.6%` RAM!)** |
| **Peak Virtual Footprint (`VmPeak`)** | `7.35 GiB` | **`5.03 GiB`** | **`-2.32 GiB`** |
| **Duplicate `.gguf` `RssFile` Pages** | `2,571.4 MiB` | **`15.4 MiB`** | **`-2,556 MiB` eliminated** |
| **Swap Usage (`VmSwap`)** | `19.5 MiB` | **`0 kB`** | **100% zero swap** |
| **Free / Available Host RAM** | `554 MiB` | **`3.0 GiB`** | **`5.5x` more OS headroom** |
| **CLI Startup (`vclbot -V` / Router Index)** | `~185 ms` (`135` file reads) | **`<40 ms` (`1` index read)** | **`4.6x` faster CLI startup** |

---

## 3. Lossless `llama-server` Runtime Flags & Empirical Findings

| Flag | Value | Why It Wins on Raspberry Pi 5 Cortex-A76 |
| :--- | :---: | :--- |
| `--no-mmap` *(auto on `<=8.5 GiB`)* | Enabled | Prevents duplicate `2.57 GiB` `.gguf` `mmap` residency alongside `GGML_CPU_REPACK` + `--mlock`. |
| `-c 16384` *(auto on `<=8.5 GiB`)* | `16384` (`32768` auto on `>40 KB` VCL) | Saves `~600 MiB` of KV + `KQ` scratch buffers while expanding automatically to `32768` on large `.vcl` files (`vclbot ctx 32k` to pin 32K). |
| `-ctk q8_0 -ctv f16 -fa off` | `q8_0` / `f16`, Flash-Attn **OFF** | **Both more accurate AND faster** than `-ctk q4_0 -ctv q4_0 -fa on`! On ARM CPU without GPU tensor cores, `-fa off` hits **`16.5–17.2 tok/s` prefill** (+45% vs `-fa on`'s `11.2 tok/s`) with 8-bit keys and 16-bit values. |
| `-b 2048 -ub 512` | `2048` logical / `512` ubatch | Saturates all 4 Cortex-A76 KleidiAI `sdot` threads while shrinking compute buffers by `~240 MiB` and emitting live SSE progress every `512` tokens. |
| `--ctx-checkpoints 3 --checkpoint-min-step 1024` | `3` checkpoints every `1024` tok | Covers `sys` (~1.3K tok), `skill` (~2.4K tok), and `-C` / Auto-Repair (~3.4K tok) while freeing `~425 MiB` of DeltaNet state vs `8` checkpoints! |
| `--cache-ram 0 --no-cache-idle-slots --no-webui -lv 1` | `0 MiB` dup cache + quiet logs | Frees `512 MiB` of duplicate prompt RAM cache on `-np 1`, suppresses HTTP body dumps (`-lv 1` + `2 MiB` log rotation), and binds a per-session `--api-key`. |
| `--cpu-range 0-3 --cpu-strict 1 --prio 2 --poll 50` | 4 pinned cores | Pins each worker thread 1:1 to one Cortex-A76 core with elevated scheduling priority and hybrid spin-polling. |
| `--mlock` | Auto-enabled | Locks active repacked weights + KV buffers in physical RAM when `ulimit -l` allows. |
| `--spec-type ngram-simple` (`n=5, m=12`) | Lossless self-speculation | Drafts `m=12` tokens only on high-certainty **5-gram** matches (`fastly.ff.visits_this_service == 0`, `declare local var.`) -> **`6–9.6 tok/s` VCL burst speed** AND **`1.7–2.2 tok/s` prose Q&A** (fixing 4-gram false-positive prose drag!). |

---

## 4. Persistent `systemd` User Service (`vclbot service`) & Linux OS Tuning

Install the persistent `systemd --user` unit so `llama-server` starts automatically with `LimitMEMLOCK=infinity` (`--mlock` ready across reboots without manual `ulimit` shell resets):

```bash
vclbot service install
vclbot status
vclbot doctor
```

Recommended Raspberry Pi 5 Ubuntu OS settings (verified by `vclbot doctor`):
1. **CPU Governor -> `performance`**: Keeps all 4 Cortex-A76 cores at `2.40 GHz` (`echo performance | sudo tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor`).
2. **`memlock unlimited`** (`/etc/security/limits.d/99-vclbot-mlock.conf` or automatic via `vclbot service install`): Allows unprivileged `--mlock` (`VmLck` shown in `vclbot status`).
3. **Storage `read_ahead_kb = 2048` & `vm.swappiness = 10`**: Accelerates sequential `.gguf` and `120 MiB` `sk_*.bin` snapshot reads (`<0.9s` KV restore) while keeping `VmSwap: 0 kB`.

---

## 5. Choosing the Right Local GGUF Model (`vclbot switch <size>`)

| Alias (`vclbot switch ...`) | Installed Model (`~/local-ai/models/`) | `v1.6.0` Pi 5 RSS | Pi 5 Decode Speed (`tg`) | Best Use Case |
| :--- | :--- | :---: | :---: | :--- |
| **`4b` / `qwen3.5`** *(Default)* | `Qwen3.5-4B-Q4_K_M.gguf` | **`~3.64 GiB`** | `1.7–2.2 tok/s` (`6–9.6 tok/s` VCL burst) | **Best overall Fastly VCL & architectural accuracy** (`LEARN / EXPLAIN`, multi-subroutine VCL, NGWAF/ARC/ACD). |
| **`3b`** | `qwen2.5-coder-3b-instruct-q4_k_m.gguf` | ~2.3 GiB | `3.1 tok/s` (+ LCP `0ms` slot reuse) | Fast iterative VCL coding & quick single-subroutine edits. |
| **`1.5b`** | `qwen2.5-coder-1.5b-instruct-q4_k_m.gguf` | ~1.4 GiB | `5.6 tok/s` | Rapid drafts (`vclbot -M 1.5b "..."`) protected by VCLbot's static linter + auto-repair. |
| **`0.8b`** | `Qwen3.5-0.8B-Q4_K_M.gguf` | ~0.9 GiB | `10.2 tok/s` | Ultra-fast lightweight redirect/header snippets or opt-in draft speculation (`--draft`). |
| **`7b`** | `qwen2.5-coder-7b-instruct-q4_k_m.gguf` | ~5.1 GiB | `1.1 tok/s` | Deep offline whole-file audits (`--audit --full-vcl`) when latency does not matter. |

---

## 6. Fastest CLI Combinations on Raspberry Pi 5

```bash
# Default Brief Mode + auto-copy verified VCL to clipboard (~13-16s TTFT, 3.64 GiB RSS):
vclbot -y "write an ERL of 20req/per min - block for 5 minutes"

# Ultra-fast VCL generation when no reference example is needed (~4-6s TTFT):
vclbot -x "redirect HTTP to HTTPS with 301 on the edge"

# Pre-warm the top 5 everyday Fastly domain KV snapshots (~580 MiB):
vclbot kv warm-hot

# Fastest conceptual Fastly product/architecture Q&A (~8-15s TTFT, 94%+ KV cache hit; add -D for 400w guide):
vclbot "teach me how NGWAF works"
```
