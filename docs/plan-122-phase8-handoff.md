# Plan 122 Phase 8 handoff: precise::rsqrt

This is the public FP32 `precise::rsqrt(float)` change in the isolated metal2vk checkout, branch `qween/p124-precise-rsqrt`. It is a shim body plus the existing `m2v-test.py` cases. It does not change engine pins, publish the tree, or qualify a private model. Those stay with Plan 122.

## Patch

`include/metal_stdlib` replaces the body of `precise::rsqrt(float)`. Unqualified `rsqrt` and `fast::rsqrt` are the same lines as the base. There is no clspv patch and no Mesa patch. The Qween decoder file that contains `q6d_norm_rsqrt` is not edited here.

Two patch files. The patches apply to metal2vk `13fff0e` alone:

| Patch | sha256 |
| --- | --- |
| [precise-rsqrt-shim.patch](repro/precise-rsqrt/phase2/precise-rsqrt-shim.patch) | `92492e181a6673ba10d5f54e421aeea492a0b91ac0408a22479fd1bc6651aff2` |
| [precise-rsqrt-tests.patch](repro/precise-rsqrt/phase2/precise-rsqrt-tests.patch) | `32fb0075d0db950e4029819f343fc365ae87b3d97d367d6c76961cd900073463` |

The shim patch is only `include/metal_stdlib`. Its bytes are unchanged, so its sha256 stays `92492e18…`. The test patch is `m2v-test.py`, `cases/precise_rsqrt/lower.sh`, the scope and half fixtures, and `m2v_rsqrt_scoped_status_check.py`. It does not build or run PR 1682. `docs/repro/precise-rsqrt/phase1/linux/device-run.sh` and `docs/repro/precise-rsqrt/phase1/device-run-fail-stub.sh` stay in the tree as Phase 1 receipts. They are not in the test patch.

## Setup

This is the path to the one device command. It is not a second test.

On the compile host, from this checkout. The Plan 122 compiler tree is read-only.

```bash
B=$HOME/.local/share/qween-p122/compiler/clspv/build
export PATH=$B/third_party/SPIRV-Tools/tools:$PATH
export SPIRV_AS=$HOME/.local/share/qween-p124/spirv-tools-build/tools/spirv-as
export CACHE=$HOME/.local/share/qween-p124/cache
bash cases/precise_rsqrt/lower.sh OUTDIR
```

`lower.sh` writes `a_shim`, `b_direct`, `c_glsl`, `e_scope`, `f_half`, and the base-shim copies. It does not write `d_pr1682`.

This package does not rebuild clspv. Reproduction uses the compiler and the Khronos validation layer already pinned by Plan 122: clspv `f2b01dd6`, binary sha256 `446c1ba731ae9cfa949a25e51ca3bbc64805348d50b11319482981308714be70`, and the layer under `~/.local/share/qween-p122/runtime/validation`. I searched the uncommitted diff of that clspv tree against `f2b01dd6` for `rsqrt`, `InverseSqrt`, `fma`, `kFma`, and `use-native-builtins`. No hunk contains those names. `Compiler.cpp` adds a no-op `m2v-spec-constants` flag and turns off three OpenCL C++ feature macros. `ReplaceLLVMIntrinsicsPass.cpp` drops `llvm.trap`. The rsqrt and `fma` lowering used here is bound to that pin. Default clspv `fma` stays the integer software emulation unless `lower.sh` passes `--use-native-builtins=fma` for a `.nativefma` module.

On Grandpa, stage `~/.local/share/qween-p124/run-p1` with `m2v-test.py`, `m2v_rsqrt_corpus.py`, `m2v_rsqrt_scoped_status_check.py`, `cases/precise_rsqrt/`, the Irvine file at `docs/repro/precise-rsqrt/native-irvine/native.safe_msl30.out.u32le.bin`, `spv/` from `lower.sh`, and `./m2v-run` from `cc -O2 -I<Vulkan-Headers include> m2v-run.c -lvulkan`. Before the device command, `python3 m2v_rsqrt_corpus.py check cases/precise_rsqrt` must print `frozen corpus matches`, and `python3 m2v_rsqrt_scoped_status_check.py` must print `scoped status check: ok`.

## Recipe and domain

Positive normals take one Newton step from the device inverse-square-root seed. The residual uses default clspv `fma`, which is integer software emulation in this pin. Specials are chosen with integer bit tests, so the float operations never see them.

```cpp
// b = as_uint(x); positive normal means 0x00800000 <= b < 0x7F800000
v = x
inverse = rsqrt(v)
product = v * inverse
low = fma(-v, inverse, product)
residual = fma(low, inverse, fma(-product, inverse, 1))
refined = fma(0.5 * inverse, residual, inverse)
```

