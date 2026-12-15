#requires -Version 5.1
<#
.SYNOPSIS
  Sow Melons, Reap Beans! 开发 CLI（不打开 GUI 编辑器）。

.DESCRIPTION
  check   : headless 导入工程 + 主场景跑 N 帧 + 扫描日志 + 返回退出码（CI 用）
  run     : 开窗口启动游戏给用户试玩（阻塞到窗口关闭）
  shot    : 开窗口渲染并截图到 Tests/_tmp/shots/<name>.png（需要 DevTools autoload）
  import  : 仅做 headless 资源导入
  clean   : 清理 logs/ 与 Tests/_tmp/；-Full 时连 .engine_data/ 一起清理

  环境说明：
  - 沙箱内 %APPDATA%\Godot 与引擎安装目录不可写，脚本把 APPDATA 重定向到工程内
    .engine_data/，因此 user:// 也落在工程内（存档测试可用）。
  - 引擎日志统一写 logs/<name>.log（--log-file），stdout/stderr 重定向到
    logs/<name>.stdout.txt；日志按 UTF-8 读取。
  - 已知沙箱环境噪声（白名单，不计为工程错误）：
      * Failed to read the root certificate store  -> 沙箱禁止读系统证书库
      * editor_settings-4.8.tres / editor_doc_cache-4.8.res 保存失败
                                                   -> 自包含版编辑器缓存目录不可写时（仅 --import 退出）
      * Condition "p_image.is_null()"              -> 4.8 编辑器帮助面板在只读安装目录下的连带报错

.PARAMETER Frames
  check 时 headless 运行的帧数（--quit-after），默认 60。

.PARAMETER Scene
  可选，指定场景路径或 uid；不传则用 project.godot 的 run/main_scene。

.PARAMETER Name
  shot 模式下的截图文件名（不含扩展名）。

.PARAMETER ShotFrames
  shot 模式下等待多少帧后截图，默认 60。

.PARAMETER Camera
  shot 时切换截图相机（场景内节点路径），用于俯视总览等非玩家机位。

.PARAMETER PlayerPos
  shot 时把玩家传送到指定坐标（"x,y,z"），用于交互提示等状态截图。

.PARAMETER InteractCount
  shot 时连续触发 N 次 E（DevTools `--interact-count=<n>`，隐含 -Interact）；D-026 起组 4 交付前 E 只轮播最后一句、不打开结算，通关结算用 -GrantItems "boss_core" -GuideGroup 4 -DeliverItem -Yaw 58。

.PARAMETER GrowPlots
  shot 时把所有地块作物快进 N 秒，用于截取发芽/成长/成熟/异变预警等阶段。

.PARAMETER Pitch
  shot 时设置玩家俯仰角（度，负值向下），用于拍摄地面上的作物/地块。

.PARAMETER Tutorial
  shot 时强制首次自动显示阿豆气泡（DevTools `--tutorial`；平时自动显示、截图默认跳过）。

.PARAMETER GuideGroup
  shot/调试用：置阶段累积标记 0..4（DevTools `--guide-group=<n>`；不自动冒泡，配合 -Interact 拍组 1–4 气泡/自动售货机锁定解锁）；D-026 起 4 只置标记、不生成霸主核心、不自动结算、E 不再能结算。

.PARAMETER Seed
  shot 时选中第一个对应种子槽（DevTools `--seed=<carrot|pumpkin|boss>`，可传完整 item_id；没有该种子则不改选中）。

.PARAMETER Tool
  shot 时选中第一个对应工具/武器槽（DevTools `--tool=<pitchfork|watering_can|pistol|rifle>`；没有则不改选中）。

.PARAMETER UseTool
  shot 时第 14 帧使用当前选中物品（DevTools `--use-tool`；D-025 起按选中物品执行：种地/浇水/射击/施肥/医疗包等）。

.PARAMETER Harvest
  shot 时第 18 帧再触发一次 E（DevTools `--harvest`；提前收割/查看怪物）。

.PARAMETER Cores
  shot 时授予 N 个基础核心（DevTools `--cores=<n>`，每个价值 150；逐件入 5 格物品栏）。

