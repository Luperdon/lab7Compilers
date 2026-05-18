; ModuleID = 'c:\Users\ilcat\source\repos\Laba7\lab\const_only.c'
source_filename = "c:\\Users\\ilcat\\source\\repos\\Laba7\\lab\\const_only.c"
target datalayout = "e-m:w-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-windows-msvc19.34.31937"

$"??_C@_08ENGNJJIA@6?4022e23?$AA@" = comdat any

@"??_C@_08ENGNJJIA@6?4022e23?$AA@" = linkonce_odr dso_local unnamed_addr constant [9 x i8] c"6.022e23\00", comdat, align 1

; Function Attrs: mustprogress nofree norecurse nounwind willreturn uwtable
define dso_local double @only_const() local_unnamed_addr #0 {
  %1 = tail call double @strtod(ptr noundef nonnull captures(none) @"??_C@_08ENGNJJIA@6?4022e23?$AA@", ptr noundef null)
  ret double %1
}

; Function Attrs: mustprogress nocallback nofree nounwind willreturn
declare dso_local double @strtod(ptr noundef readonly, ptr noundef captures(none)) local_unnamed_addr #1

attributes #0 = { mustprogress nofree norecurse nounwind willreturn uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nounwind willreturn "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }

!llvm.dbg.cu = !{!0}
!llvm.module.flags = !{!2, !3, !4, !5, !6}
!llvm.ident = !{!7}

!0 = distinct !DICompileUnit(language: DW_LANG_C11, file: !1, producer: "clang version 21.1.6", isOptimized: true, runtimeVersion: 0, emissionKind: NoDebug, splitDebugInlining: false, nameTableKind: None)
!1 = !DIFile(filename: "c:\\Users\\ilcat\\source\\repos\\Laba7\\lab\\const_only.c", directory: "C:\\Users\\ilcat\\source\\repos\\Laba7")
!2 = !{i32 2, !"Debug Info Version", i32 3}
!3 = !{i32 1, !"wchar_size", i32 2}
!4 = !{i32 8, !"PIC Level", i32 2}
!5 = !{i32 7, !"uwtable", i32 2}
!6 = !{i32 1, !"MaxTLSAlign", i32 65536}
!7 = !{!"clang version 21.1.6"}
