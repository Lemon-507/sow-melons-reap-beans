#requires -Version 5.1
<#
  运行 6 个 headless 验收测试：先 import 一次，再逐个调用 tools/dev.ps1 check。
  用法：powershell -ExecutionPolicy Bypass -File tools/test_all.ps1
  测试脚本由复刻实现按 ACCEPTANCE.md 提供；任一缺失或失败则退出码 1。
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dev = Join-Path $PSScriptRoot 'dev.ps1'
$frames = 1200
$tests = @('test_farming', 'test_economy_shop', 'test_inventory_delivery', 'test_combat_boss', 'test_ui_tutorial', 'test_saves')

if (-not (Test-Path -LiteralPath $dev)) {
    Write-Host ("FAIL: missing {0}" -f $dev) -ForegroundColor Red
    exit 1
}

Write-Host '== import ==' -ForegroundColor Cyan
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $dev import
if ($LASTEXITCODE -ne 0) {
    Write-Host ("FAIL: import exit={0}" -f $LASTEXITCODE) -ForegroundColor Red
    exit 1
}

$results = New-Object System.Collections.Generic.List[object]
$failed = 0
foreach ($name in $tests) {
    $sceneFile = Join-Path $root ('Tests\' + $name + '.tscn')
    if (-not (Test-Path -LiteralPath $sceneFile)) {
        Write-Host ("MISSING {0}.tscn" -f $name) -ForegroundColor Red
        $results.Add([pscustomobject]@{ Test = $name; Result = 'MISSING' })
        $failed++
        continue
    }
    Write-Host ("== {0} ==" -f $name) -ForegroundColor Cyan
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $dev check -Scene ('res://Tests/' + $name + '.tscn') -Frames $frames -NoImport
    if ($LASTEXITCODE -ne 0) {
        $results.Add([pscustomobject]@{ Test = $name; Result = 'FAIL' })
        $failed++
    } else {
        $results.Add([pscustomobject]@{ Test = $name; Result = 'PASS' })
    }
}

Write-Host '== summary ==' -ForegroundColor Cyan
$results | Format-Table -AutoSize | Out-Host
if ($failed -gt 0) {
    Write-Host ("FAIL: {0}/{1} tests failed/missing" -f $failed, $tests.Count) -ForegroundColor Red
    exit 1
}
Write-Host ("PASS: {0}/{0} tests" -f $tests.Count) -ForegroundColor Green
exit 0