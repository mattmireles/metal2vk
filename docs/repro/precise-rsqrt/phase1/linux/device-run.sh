#!/bin/bash
# Grandpa Vulkan device run for the Phase 1 precise-rsqrt cases, one m2v-test.py process per case so each exit code is
# recorded. Run under: flock -w 900 /tmp/m1-gpu.lock bash device-run.sh. The lock is held only for this script.
# Staged in R: m2v-test.py, m2v_rsqrt_corpus.py, cases/precise_rsqrt, the Irvine file, m2v-run, and lower.sh's output as spv.
# Every case exit code is printed and appended to $R/case-exit-codes.txt. The script exits 1 if any of them is non-zero.
R=$HOME/.local/share/qween-p124/run-p1
cd "$R" || exit 9
V=$HOME/.local/share/qween-p122/runtime/validation/usr
fail=0
: > "$R/case-exit-codes.txt"
for variant in private system validation_private; do
  unset VK_DRIVER_FILES VK_LAYER_PATH VK_INSTANCE_LAYERS VK_KHRONOS_VALIDATION_LOG_FILENAME VK_KHRONOS_VALIDATION_DEBUG_ACTION
  [ $variant != system ] && export VK_DRIVER_FILES=/usr/lib/omarchy-mlx/vulkan/honeykrisp_icd.aarch64.json
  if [ $variant = validation_private ]; then
    export VK_LAYER_PATH=$V/share/vulkan/explicit_layer.d LD_LIBRARY_PATH=$V/lib VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation
    export VK_KHRONOS_VALIDATION_LOG_FILENAME=$R/out/$variant/validation.log VK_KHRONOS_VALIDATION_DEBUG_ACTION=VK_DBG_LAYER_ACTION_LOG_MSG
    mkdir -p out/$variant && : > out/$variant/validation.log
  fi
  for case in precise_rsqrt_fp32_boundaries precise_rsqrt_fp32_old_fail_new_pass precise_rsqrt_fp32_special_values \
              precise_rsqrt_fp32_rounding_boundaries precise_rsqrt_scoped_math_unchanged; do
    o=out/$variant/$case
    mkdir -p $o
    { date -u +%FT%TZ; uname -r; echo "VK_DRIVER_FILES=${VK_DRIVER_FILES:-}"; } > $o/context.txt
    M2V_STDERR_FILE=$R/$o/runner-stderr.txt M2V_RSQRT_NATIVE=$R/docs/repro/precise-rsqrt/native-irvine/native.safe_msl30.out.u32le.bin \
      timeout 300 python3 m2v-test.py $o ./m2v-run spv $case > $o/m2v-test.log 2>&1
    rc=$?
    printf '%s %s rc=%s\n' "$variant" "$case" "$rc" | tee -a "$R/case-exit-codes.txt"
    [ "$rc" -eq 0 ] || fail=1
  done
done
exit "$fail"
