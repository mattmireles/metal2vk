#include "metal_stdlib"
typedef __generic char2 m2v_V_char2;
typedef __generic char3 m2v_V_char3;
typedef __generic char4 m2v_V_char4;
typedef __generic char8 m2v_V_char8;
typedef __generic char16 m2v_V_char16;
typedef __generic uchar2 m2v_V_uchar2;
typedef __generic uchar3 m2v_V_uchar3;
typedef __generic uchar4 m2v_V_uchar4;
typedef __generic uchar8 m2v_V_uchar8;
typedef __generic uchar16 m2v_V_uchar16;
typedef __generic short2 m2v_V_short2;
typedef __generic short3 m2v_V_short3;
typedef __generic short4 m2v_V_short4;
typedef __generic short8 m2v_V_short8;
typedef __generic short16 m2v_V_short16;
typedef __generic ushort2 m2v_V_ushort2;
typedef __generic ushort3 m2v_V_ushort3;
typedef __generic ushort4 m2v_V_ushort4;
typedef __generic ushort8 m2v_V_ushort8;
typedef __generic ushort16 m2v_V_ushort16;
typedef __generic int2 m2v_V_int2;
typedef __generic int3 m2v_V_int3;
typedef __generic int4 m2v_V_int4;
typedef __generic int8 m2v_V_int8;
typedef __generic int16 m2v_V_int16;
typedef __generic uint2 m2v_V_uint2;
typedef __generic uint3 m2v_V_uint3;
typedef __generic uint4 m2v_V_uint4;
typedef __generic uint8 m2v_V_uint8;
typedef __generic uint16 m2v_V_uint16;
typedef __generic long2 m2v_V_long2;
typedef __generic long3 m2v_V_long3;
typedef __generic long4 m2v_V_long4;
typedef __generic long8 m2v_V_long8;
typedef __generic long16 m2v_V_long16;
typedef __generic ulong2 m2v_V_ulong2;
typedef __generic ulong3 m2v_V_ulong3;
typedef __generic ulong4 m2v_V_ulong4;
typedef __generic ulong8 m2v_V_ulong8;
typedef __generic ulong16 m2v_V_ulong16;
typedef __generic float2 m2v_V_float2;
typedef __generic float3 m2v_V_float3;
typedef __generic float4 m2v_V_float4;
typedef __generic float8 m2v_V_float8;
typedef __generic float16 m2v_V_float16;
typedef __generic half2 m2v_V_half2;
typedef __generic half3 m2v_V_half3;
typedef __generic half4 m2v_V_half4;
typedef __generic half8 m2v_V_half8;
typedef __generic half16 m2v_V_half16;
using namespace metal;
__kernel void rsqrt_precise(device const uint* in, device uint* out) {
  uint i = (uint)get_global_id(0);

  out[i] = as_type<uint>(precise::rsqrt(as_type<float>(in[i])));
}


#line 1 "m2v-wrapper"
