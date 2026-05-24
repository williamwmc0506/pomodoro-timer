#Requires -Version 5.1
using namespace System.Windows.Forms
using namespace System.Drawing

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ================================================
#  配置（可按需修改）
# ================================================
$CFG_WORK   = 25   # 专注时长（分钟）
$CFG_SHORT  = 5    # 短休息时长（分钟）
$CFG_LONG   = 15   # 长休息时长（分钟）
$CFG_TARGET = 4    # 几个番茄后触发长休息

# ================================================
#  运行状态
# ================================================
$script:secs  = $CFG_WORK * 60
$script:run   = $false
$script:mode  = "work"   # work | short | long
$script:count = 0

# ================================================
#  配色
# ================================================
$BG    = [Color]::FromArgb(28,  28,  35)
$RED   = [Color]::FromArgb(205, 80,  80)
$GREEN = [Color]::FromArgb(56,  178, 132)
$BLUE  = [Color]::FromArgb(80,  140, 220)
$WHITE = [Color]::White
$GRAY  = [Color]::FromArgb(145, 145, 158)
$DARK  = [Color]::FromArgb(48,  48,  60)
$DARK2 = [Color]::FromArgb(68,  68,  85)

# ================================================
#  辅助函数
# ================================================
function Get-ModeColor { switch ($script:mode) { "work"{$RED} "short"{$GREEN} "long"{$BLUE} } }
function Get-ModeLabel { switch ($script:mode) { "work"{"专注时间"} "short"{"短休息"} "long"{"长休息"} } }
function Get-TotalSecs { switch ($script:mode) { "work"{$CFG_WORK*60} "short"{$CFG_SHORT*60} "long"{$CFG_LONG*60} } }
function fmt([int]$s)  { "{0:D2}:{1:D2}" -f [math]::Floor($s/60), ($s%60) }

function Refresh {
    $col = Get-ModeColor

    $lblMode.Text       = Get-ModeLabel
    $lblMode.ForeColor  = $col
    $lblTime.Text       = fmt $script:secs
    $btnStart.BackColor = $col
    $btnStart.Text      = if ($script:run) {"暂停"} else {"开始"}

    # 番茄点（当前轮进度）
    $n    = $script:count % $CFG_TARGET
    $dots = (0..($CFG_TARGET - 1) | ForEach-Object { if ($_ -lt $n) {"●"} else {"○"} }) -join "  "
    $lblDots.Text      = $dots
    $lblDots.ForeColor = $col

    $round = [math]::Floor($script:count / $CFG_TARGET) + 1
    $lblCount.Text = "第 $round 轮  ·  已完成 $($script:count) 个番茄"

    # 进度条
    $total = Get-TotalSecs
    $w = if ($total -gt 0) { [int]([double]($total - $script:secs) / $total * $pbarBg.Width) } else { $pbarBg.Width }
    $pbarFg.Width     = [Math]::Max(0, [Math]::Min($w, $pbarBg.Width))
    $pbarFg.BackColor = $col
}

function On-Complete {
    $timer.Stop()
    $script:run = $false

    if ($script:mode -eq "work") {
        $script:count++
        Refresh
        [Console]::Beep(880,  200)
        [Console]::Beep(1100, 200)
        [Console]::Beep(880,  400)
        $isLong = ($script:count % $CFG_TARGET -eq 0)
        $label  = if ($isLong) {"长休息（${CFG_LONG} 分钟）"} else {"短休息（${CFG_SHORT} 分钟）"}
        $ans    = [MessageBox]::Show(
            "恭喜！第 $($script:count) 个番茄已完成！`n`n开始 $label ？",
            "专注完成 🍅", "YesNo", "Information")
        $script:mode = if ($ans -eq "Yes") {
            if ($isLong) {"long"} else {"short"}
        } else {"work"}
    } else {
        [Console]::Beep(660, 300)
        [Console]::Beep(880, 400)
        $ans = [MessageBox]::Show(
            "休息结束！开始新的番茄？",
            "休息结束 ⏰", "YesNo", "Information")
        if ($ans -eq "Yes") { $script:mode = "work" }
    }
    $script:secs = Get-TotalSecs
    Refresh
}

function On-Tick {
    if ($script:secs -gt 0) { $script:secs--; Refresh } else { On-Complete }
}

# ================================================
#  窗体
# ================================================
$form = New-Object Form
$form.Text            = "番茄钟"
$form.ClientSize      = New-Object Size(380, 540)
$form.StartPosition   = "CenterScreen"
$form.BackColor       = $BG
$form.FormBorderStyle = [FormBorderStyle]::FixedSingle
$form.MaximizeBox     = $false
$form.Font            = New-Object Font("Microsoft YaHei UI", 10)

# ── 标题 ──────────────────────────────────────
$lblTitle = New-Object Label
$lblTitle.Text      = "🍅  番茄钟"
$lblTitle.ForeColor = $WHITE
$lblTitle.Font      = New-Object Font("Microsoft YaHei UI", 20, [FontStyle]::Bold)
$lblTitle.TextAlign = [ContentAlignment]::MiddleCenter
$lblTitle.BackColor = [Color]::Transparent
$lblTitle.SetBounds(0, 18, 380, 58)
$form.Controls.Add($lblTitle)

