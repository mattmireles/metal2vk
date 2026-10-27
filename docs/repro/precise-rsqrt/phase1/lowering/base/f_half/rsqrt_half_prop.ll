; ModuleID = '/Users/mm/.local/share/qween-p124/cache/tmp/0773d6328e94dddd-31718/ll/rsqrt_half_prop_metal__rsqrt_half_prop_6a6be61e.ll'
source_filename = "/Users/mm/.local/share/qween-p124/cache/tmp/0773d6328e94dddd-31718/src/rsqrt_half_prop_metal__rsqrt_half_prop_6a6be61e.cl"
target datalayout = "e-p:32:32-i64:64-v16:16-v24:32-v32:32-v48:64-v96:128-v192:256-v256:256-v512:512-v1024:1024-G1"
target triple = "spir"

; Function Attrs: convergent mustprogress norecurse nounwind
define dso_local spir_kernel void @rsqrt_half_prop(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1, ptr addrspace(1) noundef align 4 %2) #0 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %4 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %5 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %4
  %6 = load i32, ptr addrspace(1) %5, align 4
  %7 = bitcast i32 %6 to float
  %8 = call spir_func float @_Z5rsqrtf(float noundef %7) #3
  %9 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %4
  %10 = load i32, ptr addrspace(1) %9, align 4
  %11 = and i32 %10, 65535
  %12 = trunc i32 %11 to i16
  %13 = bitcast i16 %12 to half
  %14 = lshr i32 %10, 16
  %15 = trunc i32 %14 to i16
  %16 = bitcast i16 %15 to half
  %17 = fpext half %13 to float
  %18 = fmul float %17, %8
  %19 = fptrunc float %18 to half
  %20 = fmul half %16, %19
  %21 = bitcast half %19 to i16
  %22 = zext i16 %21 to i32
  %23 = bitcast half %20 to i16
  %24 = zext i16 %23 to i32
  %25 = shl i32 %24, 16
  %26 = or i32 %22, %25
  %27 = getelementptr inbounds nuw i32, ptr addrspace(1) %2, i32 %4
  store i32 %26, ptr addrspace(1) %27, align 4
  ret void
}

; Function Attrs: alwaysinline convergent mustprogress norecurse nounwind
define dso_local spir_func void @__clang_ocl_kern_imp_rsqrt_half_prop(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1, ptr addrspace(1) noundef align 4 %2) #1 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %4 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %5 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %4
  %6 = load i32, ptr addrspace(1) %5, align 4
  %7 = bitcast i32 %6 to float
  %8 = call spir_func float @_Z5rsqrtf(float noundef %7) #3
  %9 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %4
  %10 = load i32, ptr addrspace(1) %9, align 4
  %11 = and i32 %10, 65535
  %12 = trunc i32 %11 to i16
  %13 = bitcast i16 %12 to half
  %14 = lshr i32 %10, 16
  %15 = trunc i32 %14 to i16
  %16 = bitcast i16 %15 to half
  %17 = fpext half %13 to float
  %18 = fmul float %17, %8
  %19 = fptrunc float %18 to half
  %20 = fmul half %16, %19
  %21 = bitcast half %19 to i16
  %22 = zext i16 %21 to i32
  %23 = bitcast half %20 to i16
  %24 = zext i16 %23 to i32
  %25 = shl i32 %24, 16
  %26 = or i32 %22, %25
  %27 = getelementptr inbounds nuw i32, ptr addrspace(1) %2, i32 %4
  store i32 %26, ptr addrspace(1) %27, align 4
  ret void
}

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func i32 @_Z13get_global_idj(i32 noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func float @_Z5rsqrtf(float noundef) #2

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
!4 = !{i32 1, i32 1, i32 1}
!5 = !{!"none", !"none", !"none"}
!6 = !{!"uint*", !"uint*", !"uint*"}
!7 = !{!"const", !"const", !""}
!8 = !{!"s", !"xw", !"out"}
