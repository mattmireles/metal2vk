#!/usr/bin/env python3
"""metal2vk spike test driver. Run on the GPU host (one small pilot submit, then a timed batch under 20 s).
Usage: m2v-test.py OUTDIR RUNNER SPVDIR [case ...]   cases: activation softmax tilematmul
precise_rsqrt_fp32_boundaries: SPVDIR is the output of cases/precise_rsqrt/lower.sh; see docs/precise-rsqrt.md.
Writes OUTDIR/results.json. CPU reference is numpy float64 -> float32/16 compare."""
import json, subprocess, sys, os, struct
import numpy as np

out, runner, spvdir = sys.argv[1:4]
cases = sys.argv[4:] or ["activation", "softmax", "tilematmul"]
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(7)
res = {}


LOCAL = {"activation": "256 1 1", "softmax": "256 1 1", "tile_matmul": "32 1 1", "gemm_f32_t8x": "32 1 1", "gemm_f32_t32x": "32 2 2",
         "gemm_f32_t64x": "32 2 2", "rsqrt_": "64 1 1"}


_SEEN = set()


def run(spv, entry, grid, bufs, push=None, iters=1, dump=None):
    loc = next(v for k, v in LOCAL.items() if entry.startswith(k))
    cmd = [runner, spv, entry, *map(str, grid), "--iters", str(iters), "--local", *loc.split()]
    if push is not None:
        pf = os.path.join(out, entry + ".push")
        open(pf, "wb").write(push)
        cmd += ["--push", pf]
    for b in bufs:
        cmd += ["--buf", b]
    for d in ([dump] if isinstance(dump, str) else dump or []):
        cmd += ["--dump", d]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
    if os.environ.get("M2V_STDERR_FILE") and entry not in _SEEN:
        _SEEN.add(entry)
        with open(os.environ["M2V_STDERR_FILE"], "a") as f:
            f.write(f"=== {entry} grid={grid}\n{r.stderr}\n")
    if r.returncode:
        return None, r.stderr.strip()[-400:]
    line = [l for l in r.stdout.splitlines() if l.startswith("iters=")][0]
    return (float(line.split("per_dispatch_us=")[1].split()[0]), float(line.split("wall_us=")[1])), r.stderr.strip()


def timed(spv, entry, grid, bufs, push=None):
    """pilot with 1 dispatch, then size the batch so the submit stays near 1 s (well under the 20 s rule)."""
    p1, err = run(spv, entry, grid, bufs, push, 1)
    if p1 is None:
        return None, err
    wall1 = p1[1]  # wall clock of a 1-dispatch submit: includes launch latency, so it over-estimates the cost
    iters = int(max(1, min(500, 2e6 / max(wall1, 1.0))))  # target about 2 s per submit, hard ceiling well under the 20 s rule
    t, err = run(spv, entry, grid, bufs, push, iters)
    if t is None:
        return None, err
    ts_per, wall_total = t
    wall_per = wall_total / iters
    # GPU timestamps can under-read (seen on the fork ICD); the wall clock of the whole submit is the conservative figure.
    per = max(ts_per, wall_per) if iters < 50 else wall_per
    return per, (f"iters={iters} est_submit_s={iters * wall1 / 1e6:.2f} actual_submit_s={wall_total / 1e6:.2f} "
                 f"ts_per_us={ts_per:.2f} wall_per_us={wall_per:.2f}")


def w(name, arr):
    p = os.path.join(out, name)
    arr.tofile(p)
    return p


# Frozen Irvine M1 capture (macOS 27.0.1 26A434, Metal 3.0 safe math): sha256 of the whole 8,448-word file. These bits are
# the expected output of the compatibility verdict; any other native file is refused, not scored.
RSQRT_IRVINE_SHA256 = "104d7c9bdd0881ee6e47d401d7defaa35e6d9d5b5506eab14b92fd2958547e4c"
RSQRT_IRVINE_PATH = os.path.join("docs", "repro", "precise-rsqrt", "native-irvine", "native.safe_msl30.out.u32le.bin")