# ── 模式标签 ──────────────────────────────────
$lblMode = New-Object Label
$lblMode.ForeColor  = $RED
$lblMode.Font       = New-Object Font("Microsoft YaHei UI", 13, [FontStyle]::Bold)
$lblMode.TextAlign  = [ContentAlignment]::MiddleCenter
$lblMode.BackColor  = [Color]::Transparent
$lblMode.SetBounds(0, 80, 380, 34)
$form.Controls.Add($lblMode)

# ── 时间数字 ──────────────────────────────────
$lblTime = New-Object Label
$lblTime.ForeColor  = $WHITE
$lblTime.Font       = New-Object Font("Consolas", 76, [FontStyle]::Bold)
$lblTime.TextAlign  = [ContentAlignment]::MiddleCenter
$lblTime.BackColor  = [Color]::Transparent
$lblTime.SetBounds(0, 112, 380, 132)
$form.Controls.Add($lblTime)

# ── 番茄点 ────────────────────────────────────
$lblDots = New-Object Label
$lblDots.Font      = New-Object Font("Microsoft YaHei UI", 20)
$lblDots.TextAlign = [ContentAlignment]::MiddleCenter
$lblDots.BackColor = [Color]::Transparent
$lblDots.SetBounds(0, 248, 380, 44)
$form.Controls.Add($lblDots)

# ── 计数信息 ──────────────────────────────────
$lblCount = New-Object Label
$lblCount.ForeColor = $GRAY
$lblCount.Font      = New-Object Font("Microsoft YaHei UI", 9)
$lblCount.TextAlign = [ContentAlignment]::MiddleCenter
$lblCount.BackColor = [Color]::Transparent
$lblCount.SetBounds(0, 294, 380, 24)
$form.Controls.Add($lblCount)

# ── 进度条 ────────────────────────────────────
$pbarBg = New-Object Panel
$pbarBg.SetBounds(20, 328, 340, 7)
$pbarBg.BackColor = $DARK2
$form.Controls.Add($pbarBg)

$pbarFg = New-Object Panel
$pbarFg.SetBounds(0, 0, 0, 7)
$pbarBg.Controls.Add($pbarFg)

# ── 开始/暂停按钮 ──────────────────────────────
$btnStart = New-Object Button
$btnStart.SetBounds(90, 352, 200, 56)
$btnStart.FlatStyle = [FlatStyle]::Flat
$btnStart.FlatAppearance.BorderSize = 0
$btnStart.ForeColor = $WHITE
$btnStart.Font      = New-Object Font("Microsoft YaHei UI", 16, [FontStyle]::Bold)
$btnStart.Cursor    = [Cursors]::Hand
$btnStart.Add_Click({
    $script:run = -not $script:run
    if ($script:run) { $timer.Start() } else { $timer.Stop() }
    Refresh
})
$form.Controls.Add($btnStart)

# ── 重置按钮 ──────────────────────────────────
$btnReset = New-Object Button
$btnReset.Text      = "重置"
$btnReset.SetBounds(40, 428, 110, 38)
$btnReset.FlatStyle = [FlatStyle]::Flat
$btnReset.FlatAppearance.BorderColor = $DARK2
$btnReset.BackColor = $DARK
$btnReset.ForeColor = $GRAY
$btnReset.Font      = New-Object Font("Microsoft YaHei UI", 11)
$btnReset.Cursor    = [Cursors]::Hand
$btnReset.Add_Click({
    $timer.Stop()
    $script:run  = $false
    $script:secs = Get-TotalSecs
    Refresh
})
$form.Controls.Add($btnReset)

# ── 跳过按钮 ──────────────────────────────────
$btnSkip = New-Object Button
$btnSkip.Text      = "跳过"
$btnSkip.SetBounds(230, 428, 110, 38)
$btnSkip.FlatStyle = [FlatStyle]::Flat
$btnSkip.FlatAppearance.BorderColor = $DARK2
$btnSkip.BackColor = $DARK
$btnSkip.ForeColor = $GRAY
$btnSkip.Font      = New-Object Font("Microsoft YaHei UI", 11)
$btnSkip.Cursor    = [Cursors]::Hand
$btnSkip.Add_Click({
    $timer.Stop()
    $script:run  = $false
    $script:secs = 0
    On-Complete
})
$form.Controls.Add($btnSkip)

# ── 底部说明 ──────────────────────────────────
$lblInfo = New-Object Label
$lblInfo.Text      = "专注 ${CFG_WORK} 分  |  短休息 ${CFG_SHORT} 分  |  长休息 ${CFG_LONG} 分"
$lblInfo.ForeColor = $GRAY
$lblInfo.Font      = New-Object Font("Microsoft YaHei UI", 8)
$lblInfo.TextAlign = [ContentAlignment]::MiddleCenter
$lblInfo.BackColor = [Color]::Transparent
$lblInfo.SetBounds(0, 486, 380, 24)
$form.Controls.Add($lblInfo)

# ── 分割线 ────────────────────────────────────
$sep = New-Object Panel
$sep.SetBounds(20, 478, 340, 1)
$sep.BackColor = $DARK2
$form.Controls.Add($sep)

# ================================================
#  WinForms 计时器（在 UI 线程上触发）
# ================================================
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({ On-Tick })

$form.Add_FormClosing({ $timer.Stop(); $timer.Dispose() })

Refresh
[Application]::Run($form)
