#!/bin/bash
# Lower the three precise-rsqrt reductions with the pinned compiler and keep every intermediate.
#   a_shim    rsqrt_precise.metal  -> tools/m2v-compile (shim, clang, opt, clspv)
#   b_direct  rsqrt_direct.cl      -> the same clang, opt and clspv commands, no shim
#   c_glsl    rsqrt_inversesqrt.spvasm -> spirv-as, no compiler at all
# usage: lower.sh OUTDIR   env: B (pinned clspv build dir), SPIRV_AS (assembler), CACHE (m2v-compile cache dir)
set -euo pipefail
OUT=${1:?outdir}
H=$(cd "$(dirname "$0")/../.." && pwd)
B=${B:-$HOME/.local/share/qween-p122/compiler/clspv/build}
CLANG=$B/third_party/llvm/bin/clang-24 OPT=$B/third_party/llvm/bin/opt CLSPV=$B/bin/clspv
SPIRV_VAL=$B/third_party/SPIRV-Tools/tools/spirv-val SPIRV_DIS=$B/third_party/SPIRV-Tools/tools/spirv-dis
SPIRV_AS=${SPIRV_AS:?path to spirv-as}
CACHE=${CACHE:-$OUT/cache}
export CLANG OPT CLSPV SPIRV_VAL PATH=$(dirname "$SPIRV_DIS"):$PATH
S=$H/cases/precise_rsqrt
mkdir -p "$OUT/a_shim" "$OUT/b_direct" "$OUT/c_glsl"

# a: the translated source (.cl) and final LLVM IR (.ll) stay in the m2v-compile cache entry; copy them out
key=$(python3 "$H/tools/m2v-compile" --msl "$S/rsqrt_precise.metal" --out "$OUT/a_shim" --cache "$CACHE" --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["key"])')
for sub in src ll; do cp "$CACHE"/keys/${key}*/$sub/*.* "$OUT/a_shim/rsqrt_precise.$sub.${sub/src/cl}"; done
mv "$OUT/a_shim/rsqrt_precise.ll.ll" "$OUT/a_shim/rsqrt_precise.ll"; mv "$OUT/a_shim/rsqrt_precise.src.cl" "$OUT/a_shim/rsqrt_precise.translated.cl"

# b: m2v_sweep.process_once's front end and opt step, then its clspv command
D=$OUT/b_direct
"$CLANG" --target=spir -x cl -cl-std=clc++2021 -Xclang -finclude-default-header -cl-ext=-__opencl_c_generic_address_space \
  -O0 -Xclang -disable-O0-optnone -fno-strict-return -cl-kernel-arg-info -w -S -emit-llvm "$S/rsqrt_direct.cl" -o "$D/rsqrt_direct.clang.ll"
perl -pe 's/\bnoinline\b//g' "$D/rsqrt_direct.clang.ll" > "$D/rsqrt_direct.nn.ll"
"$OPT" -passes='cgscc(inline),function(sroa,early-cse,simplifycfg)' -inline-threshold=100000 -S "$D/rsqrt_direct.nn.ll" -o "$D/rsqrt_direct.ll" 2>&1 \
  | grep -v "failed to create target machine" || true
"$CLSPV" -x ir --cl-std=CLC++2021 --fp16 --inline-entry-points --spv-version=1.5 --long-vector "$D/rsqrt_direct.ll" -o "$D/rsqrt_direct.spv" > "$D/clspv.log" 2>&1
rm "$D/rsqrt_direct.nn.ll"

# c: assemble
"$SPIRV_AS" --target-env vulkan1.2 "$S/rsqrt_inversesqrt.spvasm" -o "$OUT/c_glsl/rsqrt_inversesqrt.spv"

for spv in "$OUT"/a_shim/rsqrt_precise.spv "$OUT"/b_direct/rsqrt_direct.spv "$OUT"/c_glsl/rsqrt_inversesqrt.spv; do
  "$SPIRV_VAL" --target-env vulkan1.3 "$spv"
  "$SPIRV_DIS" "$spv" -o "${spv%.spv}.dis"
  python3 "$H/m2v-reflect.py" "$spv" > "${spv%.spv}.json"
done
