; ModuleID = '/Users/mm/.local/share/qween-p124/cache/tmp/efb149ffa36c77f8-30972/ll/rsqrt_scope_metal__rsqrt_scope_27fdd9b7.ll'
source_filename = "/Users/mm/.local/share/qween-p124/cache/tmp/efb149ffa36c77f8-30972/src/rsqrt_scope_metal__rsqrt_scope_27fdd9b7.cl"
target datalayout = "e-p:32:32-i64:64-v16:16-v24:32-v32:32-v48:64-v96:128-v192:256-v256:256-v512:512-v1024:1024-G1"
target triple = "spir"

; Function Attrs: convergent mustprogress norecurse nounwind
define dso_local spir_kernel void @rsqrt_scope(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1, ptr addrspace(1) noundef align 4 %2, ptr addrspace(1) noundef align 4 %3, ptr addrspace(1) noundef align 4 %4, ptr addrspace(1) noundef align 4 %5) #0 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %7 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %8 = and i32 %7, -4
  %9 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %7
  %10 = load i32, ptr addrspace(1) %9, align 4
  %11 = bitcast i32 %10 to float
  %12 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %8
  %13 = load i32, ptr addrspace(1) %12, align 4
  %14 = bitcast i32 %13 to float
  %15 = add i32 %8, 1
  %16 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %15
  %17 = load i32, ptr addrspace(1) %16, align 4
  %18 = bitcast i32 %17 to float
  %19 = add i32 %8, 2
  %20 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %19
  %21 = load i32, ptr addrspace(1) %20, align 4
  %22 = bitcast i32 %21 to float
  %23 = add i32 %8, 3
  %24 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %23
  %25 = load i32, ptr addrspace(1) %24, align 4
  %26 = bitcast i32 %25 to float
  %27 = insertelement <4 x float> poison, float %14, i32 0
  %28 = insertelement <4 x float> %27, float %18, i32 1
  %29 = insertelement <4 x float> %28, float %22, i32 2
  %30 = insertelement <4 x float> %29, float %26, i32 3
  %31 = xor i32 %8, 4
  %32 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %31
  %33 = load i32, ptr addrspace(1) %32, align 4
  %34 = bitcast i32 %33 to float
  %35 = add i32 %31, 1
  %36 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %35
  %37 = load i32, ptr addrspace(1) %36, align 4
  %38 = bitcast i32 %37 to float
  %39 = add i32 %31, 2
  %40 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %39
  %41 = load i32, ptr addrspace(1) %40, align 4
  %42 = bitcast i32 %41 to float
  %43 = add i32 %31, 3
  %44 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %43
  %45 = load i32, ptr addrspace(1) %44, align 4
  %46 = bitcast i32 %45 to float
  %47 = insertelement <4 x float> poison, float %34, i32 0
  %48 = insertelement <4 x float> %47, float %38, i32 1
  %49 = insertelement <4 x float> %48, float %42, i32 2
  %50 = insertelement <4 x float> %49, float %46, i32 3
  %51 = call spir_func float @_Z5rsqrtf(float noundef %11) #3
  %52 = bitcast float %51 to i32
  %53 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %7
  store i32 %52, ptr addrspace(1) %53, align 4
  %54 = call spir_func <4 x float> @_Z5rsqrtDv4_f(<4 x float> noundef %30) #3
  %55 = and i32 %7, 3
  %56 = extractelement <4 x float> %54, i32 %55
  %57 = bitcast float %56 to i32
  %58 = getelementptr inbounds nuw i32, ptr addrspace(1) %2, i32 %7
  store i32 %57, ptr addrspace(1) %58, align 4
  %59 = call spir_func float @_Z12native_rsqrtf(float noundef %11) #3
  %60 = bitcast float %59 to i32
  %61 = getelementptr inbounds nuw i32, ptr addrspace(1) %3, i32 %7
  store i32 %60, ptr addrspace(1) %61, align 4
  %62 = xor i32 %7, 1
  %63 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %62
  %64 = load i32, ptr addrspace(1) %63, align 4
  %65 = bitcast i32 %64 to float
  %66 = xor i32 %7, 2
  %67 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %66
  %68 = load i32, ptr addrspace(1) %67, align 4
  %69 = bitcast i32 %68 to float
  %70 = call spir_func float @_Z3fmafff(float noundef %11, float noundef %65, float noundef %69) #3
  %71 = bitcast float %70 to i32
  %72 = getelementptr inbounds nuw i32, ptr addrspace(1) %4, i32 %7
  store i32 %71, ptr addrspace(1) %72, align 4
  %73 = shufflevector <4 x float> %30, <4 x float> poison, <4 x i32> <i32 3, i32 2, i32 1, i32 0>
  %74 = call spir_func <4 x float> @_Z3fmaDv4_fS_S_(<4 x float> noundef %30, <4 x float> noundef %50, <4 x float> noundef %73) #3
  %75 = extractelement <4 x float> %74, i32 %55
  %76 = bitcast float %75 to i32
  %77 = getelementptr inbounds nuw i32, ptr addrspace(1) %5, i32 %7
  store i32 %76, ptr addrspace(1) %77, align 4
  ret void
}