| Input | Result |
| --- | --- |
| Positive normal | `refined` |
| `±0` and subnormals | `±inf` with the input sign |
| `+inf` | `+0` |
| NaN, `-inf`, negative normal | `0x7FC00000` |

The tested domain is the frozen corpus below, on Grandpa's private Honeykrisp driver, compared with the Irvine M1 capture. It is not a proof for every binary32 value, not a vector `precise::rsqrt`, and not a denormal-preserving mode. The engine's `[1e-6, 65504²]` guard is not in this function.

**Do not compile this function with `--use-native-builtins=fma`.** Plan 122 must not compile it with `M2V_NATIVE_BUILTINS=fma`. In Plan 122's compiler that value becomes `--use-native-builtins=fma`. On Grandpa that module misses the Irvine bits on **1,814** corpus inputs (first `0x00a72f06`). `precise_rsqrt_scoped_math_unchanged` records that module as its own claim. The claim status is `unsupported`. The parent passes only when that status is exactly `unsupported`. A match against Irvine would fail the parent. The claim must not pass.

Plan 122's kernel inventory sets `native_builtins` to `fma` for one family: `step_gemv` (entry `q6_gemv`, sources `qwen3_asr_q6_layout.metal` and `qwen3_asr_engine_q6.metal`). Every other inventoried family leaves it unset. `precise::rsqrt` is called from the decoder family (`qwen3_asr_q6_decoder.metal`), which is not that set. Do not move the decoder family onto `M2V_NATIVE_BUILTINS=fma`, and do not compile this function into `step_gemv` under that flag.

## Corpus

Public bits only. Generator `m2v_rsqrt_corpus.py`, seed `0x124`, xorshift32 shifts 13, 17, 5. 8,391 inputs (8,366 positive normals and 25 additional specials). No audio, transcript, token, embedding, weight, or private capture value.

| File | sha256 |
| --- | --- |
| `cases/precise_rsqrt/inputs.u32le.bin` | `edbe35de041df17ba4d4a5c183b872c2710a023250ea2e352b6cd21676d40bdc` |
| Irvine `native.safe_msl30.out.u32le.bin` | `104d7c9bdd0881ee6e47d401d7defaa35e6d9d5b5506eab14b92fd2958547e4c` |

The digest `edbe35de…` is the 8,391 scored input words. The Irvine file and the device buffer are 8,448 words: those inputs plus 57 lanes of `0x3F800000`. The 8,448-word Irvine file hashes to `104d7c9b…`. Those two digests are different byte strings and are not interchangeable. `native.output_sha256` `c4c5d1b6…` is the first 8,391 words of the Irvine file whose full-file sha256 is `104d7c9b…`.

## Command

From `~/.local/share/qween-p124/run-p1` on Grandpa, after the setup above. Deadline: `flock -w 900` and `timeout 300`. The command creates `phase2/correctness` and truncates `validation.log` before `python3` starts, so the validation layer does not open that log in a missing directory. An empty log counts only together with loader evidence that `VK_LAYER_KHRONOS_validation` was inserted (`VK_LOADER_DEBUG=layer`, the line `Insert instance layer "VK_LAYER_KHRONOS_validation"`).

```bash
flock -w 900 /tmp/m1-gpu.lock bash -c 'mkdir -p phase2/correctness && : > phase2/correctness/validation.log && timeout 300 \
  env VK_DRIVER_FILES=/usr/lib/omarchy-mlx/vulkan/honeykrisp_icd.aarch64.json \
      VK_LAYER_PATH=$HOME/.local/share/qween-p122/runtime/validation/usr/share/vulkan/explicit_layer.d \
      LD_LIBRARY_PATH=$HOME/.local/share/qween-p122/runtime/validation/usr/lib \
      VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation \
      VK_KHRONOS_VALIDATION_LOG_FILENAME=$PWD/phase2/correctness/validation.log \
      VK_KHRONOS_VALIDATION_DEBUG_ACTION=VK_DBG_LAYER_ACTION_LOG_MSG \
      VK_LOADER_DEBUG=layer \
      M2V_RSQRT_NATIVE=$PWD/docs/repro/precise-rsqrt/native-irvine/native.safe_msl30.out.u32le.bin \
      M2V_STDERR_FILE=$PWD/phase2/correctness/runner-stderr.txt \
  python3 m2v-test.py phase2/correctness ./m2v-run spv \
    precise_rsqrt_fp32_boundaries \
    precise_rsqrt_fp32_old_fail_new_pass \
    precise_rsqrt_fp32_special_values \
    precise_rsqrt_fp32_rounding_boundaries \
    precise_rsqrt_scoped_math_unchanged'
```

