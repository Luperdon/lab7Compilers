; ModuleID = 'C:\Users\ilcat\source\repos\Laba7\lab\scientific_notation.c'
source_filename = "C:\\Users\\ilcat\\source\\repos\\Laba7\\lab\\scientific_notation.c"
target datalayout = "e-m:w-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-windows-msvc19.34.31937"

$printf = comdat any

$__local_stdio_printf_options = comdat any

$"??_C@_07GEEMHEDB@1?423e?94?$AA@" = comdat any

$"??_C@_07EAAKAGMG@3?414e?$CL2?$AA@" = comdat any

$"??_C@_05EPMANPH@2?45e3?$AA@" = comdat any

$"??_C@_0N@IFKCGBJK@?$CFg?5?$CFg?5?$CFg?5?$CFg?6?$AA@" = comdat any

@"??_C@_07GEEMHEDB@1?423e?94?$AA@" = linkonce_odr dso_local unnamed_addr constant [8 x i8] c"1.23e-4\00", comdat, align 1
@"??_C@_07EAAKAGMG@3?414e?$CL2?$AA@" = linkonce_odr dso_local unnamed_addr constant [8 x i8] c"3.14e+2\00", comdat, align 1
@"??_C@_05EPMANPH@2?45e3?$AA@" = linkonce_odr dso_local unnamed_addr constant [6 x i8] c"2.5e3\00", comdat, align 1
@"??_C@_0N@IFKCGBJK@?$CFg?5?$CFg?5?$CFg?5?$CFg?6?$AA@" = linkonce_odr dso_local unnamed_addr constant [13 x i8] c"%g %g %g %g\0A\00", comdat, align 1
@__local_stdio_printf_options._OptionsStorage = internal global i64 0, align 8

; Function Attrs: nounwind uwtable
define dso_local double @parse_runtime(ptr noundef %0) local_unnamed_addr #0 {
  %2 = tail call double @strtod(ptr noundef %0, ptr noundef null) #7
  ret double %2
}

declare dso_local double @strtod(ptr noundef, ptr noundef) local_unnamed_addr #1

; Function Attrs: nounwind uwtable
define dso_local double @parse_const() local_unnamed_addr #0 {
  %1 = tail call double @strtod(ptr noundef nonnull @"??_C@_07GEEMHEDB@1?423e?94?$AA@", ptr noundef null) #7
  ret double %1
}

; Function Attrs: nounwind uwtable
define dso_local double @parse_atof(ptr noundef %0) local_unnamed_addr #0 {
  %2 = tail call double @atof(ptr noundef %0) #7
  ret double %2
}

declare dso_local double @atof(ptr noundef) local_unnamed_addr #1

; Function Attrs: mustprogress nofree norecurse nosync nounwind willreturn memory(none) uwtable
define dso_local noundef double @literal_scientific() local_unnamed_addr #2 {
  ret double 1.230000e-04
}

; Function Attrs: nounwind uwtable
define dso_local noundef i32 @main(i32 noundef %0, ptr noundef readonly captures(none) %1) local_unnamed_addr #0 {
  %3 = icmp sgt i32 %0, 1
  br i1 %3, label %4, label %7

4:                                                ; preds = %2
  %5 = getelementptr inbounds nuw i8, ptr %1, i64 8
  %6 = load ptr, ptr %5, align 8
  br label %7

7:                                                ; preds = %2, %4
  %8 = phi ptr [ %6, %4 ], [ @"??_C@_07EAAKAGMG@3?414e?$CL2?$AA@", %2 ]
  %9 = tail call double @strtod(ptr noundef %8, ptr noundef null) #7
  %10 = tail call double @strtod(ptr noundef nonnull @"??_C@_07GEEMHEDB@1?423e?94?$AA@", ptr noundef null) #7
  %11 = tail call double @atof(ptr noundef nonnull @"??_C@_05EPMANPH@2?45e3?$AA@") #7
  %12 = tail call i32 (ptr, ...) @printf(ptr noundef nonnull @"??_C@_0N@IFKCGBJK@?$CFg?5?$CFg?5?$CFg?5?$CFg?6?$AA@", double noundef %9, double noundef %10, double noundef %11, double noundef 1.230000e-04) #8
  ret i32 0
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: inlinehint nounwind uwtable
define linkonce_odr dso_local i32 @printf(ptr noundef %0, ...) local_unnamed_addr #4 comdat {
  %2 = alloca ptr, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #9
  call void @llvm.va_start.p0(ptr nonnull %2)
  %3 = load ptr, ptr %2, align 8
  %4 = call ptr @__acrt_iob_func(i32 noundef 1) #7
  %5 = call ptr @__local_stdio_printf_options() #8
  %6 = load i64, ptr %5, align 8
  %7 = call i32 @__stdio_common_vfprintf(i64 noundef %6, ptr noundef %4, ptr noundef %0, ptr noundef null, ptr noundef %3) #7
  call void @llvm.va_end.p0(ptr nonnull %2)
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #9
  ret i32 %7
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn
declare void @llvm.va_start.p0(ptr) #5

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn
declare void @llvm.va_end.p0(ptr) #5

; Function Attrs: noinline nounwind uwtable
define linkonce_odr dso_local ptr @__local_stdio_printf_options() local_unnamed_addr #6 comdat {
  ret ptr @__local_stdio_printf_options._OptionsStorage
}

declare dso_local ptr @__acrt_iob_func(i32 noundef) local_unnamed_addr #1

declare dso_local i32 @__stdio_common_vfprintf(i64 noundef, ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #1

attributes #0 = { nounwind uwtable "min-legal-vector-width"="0" "no-builtins" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { "no-builtins" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nofree norecurse nosync nounwind willreturn memory(none) uwtable "min-legal-vector-width"="0" "no-builtins" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #4 = { inlinehint nounwind uwtable "min-legal-vector-width"="0" "no-builtins" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { mustprogress nocallback nofree nosync nounwind willreturn }
attributes #6 = { noinline nounwind uwtable "min-legal-vector-width"="0" "no-builtins" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #7 = { nobuiltin nounwind "no-builtins" }
attributes #8 = { nobuiltin "no-builtins" }
attributes #9 = { nounwind }

!llvm.dbg.cu = !{!0}
!llvm.module.flags = !{!2, !3, !4, !5, !6}
!llvm.ident = !{!7}

!0 = distinct !DICompileUnit(language: DW_LANG_C11, file: !1, producer: "clang version 21.1.6", isOptimized: true, runtimeVersion: 0, emissionKind: NoDebug, splitDebugInlining: false, nameTableKind: None)
!1 = !DIFile(filename: "C:\\Users\\ilcat\\source\\repos\\Laba7\\lab\\scientific_notation.c", directory: "C:\\Users\\ilcat\\source\\repos\\Laba7\\lab")
!2 = !{i32 2, !"Debug Info Version", i32 3}
!3 = !{i32 1, !"wchar_size", i32 2}
!4 = !{i32 8, !"PIC Level", i32 2}
!5 = !{i32 7, !"uwtable", i32 2}
!6 = !{i32 1, !"MaxTLSAlign", i32 65536}
!7 = !{!"clang version 21.1.6"}