def rsqrt_special_rule(b):
    """Frozen special-value predicate for one non-positive-normal input (docs/precise-rsqrt.md, "Frozen verdict rules").
    Returns (rule, check) or None when the input is only characterized. Positive normals use the exact-bits rule instead.
    NaN payload and sign are never required: neither Metal nor Vulkan specifies them."""
    sign, exp, man = b >> 31, (b >> 23) & 0xFF, b & 0x7FFFFF
    def quiet_nan(o):
        return (o >> 23) & 0xFF == 0xFF and o & 0x400000 != 0
    if exp == 0xFF and man:
        return "nan -> quiet nan", quiet_nan
    if exp == 0xFF:
        return ("-inf -> quiet nan", quiet_nan) if sign else ("+inf -> +0", lambda o: o == 0x00000000)
    if exp == 0 and man == 0:
        return ("-0 -> -inf", lambda o: o == 0xFF800000) if sign else ("+0 -> +inf", lambda o: o == 0x7F800000)
    if exp == 0:
        return None if sign else ("+subnormal -> +inf (flushed)", lambda o: o == 0x7F800000)
    return ("negative -> quiet nan", quiet_nan) if sign else None


def rsqrt_verdict(inputs, primary, got, expected):
    """Compatibility verdict against the frozen Irvine bits: every primary output bit-exact (no tolerance, no allowed ULP)
    and every required special predicate true. Mathematical error is reported elsewhere and never enters this verdict."""
    finite = [i for i in range(primary) if int(got[i]) != int(expected[i])]
    failed, characterized = [], {}
    for i in range(primary, len(inputs)):
        rule = rsqrt_special_rule(inputs[i])
        if rule is None:
            characterized[f"{inputs[i]:08x}"] = f"{int(got[i]):08x}"
        elif not rule[1](int(got[i])):
            failed.append({"input_bits": f"{inputs[i]:08x}", "rule": rule[0], "got": f"{int(got[i]):08x}"})
    first = None if not finite else {"input_bits": f"{inputs[finite[0]]:08x}", "got": f"{int(got[finite[0]]):08x}",
                                     "expected": f"{int(expected[finite[0]]):08x}"}
    return {"verdict": "pass" if not finite and not failed else "fail", "finite_mismatches": len(finite), "first_finite_mismatch": first,
            "special_failures": failed, "characterized_only": characterized}