.PARAMETER BossSeed
  shot 时授予 1 个霸主种子并解锁（DevTools `--boss-seed`；顺带置强化核心已获得标记）。

.PARAMETER Ritual
  shot 时第 12 帧自动走新物品流程的霸主养育仪式并快进破土（DevTools `--ritual`；缺件补到空槽，补不进则警告跳过）。

.PARAMETER GrantTools
  shot 时逐件授予工具/武器（DevTools `--grant-tools=<id,id>`，接受 pitchfork/watering_can/pistol/rifle；如 "pistol,rifle"；不 dedup，自动选中最后加入项，可被 -Tool 覆盖）。

.PARAMETER GrantSeeds
  shot 时逐件授予种子（DevTools `--grant-seeds=<id>:<n>,...`，如 "carrot:2,pumpkin:1,boss:1"；自动选中最后加入项，可被 -Seed 覆盖）。

.PARAMETER GrantItems
  shot 时按 item_id 授予物品（DevTools `--grant-items=<item_id[=value],...>`，支持全部 15 个 item_id（含 boss_core；value 省略时 boss_core 无默认、保存 -1/-1），如 "pistol,carrot_seed" 或 "mushroom=30"；value 省略用 RunState 调试默认；超 5 格/未知项忽略并 WARNING；自动选中最后加入项）。

.PARAMETER SelectSlot
  shot 时选中物品栏槽位 1..5（DevTools `--select-slot=<n>`；空槽也可选；在全部授权与 -Seed/-Tool 之后最后应用）；0 表示不指定。

.PARAMETER DropItem
  shot 时第 20 帧丢弃当前选中物品（DevTools `--drop-item` → PlayerTool.debug_drop_item()；空槽/暂停无动作）。

.PARAMETER DeliverItem
  shot 时第 16 帧向阿豆交付当前选中物品（DevTools `--deliver-item` → PlayerTool.debug_deliver()；需在 interaction_range 内，否则无动作）；D-026 起选中 boss_core 且在阿豆旁时走新的 F 交付结算流程。

.PARAMETER KeepMenu
  shot 时保持 MainMenu 为当前场景（DevTools `--keep-menu`；不旁路、不应用开发覆盖；帧计数/截图照常）。

.PARAMETER OpenMenu
  shot 时在 Level01 帧计数第 8 帧打开 PauseMenu 及子面板：pause/settings/controls/credits（DevTools `--open-menu=<值>`；仅 --shot 生效）。

.PARAMETER Resolution
  shot 时窗口分辨率（默认 1280x720；可传 1920x1080 验证 HUD）。

.PARAMETER Godot
  指定引擎可执行文件；优先级：-Godot > $env:GODOT_EXE > tools/engine/godot.exe > Steam 默认路径。
  引擎版本必须是 4.8.*（固定版本；不匹配直接报错退出，见 BOOTSTRAP §2）。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check
  powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Frames 120 -NoImport
  powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run
  powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name farm_overview
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('check', 'run', 'shot', 'import', 'clean')]
    [string]$Command = 'check',

    [int]$Frames = 60,

    [string]$Scene = '',

    [string]$Name = 'shot',

    [string]$Camera = '',

    [string]$PlayerPos = '',

    [switch]$Interact,

    [int]$InteractCount = 0,

    [double]$GrowPlots = 0,

    [double]$Pitch = 0,

    [string]$Yaw = '',

    [string]$Seed = '',

    [string]$Tool = '',

    [switch]$UseTool,

    [switch]$Harvest,

    [switch]$DropItem,

    [switch]$DeliverItem,

    [switch]$KeepMenu,

    [string]$OpenMenu = '',

    [int]$Cores = 0,

    [switch]$BossSeed,

    [switch]$Ritual,

    [string]$BossTelegraph = '',

    [switch]$BossPhase2,

    [switch]$Result,

    [switch]$Failure,

    [switch]$Tutorial,

    [int]$GuideGroup = -1,

    [string]$GrantTools = '',

    [string]$GrantSeeds = '',

    [string]$GrantItems = '',

    [int]$SelectSlot = 0,

    [string]$Resolution = '1280x720',

    [int]$ShotFrames = 60,

    [string]$Godot = '',

    [switch]$NoImport,

    [switch]$SmokeTest,

    [switch]$Full
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest


