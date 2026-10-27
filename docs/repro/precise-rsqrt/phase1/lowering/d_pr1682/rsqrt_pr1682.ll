; ModuleID = '/Users/mm/.local/share/qween-p124/cache/tmp/688130d3bb56554e-30945/ll/rsqrt_pr1682_metal__rsqrt_pr1682_a4490cb2.ll'
source_filename = "/Users/mm/.local/share/qween-p124/cache/tmp/688130d3bb56554e-30945/src/rsqrt_pr1682_metal__rsqrt_pr1682_a4490cb2.cl"
target datalayout = "e-p:32:32-i64:64-v16:16-v24:32-v32:32-v48:64-v96:128-v192:256-v256:256-v512:512-v1024:1024-G1"
target triple = "spir"

; Function Attrs: convergent mustprogress norecurse nounwind
define dso_local spir_kernel void @rsqrt_pr1682(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1) #0 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %3 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %4 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %3
  %5 = load i32, ptr addrspace(1) %4, align 4
  %6 = bitcast i32 %5 to float
  %7 = call spir_func float @_Z4sqrtf(float noundef %6) #3, !fpmath !9
  %8 = fdiv float 1.000000e+00, %7, !fpmath !10
  %9 = bitcast float %8 to i32
  %10 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %3
  store i32 %9, ptr addrspace(1) %10, align 4
  ret void
}

; Function Attrs: alwaysinline convergent mustprogress norecurse nounwind
define dso_local spir_func void @__clang_ocl_kern_imp_rsqrt_pr1682(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1) #1 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %3 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %4 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %3
  %5 = load i32, ptr addrspace(1) %4, align 4
  %6 = bitcast i32 %5 to float
  %7 = call spir_func float @_Z4sqrtf(float noundef %6) #3, !fpmath !9
  %8 = fdiv float 1.000000e+00, %7, !fpmath !10
  %9 = bitcast float %8 to i32
  %10 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %3
  store i32 %9, ptr addrspace(1) %10, align 4
  ret void
}

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func i32 @_Z13get_global_idj(i32 noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func float @_Z4sqrtf(float noundef) #2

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
!9 = !{float 3.000000e+00}
!10 = !{float 2.500000e+00}
