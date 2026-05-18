# Lab 7: AST, LLVM IR, CFG, strtod analysis
$ErrorActionPreference = "Stop"
$LLVM = if ($env:LLVM_BIN) { $env:LLVM_BIN } else { "D:\Dev\LLVM\bin" }
$env:PATH = "$LLVM;$env:PATH"

$Root = $PSScriptRoot
$Out = Join-Path $Root "output"
New-Item -ItemType Directory -Force -Path $Out | Out-Null

$Src = Join-Path $Root "scientific_notation.c"
$Cpp = Join-Path $Root "stod_test.cpp"

Write-Host "=== Clang ===" -ForegroundColor Cyan
clang --version

Write-Host "`n=== 1. AST (snippet) ===" -ForegroundColor Cyan
$astFile = Join-Path $Out "ast_dump.txt"
clang -Xclang -ast-dump -fsyntax-only $Src 2>&1 | Out-File -Encoding utf8 $astFile
Get-Content $astFile | Select-String -Pattern "strtod|CallExpr|FloatingLiteral|main" | Select-Object -First 25

Write-Host "`n=== 2. LLVM IR -O0 / -O2 ===" -ForegroundColor Cyan
clang -S -emit-llvm -O0 $Src -o (Join-Path $Out "ir_O0.ll")
clang -S -emit-llvm -O2 $Src -o (Join-Path $Out "ir_O2.ll")
clang -S -emit-llvm -O2 $Src -fno-builtin -o (Join-Path $Out "ir_O2_nobuiltin.ll")

Write-Host "`n--- strtod / atof in IR ---" -ForegroundColor Yellow
foreach ($f in @("ir_O0.ll", "ir_O2.ll", "ir_O2_nobuiltin.ll")) {
    Write-Host ">> $f"
    Select-String -Path (Join-Path $Out $f) -Pattern '@strtod|@atof|ret double [0-9]' | ForEach-Object { $_.Line.Trim() }
}

Write-Host "`n=== 3. C++ std::stod (-O2) ===" -ForegroundColor Cyan
clang++ -S -emit-llvm -O2 $Cpp -o (Join-Path $Out "stod_O2.ll")
Select-String -Path (Join-Path $Out "stod_O2.ll") -Pattern 'strtod|stod|invoke|ret double' | Select-Object -First 15

Write-Host "`n=== 4. CFG (IR -> dot -> png) ===" -ForegroundColor Cyan
$pyCmd = $null
if (Get-Command py -ErrorAction SilentlyContinue) { $pyCmd = @("py", "-3") }
elseif (Get-Command python -ErrorAction SilentlyContinue) { $pyCmd = @("python") }
if ($pyCmd) {
    $cfgScript = Join-Path $Root "llvm_ir_cfg.py"
    & $pyCmd[0] $pyCmd[1] $cfgScript (Join-Path $Out "ir_O2.ll") "main" (Join-Path $Out "cfg_main.dot")
    & $pyCmd[0] $pyCmd[1] $cfgScript (Join-Path $Out "ir_O2.ll") "parse_const" (Join-Path $Out "cfg_parse_const.dot")
    dot -Tpng (Join-Path $Out "cfg_main.dot") -o (Join-Path $Out "cfg_main.png")
    dot -Tpng (Join-Path $Out "cfg_parse_const.dot") -o (Join-Path $Out "cfg_parse_const.png")
    Write-Host "CFG written: output/cfg_main.png, output/cfg_parse_const.png"
} else {
    Write-Host "Python not found - skip CFG."
}

$optExe = Join-Path $LLVM "opt.exe"
if (Test-Path $optExe) {
    Write-Host "`n=== 5. opt passes ===" -ForegroundColor Cyan
    & $optExe -passes='instcombine,libcall' -S (Join-Path $Out "ir_O2.ll") -o (Join-Path $Out "ir_O2_opt.ll")
    Select-String -Path (Join-Path $Out "ir_O2_opt.ll") -Pattern 'strtod|ret double'
} else {
    Write-Host "`n=== 5. opt.exe not in $LLVM ===" -ForegroundColor DarkYellow
    Write-Host "Install full LLVM distribution (opt tool)."
}

$imgScript = Join-Path $Root "make_readme_images.py"
if ((Test-Path $imgScript) -and $pyCmd) {
    & $pyCmd[0] $pyCmd[1] $imgScript
}

Write-Host "`nDone. Output: $Out" -ForegroundColor Green