# ---------------------------------------------------------------- 路径与引擎
$Root = Split-Path -Parent $PSScriptRoot
$Logs = Join-Path $Root 'logs'
$EngineData = Join-Path $Root '.engine_data'
$TmpRoot = Join-Path $Root 'Tests\_tmp'

function Resolve-GodotPath {
    param([string]$Explicit)
    $candidates = New-Object System.Collections.ArrayList
    if ($Explicit) { [void]$candidates.Add($Explicit) }
    if ($env:GODOT_EXE) { [void]$candidates.Add($env:GODOT_EXE) }
    [void]$candidates.Add((Join-Path $PSScriptRoot 'engine\godot.exe'))
    [void]$candidates.Add('D:\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe')
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }
    throw ("找不到 Godot 可执行文件。请用 -Godot 指定，或设置 GODOT_EXE。已尝试:`n  " + ($candidates -join "`n  "))
}

$GodotExe = Resolve-GodotPath -Explicit $Godot
if ($GodotExe -like 'D:\Steam\*') {
    Write-Host ('WARN: tools/engine/godot.exe 不存在，已回退到开发机 Steam 绝对路径引擎：' + $GodotExe) -ForegroundColor Yellow
    Write-Host '     固定引擎缺失会削弱"版本固定"保证；请恢复 tools/engine/ 内的 4.8 便携版。' -ForegroundColor Yellow
}

# 沙箱可写性方案：把引擎的用户数据根目录重定向到工程内（user:// 随之落盘到工程内）
$env:APPDATA = $EngineData

foreach ($dir in @($Logs, $TmpRoot, $EngineData)) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
}

# ---------------------------------------------------------------- 固定引擎版本校验
# BOOTSTRAP §2：引擎固定 Godot 4.8.stable；Steam 自动升级会打断工程，故每次运行都校验。
$script:ExpectedVersionPrefix = '4.8.'
$script:EngineVersion = ''

function Get-EngineVersion {
    param([string]$Exe)
    $verFile = Join-Path $Logs 'godot_version.txt'
    if (Test-Path -LiteralPath $verFile) { Remove-Item -LiteralPath $verFile -ErrorAction SilentlyContinue }
    cmd.exe /c ('"' + $Exe + '" --headless --version > "' + $verFile + '" 2>&1')
    if (-not (Test-Path -LiteralPath $verFile)) { return '' }
    $raw = Get-Content -LiteralPath $verFile -Raw -ErrorAction SilentlyContinue
    if ($null -eq $raw) { return '' }
    return ($raw + '').Trim()
}

$script:EngineVersion = Get-EngineVersion -Exe $GodotExe
if (-not $script:EngineVersion.StartsWith($script:ExpectedVersionPrefix)) {
    Write-Host ''
    Write-Host ('引擎版本不匹配：要求 ' + $script:ExpectedVersionPrefix + '*（4.8.stable），实际 "' + $script:EngineVersion + '"') -ForegroundColor Red
    Write-Host ('  引擎路径: ' + $GodotExe) -ForegroundColor Red
    Write-Host '  请恢复工程内固定引擎 tools/engine/godot.exe，或用 -Godot 指定 4.8 版本。' -ForegroundColor Red
    Write-Host 'RESULT: FAIL (engine version mismatch)' -ForegroundColor Red
    exit 1
}