def precise_rsqrt_fp32_boundaries():
    """Scalar FP32 rsqrt through three lowering layers on one device, scored by the frozen verdict rules. The case verdict is
    the shim_precise layer's (the translated Metal path); direct_opencl and glsl_inversesqrt are reductions, reported only.
    The frozen corpus in cases/precise_rsqrt must match the generator byte for byte, so inputs cannot drift after the
    digest was recorded, and the expected bits must be the frozen Irvine file."""
    import hashlib, re
    import m2v_rsqrt_corpus as corpus
    fixture = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cases", "precise_rsqrt")
    bad = corpus.check(fixture)
    if bad:
        return {"status": "incomplete: frozen corpus mismatch " + ", ".join(bad)}
    inputs = corpus.load_inputs(fixture)
    manifest = json.load(open(os.path.join(fixture, "manifest.json")))
    n, primary = len(inputs), manifest["counts"]["primary"]
    padded = np.array(corpus.padded(inputs), np.uint32)
    layers = (("shim_precise", "a_shim/rsqrt_precise", "rsqrt_precise"), ("direct_opencl", "b_direct/rsqrt_direct", "rsqrt_direct"),
              ("glsl_inversesqrt", "c_glsl/rsqrt_inversesqrt", "rsqrt_inversesqrt"))
    sentinel = 0xA5A5A5A5
    in_path = w("rsqrt_in.u32le.bin", padded)
    result = {"inputs": n, "primary": primary, "inputs_sha256": hashlib.sha256(padded[:n].tobytes()).hexdigest(), "layers": {}}
    bits = {}
    for name, stem, entry in layers:
        spv = os.path.join(spvdir, stem + ".spv")
        refl = json.load(open(os.path.join(spvdir, stem + ".json")))
        regions = refl.get("push_constant_regions", {})
        push = bytes(max([r["offset"] + r["size"] for r in regions.values()], default=0)) or None
        dis = open(os.path.join(spvdir, stem + ".dis")).read()
        m = re.search(r"InverseSqrt (%\S+)", dis)
        definer = re.search(r"^\s*" + re.escape(m.group(1)) + r"\s*= (Op\w+)", dis, re.M).group(1) if m else None
        out_path = os.path.join(out, f"rsqrt_{name}.out.u32le.bin")
        in_back = os.path.join(out, f"rsqrt_{name}.in_after.u32le.bin")
        bufs = [in_path, w(f"rsqrt_{name}.sentinel.bin", np.full(len(padded), sentinel, np.uint32))]
        t, info = run(spv, entry, (len(padded) // corpus.GROUP, 1, 1), bufs, push, 1, dump=[f"1:{out_path}", f"0:{in_back}"])
        entry_res = {"spv_sha256": hashlib.sha256(open(spv, "rb").read()).hexdigest(), "inverse_sqrt_operand_defined_by": definer,
                     "push_bytes": len(push or b""), "runner_stderr": info if t is not None else None}
        if t is None:
            entry_res["status"] = "incomplete: runner failed: " + info
        elif definer != "OpBitcast":
            entry_res["status"] = "rejected: InverseSqrt operand is not a runtime-loaded value"
        else:
            got = np.fromfile(out_path, np.uint32)
            kept = bool(np.array_equal(np.fromfile(in_back, np.uint32), padded))
            unwritten = int(np.sum(got[:n] == sentinel))
            entry_res.update(input_buffer_unchanged=kept, unwritten_lanes=unwritten, output_sha256=hashlib.sha256(got[:n].tobytes()).hexdigest())
            if not kept or unwritten:  # broken custody: the bits cannot be attributed to the frozen inputs, so no verdict
                entry_res["status"] = "incomplete: buffer custody (input changed or unwritten lanes)"
            else:
                entry_res["status"] = "ran"
                bits[name] = got[:n]
        result["layers"][name] = entry_res
    native = os.environ.get("M2V_RSQRT_NATIVE") or os.path.join(os.path.dirname(os.path.abspath(__file__)), RSQRT_IRVINE_PATH)
    native_raw = open(native, "rb").read() if os.path.exists(native) else None
    native_bits = None
    if native_raw is None:
        result["native"] = {"path": native, "status": "missing"}
    elif hashlib.sha256(native_raw).hexdigest() != RSQRT_IRVINE_SHA256:
        result["native"] = {"path": native, "status": "refused: not the frozen Irvine capture"}
    else:
        native_bits = np.frombuffer(native_raw, np.uint32)[:n]
        result["native"] = {"path": native, "output_sha256": hashlib.sha256(native_bits.tobytes()).hexdigest(),
                            "required_predicates_hold": rsqrt_verdict(inputs, primary, native_bits, native_bits)["special_failures"] == []}
    refs = np.array([corpus.exact_rsqrt_bits(int(b)) for b in inputs[:primary]], np.int64)

    def diff(a, b):
        idx = np.nonzero(a != b)[0]
        first = None if not len(idx) else {"index": int(idx[0]), "input_bits": f"{inputs[idx[0]]:08x}", "a": f"{a[idx[0]]:08x}", "b": f"{b[idx[0]]:08x}"}
        return {"differ_primary": int(np.sum(a[:primary] != b[:primary])), "differ_specials": int(np.sum(a[primary:] != b[primary:])), "first": first}
    names = [k for k in bits]
    for k in names:
        e = result["layers"][k]
        d = bits[k][:primary].astype(np.int64) - refs  # exact-result distance in binary32 steps; every primary result is positive normal
        e["distance_from_exact_nearest_even"] = {str(v): int(c) for v, c in zip(*np.unique(d, return_counts=True))}
        if native_bits is not None:
            e["vs_native"] = diff(bits[k], native_bits)
            e["compatibility"] = rsqrt_verdict(inputs, primary, bits[k], native_bits)
    if native_bits is not None:
        d = native_bits[:primary].astype(np.int64) - refs
        result["native"]["distance_from_exact_nearest_even"] = {str(v): int(c) for v, c in zip(*np.unique(d, return_counts=True))}
    result["layer_pairs"] = {f"{a}__{b}": diff(bits[a], bits[b]) for i, a in enumerate(names) for b in names[i + 1:]}
    if native_bits is None:
        result["status"] = "incomplete: " + result["native"]["status"]
    elif not result["native"]["required_predicates_hold"]:
        result["status"] = "incomplete: frozen predicates disagree with the frozen native bits"
    elif "shim_precise" not in bits:
        result["status"] = result["layers"]["shim_precise"]["status"]  # "incomplete: ..." or "rejected: ..."
    else:
        result["status"] = result["layers"]["shim_precise"]["compatibility"]["verdict"]
    return result


def silu(x):
    return x / (1.0 + np.exp(-x))


for case in cases:
    try:
        if case == "activation":
            n = 1 << 23  # 32768 workgroups of 256, under the 65535 dispatch limit
            for dt, npdt, tol in (("f32", np.float32, 2e-5), ("f16", np.float16, 2e-3)):
                x = rng.standard_normal(n).astype(npdt)
                y = np.zeros(n, npdt)
                bufs = [w(f"act_in_{dt}.bin", x), w(f"act_out_{dt}.bin", y), w("act_n.bin", np.array([n], np.uint32)),
                        w("act_type.bin", np.array([0], np.uint32))]  # ActivationType::SILU = 0
                push = struct.pack("<4I", 0, 0, 0, 0) + struct.pack("<I", 0)  # clspv push block: 16 bytes group/region offsets, then POD in_place = false
                t, info = timed(os.path.join(spvdir, "activation.spv"), f"activation_{dt}", ((n + 255) // 256, 1, 1), bufs, push)
                # dump pass (one dispatch) for correctness
                run(os.path.join(spvdir, "activation.spv"), f"activation_{dt}", ((n + 255) // 256, 1, 1), bufs, push, 1,
                    dump=f"1:{os.path.join(out, f'act_res_{dt}.bin')}")
                got = np.fromfile(os.path.join(out, f"act_res_{dt}.bin"), npdt)
                ref = silu(x.astype(np.float64))
                err = float(np.max(np.abs(got.astype(np.float64) - ref) / (1.0 + np.abs(ref))))
                res[f"activation_{dt}"] = {"n": n, "max_rel_err": err, "tol": tol, "ok": bool(err < tol), "us": t, "info": info,
                                          "GBps": (None if t is None else 2 * n * np.dtype(npdt).itemsize / (t * 1e3))}
        elif case == "precise_rsqrt_fp32_boundaries":
            res[case] = precise_rsqrt_fp32_boundaries()
        elif case == "softmax":
            rows, cols = 4096, 4096
            for dt, npdt, tol in (("f32", np.float32, 1e-5), ("f16", np.float16, 2e-3)):
                x = (rng.standard_normal((rows, cols)) * 3).astype(npdt)
                bufs = [w(f"sm_vals_{dt}.bin", x.copy()), w(f"sm_sinks_{dt}.bin", np.zeros(1, npdt)),
                        w("sm_meta.bin", np.array([cols, rows, 1], np.uint32))]
                push = struct.pack("<4I", 0, 0, 0, 0) + struct.pack("<I", 0)  # offsets + has_sinks = false
                t, info = timed(os.path.join(spvdir, "softmax.spv"), f"softmax_{dt}", (rows, 1, 1), bufs, push)
                # the timed run softmaxes in place repeatedly; correctness needs a fresh single dispatch
                w(f"sm_vals_{dt}.bin", x.copy())
                run(os.path.join(spvdir, "softmax.spv"), f"softmax_{dt}", (rows, 1, 1), bufs, push, 1,
                    dump=f"0:{os.path.join(out, f'sm_res_{dt}.bin')}")
                got = np.fromfile(os.path.join(out, f"sm_res_{dt}.bin"), npdt).reshape(rows, cols).astype(np.float64)
                xr = x.astype(np.float64)
                ref = np.exp(xr - xr.max(1, keepdims=True))
                ref /= ref.sum(1, keepdims=True)
                err = float(np.max(np.abs(got - ref)))
                res[f"softmax_{dt}"] = {"rows": rows, "cols": cols, "max_abs_err": err, "tol": tol, "ok": bool(err < tol), "us": t,
                                       "info": info, "GBps": (None if t is None else 2 * rows * cols * np.dtype(npdt).itemsize / (t * 1e3))}
        elif case == "gemm":
            # uzu Gemm (cases/gemm.cl), f32, transposed B (B is [N, K]); entry from M2V_GEMM_ENTRY (default the 64x64x32 tiling), sizes from M2V_SIZES
            entry = os.environ.get("M2V_GEMM_ENTRY", "gemm_f32_t64x64x32")
            bm, bn, bk = [int(x) for x in entry.split("_t")[1].split("x")]
            for M in [int(x) for x in os.environ.get("M2V_SIZES", "256,1024").split(",")]:
                N = K = M
                A = rng.standard_normal((M, K)).astype(np.float32)
                B = rng.standard_normal((N, K)).astype(np.float32)
                tpc, tpr = (M + bm - 1) // bm, (N + bn - 1) // bn
                params = struct.pack("<13I?3xf", M, N, K, K, K, 0, 0, 0, 0, N, tpc, tpr, K // bk, False, 1.0)
                dummy = np.zeros(4, np.uint32)
                refl = json.load(open(os.path.join(spvdir, "gemm.json")))
                kern = next(k for k in refl["kernels"] if k["name"] == entry)
                # argument ordinals of Gemm: 0 a, 1 b, 2 d, 3 scales, 4 biases, 5 zero_points, 6 output_bias, 7 rht_factors, 8 a_int8,
                # 9 a_scales, 10 a_group_sums, 11 params, 12 counts, 13 transform_bits, 14 alignment_bits
                files = {0: w("gm_a.bin", A), 1: w("gm_b.bin", B), 2: w("gm_c.bin", np.zeros((M, N), np.float32)),
                         11: w("gm_params.bin", np.frombuffer(params.ljust(64, b"\0"), np.uint8)),
                         12: w("gm_counts.bin", np.array([tpr, tpc, 1], np.uint32))}
                binds = sorted((a for a in kern["args"] if a["kind"] in ("storage_buffer", "uniform_buffer")), key=lambda a: a["binding"])
                bufs = [files.get(a["ordinal"]) or w(f"gm_dummy{a['ordinal']}.bin", dummy) for a in binds]
                c_index = next(i for i, a in enumerate(binds) if a["ordinal"] == 2)
                pods = {13: 0, 14: 0}  # transform_bits, alignment_bits
                regions = refl.get("push_constant_regions", {})
                size = max([r["offset"] + r["size"] for r in regions.values()] + [a["offset"] + a["size"] for a in kern["args"] if a["kind"] == "pod_push_constant"])
                push_buf = bytearray(size)
                if "PushConstantNumWorkgroups" in regions:
                    o = regions["PushConstantNumWorkgroups"]["offset"]
                    push_buf[o:o + 12] = struct.pack("<3I", tpr, tpc, 1)
                for a in kern["args"]:
                    if a["kind"] == "pod_push_constant":
                        push_buf[a["offset"]:a["offset"] + 4] = struct.pack("<I", pods[a["ordinal"]])
                push = bytes(push_buf)
                grid = (tpr, tpc, 1)
                t, info = timed(os.path.join(spvdir, "gemm.spv"), entry, grid, bufs, push)
                run(os.path.join(spvdir, "gemm.spv"), entry, grid, bufs, push, 1, dump=f"{c_index}:{os.path.join(out, 'gm_res.bin')}")
                got = np.fromfile(os.path.join(out, "gm_res.bin"), np.float32).reshape(M, N).astype(np.float64)
                ref = A.astype(np.float64) @ B.astype(np.float64).T
                err = float(np.max(np.abs(got - ref)) / (np.max(np.abs(ref)) + 1e-9))
                res[f"{entry}_{M}"] = {"M": M, "max_rel_err": err, "tol": 1e-5, "ok": bool(err < 1e-5), "us": t, "info": info,
                                       "GFLOPs": (None if t is None else 2.0 * M * N * K / (t * 1e3))}
        elif case == "tilematmul_rt":
            # register-tiled variants: one subgroup owns an MR x NR block of 8x8 tiles (cases/tilematmul_rt.cl)
            for name, mr, nr in (("tile_matmul_rt2x2_f32", 2, 2), ("tile_matmul_rt4x2_f32", 4, 2), ("tile_matmul_rt4x4_f32", 4, 4)):
                for M in [int(x) for x in os.environ.get("M2V_SIZES", "256,1024").split(",")]:
                    N = K = M
                    A = rng.standard_normal((M, K)).astype(np.float32)
                    B = rng.standard_normal((K, N)).astype(np.float32)
                    bufs = [w("mm_a.bin", A), w("mm_b.bin", B), w("mm_c.bin", np.zeros((M, N), np.float32)),
                            w("mm_dims.bin", np.array([M, N, K], np.uint32))]
                    grid = (N // (8 * nr), M // (8 * mr), 1)
                    push0 = struct.pack("<4I", 0, 0, 0, 0)
                    t, info = timed(os.path.join(spvdir, "tilematmul_rt.spv"), name, grid, bufs, push0)
                    run(os.path.join(spvdir, "tilematmul_rt.spv"), name, grid, bufs, push0, 1, dump=f"2:{os.path.join(out, 'mm_res.bin')}")
                    got = np.fromfile(os.path.join(out, "mm_res.bin"), np.float32).reshape(M, N).astype(np.float64)
                    ref = A.astype(np.float64) @ B.astype(np.float64)
                    err = float(np.max(np.abs(got - ref)) / (np.max(np.abs(ref)) + 1e-9))
                    res[f"{name}_{M}"] = {"M": M, "max_rel_err": err, "tol": 1e-5, "ok": bool(err < 1e-5), "us": t, "info": info,
                                          "GFLOPs": (None if t is None else 2.0 * M * N * K / (t * 1e3))}
        elif case == "tilematmul_h":
            # half A and B, f32 accumulate and output (cases/tilematmul_h.cl); the reference uses the half-rounded inputs
            for name, mr, nr in (("tile_matmul_h2x2", 2, 2), ("tile_matmul_h4x4", 4, 4)):
                for M in [int(x) for x in os.environ.get("M2V_SIZES", "256,1024").split(",")]:
                    N = K = M
                    A = rng.standard_normal((M, K)).astype(np.float16)
                    B = rng.standard_normal((K, N)).astype(np.float16)
                    bufs = [w("mm_a.bin", A), w("mm_b.bin", B), w("mm_c.bin", np.zeros((M, N), np.float32)),
                            w("mm_dims.bin", np.array([M, N, K], np.uint32))]
                    grid = (N // (8 * nr), M // (8 * mr), 1)
                    push0 = struct.pack("<4I", 0, 0, 0, 0)
                    t, info = timed(os.path.join(spvdir, "tilematmul_h.spv"), name, grid, bufs, push0)
                    run(os.path.join(spvdir, "tilematmul_h.spv"), name, grid, bufs, push0, 1, dump=f"2:{os.path.join(out, 'mm_res.bin')}")
                    got = np.fromfile(os.path.join(out, "mm_res.bin"), np.float32).reshape(M, N).astype(np.float64)
                    ref = A.astype(np.float64) @ B.astype(np.float64)
                    err = float(np.max(np.abs(got - ref)) / (np.max(np.abs(ref)) + 1e-9))
                    res[f"{name}_{M}"] = {"M": M, "max_rel_err": err, "tol": 1e-5, "ok": bool(err < 1e-5), "us": t, "info": info,
                                          "GFLOPs": (None if t is None else 2.0 * M * N * K / (t * 1e3))}
        elif case == "tilematmul":
            for M in (256, 1024):
                N = K = M
                A = rng.standard_normal((M, K)).astype(np.float32)
                B = rng.standard_normal((K, N)).astype(np.float32)
                bufs = [w("mm_a.bin", A), w("mm_b.bin", B), w("mm_c.bin", np.zeros((M, N), np.float32)),
                        w("mm_dims.bin", np.array([M, N, K], np.uint32))]
                grid = (N // 8, M // 8, 1)
                push0 = struct.pack("<4I", 0, 0, 0, 0)
                t, info = timed(os.path.join(spvdir, "tilematmul.spv"), "tile_matmul_f32", grid, bufs, push0)
                run(os.path.join(spvdir, "tilematmul.spv"), "tile_matmul_f32", grid, bufs, push0, 1, dump=f"2:{os.path.join(out, 'mm_res.bin')}")
                got = np.fromfile(os.path.join(out, "mm_res.bin"), np.float32).reshape(M, N).astype(np.float64)
                ref = A.astype(np.float64) @ B.astype(np.float64)
                err = float(np.max(np.abs(got - ref)) / (np.max(np.abs(ref)) + 1e-9))
                res[f"tilematmul_{M}"] = {"M": M, "max_rel_err": err, "tol": 1e-5, "ok": bool(err < 1e-5), "us": t, "info": info,
                                         "GFLOPs": (None if t is None else 2.0 * M * N * K / (t * 1e3))}
    except Exception as e:  # keep going so one failure does not hide the others
        res[case] = {"error": repr(e)}

json.dump(res, open(os.path.join(out, "results.json"), "w"), indent=1)
for k, v in res.items():
    print(k, json.dumps(v))
# Only the precise-rsqrt case gates the exit code; a fail, incomplete, rejected or crashed run must not look like success.
if "precise_rsqrt_fp32_boundaries" in cases and res.get("precise_rsqrt_fp32_boundaries", {}).get("status") != "pass":
    sys.exit(1)