On 2026-10-27 the validation-on run exited **0**. Old shim 1,346 finite mismatches. Corrected shim 0. Direct OpenCL and minimal InverseSqrt 1,346 each. The Khronos log was 0 bytes and `phase2/correctness/runner-stderr.txt` contains the loader insert line, so that empty log counts. That run used the gate-era `m2v-test.py` named below, and its wrapper created the directory before the process. The fresh result is `docs/repro/precise-rsqrt/phase2/fresh-review/context.txt`.

Receipts: `docs/repro/precise-rsqrt/phase2/correctness/`.

That validation-on exit 0 used `m2v-test.py` `004c8b927836dddf78f37a26583bd0bcb59a5642aff0bc7a5a3ca17ec853a298`, which still dispatched PR 1682 inside `precise_rsqrt_fp32_boundaries` (3,519 mismatches). `device-run.sh` on that gate was `2e44a7d2d4b0b332dfd2d9a0275005bd6b4ca66e7507ec9c65070e9c924d8cbf` and has not changed. The current `m2v-test.py` is `de7b3f61d7ff5f24d5a1903c7f6695f32735a7401e9c71a0b4f30228de1cc7e8`. It does not dispatch PR 1682. The source is kept at `docs/repro/precise-rsqrt/phase1/rsqrt_pr1682.metal`, and the 3,519-mismatch receipt stays under `docs/repro/precise-rsqrt/phase1/`.

Plan 123's timing mode is not in this pin. The numbers are `m2v-run` host-wall with `iters=1` (`per_dispatch_us` and `wall_us`). No timer was added. Validation was off. `lower.sh` builds the default modules through `tools/m2v-compile`, whose clspv line is `-x ir --cl-std=CLC++2021 --fp16 --inline-entry-points --spv-version=1.5 --long-vector` and does not pass `--use-native-builtins`. The direct OpenCL path uses that same clspv line after `clang --target=spir -x cl -cl-std=clc++2021 -Xclang -finclude-default-header -cl-ext=-__opencl_c_generic_address_space -O0 -Xclang -disable-O0-optnone -fno-strict-return -cl-kernel-arg-info -w -S -emit-llvm` and `opt -passes='cgscc(inline),function(sroa,early-cse,simplifycfg)' -inline-threshold=100000`. A `.nativefma` module adds `--use-native-builtins=fma` on the same IR. The primitive timings and the half-fixture timings were taken on different `m2v-test.py` hashes.

The primitive repetitions below used the gate-era file `004c8b927836dddf78f37a26583bd0bcb59a5642aff0bc7a5a3ca17ec853a298`. Each repetition exited 0.

| Rep | Corrected `per_dispatch_us` | Corrected `wall_us` | Old shim InverseSqrt `per_dispatch_us` | Old shim InverseSqrt `wall_us` |
| --- | --- | --- | --- | --- |
| 1 | 31.125 | 297.4 | 33.083 | 290.0 |
| 2 | 16.709 | 543.9 | 34.875 | 243.7 |
| 3 | 18.208 | 622.6 | 35.208 | 334.1 |

`iters=1`, one dispatch of the 8,448-word buffer. The corrected module is `spv/a_shim/rsqrt_precise.spv`. The old module is `spv/base/a_shim/rsqrt_precise.spv`. The host wall moves by hundreds of microseconds across repetitions. This is not a speed claim and not a full-model gate. Plan 122's own speed cells still have to be run by Plan 122.

The half-fixture repetitions used the later file `de7b3f61d7ff5f24d5a1903c7f6695f32735a7401e9c71a0b4f30228de1cc7e8`, not the primitive-timing hash. Same flags, validation off, lock inode still 61. Each exited 0. Boundaries no longer has a PR 1682 layer. The half fixture (125 scored lanes) was old 29 mismatches and corrected 0.

| Rep | Old half `per_dispatch_us` | Old half `wall_us` | Corrected half `per_dispatch_us` | Corrected half `wall_us` |
| --- | --- | --- | --- | --- |
| 1 | 35.166 | 513.7 | 30.792 | 535.5 |
| 2 | 35.791 | 518.4 | 40.083 | 316.7 |
| 3 | 34.958 | 554.8 | 35.125 | 357.7 |

Receipts: `docs/repro/precise-rsqrt/phase2/half-time/`. Same caveat: not a speed claim.

The three primitive repetitions used `m2v-test.py` `004c8b92…`, which still dispatched PR 1682. The half-fixture repetitions used `de7b3f61…`. The corrected SPIR-V hash is the same. No new timing run.

### Fresh run