# 已知沙箱/自包含版环境噪声白名单（不计为工程错误，但仍打印出来）
$script:EnvErrorAllowlist = @(
    @{ Pattern = 'Failed to read the root certificate store'
       Reason  = '沙箱禁止读取 Windows 系统证书库；引擎启动时探测 TLS 证书导致，非工程错误' },
    @{ Pattern = "editor_settings-4\.8\.tres"
       Reason  = '自包含版把编辑器设置固定在引擎目录（沙箱只读）；仅 --import 退出时出现' },
    @{ Pattern = 'editor_doc_cache-4\.8\.res'
       Reason  = '4.8 编辑器文档缓存在只读安装目录下读写失败；仅 --import 退出时出现' },
    @{ Pattern = 'Condition "p_image\.is_null\(\)"'
       Reason  = '4.8 编辑器帮助面板在只读安装目录下的连带报错；不影响工程' },
    @{ Pattern = 'Cannot save file .*editor_data'
       Reason  = '自包含版编辑器缓存目录不可写时的保存失败（与 build_exe.ps1 白名单集合对齐）' },
    @{ Pattern = 'Unable to read the root certificate'
       Reason  = '证书库读取失败的变体文本（沙箱禁读系统证书库）' }
)

$script:Failed = $false

# ---------------------------------------------------------------- 通用函数
function Invoke-Godot {
    <#
      启动引擎并捕获退出码。
      --log-file 必须位于引擎参数区（`--` 之前），因此这里会把日志参数插入到分隔符前。
      输出写文件而不是管道：GUI 子系统 exe + 沙箱下管道/Start-Process 重定向会被拒绝。
    #>
    param(
        [string[]]$GodotArguments,
        [string]$LogName
    )

    $logFile = Join-Path $Logs ($LogName + '.log')
    $stdoutFile = Join-Path $Logs ($LogName + '.stdout.txt')
    Remove-Item -LiteralPath $logFile, $stdoutFile -ErrorAction SilentlyContinue

    # 拆出引擎参数与 `--` 之后的用户参数，--log-file 必须插在 `--` 之前
    $engineArgs = New-Object System.Collections.ArrayList
    $userArgs = New-Object System.Collections.ArrayList
    $afterSeparator = $false
    foreach ($arg in $GodotArguments) {
        if ($arg -eq '--') { $afterSeparator = $true; continue }
        if ($afterSeparator) { [void]$userArgs.Add($arg) } else { [void]$engineArgs.Add($arg) }
    }
    [void]$engineArgs.Add('--log-file')
    [void]$engineArgs.Add($logFile)

    $ordered = New-Object System.Collections.ArrayList
    foreach ($arg in $engineArgs) { [void]$ordered.Add($arg) }
    if ($userArgs.Count -gt 0) {
        [void]$ordered.Add('--')
        foreach ($arg in $userArgs) { [void]$ordered.Add($arg) }
    }

    $quoted = @()
    foreach ($arg in $ordered) { $quoted += ('"' + $arg + '"') }
    $line = '"' + $GodotExe + '" ' + ($quoted -join ' ') + ' > "' + $stdoutFile + '" 2>&1'

    Write-Verbose ("CMD: " + $line)
    $stopwatch = [Diagnostics.Stopwatch]::StartNew()
    cmd.exe /c $line
    $exitCode = $LASTEXITCODE
    $stopwatch.Stop()

    return [pscustomobject]@{
        Name        = $LogName
        ExitCode    = $exitCode
        Seconds     = [math]::Round($stopwatch.Elapsed.TotalSeconds, 2)
        Log         = $logFile
        Stdout      = $stdoutFile
        CommandLine = $line
    }
}

function Read-LogLines {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    $raw = Get-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction SilentlyContinue
    if ($null -eq $raw) { return @() }
    # 去掉 ANSI 颜色码，便于正则匹配
    $clean = @()
    foreach ($line in $raw) { $clean += ($line -replace '\x1b\[[0-9;]*[A-Za-z]', '') }
    return $clean
}

