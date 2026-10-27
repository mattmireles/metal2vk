#!/usr/bin/env python3
"""Independent check of the precise-rsqrt host oracle (docs/precise-rsqrt.md, "Oracle validated").

Integer square roots only: no floating point and no call into m2v_rsqrt_corpus.exact_rsqrt_bits, so an error in that
oracle cannot hide here. Standard library only.

  python3 m2v_rsqrt_oracle_check.py [IRVINE_BITS [LINUX_BITS]]

Checks every frozen primary input against the frozen Irvine bits, recomputes every midpoint row's centre input, and
reports the worst Linux-versus-exact error in Vulkan ulp(x). Exits 1 on any disagreement.
"""
import hashlib
import json
import math
import pathlib
import struct
import sys
from fractions import Fraction

ROOT = pathlib.Path(__file__).resolve().parent
FIXTURE = ROOT / "cases" / "precise_rsqrt"
REPRO = ROOT / "docs" / "repro" / "precise-rsqrt"
INPUTS_SHA256 = "edbe35de041df17ba4d4a5c183b872c2710a023250ea2e352b6cd21676d40bdc"
IRVINE_SHA256 = "104d7c9bdd0881ee6e47d401d7defaa35e6d9d5b5506eab14b92fd2958547e4c"


def words(path):
    raw = pathlib.Path(path).read_bytes()
    return list(struct.unpack("<%dI" % (len(raw) // 4), raw)), hashlib.sha256(raw).hexdigest()


def rsqrt_bits(bits):
    """Nearest-even binary32 bits of 1/sqrt(x) for positive normal x.

    Write x = M * 4^h with M an integer, so 1/sqrt(x) = 2^-h / sqrt(M). Pick s with q = 2^s / sqrt(M) in [2^23, 2^24).
    floor(q) = isqrt(4^s // M) and floor(2q) = isqrt(4^(s+1) // M); the parity of floor(2q) decides the rounding.
    A tie would need 4^(s+1) = M * (2n+1)^2, a power of two equal to M times an odd square >= 9: impossible."""
    exp, man = bits >> 23, bits & 0x7FFFFF
    m, e2 = (1 << 23) | man, exp - 150
    if e2 & 1:
        m, e2 = 2 * m, e2 - 1
    h = e2 // 2
    s = next(s for s in range(20, 60) if (1 << 23) <= math.isqrt((1 << 2 * s) // m) < (1 << 24))
    n = math.isqrt((1 << 2 * s) // m)
    if math.isqrt((1 << 2 * s + 2) // m) & 1:
        n += 1
    e = 23 - s - h
    if n == 1 << 24:
        n, e = n >> 1, e + 1
    return ((e + 127) << 23) | (n - (1 << 23))


def round_input(num, den):
    """Nearest-even positive normal binary32 bits of num/den, integers only."""
    e = num.bit_length() - den.bit_length()
    if (num << max(-e, 0)) < (den << max(e, 0)):
        e -= 1
    sh = 23 - e
    q, r = divmod(num << sh, den) if sh >= 0 else divmod(num, den << -sh)
    if 2 * r > (den if sh >= 0 else den << -sh) or (2 * r == (den if sh >= 0 else den << -sh) and q & 1):
        q += 1
    if q == 1 << 24:
        q, e = q >> 1, e + 1
    return ((e + 127) << 23) | (q - (1 << 23))


def value(bits):
    return Fraction((1 << 23) | (bits & 0x7FFFFF)) * Fraction(2) ** ((bits >> 23) - 150)


def vulkan_ulp_error(x_bits, got_bits):
    """|got - 1/sqrt(x)| / ulp(1/sqrt(x)), with 1/sqrt(x) to >= 100 bits and ulp the spacing of its binade."""
    x = value(x_bits)
    k = (x.numerator.bit_length() + 240) // 2 + 1
    exact = Fraction(math.isqrt((x.denominator << 2 * k) // x.numerator), 1 << k)
    e = exact.numerator.bit_length() - exact.denominator.bit_length()
    if Fraction(2) ** e > exact:
        e -= 1
    return abs(value(got_bits) - exact) / Fraction(2) ** (e - 23)


def main():
    irvine_path = sys.argv[1] if len(sys.argv) > 1 else REPRO / "native-irvine" / "native.safe_msl30.out.u32le.bin"
    linux_path = sys.argv[2] if len(sys.argv) > 2 else REPRO / "linux" / "private" / "rsqrt_glsl_inversesqrt.out.u32le.bin"
    inputs, in_sha = words(FIXTURE / "inputs.u32le.bin")
    irvine, irv_sha = words(irvine_path)
    linux, _ = words(linux_path)
    manifest = json.loads((FIXTURE / "manifest.json").read_text())
    primary = manifest["counts"]["primary"]
    ok = in_sha == INPUTS_SHA256 and irv_sha == IRVINE_SHA256
    print("inputs sha256 %s, Irvine sha256 %s" % ("frozen" if in_sha == INPUTS_SHA256 else "MISMATCH",
                                                  "frozen" if irv_sha == IRVINE_SHA256 else "MISMATCH"))

    exact = [rsqrt_bits(b) for b in inputs[:primary]]
    off = [i for i in range(primary) if exact[i] != irvine[i]]
    ok &= not off
    print("primary %d: integer exact vs Irvine mismatches %d" % (primary, len(off)))

    bad = 0
    for row in manifest["midpoints"]:
        ob = row["output_bits"]
        k = 2 * ((1 << 23) | (ob & 0x7FFFFF)) + 1  # midpoint = k * 2^(e-24); 1/midpoint^2 = 4^(24-e) / k^2
        sh = 2 * (24 - ((ob >> 23) - 127))
        centre = round_input(1 << sh, k * k) if sh >= 0 else round_input(1, (k * k) << -sh)
        outs = {rsqrt_bits(centre + d) for d in range(-2, 3)}
        bad += centre != row["nearest_even_input_bits"] or not {ob, ob + 1} <= outs
    ok &= not bad
    print("midpoint rows %d: centre or straddle failures %d" % (len(manifest["midpoints"]), bad))

    for b in (0x3FA72F03, 0x3FE38E38, 0x00A72F03):
        i = inputs.index(b)
        print("  %08x exact %08x Irvine %08x Linux %08x" % (b, exact[i], irvine[i], linux[i]))

    steps = {}
    for i in range(primary):
        steps[linux[i] - exact[i]] = steps.get(linux[i] - exact[i], 0) + 1
    worst = max(range(primary), key=lambda i: vulkan_ulp_error(inputs[i], linux[i]))
    print("Linux %s: steps from exact %s; worst |Linux - exact| = %.4f ulp(x) at %08x" % (
        pathlib.Path(linux_path).name, dict(sorted(steps.items())), float(vulkan_ulp_error(inputs[worst], linux[worst])), inputs[worst]))
    print("oracle check:", "ok" if ok else "FAILED")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
