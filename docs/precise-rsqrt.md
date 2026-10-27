# Precise rsqrt: public FP32 corpus, native capture and lowering observations

Status: Phase 1 of Qween Plan 124. Phase 0 recorded a frozen public corpus, the native-Metal control captured on Irvine M1, a secondary M2 Ultra capture, retained
lowering artifacts and one Linux execution, then froze the verdict rules, validated the oracle and ruled on ownership:
see [Phase 0 ruling](#phase-0-ruling-frozen-before-any-candidate). Phase 1 replaced the body of `precise::rsqrt(float)`
in `include/metal_stdlib` with the Plan 122 Newton recipe and added four regressions: see
[Phase 1: corrected precise::rsqrt](#phase-1-corrected-precisersqrt). No clspv or Mesa change is part of this work.

Grandpa ran the fixed cases again on 2026-10-27. Gate receipts are in `docs/repro/precise-rsqrt/phase1/linux-gate/`. The one reproduction command and the three timing repetitions are in `docs/repro/precise-rsqrt/phase2/` and in the [Plan 122 Phase 8 handoff](plan-122-phase8-handoff.md).

## Reviewed base and toolchain

| Item | Identity |
| --- | --- |
| metal2vk base | `97517a57527a2d6157adbd4756e10b2e3aa2ad95` (`joshuaswarren/metal2vk` main, 2026-10-22T19:39:21Z, still the remote head on 2026-10-26). Branch `qween/p124-precise-rsqrt`. |
| License and rules | MIT. `CONTRIBUTING.md`: shim changes go in `include/`, "a valid module is not a correct module" (say what you checked against), GPU runs are short. `AGENTS.md`: agents review and merge. Open PRs and issues mentioning rsqrt: none. Merged PR 91 (bfloat overloads) does not touch FP32 `precise::rsqrt`. |
| clspv pin | `f2b01dd6dce7058585eb4bcdb5326997cfeebfd4` plus Qween's local patches (Qween `dependencies.lock.json`, read only). The build used is Plan 122's `~/.local/share/qween-p122/compiler/clspv/build`, read only. |
| `clspv` | sha256 `446c1ba731ae9cfa949a25e51ca3bbc64805348d50b11319482981308714be70`. Matches the lock file. |
| `clang-24` (LLVM 24.0.0git, `c4d9267a`) | `861c0777b6e50eb187a2bc814a20a20fe0547ea702602dbb2b5901f29088cba7`. Matches the lock file. |
| `opt` | `911b85473d3334bbf92ceb50d70abfce7d3649a2464139cfcc1bd0729d5b7e71`. Matches. |
| `spirv-val` | `065077d54eec4e1f593a5971e36920b8536cd7adea38a0ee14b6f296f4b79ff7` (SPIRV-Tools `fb7471844504`). Matches. |
| `spirv-dis` | `f6f24f1037ab38f01d3026ef886dc2a67ea599687f05218b793706621c4a9cd5`. Matches. |
| `spirv-as` | The pinned tree has no built assembler and Plan 122's build tree was not modified. `spirv-as` was built from the same SPIRV-Tools source (`fb7471844504`, headers `b824a462`) into `~/.local/share/qween-p124/spirv-tools-build`. sha256 `b13e99cba96c6c8ee599f6c8f00b9e2a4a2367d8d6b20245e57d94d32f6a9403`. |
| Compile host | Apple M2 Ultra, macOS 26.7.1 (25G241), Xcode 27.1 (27A9275), Apple Swift 6.4. |
| Linux host | M1-Grandpa, Apple M1 (G13G B1), kernel `7.2.12-2-1-ARCH`, `m2v-run` built with `cc` GCC 16.1.1 (sha256 `50e1c74e04a951ba4cf9cde46395f551cd9e99a298e8b5ad22d91399b8bdd4c5`) from the unmodified pinned `m2v-run.c`. |
| Linux ICDs | System `/usr/lib/libvulkan_asahi.so` (sha256 `f3e1288b…`), Honeykrisp Mesa 26.2.5-arch1.1, Vulkan 1.4.354. Private `/usr/lib/omarchy-mlx/vulkan/libvulkan_asahi.so` (sha256 `ac837b1c…`), Mesa 26.3.0-devel (git `e7631595df`), Vulkan 1.4.362, selected with `VK_DRIVER_FILES`. |
| Native control host | **Irvine M1** (`irvine-m1`, Macmini9,1, Apple M1, 16 GB), macOS 27.0.1 build 26A434. This is the Plan 124 native control. Harness built with Xcode 26.2 (17C52), Apple Swift 6.2.3, against `MacOSX26.2.sdk` (see the retained build failure below); the kernel itself is compiled at run time by the OS Metal compiler. `xcrun metal` there is `32023.850` and is not used. |
| Secondary native host | Apple M2 Ultra, macOS 26.7.1 (25G241). A different chip and OS from the control. |
| Native Metal source language | The frozen engine options, set explicitly: `languageVersion = 3.0`, `mathMode = .safe`, `mathFloatingPointFunctions` left at its default (`.fast`, raw 0). The kernel is compiled at run time by the system Metal compiler (the `metal` driver in the installed toolchain is `32023.921` and is not used). |

## clspv PR 1682

[google/clspv#1682](https://github.com/google/clspv/pull/1682), merge `2d40486db61ed9bedaf86d9f5143f94f8074b6e3` (2026-10-21T06:43:48Z), is 14 commits ahead of the
pin; the pinned `lib/ReplaceOpenCLBuiltinPass.cpp` has no `kSqrt` or `kRsqrt` case. It is **not applied**. Its
algorithm, read from the diff: when neither `--use-native-builtins` for the builtin nor native math is requested,

- `rsqrt(x)` for FP32, and for FP16 after promotion to FP32, becomes `1.0 / sqrt(x)`: a `fdiv 1.0, @sqrt(x)` of two separately rounded operations. FP16 results are truncated afterwards.
- FP16 `sqrt` is promoted to FP32 `sqrt` and truncated.
- Scalar and vector forms are covered by lit tests `test/MathBuiltins/sqrt/*.ll`. The pass applies to every non-native `rsqrt`, not only `precise::`.

The PR text says the motivation is hardware FP16 `Sqrt` exceeding the OpenCL ULP limit on subnormals and hardware
`InverseSqrt` flushing FP32 subnormal inputs to `+inf`. Those are the PR's claims; this change does not verify them.

The pinned clspv also has, in `lib/FixupBuiltinsPass.cpp`, a guard around a *declared* (not lowered-in-IR) `sqrt` or
`rsqrt` call: a non-constant operand becomes `select(x >= 0, result, NaN)`, and a constant operand is folded on the host
as `1.0 / sqrt(double)` before conversion. The guard appears in the emitted SPIR-V below. The constant-fold path is why
the fixtures never give `rsqrt` a literal operand.

## Frozen corpus

Generator and host digest support: `m2v_rsqrt_corpus.py` (standard library only). Frozen files:
`cases/precise_rsqrt/inputs.u32le.bin`, `manifest.json`, `corpus.sha256`. Inputs are raw binary32 bit patterns,
little-endian uint32. They come from bit patterns and exact rational arithmetic only: no audio, transcript, token,
embedding, weight, or private capture value.

| Quantity | Value |
| --- | --- |
| Seed | `0x124`. xorshift32, shifts 13, 17, 5, unsigned 32-bit state. One stream seeded once; 16 draws per exponent, exponents ascending 1..254; mantissa = `state & 0x7FFFFF`. The task did not say whether the stream restarts per exponent; one continuing stream is the recorded reading. |
| Fixed and random inputs generated | 6,350 (254 exponents, 9 fixed plus 16 random mantissas) |
| Midpoint rows | 504 (output exponents -63..62 times mantissas `0, 0x200000, 0x400000, 0x600000`); each midpoint inverted exactly, nearest-even input plus two neighbors each side = 2,520 inputs |
| Primary before dedup / after dedup | 8,870 / **8,366** |
| Specials listed / added beyond primary | 30 / 25 (five are already primary values: min normal and neighbors, max finite and neighbor) |
| **Pre-cap count** | **8,391** |
| Cap / binds | 16,384 / **no** |
| **Final corpus** | **8,391 inputs** |
| Truncation rule (not exercised) | A binding cap would keep the first 16,384 entries of the canonical order: primary ascending by bit pattern, then specials in manifest order. |
| Device buffer | Frozen inputs padded with `0x3F800000` to a multiple of 64 words (8,448). Padded lanes are never scored. |
| `inputs.u32le.bin` sha256 (the digest) | `edbe35de041df17ba4d4a5c183b872c2710a023250ea2e352b6cd21676d40bdc` |
| `manifest.json` sha256 | `c967968833bdaaa5f27c6f701e69aaa82bb0507e8bd1e3856eaf900ed5e756a2` |
| `m2v_rsqrt_corpus.py` sha256 | `c3c3d399ed593c836abde7b0e8e35b3467b741e86daa61540fc29c2f791d8f07` |

The digest `edbe35de…` is the 8,391 scored input words. The Irvine file and the device buffer are 8,448 words: those inputs plus 57 lanes of `0x3F800000`. The 8,448-word Irvine file hashes to `104d7c9b…`. Those two digests are different byte strings and are not interchangeable.

Freeze record. The corpus files were first written at 2026-10-27T00:47:24Z. They were rewritten at 00:49:54Z, before
any native or device run, after adding the `padded` command to the generator (this changes only the generator hash
inside the manifest). The inputs digest is unchanged between the two. The 00:49:54Z files are the frozen ones. No
candidate scored anything before that.

Specials in the manifest: signed zeros, positive and negative infinity, quiet and signaling NaNs of both signs
(canonical, payload, minimum and maximum signaling payload, all ones), negative finite values (`-1`, `-4`, negative
minimum normal, negative maximum finite), negative and positive minimum and maximum subnormals, positive minimum normal
and its two neighbors, maximum finite and its neighbor. The manifest says `predicates_declared: none` and stays
byte-frozen; the predicates are frozen in `m2v-test.py` (`rsqrt_special_rule`) and in the ruling below.

`python3 m2v_rsqrt_corpus.py check cases/precise_rsqrt` regenerates everything and compares bytes. The case refuses to
run on a mismatch.

### Host oracle (characterization only)

`exact_rsqrt_bits` returns the nearest-even binary32 result of `1/sqrt(x)` for positive normal `x`. A double estimate
only seeds the search; the decision compares `x * mid^2` with 1 in exact rationals against the two adjacent midpoints.
Self-check at authoring time: 3,000 random positive normals agree with an 80-digit decimal computation, and all 504
midpoint rows have inputs on both sides of the midpoint. Row 2 validated it independently (below). It judges
mathematical error only and is reported as "distance from exact nearest-even"; the compatibility judge is the frozen
Irvine bits.

## Commands (row 1, before the verdict code existed; exit codes all 0)

Compile host, from the checkout. `B` is Plan 122's build; `P=$HOME/.local/share/qween-p124`.

```sh
python3 m2v_rsqrt_corpus.py write cases/precise_rsqrt     # freeze
python3 m2v_rsqrt_corpus.py check cases/precise_rsqrt     # "frozen corpus matches"
B=$HOME/.local/share/qween-p122/compiler/clspv/build
export PATH=$B/third_party/SPIRV-Tools/tools:$PATH SPIRV_AS=$P/spirv-tools-build/tools/spirv-as CACHE=$P/cache
bash cases/precise_rsqrt/lower.sh docs/repro/precise-rsqrt/lowering    # three SPIR-V modules, IR, disassembly, reflection
python3 m2v_rsqrt_corpus.py padded cases/precise_rsqrt $P/work/native/in.padded.u32le.bin
NATIVE_BENCH_BIN=$P/work/native/native-bench bash bench/native-metal/run.sh --rsqrt \
  cases/precise_rsqrt/rsqrt_precise.metal $P/work/native/in.padded.u32le.bin docs/repro/precise-rsqrt/native/native
```

Irvine M1 (only `inputs.u32le.bin`, `corpus.sha256`, the padded input, `rsqrt_precise.metal`, `native-bench.swift` and `run.sh`
were copied to `~/.local/share/qween-p124/`; digests were re-verified there; nothing else on Irvine was touched):

```sh
# docs/repro/precise-rsqrt/native-irvine/irvine-run.py: opens the existing /tmp/qween-gpu.lock inode, fcntl.lockf(LOCK_EX)
# (the lock was free: acquired after 0.0 s), then runs, exit code 0:
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer SDKROOT=<Xcode>/Platforms/MacOSX.platform/Developer/SDKs/MacOSX26.2.sdk \
  NATIVE_BENCH_BIN=~/.local/share/qween-p124/out/native-bench bash bench/native-metal/run.sh --rsqrt \
  cases/precise_rsqrt/rsqrt_precise.metal out/in.padded.u32le.bin out/native
```

Retained failure: the first attempt (2026-10-27T00:57:07Z, no `SDKROOT`, wrapper exit 1) failed to build the harness because
Xcode 26.2's Swift 6.2.3 cannot read the macOS 27 SDK that `xcrun` selects; no kernel ran. Pointing `SDKROOT` at the
26.2 SDK fixed it. The harness build does not affect the runtime-compiled Metal kernel. Two more runs reproduced the
same bits.

Grandpa (copy `m2v-run.c`, `m2v-test.py`, `m2v_rsqrt_corpus.py`, the three frozen files, the `lowering` directory as
`spv`, and the native output bits; build the runner with `cc -O2 -I<Vulkan-Headers include> m2v-run.c -lvulkan`):

```sh
flock -w 900 /tmp/m1-gpu.lock bash docs/repro/precise-rsqrt/linux/device-run.sh   # lock acquired immediately; script took about 1 s
# per variant inside the script:
M2V_RSQRT_NATIVE=native/native.safe_msl30.out.u32le.bin python3 m2v-test.py out/VARIANT ./m2v-run spv precise_rsqrt_fp32_boundaries
```

`VARIANT` is `system` (default ICD), `private` (`VK_DRIVER_FILES=/usr/lib/omarchy-mlx/vulkan/honeykrisp_icd.aarch64.json`)
and `validation_private` (the private ICD plus the Khronos validation layer from Plan 122's
`runtime/validation`, log to a file). A fourth run, `validation_loader`, repeated the validation run with
`VK_LOADER_DEBUG=layer` and confirmed the layer was loaded and inserted. The validation log files are empty in both,
which is the observation "no validation message was logged". The lock was held only for the device-run script, then
released. The lock inode and host services were not touched.

`m2v-test.py OUTDIR RUNNER SPVDIR precise_rsqrt_fp32_boundaries` is the registered case. SPVDIR is the `lower.sh`
output. It records, per layer: the SPIR-V sha256, the defining op of the `InverseSqrt` operand (a runtime-loaded
bitcast, so a constant-folded rsqrt is rejected), the output bits, whether the input buffer was unchanged, how many
lanes were left unwritten, distance from the exact nearest-even result, and bit differences against native and between
layers. Row 2 added the frozen compatibility verdict per layer; the case status is the `shim_precise` layer's verdict.
The rules are in the ruling below.

`python3 tools/tests/run.py` (existing compile checks) and `bench/native-metal/test_compare.py` still pass after these
edits.

## Native-Metal control (Irvine M1) and secondary capture (M2 Ultra)

One scalar `precise::rsqrt(float)` per lane over raw bits (`cases/precise_rsqrt/rsqrt_precise.metal`, the same file the
translator reads), driven by the `--rsqrt` mode of `bench/native-metal/native-bench.swift`. The bench's own rows are
unchanged. Input is a file loaded into a `MTLBuffer`; output is read from the buffer and written byte for byte.

| Check | **Irvine M1 (control)** `native-irvine/` | M2 Ultra (secondary) `native/` |
| --- | --- | --- |
| Device / OS | Apple M1, macOS 27.0.1 (26A434), load about 3.0 | Apple M2 Ultra, macOS 26.7.1 (25G241), load 8.6 to 18.8. **Different chip and OS from the control.** |
| Frozen options (`safe_msl30`) | `languageVersion` 3.0 (raw 196608), `mathMode` safe (raw 0), `mathFloatingPointFunctions` raw 0 | same |
| Bench-default (`bench_default`, `nil` options) | language 4.0 (raw 262144), `mathMode` fast (raw 2). **The bench's existing rows use `nil` options, so they are not safe math.** | same |
| Custody | 8,448 words in and out, input buffer byte-identical after dispatch, 0 unwritten lanes | same |
| Full 8,448-word output sha256 | `104d7c9bdd0881ee6e47d401d7defaa35e6d9d5b5506eab14b92fd2958547e4c` for both option sets | identical, both option sets |
| First 8,391 words sha256 | `c4c5d1b6e145badc9cfa4c63b06797dd5e63dc924cf5e1893a985741a7d0f897` | identical |
| Repeat | 3 runs, one digest | 4 runs, one digest |
| Distance from exact nearest-even, 8,366 primary | 0 for all 8,366 | 0 for all 8,366 |
| Command and log | `native-irvine/capture.log`, `capture.out`, `irvine-run.py` | `native/capture.log` |

Bit comparison, all 8,391 lanes, primary (8,366) and specials (25 beyond primary; the five primary-valued specials are in the primary count):

| Pair | Exact match | +1 ULP | Other |
| --- | --- | --- | --- |
| Irvine M1 vs M2 Ultra | 8,391 of 8,391 | 0 | 0 |
| Grandpa Linux (any of the three layers, either ICD) vs Irvine M1: primary | 7,020 | 1,346 (Linux above Irvine) | 0 |
| Grandpa Linux vs Irvine M1: specials | 25 of 25 | 0 | 0 |

Example public inputs: every Irvine-versus-M2-Ultra lane is equal, so no differing input exists in that class. For the
Linux-versus-Irvine +1 class: `0x3fa72f03` (Irvine and M2 Ultra `0x3f600001`, equal to the exact result; Linux `0x3f600002`);
first by corpus order `0x00a72f03` (Irvine `0x5ee00001`, Linux `0x5ee00002`).

The `linux/*/results.json` files were produced before the Irvine capture and name the M2 Ultra file as `native`. Its bits equal Irvine's byte for byte, so every `vs_native` count in them is also the count versus the Irvine control; rerun with `M2V_RSQRT_NATIVE` pointing at `native-irvine/native.safe_msl30.out.u32le.bin` to relabel them.

Observed native special-value outputs (raw bits, no predicate attached, identical on both Macs): `+0 -> 7f800000`, `-0 -> ff800000`,
`+inf -> 00000000`, `-inf -> 7fc00000`, every NaN input and every negative finite input `-> 7fc00000`, negative
subnormals `-> ff800000`, positive subnormals `-> 7f800000`.

## Retained lowering artifacts (`docs/repro/precise-rsqrt/lowering`)

| Layer | Source | Retained |
| --- | --- | --- |
| `a_shim` (scalar `precise::rsqrt`) | `rsqrt_precise.metal` through `tools/m2v-compile` | `rsqrt_precise.translated.cl`, `.ll` (the module handed to clspv), `.spv`, `.dis`, `.json` |
| `b_direct` (direct OpenCL `rsqrt`) | `rsqrt_direct.cl`, same clang, opt and clspv commands, no shim | `rsqrt_direct.clang.ll`, `.ll`, `clspv.log`, `.spv`, `.dis`, `.json` |
| `c_glsl` (minimal SPIR-V) | `rsqrt_inversesqrt.spvasm`, `spirv-as --target-env vulkan1.2` | `.spv` (SPIR-V 1.5), `.dis`, `.json` |

Observed facts:

- Shim: `precise::rsqrt(float)` is `::rsqrt(x)` (`include/metal_stdlib`). In the IR it is one call `@_Z5rsqrtf(float)` with no fast-math flags; the function attributes carry `no-trapping-math`. The clang flags contain no `-cl-fast-relaxed-math`, `-cl-mad-enable` or `-ffast-math`. The shim's `precise` namespace has only scalar `float` overloads.
- `a_shim` and `b_direct` SPIR-V disassemblies differ only in the entry-point name.
- Emitted operation, both: `%35 = OpBitcast %float %33` of a storage-buffer load, `OpFOrdGreaterThanEqual %35 0.0`, `OpExtInst %float GLSL.std.450 InverseSqrt %35`, `OpSelect` of that result against the constant `0x7FC00000`. The guard is the pinned `FixupBuiltinsPass` behavior above. No `Sqrt`, no `OpFDiv`, no Newton step, no libclc `rsqrt` body.
- `c_glsl` is the same chain without the guard: load, bitcast, `InverseSqrt`, bitcast, store.
- Float controls: none of the three modules has a float-control capability, extension or execution mode (`Shader` only). The device defaults then apply.
- Vector: `precise::rsqrt(float4)` does not compile against the pinned shim (`cannot initialize a parameter of type 'float' with ... float4`). Unqualified `rsqrt(float4)` compiles to a vector `InverseSqrt` with the same `>= 0` select. Compile-only; not executed.
- Device float properties (`vulkaninfo`, both ICDs identical): `shaderSignedZeroInfNanPreserveFloat32` true; `shaderDenormPreserveFloat32` false; `shaderDenormFlushToZeroFloat32` true; `shaderRoundingModeRTEFloat32` true, RTZ false; independence ALL; `VK_KHR_shader_float_controls2` and `shaderFloatControls2` advertised; `shaderFloat64` false; `shaderFloat16` true. The runner enables the features the device offers and does not enable float controls 2. Full output: `linux/system/vulkaninfo.txt`, `linux/private/vulkaninfo.txt`.

## Linux execution (M1, executed: yes)

Corpus 8,391 inputs, grid 132 by 64, one dispatch per layer. System and private ICDs, with and without validation,
produce one digest set. Output files per layer: `docs/repro/precise-rsqrt/linux/<variant>/rsqrt_<layer>.out.u32le.bin`
(8,448 words, sha256 `2079a25e2a1e60284ae8f5f6a4b38da024562c5f4fa5ad4298978fdaf2d001df`; first 8,391 words
`493193376389f737633a64edc6f39fed5ee50dfa5e55110f8926c5efcebfc66d`).

| Quantity | `shim_precise` | `direct_opencl` | `glsl_inversesqrt` |
| --- | --- | --- | --- |
| Input buffer unchanged, unwritten lanes | yes, 0 | yes, 0 | yes, 0 |
| Distance from exact nearest-even (8,366 primary): 0 / +1 | 7,020 / 1,346 | 7,020 / 1,346 | 7,020 / 1,346 |
| Differ from native, primary / specials | 1,346 / 0 | 1,346 / 0 | 1,346 / 0 |
| Differ from each other (all pairs), primary / specials | 0 / 0 | 0 / 0 | 0 / 0 |

Every difference from native is the Linux result one binary32 step above the exact value; none is below. Differences
occur in all 254 exponent fields (3% to 34% of the corpus inputs per exponent) and in 252 of the 504 midpoint rows.
Validation: zero messages logged.

## First observed differing layer

Observation, not an ownership ruling. The native output differs from the output of the outermost translated path, and
that difference does not change as layers are removed: removing the shim (`b_direct`) and then removing clspv
(`c_glsl`) changes zero output bits on 8,391 inputs. The minimal module whose only operation is
`GLSL.std.450 InverseSqrt` already differs from native on 1,346 of 8,366 primary inputs. The first differing layer is
therefore the executed `InverseSqrt` instruction on the Vulkan device. The native control is the same chip family and
the frozen OS (Irvine M1, macOS 27.0.1); the Honeykrisp compiler behind the instruction is unexamined, and Irvine and
Grandpa are two physical M1 machines on different operating systems.

Concrete public input: `0x3fa72f03`. Native `0x3f600001` (equals the exact nearest-even result), all three Linux layers
`0x3f600002`. A second: `0x3fe38e38`, native and exact `0x3f400000`, Linux `0x3f400001`. The first by corpus order is
`0x00a72f03` (native `0x5ee00001`, Linux `0x5ee00002`).

Test path: `python3 m2v-test.py OUT ./m2v-run SPVDIR precise_rsqrt_fp32_boundaries` with SPVDIR from `lower.sh`, as
above. The smallest reproduction is `cases/precise_rsqrt/rsqrt_inversesqrt.spvasm`, which needs no compiler.

## Phase 0 ruling (frozen before any candidate)

Row 2, 2026-10-27. No candidate implementation existed or ran when these rules were written. Corpus digest unchanged
(`edbe35de…0bdc`); the generator reading (one continuing xorshift32 stream, seed `0x124`) is accepted as frozen.

### Specifications bound

These are the documents themselves, fetched 2026-10-27, not guide summaries.

| Document | Identity | Rule used here |
| --- | --- | --- |
| Metal Shading Language Specification | Version 4.1, dated 2026-06-04, PDF sha256 `41538b30d2f1140a5b2a0c84ce0a9f7b67bf0c707e224cfea0bfe5a44aa26cf5`. Apple publishes only the current edition; it covers language version 3.0 as used by the capture. | §6.5: `metal::precise` selects the precise variant. **Table 8.1 (fast math off): single-precision `rsqrt` correctly rounded.** Table 8.2 (fast math): `rsqrt` ≤ 2 ulp. §8.1: INF and NaN supported with fast math off; signaling NaNs not supported; denormal inputs and outputs may be flushed to zero. §8.5: the sign of a flushed zero is undefined. There is no rsqrt special-value table. |
| GLSL.std.450 | 1.00 Revision 17 | `InverseSqrt`: NaN if x < 0; `inversesqrt(Inf) = +0`; `inversesqrt(±0) = ±Inf`. Revision 13 note: these special values are observable only when SPV_KHR_float_controls2 is used. |
| Vulkan, "Precision and Operation of SPIR-V Instructions" | docs.vulkan.org `spec/latest` | `inversesqrt` **2 ULP**. `OpFAdd`, `OpFSub`, `OpFMul` and `OpFmaKHR` correctly rounded; `OpFDiv` 2.5 ULP; GLSL `fma` is inherited from `OpFMul` followed by `OpFAdd`, so fusion is not guaranteed; `sqrt` is inherited from `1.0 / inversesqrt`. Without `SignedZeroInfNanPreserve` or `FPFastMathDefault`, NSZ, NotInf and NotNaN are assumed for every operation not on the exempt list. `InverseSqrt` is not on that list, so its ±0, ±Inf and NaN results are poison. Comparisons and `OpSelect` are exempt. Signaling NaN may be quieted. Denormals may be flushed by default. |
| SPV_KHR_float_controls2 | Revision 10, 2024-04-03 | `FPFastMathDefault` and `FPFastMathMode` on `OpExtInst` set the environment; it deprecates `SignedZeroInfNanPreserve`. None of the three modules uses either. |
| Vulkan float-controls properties | Captured `vulkaninfo`, both ICDs | `shaderSignedZeroInfNanPreserveFloat32` is true, so the device *supports* that mode. No module declares it. Denormal preservation for float32 is unsupported. No FMA extension is advertised. |
| OpenCL C 3.0 (context) | Khronos 3.0-unified | Full-profile `rsqrt` ≤ 2 ulp. |

### Oracle validated

I checked `exact_rsqrt_bits` with a separate integer-only method that shares no code and uses no floating point. Write
x = M·4^h with M an integer, so that q = 2^s/√M, scaled to lie in [2^23, 2^24). Then `isqrt(4^s // M)` gives ⌊q⌋, and
`isqrt(4^(s+1) // M)` gives ⌊2q⌋, whose parity decides the rounding. An exact tie is impossible: a power of two equal to
M·(odd)² forces the odd factor to be 1. Results:

- All 8,366 primary inputs agree with the oracle and with Irvine.
- All 504 midpoint-row centre inputs were recomputed from exact midpoints and agree with the manifest. In every row, the five inputs map to both adjacent outputs.
- 200,000 random positive normals outside the corpus agree with the oracle.
- The examples: `0x3fa72f03` gives `0x3f600001` (Irvine equal, Linux `0x3f600002`); `0x3fe38e38` gives `0x3f400000` (Linux `0x3f400001`); `0x00a72f03` gives `0x5ee00001` (Linux `0x5ee00002`).

Linux's true error, computed with ≥100-bit integer square roots and Vulkan's own `ulp(x)`, is at most **0.749 ULP**
(input `0x7c1a47dc`). The oracle is accepted as the mathematical-error judge for positive normals. It is not the
compatibility judge.

The check is retained as `m2v_rsqrt_oracle_check.py`. It uses only the standard library and does not call
`exact_rsqrt_bits`. The 200,000-random-input sweep was a one-time run and is not in the file. Command (exit 0):

```text
$ python3 m2v_rsqrt_oracle_check.py
inputs sha256 frozen, Irvine sha256 frozen
primary 8366: integer exact vs Irvine mismatches 0
midpoint rows 504: centre or straddle failures 0
  3fa72f03 exact 3f600001 Irvine 3f600001 Linux 3f600002
  3fe38e38 exact 3f400000 Irvine 3f400000 Linux 3f400001
  00a72f03 exact 5ee00001 Irvine 5ee00001 Linux 5ee00002
Linux rsqrt_glsl_inversesqrt.out.u32le.bin: steps from exact {0: 7020, 1: 1346}; worst |Linux - exact| = 0.7490 ulp(x) at 7c1a47dc
oracle check: ok
```

The default Linux file is `linux/private/rsqrt_glsl_inversesqrt.out.u32le.bin`. A second argument selects another;
`linux/verdict/rsqrt_shim_precise.out.u32le.bin` gives the same counts and worst case.

### Native control identity

The kernel is compiled at run time by `makeLibrary(source:options:)` in the Metal framework of macOS 27.0.1 (26A434).
The `xcrun metal 32023.850` line in `capture.log` is the downloadable toolchain, which is not used for the kernel. The
26.2 SDK affects only the Swift harness build. One possibility remains: the framework could change behavior based on
the SDK the harness was linked against. That risk is bounded by three observations. The same binary with nil options
(MSL 4.0, fast mode) gives the same bytes. The M2 Ultra capture (macOS 26.7.1, harness built by Xcode 27.1) gives the
same bytes. All of those bytes are correctly rounded. **Ruling: the SDK confounds only the harness. The control is
identified by the OS build, not by 32023.850.**

### Frozen verdict rules

This plan reports three verdicts and never merges them.

1. **Compatibility** (the claim). `rsqrt_verdict` in `m2v-test.py`:
   - The expected bits are `docs/repro/precise-rsqrt/native-irvine/native.safe_msl30.out.u32le.bin`, whole-file sha256 `104d7c9b…7e4c`. Any other file is refused; `M2V_RSQRT_NATIVE` may point at a copy with the same digest.
   - On the 8,366 primary inputs, every output must be bit-exact. There is no tolerance and no allowed ULP.
   - Every required special predicate below must hold.
   - The case verdict is the `shim_precise` layer's. `direct_opencl` and `glsl_inversesqrt` are reductions and are reported only.
   - The result is `incomplete`, never `pass`, if the native file is missing or refused, if the frozen native bits fail the frozen predicates, if `shim_precise` did not run, or if buffer custody fails. Custody fails when the input buffer changed during dispatch or a scored lane still holds the sentinel. The three uncorrected reduction layers are `rejected` if their `InverseSqrt` operand is not a runtime `OpBitcast` load.
   - The process exits 0 only for `pass`, and 1 for `fail`, `incomplete` or `rejected`. Other cases keep their exit behavior.
   - Phase 1 scores a corrected shader with `rsqrt_verdict` plus buffer custody: input loaded from the buffer, input unchanged, no unwritten lanes. This does not require the math operation to be `InverseSqrt`.
2. **Specification compliance**, recorded below. It never substitutes for compatibility.
3. **Unsupported.** Any claim that needs an unsupported property returns `unsupported`, never `pass`.

Special-value predicates (`rsqrt_special_rule`). Here "quiet NaN" means exponent `0xFF` with mantissa bit 22 set.

| Input class (count in corpus) | Irvine bits | Predicate | Status |
| --- | --- | --- | --- |
| `+0` (1) | `7f800000` | output == `7f800000` | required |
| `-0` (1) | `ff800000` | output == `ff800000` | required |
| `+inf` (1) | `00000000` | output == `00000000` | required |
| `-inf` (1) | `7fc00000` | quiet NaN | required |
| NaN, quiet or signaling, either sign (10) | `7fc00000` | quiet NaN; payload and sign **not** required | required |
| Negative normal (4) | `7fc00000` | quiet NaN | required |
| Positive subnormal (5) | `7f800000` | output == `7f800000` (input flushed) | required |
| Negative subnormal (2) | `ff800000` | recorded only | characterized: MSL §8.5 leaves a flushed zero's sign undefined, and the unflushed answer is NaN |
| Positive normal, including min normal and max finite | exact | finite rule | required |

Unsupported in this plan:

- Denormal-preserving rsqrt. Float32 denormal preservation is false on this device, and native flushes.
- NaN payload or sign identity.
- Vector `precise::rsqrt`. The pinned shim is scalar-only and this corpus is scalar.
- `fast::` or unqualified rsqrt behavior.
- Any cross-chip or cross-OS bit claim.

Specification compliance:

| Path | Applicable bound | Measured | Verdict |
| --- | --- | --- | --- |
| Irvine `precise::rsqrt` | MSL Table 8.1: correctly rounded | 0 of 8,366 off; specials consistent with §8.1 | compliant on the corpus. Not a universal claim. |
| Linux `InverseSqrt`, all three layers, both ICDs | Vulkan: 2 ULP | 1,346 results one step high, at most 0.749 ULP | **compliant** |
| Linux specials | Poison where produced by `InverseSqrt` (±0, +inf, subnormals, and every special in `c_glsl`). Guaranteed where produced by clspv's `x >= 0` select (NaN for negative, NaN and `-inf` inputs). | Equal to Irvine on all 30 | agreement is measured, not guaranteed |
| metal2vk `precise::rsqrt(float)` translation | Must deliver MSL Table 8.1 correct rounding | `::rsqrt`, then `InverseSqrt` (≤ 2 ULP); 1,346 not correctly rounded | **violates the Metal precise contract** |

### Ownership

The first layer whose *behavior* differs is the executed `InverseSqrt` on Honeykrisp: removing the shim, then clspv,
changes zero bits. That layer meets its contract, at 0.749 ULP against a 2 ULP allowance. **This is not a Mesa
defect**: no applicable requirement is violated, and a driver fork is not justified. **It is not a clspv defect**
either. clspv lowers OpenCL `rsqrt` (≤ 2 ulp) to an operation with the same contract. The first layer that violates an
applicable requirement is the metal2vk shim. In `include/metal_stdlib`, `precise::rsqrt(float)` is `::rsqrt(x)`, which
exchanges Metal's correctly rounded precise contract for a 2 ULP one. **The shim owns the remedy.**

Remaining uncertainty:

- The MSL 3.0-era edition was not retrieved; 4.1 is bound.
- Honeykrisp's lowering of `InverseSqrt` is unexamined. That does not affect ownership.
- Irvine's correct rounding is proven only on this corpus.
- Linux special-value agreement rests on poison values in the current modules.

### Phase 1 placement and constraints

Phase 1 changes only metal2vk `include/metal_stdlib` `precise::rsqrt(float)`. Unqualified `rsqrt` and `fast::rsqrt`
stay as they are, which `precise_rsqrt_scoped_math_unchanged` must prove. This is a transparent general-function
replacement, so it must pass every required row above. If it cannot, fall back to an explicit source-level recipe
whose positive-normal precondition is documented and guarded, and claim only positive normals. Do not change clspv,
fork Mesa, add a runner, or add a math library.

PR 1682's `1.0 / sqrt(x)` is worth one diagnostic run because the fixture exists. Under Vulkan its two rounded steps
(`sqrt` inherited from `1/inversesqrt`, then `OpFDiv` at 2.5 ULP) guarantee nothing near correct rounding. It is
scored `diagnostic` only and is not adoptable here, because it also changes unqualified rsqrt.

Constraints that any recipe must meet, all taken from the specifications above:

- **No poison specials.** Produce each required special with integer bit tests and `OpSelect`, or prove that the emitted module declares `SignedZeroInfNanPreserve` for 32-bit floats. The device supports that mode; whether clspv can emit it is unverified.
- **No assumed fusion.** GLSL `fma` is not guaranteed fused, and no FMA extension is advertised. A recipe needs one of two things: an exact residual from correctly rounded `OpFMul` and `OpFAdd` (operand splitting), or an explicit record that it depends on measured fusion, bound to the existing native-FMA selection identity.
- **No subnormal intermediates.** Float32 flushes on this device. For example, `y*y` drops below 2^-126 when x > 2^126, so compute `(x*y)*y` or scale. The corpus covers exponents up to 254 and will catch this.
- **Old-fail/new-pass.** `python3 m2v-test.py OUT ./m2v-run SPVDIR precise_rsqrt_fp32_boundaries` returns status `fail` and exit 1 at the pin today: 1,346 finite mismatches, first `0x00a72f03`, 0 special failures. This is measured on Grandpa below. A candidate must return `pass` and exit 0 with an unchanged corpus and unchanged expected bits.

### Plan 122 correction receipt (bound, not adopted)

The source is the Qween file `native/qwen3_asr_engine/src/qwen3_asr_q6_decoder.metal` at commit
`de8caa21b82497dded56d5e2ea871176bf1fb0ba` (file sha256 `64059f52dbd198739a339dad8aacdc5467582e15856536577f18ab8aabeee234`),
function `q6d_norm_rsqrt`. It was read with `git show`; no code or private tensor was copied.

- `Q6D_REFINE_RSQRT` defaults to 0, so the engine default is plain `precise::rsqrt`.
- When enabled, refinement applies only for `x >= 1.0e-6f && x <= 4290774016.0f`, the upper bound being 65504 squared.
- Outside that domain the original `precise::rsqrt(x)` result is returned unchanged.

The recipe is not adopted here. Phase 1 may extract it only as a candidate scored against the frozen contract above.

### Linux verdict run (Grandpa, old code)

This run is the frozen verdict code against the unchanged pinned modules. The row 1 `characterized` results in
`linux/{system,private,validation_*}` are kept as they were.

- Run directory: `~/.local/share/qween-p124/run-verdict` on Grandpa, a fresh copy beside the row 1 `run` directory.
- Staged files: `m2v-test.py` sha256 `3a02ea98…3b67`, the frozen corpus (checked: `frozen corpus matches`), the `lowering` SPIR-V (hashes equal to row 1) and the same `m2v-run` (`50e1c74e…`).
- The Irvine file was staged at `docs/repro/precise-rsqrt/native-irvine/native.safe_msl30.out.u32le.bin` (sha256 `104d7c9b…7e4c`).
- The lock inode was 61 before and after; the lock was held for about 1 s, 2026-10-27T01:22:24Z.

```sh
flock -w 900 /tmp/m1-gpu.lock env VK_DRIVER_FILES=/usr/lib/omarchy-mlx/vulkan/honeykrisp_icd.aarch64.json \
  M2V_RSQRT_NATIVE=$PWD/docs/repro/precise-rsqrt/native-irvine/native.safe_msl30.out.u32le.bin \
  timeout 180 python3 m2v-test.py out/verdict ./m2v-run spv precise_rsqrt_fp32_boundaries
```

The exit code was 1. **Exit 1 with status `fail` is the old-code result.** Retained in `linux/verdict/`:
`results.json`, `m2v-test.log`, `context.txt`, `runner-stderr.txt` and the three output files.

- `status`: `fail`.
- Native: `required_predicates_hold` is true, and the distance from exact is 0 on all 8,366 inputs.
- All three layers ran with the input buffer unchanged and 0 unwritten lanes.
- Each layer's compatibility verdict is `fail`, with 1,346 finite mismatches (first `0x00a72f03`: got `5ee00002`, expected `5ee00001`) and 0 special failures.
- All outputs are byte-identical to row 1 (`2079a25e…01df`).

Offline check of the rule code against retained bits (no device run):

- Irvine, M2 Ultra and Irvine's nil-options capture: `pass`.
- Every retained Linux layer and variant: `fail`, with 1,346 finite mismatches and 0 special failures.
- Mutations that output a signaling NaN, give `-0 → +inf`, give `+inf → -0`, leave a subnormal unflushed, or move a primary output by one ULP: `fail`.
- A change to NaN payload only, or a NaN for a negative subnormal: `pass`, as frozen.

## Phase 1: corrected precise::rsqrt

Scored against the frozen contract above. The corpus, the Irvine bits, the tolerances and the special rules did not change.

### Candidates

| Candidate | Where it ran | Result on Grandpa (8,366 primary, 25 specials) | Verdict |
| --- | --- | --- | --- |
| clspv PR 1682, `1.0f / sqrt(x)` | Scored from a source-local kernel. The shim's unqualified and precise rsqrt were untouched. The source is now `docs/repro/precise-rsqrt/phase1/rsqrt_pr1682.metal` and is not on the live command. | 3,519 finite mismatches, first `0x00800001` (got `5f000000`, expected `5effffff`). Steps from exact: -2: 12, -1: 2,447, 0: 4,847, +1: 1,060. 0 special failures. | **diagnostic, fail**. Receipt kept. |
| Plan 122 recipe (`q6d_norm_rsqrt` with `Q6D_REFINE_RSQRT`): seed, `product = x*inv`, `low = fma(-x, inv, product)`, `residual = fma(low, inv, fma(-product, inv, 1))`, `fma(0.5*inv, residual, inv)` | Body of `precise::rsqrt(float)` in `include/metal_stdlib` | 0 finite mismatches, 0 special failures. Output words byte-identical to the Irvine file: all 8,448, sha256 `104d7c9b…7e4c` | **pass**. Winner. |

The operations are the receipt's. The private tensors and the engine's `[1e-6, 65504²]` guard were not taken. The guard
existed to qualify the engine's RMS domain. Here the bit tests below decide every non-positive-normal input, and the
intermediates stay normal for every positive normal: the smallest nonzero intermediate is about √x·2⁻⁴⁷ ≥ 2⁻¹¹⁰, and
the corpus minimum is 2⁻¹¹⁰·⁴.

A rejected variant is recorded because the contract named operand splitting. One-time host emulation (numpy float32, not
retained) replaced the four `fma` calls with Dekker products on integer-masked 12-bit halves, so every residual was
exact, and kept the final `inv + (0.5*inv)*residual` as a separate multiply and add. It missed 127 corpus inputs,
all with mantissa `0x7ffffe` and an odd unbiased exponent. For example, with m = 4 − 2⁻²¹ the true result lies 2⁻⁷¹
above a binary32 midpoint. The rounded correction loses that 2⁻⁷¹, and the sum then rounds to even below. The final step needs a single
rounding of `inv + h*r`, which is what a correctly rounded `fma` provides. Splitting alone does not.

### Why the residual is exact without assuming fusion

The pinned clspv lowers OpenCL `fma` to its integer software emulation unless `--use-native-builtins=fma` is given.
`m2v-compile` does not pass that flag. The emulation is about 450 SPIR-V instructions of integer arithmetic. Integer
arithmetic is exact under Vulkan, so every `fma` in the recipe rounds once whatever the device does with `OpFMul`
followed by `OpFAdd`. The emulation has two float paths:

- `GLSL.std.450 Fma` runs only when an operand is NaN or infinite. The recipe never gives it one.
- `OpFMul` runs only when the addend is zero. That gives the same single rounding, and its result feeds no `OpFAdd`.

The two remaining float products are `v*inv`, which is correctly rounded and is consumed only by the emulation and its
bitcasts, and `0.5*inv`, which is exact. No new compiler flag and no second FMA switch exist.

**Owner decision.** The default body of `precise::rsqrt(float)` under default clspv `fma` is the accepted compatibility claim. Compiling that function with `--use-native-builtins=fma` is an unsupported contract and must not pass. `precise_rsqrt_scoped_math_unchanged` records that module as its own claim, `precise_under_native_fma`. When the module misses the frozen Irvine bits, that claim's status is `unsupported`. The parent passes only when the selection probe passes and that status is exactly `unsupported`. If the module matches Irvine, the parent fails. On the same IR, `--use-native-builtins=fma` lowers the four calls to `GLSL.std.450 Fma`, which Vulkan defines as `OpFMul` then `OpFAdd`. On Grandpa that module gives **1,814 finite mismatches** (first `0x00a72f06`: got `5ee00000`, expected `5edfffff`). That is worse than the uncorrected 1,346. This is not a proof for every binary32 value.

### Emitted operation sequence (default flags, `phase1/lowering/a_shim/rsqrt_precise.dis`)

```text
%33 = OpLoad %uint (input buffer)            ; b
%35 = OpBitcast %float %33                   ; x
%37 = OpIAdd %uint %33 0xFF800000            ; b - 0x00800000
%40 = OpULessThan %bool %37 0x7F000000       ; positive normal
%42 = OpSelect %float %40 %35 1.0            ; v: no float op sees a special
%44 = OpFOrdGreaterThanEqual %42 0.0         ; clspv FixupBuiltins guard (always true here)
%46 = OpExtInst InverseSqrt %42              ; seed
%48 = OpSelect %float %44 %46 NaN
%49 = OpFMul %42 %48                         ; product
      software fma(-v, inv, product)         ; low      (integer emulation, about 450 instructions each)
      software fma(-product, inv, 1.0)
      software fma(low, inv, that)           ; residual
%1458 = OpFMul %48 0.5
      software fma(0.5*inv, residual, inv)   ; refined
      OpBitwiseAnd/OpIEqual/OpSelect %uint on %33   ; special bits
%1928 = OpSelect %uint %40 (bits of refined) (special)
      OpStore
```

The module is 1,980 disassembly lines, against 86 for the uncorrected one. It has no float-control capability or
execution mode, as before. Phase 2 measures the cost.

### Supported domain and unsupported cases

| Input | Result | Basis |
| --- | --- | --- |
| Positive normal, `0x00800000 ≤ b < 0x7F800000` | recipe result | Exact Irvine bits on all 8,366 primary corpus inputs and on the 2,520 midpoint neighbours. Not a proof for every binary32 input. |
| `±0`, positive and negative subnormal | `±inf` with the input's sign (the input is flushed, as Metal does) | Integer bit test |
| `+inf` | `+0` | Integer bit test |
| NaN, `-inf`, negative normal | `0x7FC00000` | Integer bit test. The payload and sign are not preserved, which the contract does not require. |

Unsupported:

- The native-FMA selection (above).
- Vector `precise::rsqrt`: the shim is still scalar only.
- Denormal-preserving rsqrt.
- Exhaustive correct rounding. The error of one Newton step from a seed with relative error ε is about 3ε²/8. A
  positive normal whose result lies closer than that to a midpoint could round the other way. None does in the corpus.
- Other drivers or chips. A seed less accurate than Honeykrisp's (measured ≤ 0.749 ulp, Vulkan allows 2) widens that
  band.

Unqualified `rsqrt` and `fast::rsqrt` are unchanged: their shim lines are untouched and their lowered modules are
byte-identical (below).

### Regressions

All are in `m2v-test.py`, `SPVDIR` is `lower.sh`'s output, and each exits 0 only for `pass`. They share one dispatch per
module.

| Case | Passes when |
| --- | --- |
| `precise_rsqrt_fp32_boundaries` | Shim layer `pass`. The shape check changed for this layer only: the layer must use a word loaded from the input buffer, and it need not contain `InverseSqrt`. `direct_opencl` and `glsl_inversesqrt` keep the strict check, that `InverseSqrt`'s operand is a runtime `OpBitcast`, and still score `fail`. clspv PR 1682 is not dispatched. Its 3,519-mismatch receipt stays in `phase1/`. With the Phase 0 `lowering` directory the case still fails, as recorded. |
| `precise_rsqrt_fp32_old_fail_new_pass` | `base/a_shim` is byte-identical to the Phase 0 module (`272624f5…`), and still fails with finite mismatches. The corrected shim passes. Both reductions still fail. After those FP32 checks, the half fixture: the old module differs from the expected bits and the corrected one matches. |
| `precise_rsqrt_fp32_special_values` | Every required predicate holds, and the stored value is an integer `OpSelect %uint`. Negative subnormals are characterized only. |
| `precise_rsqrt_fp32_rounding_boundaries` | All 2,520 midpoint-neighbour inputs are bit-exact against Irvine. |
| `precise_rsqrt_scoped_math_unchanged` | `rsqrt_scope.metal` exercises unqualified `rsqrt` (scalar and float4), `fast::rsqrt`, and `fma` (scalar and float4). Built against the base shim and the current shim, it gives the same module under the default and the native-FMA selection. On device, all five outputs are equal under both. The case records whether the selection is observable. The parent passes only when that probe passes and `precise_under_native_fma` status is exactly `unsupported` (owner decision above). A missing run is `incomplete`. |

Half-propagation fixture (`rsqrt_half_prop.metal`, MLX `rms_norm` order `n = half(x*inv)`, `y = w*n`). It has 125 lanes
(padded to 128) and digest `54d7f4c2…3297`, generated by `rsqrt_half_fixture` with xorshift32 seed `0x124F16`.

- `s` is a primary corpus input whose Irvine inverse lies in [2⁻⁶, 2⁶].
- `x` is a positive normal half with `half(x*inv) ≠ half(x*nextup(inv))`.
- `w` is a half in [0.5, 2).
- Expected bits are host IEEE float32 and round-to-nearest-even half arithmetic on the Irvine inverse.

No model data is used.

### Commands and results (Phase 1)

Compile host (M2 Ultra), from the checkout, with `B`, `PATH`, `SPIRV_AS` and `CACHE` as in the Phase 0 commands:

```sh
bash cases/precise_rsqrt/lower.sh docs/repro/precise-rsqrt/phase1/lowering   # rebuilt twice, identical module hashes
python3 tools/tests/run.py              # all ok; the sibling-parity test skips, as before
python3 bench/native-metal/test_compare.py   # 13 tests OK
python3 m2v_rsqrt_oracle_check.py       # oracle check: ok
```

Grandpa:

- Run directory: `~/.local/share/qween-p124/run-p1`.
- Staged: `m2v-test.py` (sha256 `34ce0d7d…f7f6`), the frozen corpus (`frozen corpus matches`), the Irvine file
  (`104d7c9b…`), the same `m2v-run` (`50e1c74e…`), and `phase1/lowering` as `spv`.
- The script runs one process per case, for the private ICD, the system ICD and the private ICD with the Khronos
  validation layer.
- Lock inode 61 before and after, 2026-10-27T01:48:08Z, about 5 s.

```sh
flock -w 900 /tmp/m1-gpu.lock bash docs/repro/precise-rsqrt/phase1/linux/device-run.sh
```

All 15 runs exited **0**. The script exited 0. The validation log is empty. A repeat with `VK_LOADER_DEBUG=layer`
(`validation_loader`) confirmed that `VK_LAYER_KHRONOS_validation` was inserted, also with an empty log. Results are in
`phase1/linux/<variant>/<case>/results.json`. The corrected and diagnostic output words for the private ICD are kept.

| Quantity, identical on all three variants | Value |
| --- | --- |
| Corrected shim: finite mismatches / special failures / steps from exact | 0 / 0 / 0 on all 8,366 |
| Old shim (`base/a_shim`, Phase 0 bytes) | `fail`, 1,346 finite mismatches, first `0x00a72f03` |
| `direct_opencl`, `glsl_inversesqrt` | `fail`, 1,346 each |
| `diagnostic_pr1682` (receipt; not on the later live command) | `fail`, 3,519 |
| Midpoint neighbours, corrected / old | 0 / 378 mismatches of 2,520 |
| Half fixture, corrected / old | 0 / 29 of 125 lanes. All 29 old differences are already in `n`, before the weight. |
| Specials | 23 required predicates hold. Negative subnormals give `ff800000`, as Irvine does. |
| Scope probe module sha256, base = current | default `3c4d42ea…`, native FMA `1d7311b1…` |
| Scope probe bits, base vs current | equal for all five outputs under both selections. Default and native `fma` differ on 6 lanes each (scalar and float4), so the selection is observable and the probe exercises it. |
| Precise under native FMA, pre-gate | compatibility `fail`, 1,814 finite mismatches. The gate result is status `unsupported`. |

## Gate re-run and the one reproduction command

`docs/repro/precise-rsqrt/phase1/linux/device-run.sh` now records every case exit code in the run directory and exits 1 if any code is non-zero. On Grandpa, 2026-10-27T02:19:52Z, `flock -w 900 /tmp/m1-gpu.lock bash device-run.sh` exited **0**. All 15 lines in [case-exit-codes.txt](repro/precise-rsqrt/phase1/linux-gate/case-exit-codes.txt) are `rc=0`. The lock inode stayed 61. For `precise_rsqrt_scoped_math_unchanged` on the private, system, and validation ICDs, the parent status is `pass` and `precise_under_native_fma` status is `unsupported` (compatibility verdict `fail`, 1,814 finite mismatches, first `0x00a72f06`). The earlier Phase 1 receipts under `phase1/linux/` are unchanged.

Grandpa ran `m2v-test.py` sha256 `004c8b927836dddf78f37a26583bd0bcb59a5642aff0bc7a5a3ca17ec853a298` and `device-run.sh` sha256 `2e44a7d2d4b0b332dfd2d9a0275005bd6b4ca66e7507ec9c65070e9c924d8cbf`. `device-run.sh` is still those bytes. `m2v-test.py` is not: the current file is `de7b3f61d7ff5f24d5a1903c7f6695f32735a7401e9c71a0b4f30228de1cc7e8`. The later edit imports cleanly for the host check, records half-fixture `per_dispatch_us` and `wall_us`, and does not dispatch PR 1682. Do not treat `de7b3f61…` as the file the gate ran.

`python3 m2v_rsqrt_scoped_status_check.py` exits 0. Stand-ins: native-FMA misses Irvine gives parent `pass` and nested `unsupported`; native-FMA matches Irvine gives parent `fail`; a missing module gives parent `incomplete: module not built`, which is not `pass`.

`bash docs/repro/precise-rsqrt/phase1/device-run-fail-stub.sh` drives the real `device-run.sh` with a fake `python3` and no GPU. That script exited **1**. The stub keeps the case line `precise_rsqrt_fp32_special_values rc=7` and requires the script exit to be non-zero.

The post-setup command is one `m2v-test.py` invocation from `~/.local/share/qween-p124/run-p1`. It creates `phase2/correctness` and truncates `validation.log` before `python3` starts. An empty log counts only together with loader evidence that `VK_LAYER_KHRONOS_validation` was inserted. The 2026-10-27 validation-on run exited **0** on the gate-era `m2v-test.py`: old shim 1,346 finite mismatches, corrected shim 0, direct OpenCL and minimal InverseSqrt 1,346 each, and that run's log was 0 bytes with the loader insert line in `runner-stderr.txt`. That run still dispatched PR 1682 (3,519). The fresh result is `docs/repro/precise-rsqrt/phase2/fresh-review/`. Irvine stays the separate native control: Apple M1, macOS 27.0.1 build 26A434, file sha256 `104d7c9bdd0881ee6e47d401d7defaa35e6d9d5b5506eab14b92fd2958547e4c`. This Linux run did not recapture it.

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

Do not pass `--use-native-builtins=fma` for this function. That contract is the owner decision above.

After that command passed, the same `python3 m2v-test.py` arguments ran three more times with the validation variables unset and the same private ICD, inputs, and compiler outputs. Plan 123's timing mode is not in this pin. The numbers are `m2v-run` host-wall with `iters=1` (`per_dispatch_us` and `wall_us`). `lower.sh` builds the default modules through `tools/m2v-compile` with clspv `-x ir --cl-std=CLC++2021 --fp16 --inline-entry-points --spv-version=1.5 --long-vector` and without `--use-native-builtins`. These are not a speed claim and not a full-model gate. The primitive timings used `m2v-test.py` `004c8b92…`. The half-fixture timings used `de7b3f61…`.

| Rep | Corrected `per_dispatch_us` | Corrected `wall_us` | Old shim InverseSqrt `per_dispatch_us` | Old shim InverseSqrt `wall_us` |
| --- | --- | --- | --- | --- |
| 1 | 31.125 | 297.4 | 33.083 | 290.0 |
| 2 | 16.709 | 543.9 | 34.875 | 243.7 |
| 3 | 18.208 | 622.6 | 35.208 | 334.1 |

The corrected module is `a_shim/rsqrt_precise.spv`. The old module is `base/a_shim/rsqrt_precise.spv`, the previous `precise::rsqrt` lowered to InverseSqrt with the same default clspv flags. Each timing command exited 0. The lock inode stayed 61. That timing used `m2v-test.py` `004c8b92…`, which still dispatched PR 1682 inside `precise_rsqrt_fp32_boundaries` (3,519 mismatches). The source now lives at `docs/repro/precise-rsqrt/phase1/rsqrt_pr1682.metal` and is not on the live command.

A later `m2v-test.py`, `de7b3f61…`, ran the same case list three times with validation off. Boundaries layers were only `shim_precise`, `direct_opencl`, and `glsl_inversesqrt`. Each repetition exited 0. The half fixture, 125 scored lanes, was old 29 mismatches and corrected 0. `iters=1`. These are not a speed claim.

| Rep | Old half `per_dispatch_us` | Old half `wall_us` | Corrected half `per_dispatch_us` | Corrected half `wall_us` |
| --- | --- | --- | --- | --- |
| 1 | 35.166 | 513.7 | 30.792 | 535.5 |
| 2 | 35.791 | 518.4 | 40.083 | 316.7 |
| 3 | 34.958 | 554.8 | 35.125 | 357.7 |

Receipts: `docs/repro/precise-rsqrt/phase2/half-time/`.

## Limitations

- A finite corpus, not an exhaustive proof, and not a cross-device claim.
- One Linux machine and two Honeykrisp builds; one native control machine plus one secondary native capture.
- Irvine runs a shared host (`/tmp/qween-gpu.lock` was free); the lock was held only for the capture script.
- The fixtures give no model data. Phase 1 took only the operation sequence of Plan 122's refinement (`q6d_norm_rsqrt`); no private tensor, capture or engine constant entered it.
- The corrected `precise::rsqrt` is exact against Irvine only under the default (software) FMA lowering, and only on the corpus. It costs four software `fma` emulations per call.