function Get-LogIssues {
    <# 扫描一个或多个日志/输出文件，归类：工程错误 / 环境噪声 / 警告 / 致命 #>
    param([string[]]$Paths)

    $errors = New-Object System.Collections.ArrayList
    $noise = New-Object System.Collections.ArrayList
    $warnings = New-Object System.Collections.ArrayList
    $fatal = New-Object System.Collections.ArrayList
    $seen = @{}

    foreach ($path in $Paths) {
        if (-not $path) { continue }
        $lineNo = 0
        foreach ($line in (Read-LogLines -Path $path)) {
            $lineNo++
            $trimmed = $line.Trim()
            if ($trimmed.Length -eq 0) { continue }
            $source = (Split-Path -Leaf $path) + ':' + $lineNo

            if ($trimmed -match '^(SCRIPT ERROR|Parse Error|USER ERROR|ERROR):') {
                $key = 'E:' + $trimmed
                if ($seen.ContainsKey($key)) { continue }
                $seen[$key] = $true
                $matchedRule = $null
                foreach ($rule in $script:EnvErrorAllowlist) {
                    if ($trimmed -match $rule.Pattern) { $matchedRule = $rule; break }
                }
                if ($matchedRule) {
                    [void]$noise.Add([pscustomobject]@{ Text = $trimmed; Source = $source; Reason = $matchedRule.Reason })
                } else {
                    [void]$errors.Add([pscustomobject]@{ Text = $trimmed; Source = $source })
                }
                continue
            }

            if ($trimmed -match '^(WARNING|USER WARNING):') {
                $key = 'W:' + $trimmed
                if ($seen.ContainsKey($key)) { continue }
                $seen[$key] = $true
                [void]$warnings.Add([pscustomobject]@{ Text = $trimmed; Source = $source })
                continue
            }

            if ($trimmed -match '(?i)(crashhandler|program crashed|fatal error|stacktrace|segmentation fault|access violation)') {
                $key = 'F:' + $trimmed
                if ($seen.ContainsKey($key)) { continue }
                $seen[$key] = $true
                [void]$fatal.Add([pscustomobject]@{ Text = $trimmed; Source = $source })
            }
        }
    }

    return [pscustomobject]@{
        Errors   = $errors
        Noise    = $noise
        Warnings = $warnings
        Fatal    = $fatal
    }
}

function Write-IssueReport {
    param($Issues, [string[]]$ExtraFiles)

    Write-Host ''
    Write-Host '-- 日志扫描 --' -ForegroundColor DarkGray
    if ($ExtraFiles) {
        foreach ($file in $ExtraFiles) { Write-Host ("   log: " + $file) -ForegroundColor DarkGray }
    }

    if ($Issues.Noise.Count -gt 0) {
        Write-Host ("   环境噪声(白名单): {0} 条（不计为工程错误）" -f $Issues.Noise.Count) -ForegroundColor DarkYellow
        foreach ($item in $Issues.Noise) {
            Write-Host ("     - " + $item.Text) -ForegroundColor DarkYellow
            Write-Host ("       原因: " + $item.Reason + "  [" + $item.Source + "]") -ForegroundColor DarkGray
        }
    }

    if ($Issues.Warnings.Count -gt 0) {
        Write-Host ("   警告: {0} 条（不影响通过）" -f $Issues.Warnings.Count) -ForegroundColor Yellow
        $shown = 0
        foreach ($item in $Issues.Warnings) {
            Write-Host ("     - " + $item.Text + "  [" + $item.Source + "]") -ForegroundColor Yellow
            $shown++
            if ($shown -ge 10) { Write-Host ("     ... 其余 " + ($Issues.Warnings.Count - 10) + " 条省略") -ForegroundColor DarkGray; break }
        }
    }

    if ($Issues.Fatal.Count -gt 0) {
        Write-Host ("   致命/崩溃迹象: {0} 条" -f $Issues.Fatal.Count) -ForegroundColor Red
        foreach ($item in $Issues.Fatal) { Write-Host ("     ! " + $item.Text + "  [" + $item.Source + "]") -ForegroundColor Red }
        $script:Failed = $true
    }

    if ($Issues.Errors.Count -gt 0) {
        Write-Host ("   工程错误: {0} 条" -f $Issues.Errors.Count) -ForegroundColor Red
        foreach ($item in $Issues.Errors) { Write-Host ("     X " + $item.Text + "  [" + $item.Source + "]") -ForegroundColor Red }
        $script:Failed = $true
    } else {
        Write-Host '   工程错误: 0 条' -ForegroundColor Green
    }
}

