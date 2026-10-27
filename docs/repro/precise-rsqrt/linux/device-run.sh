#!/bin/bash
# Grandpa Vulkan device run for precise_rsqrt_fp32_boundaries. Holds /tmp/m1-gpu.lock via flock only for this script's duration.
R=$HOME/.local/share/qween-p124/run
cd "$R" || exit 9
V=$HOME/.local/share/qween-p122/runtime/validation/usr
for variant in system private validation_private; do
  mkdir -p out/$variant
  unset VK_DRIVER_FILES VK_LAYER_PATH VK_INSTANCE_LAYERS VK_KHRONOS_VALIDATION_LOG_FILENAME VK_KHRONOS_VALIDATION_DEBUG_ACTION
  case $variant in
    private|validation_private) export VK_DRIVER_FILES=/usr/lib/omarchy-mlx/vulkan/honeykrisp_icd.aarch64.json ;;
  esac
  if [ $variant = validation_private ]; then
    export VK_LAYER_PATH=$V/share/vulkan/explicit_layer.d LD_LIBRARY_PATH=$V/lib VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation
    export VK_KHRONOS_VALIDATION_LOG_FILENAME=$R/out/$variant/validation.log VK_KHRONOS_VALIDATION_DEBUG_ACTION=VK_DBG_LAYER_ACTION_LOG_MSG
  fi
  { date -u +%FT%TZ; uname -r; echo "VK_DRIVER_FILES=${VK_DRIVER_FILES:-}"; } > out/$variant/context.txt
  timeout 60 vulkaninfo > out/$variant/vulkaninfo.txt 2>&1; echo "$variant vulkaninfo rc=$?"
  M2V_STDERR_FILE=$R/out/$variant/runner-stderr.txt M2V_RSQRT_NATIVE=$R/native/native.safe_msl30.out.u32le.bin \
    timeout 180 python3 m2v-test.py out/$variant ./m2v-run spv precise_rsqrt_fp32_boundaries > out/$variant/m2v-test.log 2>&1; echo "$variant m2v-test rc=$?"
done
