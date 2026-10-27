; ModuleID = '/Users/mm/.local/share/qween-p124/metal2vk/cases/precise_rsqrt/rsqrt_direct.cl'
source_filename = "/Users/mm/.local/share/qween-p124/metal2vk/cases/precise_rsqrt/rsqrt_direct.cl"
target datalayout = "e-p:32:32-i64:64-v16:16-v24:32-v32:32-v48:64-v96:128-v192:256-v256:256-v512:512-v1024:1024-G1"
target triple = "spir"

; Function Attrs: convergent mustprogress noinline norecurse nounwind
define dso_local spir_kernel void @rsqrt_direct(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1) #0 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %3 = alloca ptr addrspace(1), align 4
  %4 = alloca ptr addrspace(1), align 4
  %5 = alloca i32, align 4
  %6 = alloca ptr addrspace(1), align 4
  %7 = alloca ptr addrspace(1), align 4
  store ptr addrspace(1) %0, ptr %6, align 4
  store ptr addrspace(1) %1, ptr %7, align 4
  %8 = load ptr addrspace(1), ptr %6, align 4
  %9 = load ptr addrspace(1), ptr %7, align 4
  store ptr addrspace(1) %8, ptr %3, align 4
  store ptr addrspace(1) %9, ptr %4, align 4
  %10 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  store i32 %10, ptr %5, align 4
  %11 = load ptr addrspace(1), ptr %3, align 4
  %12 = load i32, ptr %5, align 4
  %13 = getelementptr inbounds nuw i32, ptr addrspace(1) %11, i32 %12
  %14 = load i32, ptr addrspace(1) %13, align 4
  %15 = bitcast i32 %14 to float
  %16 = call spir_func float @_Z5rsqrtf(float noundef %15) #3
  %17 = bitcast float %16 to i32
  %18 = load ptr addrspace(1), ptr %4, align 4
  %19 = load i32, ptr %5, align 4
  %20 = getelementptr inbounds nuw i32, ptr addrspace(1) %18, i32 %19
  store i32 %17, ptr addrspace(1) %20, align 4
  ret void
}

; Function Attrs: alwaysinline convergent mustprogress norecurse nounwind
define dso_local spir_func void @__clang_ocl_kern_imp_rsqrt_direct(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1) #1 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %3 = alloca ptr addrspace(1), align 4
  %4 = alloca ptr addrspace(1), align 4
  %5 = alloca i32, align 4
  store ptr addrspace(1) %0, ptr %3, align 4
  store ptr addrspace(1) %1, ptr %4, align 4
  %6 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  store i32 %6, ptr %5, align 4
  %7 = load ptr addrspace(1), ptr %3, align 4
  %8 = load i32, ptr %5, align 4
  %9 = getelementptr inbounds nuw i32, ptr addrspace(1) %7, i32 %8
  %10 = load i32, ptr addrspace(1) %9, align 4
  %11 = bitcast i32 %10 to float
  %12 = call spir_func float @_Z5rsqrtf(float noundef %11) #3
  %13 = bitcast float %12 to i32
  %14 = load ptr addrspace(1), ptr %4, align 4
  %15 = load i32, ptr %5, align 4
  %16 = getelementptr inbounds nuw i32, ptr addrspace(1) %14, i32 %15
  store i32 %13, ptr addrspace(1) %16, align 4
  ret void
}

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func i32 @_Z13get_global_idj(i32 noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func float @_Z5rsqrtf(float noundef) #2

attributes #0 = { convergent mustprogress noinline norecurse nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "uniform-work-group-size" }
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