function Show-Result {
    if ($script:Failed) {
        Write-Host ''
        Write-Host 'RESULT: FAIL' -ForegroundColor Red
        exit 1
    }
    Write-Host ''
    Write-Host 'RESULT: PASS (0 project errors)' -ForegroundColor Green
    exit 0
}

# ---------------------------------------------------------------- 子命令
function Run-ImportStep {
    Write-Host '== [1] headless 导入资源 ==' -ForegroundColor Cyan
    $result = Invoke-Godot -GodotArguments @('--headless', '--path', $Root, '--import') -LogName 'import'
    Write-Host ("   exit={0}  {1}s  log={2}" -f $result.ExitCode, $result.Seconds, $result.Log)
    if ($result.ExitCode -ne 0) { $script:Failed = $true }
    return $result
}

function Run-Check {
    param([int]$FrameCount, [string]$ScenePath)

    $importResult = $null
    if (-not $NoImport) { $importResult = Run-ImportStep } else { Write-Host '== [1] 跳过导入 (-NoImport) ==' -ForegroundColor DarkGray }

    Write-Host ("== [2] headless 运行主场景 {0} 帧 ==" -f $FrameCount) -ForegroundColor Cyan
    $runArgs = New-Object System.Collections.ArrayList
    [void]$runArgs.Add('--headless')
    [void]$runArgs.Add('--path')
    [void]$runArgs.Add($Root)
    [void]$runArgs.Add('--quit-after')
    [void]$runArgs.Add([string]$FrameCount)
    if ($ScenePath) { [void]$runArgs.Add('--scene'); [void]$runArgs.Add($ScenePath) }
    $runResult = Invoke-Godot -GodotArguments $runArgs.ToArray() -LogName 'check'
    Write-Host ("   exit={0}  {1}s  log={2}" -f $runResult.ExitCode, $runResult.Seconds, $runResult.Log)
    if ($runResult.ExitCode -ne 0) { $script:Failed = $true }

    Write-Host '== [3] 扫描日志 ==' -ForegroundColor Cyan
    $files = New-Object System.Collections.ArrayList
    [void]$files.Add($runResult.Log); [void]$files.Add($runResult.Stdout)
    if ($importResult) { [void]$files.Add($importResult.Log); [void]$files.Add($importResult.Stdout) }
    $issues = Get-LogIssues -Paths $files.ToArray()
    Write-IssueReport -Issues $issues -ExtraFiles $files.ToArray()
    Show-Result
}

function Run-Game {
    param([string]$ScenePath)
    Write-Host '== 启动游戏窗口（关闭窗口后返回）==' -ForegroundColor Cyan
    $args = New-Object System.Collections.ArrayList
    [void]$args.Add('--path'); [void]$args.Add($Root); [void]$args.Add('--windowed')
    if ($SmokeTest) { [void]$args.Add('--quit-after'); [void]$args.Add('120') }
    if ($ScenePath) { [void]$args.Add('--scene'); [void]$args.Add($ScenePath) }
    $result = Invoke-Godot -GodotArguments $args.ToArray() -LogName 'run'
    Write-Host ("   exit={0}  {1}s  log={2}" -f $result.ExitCode, $result.Seconds, $result.Log)
    $issues = Get-LogIssues -Paths @($result.Log, $result.Stdout)
    Write-IssueReport -Issues $issues -ExtraFiles @($result.Log)
    if ($issues.Errors.Count -eq 0 -and $issues.Fatal.Count -eq 0) {
        Write-Host ''
        Write-Host 'RESULT: PASS (0 project errors)' -ForegroundColor Green
        exit 0
    }
    Show-Result
}

