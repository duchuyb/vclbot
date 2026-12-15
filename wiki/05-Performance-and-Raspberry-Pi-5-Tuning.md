# Wiki 05: Performance Engineering, Apple Silicon & Raspberry Pi 5 Tuning

[<- Back to Wiki Home](./Home.md) | [Previous: Fastly Mental Model](./03-Fastly-Mental-Model-for-Better-VCL.md) | [Next: Testing & Troubleshooting ->](./06-Testing-Validation-and-Troubleshooting.md)

VCLbot (`v1.9.4`) tunes `llama-server` and prompt grounding automatically across macOS Apple Silicon (`M1`-`M5`), Linux desktops/servers, and optional Raspberry Pi 5 (`8 GB`) hardware.

---

## 1. Apple Silicon Metal GPU Tuning (`M1`-`M5`, `16 GB`-`128 GB`)

On macOS Apple Silicon, VCLbot detects your chip, Performance-core (`P-core`) count, and unified memory to run both Brief (`-b`) and Verbose (`-v`) modes at full grounding fidelity on Metal:
- **Steady `64k` Context (`128k` for Large Files & Full Fastly VCL Specification Grounding)**: Defaults to `65,536` (`64k`) across Brief and `-v` so switching modes never restarts `llama-server`, expanding to `131,072` (`128k`) when an attached `.vcl` file exceeds `2,500` lines (`2,200`-line full-file attachment ceiling on `16 GB` Macs and `3,500` lines on `>=24 GB` Macs). On `>=16 GB` hosts, VCLbot automatically activates `fidelity=full`, caching the complete Fastly VCL specification, markdown quota tables, and multi-guide deep dives into `sk_*.bin` / `skv_*.bin` snapshots (`0.0s` warm reuse).
- **Lossless FP16 Value Cache & `-ub 256` Scratch Compaction**: Pairs `-ngl 99 -ctk q8_0 -ctv f16 -fa on` (lossless FP16 Value cache across Qwen3.5's 8 full-attention KV layers) with `-b 4096 -ub 256` (saving `785 MiB` of wired Metal scratch memory), in-RAM recurrent checkpoint reuse (`--cache-ram 2048 --ctx-checkpoints 6 --checkpoint-min-step 256`), and P-core threading (`-t` / `-tb`).
- **Native `ngram-simple` (`n=10, m=12`) & Silent Micro-Planning (`2A+`)**: Pure `ngram-simple` with a strict `10`-token trigger (`n=10, m=12`, `>96%` VCL acceptance) accelerates multi-token VCL idioms without recurrent checkpoint rollback stalls, while silent internal `<think>` planning (`144` tok, with the animated ASCII companion icon active) automatically engages on `-v`, `--mode rule`, `-r` Review, `--audit`, `DEBUG`, and `TROUBLESHOOT` while keeping `-b` VCL snippets instant (`0` inline comments in `-b`; explanatory `#` comments in `-v`).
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

Register the user daemon so `llama-server` stays warm across terminal sessions (`launchd` on macOS; `systemd --user` with `LimitMEMLOCK=infinity` on Linux/Pi 5):

```bash
vclbot service install
vclbot kv warm-hot            # Pre-warm top 5 everyday Fastly domains (~580 MiB)
vclbot doctor
```

| Alias (`vclbot switch ...`) | GGUF Model | RAM Footprint | Best Fit |
| :--- | :--- | :---: | :--- |
| **`4b`** *(Default)* | `Qwen3.5-4B-Q4_K_M.gguf` | `~3.2-3.64 GiB` | Balanced Fastly VCL accuracy, architecture Q&A & troubleshooting across Mac, Linux & Pi 5. |
| **`4b-q8`** | `Qwen3.5-4B-Q8_0.gguf` | `~4.8-5.5 GiB` | Higher numeric/heredoc fidelity on `>=16 GB` Apple Silicon & Linux workstations. |
| **`9b`** *(Experimental)* | `Qwen3.5-9B-Q4_K_M.gguf` | `~7.5-8.5 GiB` | Higher-capacity option for `>=16 GB` Apple Silicon Macs. |
| **`3b` / `1.5b` / `0.8b`** | `Qwen2.5-Coder` / `Qwen3.5-0.8B` | `0.9-2.3 GiB` | Fast single-subroutine drafts on constrained laptops/VMs, guarded by static VCL linting. |
