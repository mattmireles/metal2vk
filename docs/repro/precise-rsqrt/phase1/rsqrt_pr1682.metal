// Diagnostic only: the algorithm of clspv PR 1682 (non-native rsqrt -> 1.0 / sqrt(x)), written source-locally so the
// shim's unqualified and precise rsqrt are not touched. Scored, never adopted: two rounded operations (Vulkan sqrt is
// inherited from 1/inversesqrt, OpFDiv is 2.5 ulp) do not establish agreement with Metal's correctly rounded rsqrt.
#include <metal_stdlib>
using namespace metal;

[[kernel]] void rsqrt_pr1682(device const uint* in [[buffer(0)]], device uint* out [[buffer(1)]],
                             uint i [[thread_position_in_grid]]) {
  out[i] = as_type<uint>(1.0f / sqrt(as_type<float>(in[i])));
}