function Run-Shot {
    param([string]$ShotName, [int]$WaitFrames, [string]$ScenePath, [string]$CameraPath, [string]$PlayerPos, [switch]$AutoInteract, [int]$AutoInteractCount = 0, [double]$GrowPlots = 0, [double]$Pitch = 0, [string]$Yaw = '', [string]$SeedId = '', [string]$ToolId = '', [switch]$AutoUseTool, [switch]$AutoHarvest, [switch]$AutoDropItem, [switch]$AutoDeliverItem, [switch]$KeepMenu, [string]$OpenMenu = '', [int]$DemoCores = 0, [switch]$GiveBossSeed, [switch]$AutoRitual, [string]$BossTelegraph = '', [switch]$ForceBossPhase2, [switch]$ShowResult, [switch]$ShowFailure, [switch]$ForceTutorial, [int]$GuideGroupValue = -1, [string]$GrantTools = '', [string]$GrantSeeds = '', [string]$GrantItems = '', [int]$SelectSlotValue = 0, [string]$Resolution = '1280x720')

    if ($Resolution -notmatch '^\d+x\d+$') {
        Write-Host ('非法 -Resolution: ' + $Resolution + '（应形如 1280x720）') -ForegroundColor Red
        $script:Failed = $true
        Show-Result
    }

    $shotDir = Join-Path $TmpRoot 'shots'
    New-Item -ItemType Directory -Force -Path $shotDir | Out-Null
    $shotFile = Join-Path $shotDir ($ShotName + '.png')
    Remove-Item -LiteralPath $shotFile -ErrorAction SilentlyContinue

    Write-Host ("== 截图: " + $shotFile + " (等待 " + $WaitFrames + " 帧) ==") -ForegroundColor Cyan
    $args = New-Object System.Collections.ArrayList
    [void]$args.Add('--path'); [void]$args.Add($Root)
    [void]$args.Add('--windowed')
    [void]$args.Add('--resolution'); [void]$args.Add($Resolution)
    # 兜底：若 DevTools 截图逻辑异常，600 帧后强制退出，避免窗口卡住
    [void]$args.Add('--quit-after'); [void]$args.Add('600')
    if ($ScenePath) { [void]$args.Add('--scene'); [void]$args.Add($ScenePath) }
    [void]$args.Add('--')
    [void]$args.Add(('--shot=' + $shotFile))
    [void]$args.Add(('--shot-frames=' + $WaitFrames))
    if ($CameraPath) { [void]$args.Add(('--shot-camera=' + $CameraPath)) }
    if ($PlayerPos) { [void]$args.Add(('--player-pos=' + $PlayerPos)) }
    if ($AutoInteract) { [void]$args.Add('--interact') }
    if ($AutoInteractCount -gt 0) { [void]$args.Add('--interact-count=' + $AutoInteractCount) }
    if ($GrowPlots -gt 0) { [void]$args.Add('--grow-plots=' + $GrowPlots.ToString([System.Globalization.CultureInfo]::InvariantCulture)) }
    if ($Pitch -ne 0) { [void]$args.Add('--pitch=' + $Pitch.ToString([System.Globalization.CultureInfo]::InvariantCulture)) }
    if ($Yaw -ne '') { [void]$args.Add('--yaw=' + $Yaw) }
    if ($SeedId) { [void]$args.Add('--seed=' + $SeedId) }
    if ($ToolId) { [void]$args.Add('--tool=' + $ToolId) }
    if ($AutoUseTool) { [void]$args.Add('--use-tool') }
    if ($AutoHarvest) { [void]$args.Add('--harvest') }
    if ($AutoDropItem) { [void]$args.Add('--drop-item') }
    if ($AutoDeliverItem) { [void]$args.Add('--deliver-item') }
    if ($KeepMenu) { [void]$args.Add('--keep-menu') }
    if ($OpenMenu) { [void]$args.Add('--open-menu=' + $OpenMenu) }
    if ($DemoCores -gt 0) { [void]$args.Add('--cores=' + $DemoCores) }
    if ($GiveBossSeed) { [void]$args.Add('--boss-seed') }
    if ($AutoRitual) { [void]$args.Add('--ritual') }
    if ($BossTelegraph) { [void]$args.Add('--boss-telegraph=' + $BossTelegraph) }
    if ($ForceBossPhase2) { [void]$args.Add('--boss-phase2') }
    if ($ShowResult) { [void]$args.Add('--result') }
    if ($ShowFailure) { [void]$args.Add('--failure') }
    if ($ForceTutorial) { [void]$args.Add('--tutorial') }
    if ($GuideGroupValue -ge 0) { [void]$args.Add('--guide-group=' + $GuideGroupValue) }
    if ($GrantTools) { [void]$args.Add('--grant-tools=' + $GrantTools) }
    if ($GrantSeeds) { [void]$args.Add('--grant-seeds=' + $GrantSeeds) }
    if ($GrantItems) { [void]$args.Add('--grant-items=' + $GrantItems) }
    if ($SelectSlotValue -gt 0) { [void]$args.Add('--select-slot=' + $SelectSlotValue) }

    $result = Invoke-Godot -GodotArguments $args.ToArray() -LogName ('shot_' + $ShotName)
    Write-Host ("   exit={0}  {1}s  log={2}" -f $result.ExitCode, $result.Seconds, $result.Log)

    $issues = Get-LogIssues -Paths @($result.Log, $result.Stdout)
    Write-IssueReport -Issues $issues -ExtraFiles @($result.Log)

    if (Test-Path -LiteralPath $shotFile) {
        $size = (Get-Item -LiteralPath $shotFile).Length
        Write-Host ("   截图已生成: " + $shotFile + " (" + $size + " bytes)") -ForegroundColor Green
    } else {
        Write-Host '   截图未生成！检查 DevTools autoload 是否注册、窗口是否能创建。' -ForegroundColor Red
        $script:Failed = $true
    }
    if ($result.ExitCode -ne 0) { $script:Failed = $true }
    Show-Result
}

