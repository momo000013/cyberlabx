---
title: "Local AI: how much graphics memory do you need?"
summary: "Why graphics memory decides which AI models run on your own machine, what fits in 16, 32, 96 and 192 GB, the new Moore Threads cards, and how to keep a local AI server private."
tldr: "A model runs fast only if it fits in the memory of the graphics card, with room left for the context. Compressed to about 4 bits, a 70B model takes about 43 GB. Keep the local AI server on 127.0.0.1 unless you put a login in front of it."
verified: 2027-01-01
sources:
  - {title: "llama.cpp · Quantize: model sizes and bits per weight", url: "https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/README.md"}
  - {title: "llama.cpp · Build: supported graphics backends, MUSA included", url: "https://github.com/ggml-org/llama.cpp/blob/master/docs/build.md"}
  - {title: "Ollama · Context length", url: "https://docs.ollama.com/context-length"}
  - {title: "Ollama · FAQ: loaded models, network address", url: "https://docs.ollama.com/faq"}
  - {title: "Ollama · Hardware support", url: "https://docs.ollama.com/gpu"}
  - {title: "NVIDIA · GeForce RTX 5090", url: "https://www.nvidia.com/en-us/geforce/graphics-cards/50-series/rtx-5090/"}
  - {title: "NVIDIA · RTX PRO 6000 Blackwell", url: "https://www.nvidia.com/en-us/products/workstations/professional-desktop-gpus/rtx-pro-6000/"}
  - {title: "SoyaCincau · Moore Threads MTT S180 and MTT X500 (press)", url: "https://soyacincau.com/2026/12/30/moore-threads-mtt-s180-96gb-mtt-x500-192gb-gpu/"}
  - {title: "Tech Times · MTT X500: what is not published (press)", url: "https://www.techtimes.com/articles/333145/20261229/chinese-gpu-maker-moore-threads-debuts-192gb-mtt-x500-card-no-bandwidth-price-figures.htm"}
---

![What fills the memory of a graphics card](../img/gpu-memory.svg)

## How it works

Three things share the memory of the card:

- **The model itself.** Its size depends on the number of parameters (8B = 8 billion) and on the bits used for each one.
- **The context.** The longer the conversation or the document, the more memory it takes.
- **Everything else.** The screen, the browser and other programs also use some.

When the model does not fit, part of it moves to the computer's main memory. It still runs, but much more slowly.

## Size of the model

**Quantization** compresses a model by using fewer bits per parameter. Q4_K_M, at a little under 5 bits, is a common choice: much smaller, with a limited loss of quality. The figures below come from the llama.cpp documentation.

| Model | Original (32-bit) | Compressed (Q4_K_M) |
|---|---|---|
| 8B | 32.1 GB | 4.9 GB |
| 70B | 280.9 GB | 43.1 GB |
| 405B | 1,625.1 GB | 249.1 GB |

## What fits on one card

This table compares the sizes above with the memory of each card. Always keep some memory free for the context.

| Memory | Example | 8B | 70B | 405B |
|---|---|---|---|---|
| 16 GB | GeForce RTX 5080 | Yes | No | No |
| 32 GB | GeForce RTX 5090 | Yes | No | No |
| 96 GB | RTX PRO 6000 Blackwell, MTT S180 (announced) | Yes | Yes | No |
| 192 GB | MTT X500 (announced) | Yes | Yes | No |

## New cards: Moore Threads MTT S180 and X500

The Chinese maker Moore Threads showed two cards in Beijing on 29 December 2026: the **MTT S180** with 96 GB, for desktops, and the **MTT X500** with 192 GB, for workstations. The S180 has three times the memory of an RTX 5090.

- **Claims, not tests.** The maker announces 920 TFLOPS for AI, and prompts processed up to 7 times faster than on a 16 GB card. That test used a DeepSeek model too big for the 16 GB card, so the gap comes largely from memory. We found no independent test.
- **Speed of the memory.** The S180 is given at 920 GB/s, against 1,792 GB/s for the RTX PRO 6000. Capacity decides what fits; bandwidth weighs heavily on how fast the answer is written.
- **Not for sale yet.** No price and no release date.
- **Software.** These cards use MUSA, not CUDA. llama.cpp has a MUSA version; the Ollama hardware page does not list Moore Threads. Check that your tools support the card before any purchase.

## Commands

:::cards
## NVIDIA card
nvidia-smi — memory used and free, driver version
nvidia-smi -L — list the cards
## Ollama
ollama ps — loaded models; PROCESSOR shows graphics card or CPU
ollama list — models on the disk
ollama stop MODEL — free the memory
:::

## Keep it private

Running a model on your own machine keeps your questions off the cloud only if the server itself stays closed.

- Ollama listens on `127.0.0.1`, port 11434, by default: only your machine can reach it. Setting `OLLAMA_HOST` to `0.0.0.0` opens it to the network.
- To share it with a team, put a reverse proxy with a login and TLS in front, and limit access in the firewall. Never publish port 11434 on the internet.
- Check that the model you pick runs locally: Ollama also offers **cloud models**, which do not run on your machine.
- Download models from their official publisher, and keep the AI server and the graphics driver up to date.

```bash run
ss -ltnp | grep 11434        # Linux: 127.0.0.1 = local only, 0.0.0.0 or * = open to the network
```

```powershell run
Get-NetTCPConnection -LocalPort 11434 -State Listen | Select-Object LocalAddress, OwningProcess
```

## Pitfalls

- **Buying for the model only.** Ollama recommends at least 64,000 tokens of context for agents, web search and coding tools. That needs more memory than the model alone.
- **Adding main memory to go faster.** It lets a bigger model start, not run at the speed of the graphics card.
- **Comparing TFLOPS between makers.** The number format used is often different. Compare the same model, at the same compression, in an independent test.

## Related

- [Proxmox VE](proxmox-ve.html) and [virtualization platforms](virtualization-platforms.html), to host the AI server in a virtual machine
- [TLS certificates](tls-certificates.html), for the reverse proxy
