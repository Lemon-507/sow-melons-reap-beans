#requires -Version 5.1
<#
.SYNOPSIS
  一键导出 Windows 可执行版（单文件 exe，PCK 内嵌），并可选冒烟测试 + 打 zip。

.DESCRIPTION
  流程：
    1. icon.ico 缺失或过期时，用 Godot 渲染 icon.svg -> PNG -> 多尺寸 ICO
    2. headless 导入资源（--import）
    3. headless 导出 release：build/<ExeName>.exe（embed_pck=true，双击即玩）
    4. 冒烟测试：以窗口模式启动导出后的 exe，让 DevTools 在游戏内实拍一张截图，
       并扫描引擎日志确认没有工程错误（需要桌面显示环境；CI 可用 -NoSmokeTest 跳过）
    5. 打 zip：dist/<ExeName>-win64-v<Version>.zip（内含 exe、PLAY.txt、README、
       RELEASE_NOTES、LICENSE、GODOT_LICENSE 与 Assets/Licenses/CREDITS.md）

  注意：导出模板必须与引擎版本匹配，位置由引擎自身决定（自包含版在引擎目录
  editor_data/export_templates/<版本>/）。本机工程内固定 4.8.stable（tools/engine/），
  dev.ps1/build_exe.ps1 都会校验引擎版本必须是 4.8.*。

  已知沙箱环境噪声（白名单，不计为工程错误）：
    * Failed to read the root certificate store  -> 沙箱禁止读系统证书库
    * editor_settings-4.8.tres / editor_doc_cache-4.8.res 保存失败
                                                 -> 自包含版编辑器缓存目录不可写时
    * Condition "p_image.is_null()"              -> 4.8 编辑器帮助面板连带报错

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1
  powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1 -NoSmokeTest
  powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1 -RebuildIcon -Version 0.6.0
#>
[CmdletBinding()]
param(
    [string]$Preset = 'Windows Desktop',
    [string]$ExeName = 'SowMelons',
    [string]$Version = '1.0.1-demo',
    [string]$Godot = '',
    [string]$OutDir = 'build',
    [string]$DistDir = 'dist',
    [switch]$RebuildIcon,
    [switch]$NoImport,
    [switch]$NoSmokeTest,
    [switch]$NoZip
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$global:LASTEXITCODE = 0

$Root = Split-Path -Parent $PSScriptRoot
$Logs = Join-Path $Root 'logs'
$Build = Join-Path $Root $OutDir
$Dist = Join-Path $Root $DistDir
$ExePath = Join-Path $Build ($ExeName + '.exe')
foreach ($dir in @($Logs, $Build)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }

function Resolve-GodotPath {
    param([string]$Explicit)
    $candidates = New-Object System.Collections.ArrayList
    if ($Explicit) { [void]$candidates.Add($Explicit) }
    if ($env:GODOT_EXE) { [void]$candidates.Add($env:GODOT_EXE) }
    [void]$candidates.Add((Join-Path $PSScriptRoot 'engine\godot.exe'))
    [void]$candidates.Add('D:\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe')
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { return (Resolve-Path -LiteralPath $candidate).Path }
    }
    throw ("找不到 Godot 可执行文件。请用 -Godot 指定，或设置 GODOT_EXE。已尝试:`n  " + ($candidates -join "`n  "))
}

$GodotExe = Resolve-GodotPath -Explicit $Godot
if ($GodotExe -like 'D:\Steam\*') {
    Write-Host ('WARN: tools/engine/godot.exe 不存在，已回退到开发机 Steam 绝对路径引擎：' + $GodotExe) -ForegroundColor Yellow
    Write-Host '     固定引擎缺失会削弱"版本固定"保证；请恢复 tools/engine/ 内的 4.8 便携版。' -ForegroundColor Yellow
}

