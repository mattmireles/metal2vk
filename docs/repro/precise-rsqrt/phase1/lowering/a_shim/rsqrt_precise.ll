; ModuleID = '/Users/mm/.local/share/qween-p124/cache/tmp/13f9371ca47c12be-30865/ll/rsqrt_precise_metal__rsqrt_precise_39604995.ll'
source_filename = "/Users/mm/.local/share/qween-p124/cache/tmp/13f9371ca47c12be-30865/src/rsqrt_precise_metal__rsqrt_precise_39604995.cl"
target datalayout = "e-p:32:32-i64:64-v16:16-v24:32-v32:32-v48:64-v96:128-v192:256-v256:256-v512:512-v1024:1024-G1"
target triple = "spir"

; Function Attrs: convergent mustprogress norecurse nounwind
define dso_local spir_kernel void @rsqrt_precise(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1) #0 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %3 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %4 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %3
  %5 = load i32, ptr addrspace(1) %4, align 4
  %6 = bitcast i32 %5 to float
  %7 = sub i32 %5, 8388608
  %8 = icmp ult i32 %7, 2130706432
  %9 = zext i1 %8 to i8
  %. = select i1 %8, float %6, float 1.000000e+00
  %10 = call spir_func float @_Z5rsqrtf(float noundef %.) #3
  %11 = fmul float %., %10
  %12 = fneg float %.
  %13 = call spir_func float @_Z3fmafff(float noundef %12, float noundef %10, float noundef %11) #3
  %14 = fneg float %11
  %15 = call spir_func float @_Z3fmafff(float noundef %14, float noundef %10, float noundef 1.000000e+00) #3
  %16 = call spir_func float @_Z3fmafff(float noundef %13, float noundef %10, float noundef %15) #3
  %17 = fmul float 5.000000e-01, %10
  %18 = call spir_func float @_Z3fmafff(float noundef %17, float noundef %16, float noundef %10) #3
  %19 = and i32 %5, 2139095040
  %20 = icmp eq i32 %19, 0
  %21 = and i32 %5, -2147483648
  %22 = or i32 %21, 2139095040
  %23 = icmp eq i32 %5, 2139095040
  %24 = select i1 %23, i32 0, i32 2143289344
  %25 = select i1 %20, i32 %22, i32 %24
  %26 = bitcast float %18 to i32
  %27 = select i1 %8, i32 %26, i32 %25
  %28 = bitcast i32 %27 to float
  %29 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %3
  store i32 %27, ptr addrspace(1) %29, align 4
  ret void
}

; Function Attrs: alwaysinline convergent mustprogress norecurse nounwind
define dso_local spir_func void @__clang_ocl_kern_imp_rsqrt_precise(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1) #1 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %3 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %4 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %3
  %5 = load i32, ptr addrspace(1) %4, align 4
  %6 = bitcast i32 %5 to float
  %7 = sub i32 %5, 8388608
  %8 = icmp ult i32 %7, 2130706432
  %9 = zext i1 %8 to i8
  %. = select i1 %8, float %6, float 1.000000e+00
  %10 = call spir_func float @_Z5rsqrtf(float noundef %.) #3
  %11 = fmul float %., %10
  %12 = fneg float %.
  %13 = call spir_func float @_Z3fmafff(float noundef %12, float noundef %10, float noundef %11) #3
  %14 = fneg float %11
  %15 = call spir_func float @_Z3fmafff(float noundef %14, float noundef %10, float noundef 1.000000e+00) #3
  %16 = call spir_func float @_Z3fmafff(float noundef %13, float noundef %10, float noundef %15) #3
  %17 = fmul float 5.000000e-01, %10
  %18 = call spir_func float @_Z3fmafff(float noundef %17, float noundef %16, float noundef %10) #3
  %19 = and i32 %5, 2139095040
  %20 = icmp eq i32 %19, 0
  %21 = and i32 %5, -2147483648
  %22 = or i32 %21, 2139095040
  %23 = icmp eq i32 %5, 2139095040
  %24 = select i1 %23, i32 0, i32 2143289344
  %25 = select i1 %20, i32 %22, i32 %24
  %26 = bitcast float %18 to i32
  %27 = select i1 %8, i32 %26, i32 %25
  %28 = bitcast i32 %27 to float
  %29 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %3
  store i32 %27, ptr addrspace(1) %29, align 4
  ret void
}

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func i32 @_Z13get_global_idj(i32 noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func float @_Z5rsqrtf(float noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func float @_Z3fmafff(float noundef, float noundef, float noundef) #2

attributes #0 = { convergent mustprogress norecurse nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "uniform-work-group-size" }
attributes #1 = { alwaysinline convergent mustprogress norecurse nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "uniform-work-group-size" }
attributes #2 = { convergent nounwind willreturn memory(none) "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "uniform-work-group-size" }
attributes #3 = { convergent nounwind willreturn memory(none) "uniform-work-group-size" }

!opencl.ocl.version = !{!0}
!opencl.cxx.version = !{!1}
!opencl.spir.version = !{!0}
!llvm.module.flags = !{!2}
!llvm.ident = !{!3}

!0 = !{i32 3, i32 0}
!1 = !{i32 2021, i32 0}
!2 = !{i32 7, !"frame-pointer", i32 2}
!3 = !{!"clang version 24.0.0git (/Users/mm/.local/share/qween-p122/compiler/clspv/third_party/llvm/clang c4d9267a31897dd76b2aab5196b75bffb49e6846)"}
!4 = !{i32 1, i32 1}
!5 = !{!"none", !"none"}
!6 = !{!"uint*", !"uint*"}
!7 = !{!"const", !""}
!8 = !{!"in", !"out"}