On 2026-10-26 PT the command above exited 0 from `~/.local/share/qween-p124/run-p1` on Grandpa. `m2v-test.py` sha256 `de7b3f61d7ff5f24d5a1903c7f6695f32735a7401e9c71a0b4f30228de1cc7e8`. `docs/repro/precise-rsqrt/phase2/fresh-review/validation.log` is 0 bytes, and `docs/repro/precise-rsqrt/phase2/fresh-review/runner-stderr.txt` contains `Insert instance layer "VK_LAYER_KHRONOS_validation"`. The old shim has 1,346 finite mismatches and the corrected shim has 0. `precise_rsqrt_fp32_boundaries` does not dispatch PR 1682. Its layers are `spv/a_shim/rsqrt_precise.spv`, `spv/b_direct/rsqrt_direct.spv`, and `spv/c_glsl/rsqrt_inversesqrt.spv`. The run record is `docs/repro/precise-rsqrt/phase2/fresh-review/context.txt`. `/tmp/m1-gpu.lock` remained inode 61.

## License and attribution

metal2vk is MIT. Copyright (c) 2026 Joshua Warren. The notice is in [LICENSE](../LICENSE). The operation sequence was read from Plan 122's `q6d_norm_rsqrt` at Qween commit `de8caa21b82497dded56d5e2ea871176bf1fb0ba` (decoder file sha256 `64059f52dbd198739a339dad8aacdc5467582e15856536577f18ab8aabeee234`). No engine source file and no private tensor was copied into this tree.

## Identities

| Item | Identity |
| --- | --- |
| Grandpa | Apple M1 (G13G B1), kernel `7.2.12-2-1-ARCH`, `/tmp/m1-gpu.lock` inode 61 before and after |
| Private driver library | `/usr/lib/omarchy-mlx/vulkan/libvulkan_asahi.so`, sha256 `ac837b1c3aa0867258f17e7c3a33842e0989d8bcba9eff7e6fd6843028abc3b1` |
| `m2v-run` | sha256 `50e1c74e04a951ba4cf9cde46395f551cd9e99a298e8b5ad22d91399b8bdd4c5` |
| Gate `m2v-test.py` | sha256 `004c8b927836dddf78f37a26583bd0bcb59a5642aff0bc7a5a3ca17ec853a298`. This hash is the gate and the earlier `phase2/correctness` validation-on run. The fresh validation-on command used current `m2v-test.py` `de7b3f61d7ff5f24d5a1903c7f6695f32735a7401e9c71a0b4f30228de1cc7e8`, recorded in `docs/repro/precise-rsqrt/phase2/fresh-review/context.txt`. |
| Current `m2v-test.py` | sha256 `de7b3f61d7ff5f24d5a1903c7f6695f32735a7401e9c71a0b4f30228de1cc7e8`. Later than the gate. Half-fixture timings used this file. |
| `device-run.sh` | sha256 `2e44a7d2d4b0b332dfd2d9a0275005bd6b4ca66e7507ec9c65070e9c924d8cbf`. Unchanged since the gate. The failure stub drove this file to exit 1. |
| Corrected SPIR-V | `e9903324c45ef98bc3295aea23d96d08a3e169db8224a3014959f8dda136c45e` |
| Old shim SPIR-V | `272624f568ed8f01e95c6e2a5d09d57df4998850d4a356e173df47534b6dec6f` |
| Native-FMA precise SPIR-V | `83ad681bc494fbf79482435ba00422adca5ad5f285b7aa7323e410529a604ed7` |
| Irvine native control | Apple M1, macOS 27.0.1 build 26A434, Metal 3.0 safe math. Separate from the Linux run. sha256 `104d7c9bdd0881ee6e47d401d7defaa35e6d9d5b5506eab14b92fd2958547e4c` |

The SPIR-V bytes match the Phase 1 modules. This run did not rebuild them. Compiler pins remain the ones in [precise-rsqrt.md](precise-rsqrt.md).

## What Plan 122 runs itself

- Rebuild every engine shader that calls `precise::rsqrt(float)` with `M2V_NATIVE_BUILTINS` unset. Do not set it to `fma`.
- Rerun the engine normalization path and the frozen private-model numerical gates. This corpus does not do that.
- Decide whether `Q6D_REFINE_RSQRT` in the decoder stays, goes, or becomes unnecessary once the shim body is on the engine pin. This handoff does not change that source.
- Publication, pin adoption, installed release, and the engine speed and memory gates.

## Limitations

- The corpus is finite. Agreement with Irvine is for those inputs on this Grandpa driver and that Irvine OS build.
- Native FMA on this function is unsupported, as measured (1,814 mismatches).
- Vector `precise::rsqrt`, denormal-preserving rsqrt, and other chips or drivers are outside the claim.
- The three primitive repetitions are not a model speed result.
