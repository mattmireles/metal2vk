; ModuleID = '/Users/mm/.local/share/qween-p124/cache/tmp/bab03f1c1fbde988-31009/ll/rsqrt_half_prop_metal__rsqrt_half_prop_6a6be61e.ll'
source_filename = "/Users/mm/.local/share/qween-p124/cache/tmp/bab03f1c1fbde988-31009/src/rsqrt_half_prop_metal__rsqrt_half_prop_6a6be61e.cl"
target datalayout = "e-p:32:32-i64:64-v16:16-v24:32-v32:32-v48:64-v96:128-v192:256-v256:256-v512:512-v1024:1024-G1"
target triple = "spir"

; Function Attrs: convergent mustprogress norecurse nounwind
define dso_local spir_kernel void @rsqrt_half_prop(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1, ptr addrspace(1) noundef align 4 %2) #0 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %4 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %5 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %4
  %6 = load i32, ptr addrspace(1) %5, align 4
  %7 = bitcast i32 %6 to float
  %8 = sub i32 %6, 8388608
  %9 = icmp ult i32 %8, 2130706432
  %10 = zext i1 %9 to i8
  %. = select i1 %9, float %7, float 1.000000e+00
  %11 = call spir_func float @_Z5rsqrtf(float noundef %.) #3
  %12 = fmul float %., %11
  %13 = fneg float %.
  %14 = call spir_func float @_Z3fmafff(float noundef %13, float noundef %11, float noundef %12) #3
  %15 = fneg float %12
  %16 = call spir_func float @_Z3fmafff(float noundef %15, float noundef %11, float noundef 1.000000e+00) #3
  %17 = call spir_func float @_Z3fmafff(float noundef %14, float noundef %11, float noundef %16) #3
  %18 = fmul float 5.000000e-01, %11
  %19 = call spir_func float @_Z3fmafff(float noundef %18, float noundef %17, float noundef %11) #3
  %20 = and i32 %6, 2139095040
  %21 = icmp eq i32 %20, 0
  %22 = and i32 %6, -2147483648
  %23 = or i32 %22, 2139095040
  %24 = icmp eq i32 %6, 2139095040
  %25 = select i1 %24, i32 0, i32 2143289344
  %26 = select i1 %21, i32 %23, i32 %25
  %27 = bitcast float %19 to i32
  %28 = select i1 %9, i32 %27, i32 %26
  %29 = bitcast i32 %28 to float
  %30 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %4
  %31 = load i32, ptr addrspace(1) %30, align 4
  %32 = and i32 %31, 65535
  %33 = trunc i32 %32 to i16
  %34 = bitcast i16 %33 to half
  %35 = lshr i32 %31, 16
  %36 = trunc i32 %35 to i16
  %37 = bitcast i16 %36 to half
  %38 = fpext half %34 to float
  %39 = fmul float %38, %29
  %40 = fptrunc float %39 to half
  %41 = fmul half %37, %40
  %42 = bitcast half %40 to i16
  %43 = zext i16 %42 to i32
  %44 = bitcast half %41 to i16
  %45 = zext i16 %44 to i32
  %46 = shl i32 %45, 16
  %47 = or i32 %43, %46
  %48 = getelementptr inbounds nuw i32, ptr addrspace(1) %2, i32 %4
  store i32 %47, ptr addrspace(1) %48, align 4
  ret void
}

; Function Attrs: alwaysinline convergent mustprogress norecurse nounwind
define dso_local spir_func void @__clang_ocl_kern_imp_rsqrt_half_prop(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1, ptr addrspace(1) noundef align 4 %2) #1 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %4 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %5 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %4
  %6 = load i32, ptr addrspace(1) %5, align 4
  %7 = bitcast i32 %6 to float
  %8 = sub i32 %6, 8388608
  %9 = icmp ult i32 %8, 2130706432
  %10 = zext i1 %9 to i8
  %. = select i1 %9, float %7, float 1.000000e+00
  %11 = call spir_func float @_Z5rsqrtf(float noundef %.) #3
  %12 = fmul float %., %11
  %13 = fneg float %.
  %14 = call spir_func float @_Z3fmafff(float noundef %13, float noundef %11, float noundef %12) #3
  %15 = fneg float %12
  %16 = call spir_func float @_Z3fmafff(float noundef %15, float noundef %11, float noundef 1.000000e+00) #3
  %17 = call spir_func float @_Z3fmafff(float noundef %14, float noundef %11, float noundef %16) #3
  %18 = fmul float 5.000000e-01, %11
  %19 = call spir_func float @_Z3fmafff(float noundef %18, float noundef %17, float noundef %11) #3
  %20 = and i32 %6, 2139095040
  %21 = icmp eq i32 %20, 0
  %22 = and i32 %6, -2147483648
  %23 = or i32 %22, 2139095040
  %24 = icmp eq i32 %6, 2139095040
  %25 = select i1 %24, i32 0, i32 2143289344
  %26 = select i1 %21, i32 %23, i32 %25
  %27 = bitcast float %19 to i32
  %28 = select i1 %9, i32 %27, i32 %26
  %29 = bitcast i32 %28 to float
  %30 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %4
  %31 = load i32, ptr addrspace(1) %30, align 4
  %32 = and i32 %31, 65535
  %33 = trunc i32 %32 to i16
  %34 = bitcast i16 %33 to half
  %35 = lshr i32 %31, 16
  %36 = trunc i32 %35 to i16
  %37 = bitcast i16 %36 to half
  %38 = fpext half %34 to float
  %39 = fmul float %38, %29
  %40 = fptrunc float %39 to half
  %41 = fmul half %37, %40
  %42 = bitcast half %40 to i16
  %43 = zext i16 %42 to i32
  %44 = bitcast half %41 to i16
  %45 = zext i16 %44 to i32
  %46 = shl i32 %45, 16
  %47 = or i32 %43, %46
  %48 = getelementptr inbounds nuw i32, ptr addrspace(1) %2, i32 %4
  store i32 %47, ptr addrspace(1) %48, align 4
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
!4 = !{i32 1, i32 1, i32 1}
!5 = !{!"none", !"none", !"none"}
!6 = !{!"uint*", !"uint*", !"uint*"}
!7 = !{!"const", !"const", !""}
!8 = !{!"s", !"xw", !"out"}