function Run-Clean {
    Write-Host '== 清理 logs/ 与 Tests/_tmp/ ==' -ForegroundColor Cyan
    if (Test-Path -LiteralPath $Logs) { Get-ChildItem -LiteralPath $Logs -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $TmpRoot) { Remove-Item -LiteralPath $TmpRoot -Recurse -Force -ErrorAction SilentlyContinue }
    if ($Full -and (Test-Path -LiteralPath $EngineData)) {
        Write-Host '   同时清理 .engine_data/（user:// 存档与日志缓存）' -ForegroundColor Yellow
        Remove-Item -LiteralPath $EngineData -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host 'RESULT: PASS' -ForegroundColor Green
    exit 0
}

# ---------------------------------------------------------------- 分发
Write-Host ("Godot: " + $GodotExe) -ForegroundColor DarkGray
Write-Host ("Engine version: " + $script:EngineVersion) -ForegroundColor DarkGray
Write-Host ("Project: " + $Root) -ForegroundColor DarkGray
Write-Host ("UserData(APPDATA redirected): " + $EngineData) -ForegroundColor DarkGray
Write-Host ''

switch ($Command) {
    'check' { Run-Check -FrameCount $Frames -ScenePath $Scene }
    'run' { Run-Game -ScenePath $Scene }
'shot' { Run-Shot -ShotName $Name -WaitFrames $ShotFrames -ScenePath $Scene -CameraPath $Camera -PlayerPos $PlayerPos -AutoInteract:$Interact -AutoInteractCount $InteractCount -GrowPlots $GrowPlots -Pitch $Pitch -Yaw $Yaw -SeedId $Seed -ToolId $Tool -AutoUseTool:$UseTool -AutoHarvest:$Harvest -AutoDropItem:$DropItem -AutoDeliverItem:$DeliverItem -KeepMenu:$KeepMenu -OpenMenu $OpenMenu -DemoCores $Cores -GiveBossSeed:$BossSeed -AutoRitual:$Ritual -BossTelegraph $BossTelegraph -ForceBossPhase2:$BossPhase2 -ShowResult:$Result -ShowFailure:$Failure -ForceTutorial:$Tutorial -GuideGroupValue $GuideGroup -GrantTools $GrantTools -GrantSeeds $GrantSeeds -GrantItems $GrantItems -SelectSlotValue $SelectSlot -Resolution $Resolution }
    'import' {
        $importRun = Run-ImportStep
        $issues = Get-LogIssues -Paths @($importRun.Log, $importRun.Stdout)
        Write-IssueReport -Issues $issues -ExtraFiles @($importRun.Log)
        if ($importRun.ExitCode -ne 0) { $script:Failed = $true }
        Show-Result
    }
    'clean' { Run-Clean }
}