; Function Attrs: alwaysinline convergent mustprogress norecurse nounwind
define dso_local spir_func void @__clang_ocl_kern_imp_rsqrt_scope(ptr addrspace(1) noundef align 4 %0, ptr addrspace(1) noundef align 4 %1, ptr addrspace(1) noundef align 4 %2, ptr addrspace(1) noundef align 4 %3, ptr addrspace(1) noundef align 4 %4, ptr addrspace(1) noundef align 4 %5) #1 !kernel_arg_addr_space !4 !kernel_arg_access_qual !5 !kernel_arg_type !6 !kernel_arg_base_type !6 !kernel_arg_type_qual !7 !kernel_arg_name !8 {
  %7 = call spir_func i32 @_Z13get_global_idj(i32 noundef 0) #3
  %8 = and i32 %7, -4
  %9 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %7
  %10 = load i32, ptr addrspace(1) %9, align 4
  %11 = bitcast i32 %10 to float
  %12 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %8
  %13 = load i32, ptr addrspace(1) %12, align 4
  %14 = bitcast i32 %13 to float
  %15 = add i32 %8, 1
  %16 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %15
  %17 = load i32, ptr addrspace(1) %16, align 4
  %18 = bitcast i32 %17 to float
  %19 = add i32 %8, 2
  %20 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %19
  %21 = load i32, ptr addrspace(1) %20, align 4
  %22 = bitcast i32 %21 to float
  %23 = add i32 %8, 3
  %24 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %23
  %25 = load i32, ptr addrspace(1) %24, align 4
  %26 = bitcast i32 %25 to float
  %27 = insertelement <4 x float> poison, float %14, i32 0
  %28 = insertelement <4 x float> %27, float %18, i32 1
  %29 = insertelement <4 x float> %28, float %22, i32 2
  %30 = insertelement <4 x float> %29, float %26, i32 3
  %31 = xor i32 %8, 4
  %32 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %31
  %33 = load i32, ptr addrspace(1) %32, align 4
  %34 = bitcast i32 %33 to float
  %35 = add i32 %31, 1
  %36 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %35
  %37 = load i32, ptr addrspace(1) %36, align 4
  %38 = bitcast i32 %37 to float
  %39 = add i32 %31, 2
  %40 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %39
  %41 = load i32, ptr addrspace(1) %40, align 4
  %42 = bitcast i32 %41 to float
  %43 = add i32 %31, 3
  %44 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %43
  %45 = load i32, ptr addrspace(1) %44, align 4
  %46 = bitcast i32 %45 to float
  %47 = insertelement <4 x float> poison, float %34, i32 0
  %48 = insertelement <4 x float> %47, float %38, i32 1
  %49 = insertelement <4 x float> %48, float %42, i32 2
  %50 = insertelement <4 x float> %49, float %46, i32 3
  %51 = call spir_func float @_Z5rsqrtf(float noundef %11) #3
  %52 = bitcast float %51 to i32
  %53 = getelementptr inbounds nuw i32, ptr addrspace(1) %1, i32 %7
  store i32 %52, ptr addrspace(1) %53, align 4
  %54 = call spir_func <4 x float> @_Z5rsqrtDv4_f(<4 x float> noundef %30) #3
  %55 = and i32 %7, 3
  %56 = extractelement <4 x float> %54, i32 %55
  %57 = bitcast float %56 to i32
  %58 = getelementptr inbounds nuw i32, ptr addrspace(1) %2, i32 %7
  store i32 %57, ptr addrspace(1) %58, align 4
  %59 = call spir_func float @_Z12native_rsqrtf(float noundef %11) #3
  %60 = bitcast float %59 to i32
  %61 = getelementptr inbounds nuw i32, ptr addrspace(1) %3, i32 %7
  store i32 %60, ptr addrspace(1) %61, align 4
  %62 = xor i32 %7, 1
  %63 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %62
  %64 = load i32, ptr addrspace(1) %63, align 4
  %65 = bitcast i32 %64 to float
  %66 = xor i32 %7, 2
  %67 = getelementptr inbounds nuw i32, ptr addrspace(1) %0, i32 %66
  %68 = load i32, ptr addrspace(1) %67, align 4
  %69 = bitcast i32 %68 to float
  %70 = call spir_func float @_Z3fmafff(float noundef %11, float noundef %65, float noundef %69) #3
  %71 = bitcast float %70 to i32
  %72 = getelementptr inbounds nuw i32, ptr addrspace(1) %4, i32 %7
  store i32 %71, ptr addrspace(1) %72, align 4
  %73 = shufflevector <4 x float> %30, <4 x float> poison, <4 x i32> <i32 3, i32 2, i32 1, i32 0>
  %74 = call spir_func <4 x float> @_Z3fmaDv4_fS_S_(<4 x float> noundef %30, <4 x float> noundef %50, <4 x float> noundef %73) #3
  %75 = extractelement <4 x float> %74, i32 %55
  %76 = bitcast float %75 to i32
  %77 = getelementptr inbounds nuw i32, ptr addrspace(1) %5, i32 %7
  store i32 %76, ptr addrspace(1) %77, align 4
  ret void
}

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func i32 @_Z13get_global_idj(i32 noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func float @_Z5rsqrtf(float noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func <4 x float> @_Z5rsqrtDv4_f(<4 x float> noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func float @_Z3fmafff(float noundef, float noundef, float noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func <4 x float> @_Z3fmaDv4_fS_S_(<4 x float> noundef, <4 x float> noundef, <4 x float> noundef) #2

; Function Attrs: convergent nounwind willreturn memory(none)
declare dso_local spir_func float @_Z12native_rsqrtf(float noundef) #2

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
!4 = !{i32 1, i32 1, i32 1, i32 1, i32 1, i32 1}
!5 = !{!"none", !"none", !"none", !"none", !"none", !"none"}
!6 = !{!"uint*", !"uint*", !"uint*", !"uint*", !"uint*", !"uint*"}
!7 = !{!"const", !"", !"", !"", !"", !""}
!8 = !{!"in", !"unq", !"unq4", !"fst", !"fm", !"fm4"}