# 固定引擎版本校验（BOOTSTRAP §2）：只接受 4.8.*
$verFile = Join-Path $Logs 'build_godot_version.txt'
if (Test-Path -LiteralPath $verFile) { Remove-Item -LiteralPath $verFile -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path $Logs | Out-Null
cmd.exe /c ('"' + $GodotExe + '" --headless --version > "' + $verFile + '" 2>&1')
$engineVersion = ''
if (Test-Path -LiteralPath $verFile) { $engineVersion = ((Get-Content -LiteralPath $verFile -Raw -ErrorAction SilentlyContinue) + '').Trim() }
Write-Host ('Engine: ' + $GodotExe + '  (' + $engineVersion + ')') -ForegroundColor DarkGray
if (-not $engineVersion.StartsWith('4.8.')) {
    throw ('引擎版本不匹配：要求 4.8.*，实际 "' + $engineVersion + '"。请恢复 tools/engine/godot.exe 或用 -Godot 指定。')
}

# ---------------------------------------------------------------- 通用执行/日志
# 注意：PowerShell 5.1 不会等待 GUI 子系统程序（Godot、导出的游戏），$LASTEXITCODE
# 也不会被赋值；因此统一走 cmd.exe /c，并把 stdout/stderr 落到文件（dev.ps1 同款做法）。
function Invoke-CmdLine {
    param([string]$CmdLine, [string]$StdoutFile)
    if (Test-Path -LiteralPath $StdoutFile) { Remove-Item -LiteralPath $StdoutFile -ErrorAction SilentlyContinue }
    $line = $CmdLine + ' > "' + $StdoutFile + '" 2>&1'
    Write-Verbose ("CMD: " + $line)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $global:LASTEXITCODE = 0
    cmd.exe /c $line
    $exit = $global:LASTEXITCODE
    $sw.Stop()
    return [pscustomobject]@{ ExitCode = $exit; Seconds = [math]::Round($sw.Elapsed.TotalSeconds, 2); Stdout = $StdoutFile }
}

function Build-QuotedArgs {
    param([string[]]$Items)
    $quoted = @()
    foreach ($item in $Items) { $quoted += ('"' + $item + '"') }
    return ($quoted -join ' ')
}

function Invoke-Godot {
    param([string[]]$GodotArguments, [string]$LogName)
    $logFile = Join-Path $Logs ($LogName + '.log')
    $stdoutFile = Join-Path $Logs ($LogName + '.stdout.txt')
    Remove-Item -LiteralPath $logFile -ErrorAction SilentlyContinue

    # 拆出引擎参数与 `--` 之后的用户参数，--log-file 必须插在 `--` 之前
    $engineArgs = New-Object System.Collections.ArrayList
    $userArgs = New-Object System.Collections.ArrayList
    $afterSeparator = $false
    foreach ($arg in $GodotArguments) {
        if ($arg -eq '--') { $afterSeparator = $true; continue }
        if ($afterSeparator) { [void]$userArgs.Add($arg) } else { [void]$engineArgs.Add($arg) }
    }
    [void]$engineArgs.Add('--log-file'); [void]$engineArgs.Add($logFile)
    $ordered = New-Object System.Collections.ArrayList
    foreach ($arg in $engineArgs) { [void]$ordered.Add($arg) }
    if ($userArgs.Count -gt 0) { [void]$ordered.Add('--'); foreach ($arg in $userArgs) { [void]$ordered.Add($arg) } }

    $line = '"' + $GodotExe + '" ' + (Build-QuotedArgs -Items $ordered.ToArray())
    $r = Invoke-CmdLine -CmdLine $line -StdoutFile $stdoutFile
    return [pscustomobject]@{ ExitCode = $r.ExitCode; Seconds = $r.Seconds; Log = $logFile; Stdout = $stdoutFile }
}

$script:EnvNoise = @(
    'Failed to read the root certificate store',
    'editor_settings-4\.8\.tres',
    'editor_doc_cache-4\.8\.res',
    'Condition "p_image\.is_null\(\)"',
    'Cannot save file .*editor_data',
    'Unable to read the root certificate'
)

function Read-Text {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    $raw = Get-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction SilentlyContinue
    if ($null -eq $raw) { return @() }
    return @($raw | ForEach-Object { $_ -replace '\x1b\[[0-9;]*[A-Za-z]', '' })
}

function Get-ProjectErrors {
    param([string[]]$Paths, [switch]$IncludeWarnings)
    $bad = New-Object System.Collections.ArrayList
    $seen = @{}
    foreach ($p in $Paths) {
        foreach ($line in (Read-Text -Path $p)) {
            $t = $line.Trim()
            $isErr = $t -match '^(SCRIPT ERROR|Parse Error|USER ERROR|ERROR):'
            $isWarn = $IncludeWarnings -and ($t -match '^(WARNING|USER WARNING):')
            if (-not ($isErr -or $isWarn)) { continue }
            $skip = $false
            foreach ($n in $script:EnvNoise) { if ($t -match $n) { $skip = $true; break } }
            if ($skip) { continue }
            if ($seen.ContainsKey($t)) { continue }
            $seen[$t] = $true
            [void]$bad.Add($t)
        }
    }
    return @($bad)
}

function Assert-Clean-Logs {
    param([string[]]$Paths, [string]$Stage, [switch]$IncludeWarnings)
    $errors = @(Get-ProjectErrors -Paths $Paths -IncludeWarnings:$IncludeWarnings)
    if ($errors.Count -gt 0) {
        Write-Host ("   " + $Stage + ": 发现 " + $errors.Count + " 条问题") -ForegroundColor Red
        $errors | Select-Object -First 20 | ForEach-Object { Write-Host ("   X " + $_) -ForegroundColor Red }
        throw ($Stage + ' 失败：日志中有未白名单的错误/警告，见 logs/')
    }
    Write-Host ("   " + $Stage + ": 日志干净（0 条工程错误）") -ForegroundColor Green
}

# ---------------------------------------------------------------- 1. 图标
$iconIco = Join-Path $Root 'icon.ico'
$iconSvg = Join-Path $Root 'icon.svg'
$needIcon = (-not (Test-Path -LiteralPath $iconIco)) -or $RebuildIcon
if (-not $needIcon -and (Test-Path -LiteralPath $iconSvg) -and ((Get-Item $iconSvg).LastWriteTime -gt (Get-Item $iconIco).LastWriteTime)) { $needIcon = $true }
if ($needIcon) {
    Write-Host '== [1/5] 生成 icon.ico ==' -ForegroundColor Cyan
    $r = Invoke-Godot -GodotArguments @('--headless', '--path', $Root, '--script', 'res://tools/gen_app_icon.gd') -LogName 'gen_icon'
    if ($r.ExitCode -ne 0 -or -not (Test-Path (Join-Path $Build 'icon_256.png'))) { throw 'icon.svg 渲染失败，见 logs/gen_icon.log' }
    $py = Get-Command python -ErrorAction SilentlyContinue
    if (-not $py) { throw '需要 Python + Pillow 生成 icon.ico（或手动放置 icon.ico）' }
    $pythonLine = 'python "' + (Join-Path $PSScriptRoot 'make_ico.py') + '" "' + (Join-Path $Build 'icon_256.png') + '" "' + $iconIco + '"'
    $pr = Invoke-CmdLine -CmdLine $pythonLine -StdoutFile (Join-Path $Logs 'gen_ico.stdout.txt')
    if ($pr.ExitCode -ne 0) { throw 'icon.ico 生成失败（检查 Pillow 是否安装），见 logs/gen_ico.stdout.txt' }
} else {
    Write-Host '== [1/5] 复用已有 icon.ico ==' -ForegroundColor DarkGray
}

# ---------------------------------------------------------------- 2. 导入
if (-not $NoImport) {
    Write-Host '== [2/5] headless 导入资源 ==' -ForegroundColor Cyan
    $r = Invoke-Godot -GodotArguments @('--headless', '--path', $Root, '--import') -LogName 'export_import'
    Write-Host ("   exit={0}  {1}s" -f $r.ExitCode, $r.Seconds)
    if ($r.ExitCode -ne 0) { throw '资源导入失败，见 logs/export_import.log' }
} else {
    Write-Host '== [2/5] 跳过导入 (-NoImport) ==' -ForegroundColor DarkGray
}

# ---------------------------------------------------------------- 3. 导出
Write-Host ("== [3/5] 导出 release: {0} ==" -f $ExePath) -ForegroundColor Cyan
Remove-Item -LiteralPath $ExePath -ErrorAction SilentlyContinue
$r = Invoke-Godot -GodotArguments @('--headless', '--path', $Root, '--export-release', $Preset, $ExePath) -LogName 'export_release'
Write-Host ("   exit={0}  {1}s" -f $r.ExitCode, $r.Seconds)
if ($r.ExitCode -ne 0) {
    $tail = (Read-Text -Path $r.Stdout | Select-Object -Last 20) -join "`n"
    throw ("导出失败（exit={0}）。输出末尾:`n{1}" -f $r.ExitCode, $tail)
}
if (-not (Test-Path -LiteralPath $ExePath)) { throw ("导出命令成功但产物不存在: " + $ExePath) }
Assert-Clean-Logs -Paths @($r.Stdout, $r.Log) -Stage '导出日志'
$iconProblem = Read-Text -Path $r.Stdout | Where-Object { $_ -match '无效的图标文件|invalid icon' }
if ($iconProblem) { throw ('icon.ico 未被引擎接受：' + ($iconProblem -join '; ')) }
$exeInfo = Get-Item -LiteralPath $ExePath
$exeMB = [math]::Round($exeInfo.Length / 1MB, 2)
Write-Host ("   产物: {0}  {1} MB" -f $exeInfo.FullName, $exeMB) -ForegroundColor Green
$vi = $exeInfo.VersionInfo
Write-Host ("   版本信息: {0} / {1} / {2}" -f $vi.ProductName, $vi.FileVersion, $vi.CompanyName) -ForegroundColor DarkGray

# ---------------------------------------------------------------- 4. 冒烟测试
if (-not $NoSmokeTest) {
    Write-Host '== [4/5] 冒烟测试（窗口模式启动导出 exe，游戏内实拍一张截图）==' -ForegroundColor Cyan
    $smokeDir = Join-Path $Root 'Tests\_tmp\export_smoke'
    New-Item -ItemType Directory -Force -Path $smokeDir | Out-Null
    $shot = Join-Path $smokeDir 'export_shot.png'
    Remove-Item -LiteralPath $shot -ErrorAction SilentlyContinue
    $smokeLog = Join-Path $Logs 'export_smoke.log'
    Remove-Item -LiteralPath $smokeLog -ErrorAction SilentlyContinue
    $smokeStdout = Join-Path $Logs 'export_smoke.stdout.txt'

    $oldAppData = $env:APPDATA
    $env:APPDATA = (Join-Path $smokeDir 'appdata')
    try {
        $shotArgs = @(
            $ExePath,
            '--windowed', '--resolution', '1280x720', '--quit-after', '900',
            '--log-file', $smokeLog,
            '--', ('--shot=' + $shot), '--shot-frames=90'
        )
        $line = (Build-QuotedArgs -Items $shotArgs)
        $sr = Invoke-CmdLine -CmdLine $line -StdoutFile $smokeStdout
        Write-Host ("   exit={0}  {1}s" -f $sr.ExitCode, $sr.Seconds)
    } finally {
        $env:APPDATA = $oldAppData
    }

    Assert-Clean-Logs -Paths @($smokeLog, $smokeStdout) -Stage '冒烟日志'
    if (Test-Path -LiteralPath $shot) {
        Write-Host ("   实拍截图: {0} ({1} KB)" -f $shot, [math]::Round((Get-Item $shot).Length / 1KB, 1)) -ForegroundColor Green
    } else {
        throw ("冒烟测试未生成截图（游戏可能没能启动/渲染），见 {0}" -f $smokeLog)
    }
} else {
    Write-Host '== [4/5] 跳过冒烟测试 (-NoSmokeTest) ==' -ForegroundColor DarkGray
}

# ---------------------------------------------------------------- 5. 打包
if (-not $NoZip) {
    Write-Host '== [5/5] 打包 zip ==' -ForegroundColor Cyan
    New-Item -ItemType Directory -Force -Path $Dist | Out-Null
    $playTxt = Join-Path $Build 'PLAY.txt'
    $lines = @(
        'Sow Melons, Reap Beans! — 垂直切片 v' + $Version,
        '',
        '运行方式：解压后双击 ' + $ExeName + '.exe 即可游玩。',
        '',
        '操作：',
        '  移动：WASD',
        '  视角：鼠标',
        '  冲刺：Shift',
        '  跳跃：Space',
        '  交互 / 拾取 / 收获：E',
        '  使用选中物品：鼠标左键',
        '  选择物品栏：1-5',
        '  丢弃选中物品：Q',
        '  交付选中物品：F（靠近阿豆）',
        '  暂停 / 关闭面板：ESC',
        '  重开整局（失败 / 通关后）：R',
        '  调试信息：F3',
        '',
        '需要 Windows 10/11 64 位 + 支持 Direct3D 12 的显卡驱动（Forward+ 渲染器）。',
        '首次启动如提示 SmartScreen，选择“更多信息 -> 仍要运行”。',
        '',
        '完整图文说明、制作名单与许可信息见随包 README.md 和 Assets/Licenses/CREDITS.md。',
        ''
    )
    Set-Content -LiteralPath $playTxt -Value $lines -Encoding UTF8

    $zipName = ('{0}-win64-v{1}.zip' -f $ExeName, $Version)
    $zipPath = Join-Path $Dist $zipName
    Remove-Item -LiteralPath $zipPath -ErrorAction SilentlyContinue

    # 先在 staging 目录按目标层级摆放，避免 Compress-Archive 把嵌套许可文件拍平。
    $stageDir = Join-Path $Build 'package'
    if (Test-Path -LiteralPath $stageDir) { Remove-Item -LiteralPath $stageDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stageDir | Out-Null
    $releaseNotesPath = Join-Path $Root ('docs\RELEASE_NOTES_v' + $Version + '.md')
    $packageFiles = @(
        @{ Source = $ExePath; Target = ($ExeName + '.exe') },
        @{ Source = $playTxt; Target = 'PLAY.txt' },
        @{ Source = (Join-Path $Root 'README.md'); Target = 'README.md' },
        @{ Source = $releaseNotesPath; Target = ('RELEASE_NOTES_v' + $Version + '.md') },
        @{ Source = (Join-Path $Root 'LICENSE'); Target = 'LICENSE' },
        @{ Source = (Join-Path $Root 'GODOT_LICENSE.txt'); Target = 'GODOT_LICENSE.txt' },
        @{ Source = (Join-Path $Root 'Assets\Licenses\CREDITS.md'); Target = 'Assets\Licenses\CREDITS.md' }
    )
    foreach ($entry in $packageFiles) {
        $source = [string]$entry['Source']
        if (-not (Test-Path -LiteralPath $source)) { throw ('打包所需文件缺失: ' + $source) }
        $target = Join-Path $stageDir ([string]$entry['Target'])
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
        Copy-Item -LiteralPath $source -Destination $target -Force
    }
    Compress-Archive -Path (Join-Path $stageDir '*') -DestinationPath $zipPath -CompressionLevel Optimal
    $zipInfo = Get-Item -LiteralPath $zipPath
    $zipMB = [math]::Round($zipInfo.Length / 1MB, 2)
    Write-Host ("   {0}  {1} MB" -f $zipInfo.FullName, $zipMB) -ForegroundColor Green
    if ($zipMB -ge 100) { Write-Warning 'zip 超过 GitHub 单文件 100 MB 硬限制，不能直接 git push；请改用 Release 附件或 Git LFS。' }
    elseif ($zipMB -ge 50) { Write-Warning 'zip 超过 50 MB，git push 时 GitHub 会给出大文件警告（仍可推送）。' }
}

Write-Host ''
Write-Host 'BUILD OK' -ForegroundColor Green
Write-Host ("  exe: " + $ExePath)
if (-not $NoZip) { Write-Host ("  zip: " + (Join-Path $Dist ('{0}-win64-v{1}.zip' -f $ExeName, $Version))) }
exit 0
