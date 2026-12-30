$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

Add-Type -Namespace XiaoNa -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode, SetLastError = true)]
public static extern System.IntPtr LoadImage(System.IntPtr hInst, string lpszName, uint uType,
                                             int cxDesired, int cyDesired, uint fuLoad);
'@

$Root = $PSScriptRoot
$CurDir = Join-Path $Root 'cursors'
$Installer = Join-Path $Root 'install.ps1'
$Uninstaller = Join-Path $Root 'uninstall.ps1'

if (-not (Test-Path (Join-Path $CurDir 'Arrow.ani'))) {
    [System.Windows.Forms.MessageBox]::Show("找不到 cursors 目录中的 .ani 文件。", '小钠指针测试台')
    exit 1
}

# 启动测试时临时安装，使窗口标题栏/边框也显示小钠指针；关闭时恢复
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Installer -Silent | Out-Null

$roles = @(
    'Arrow','Help','AppStarting','Wait','Crosshair','IBeam','NWPen',
    'No','SizeNS','SizeWE','SizeNWSE','SizeNESW','SizeAll','UpArrow','Hand'
)
$meta = [ordered]@{
    'Arrow'       = @('正常选择', '好奇头 · 2.4s 慢呼吸 + 尖端点击涟漪双环扩散（24帧）', @(2,2))
    'Help'        = @('帮助', '疑问头 · 2.0s 歪头疑惑 + 问号弹出摇晃收回（20帧）', @(2,2))
    'AppStarting' = @('后台忙碌', '挥手头 · 1.6s Na⁺ 追逐绕箭头 + 彗尾亮点（24帧）', @(2,2))
    'Wait'        = @('等待', '打哈欠头 · 1.6s 慢点头 + Na⁺ 近大远小轨道（24帧）', @(24,24))
    'Crosshair'   = @('精确选择', '观察头 · 1.3s 准星镜头开合 十字↔X + 锁定亮点（16帧）', @(8,8))
    'IBeam'       = @('文本选择', '观察头 · 2.0s 四行文字依次点亮 + 阅读橙点推进（24帧）', @(5,24))
    'NWPen'       = @('手写', '挥手头 · 1.6s 笔尖写出小波浪墨迹 + 笔杆摆动（16帧）', @(4,42))
    'No'          = @('不可用', '生气头 · 1.0s 橡皮章压扁回弹 + 冲击环 + 摇头（12帧）', @(9,9))
    'SizeNS'      = @('垂直调整', '弹簧双箭头统一族 · ↕ 上下大幅拉开合拢（18帧 / 1.8s）', @(10,11))
    'SizeWE'      = @('水平调整', '弹簧双箭头统一族 · ↔ 左右大幅拉开合拢（18帧 / 1.8s）', @(10,11))
    'SizeNWSE'    = @('对角调整 1', '弹簧双箭头统一族 · ↖↘ 对角大幅拉开合拢（18帧 / 1.8s）', @(10,11))
    'SizeNESW'    = @('对角调整 2', '弹簧双箭头统一族 · ↗↙ 对角大幅拉开合拢（18帧 / 1.8s）', @(10,11))
    'SizeAll'     = @('移动', '好奇头 · 2.0s 雷达扫描线带尾随点绕十字转（20帧）', @(10,11))
    'UpArrow'     = @('备用选择', '挥手头 · 1.4s 蓄力压扁弹起 + 四角星芒冒出（14帧）', @(2,2))
    'Hand'        = @('链接选择', '伸手头 · 1.3s 指尖轻点冒爱心上升（16帧）', @(3,3))
}

$form = New-Object System.Windows.Forms.Form
$form.Text = '小钠鼠标指针 · 试用测试台'
$form.Size = New-Object System.Drawing.Size(940, 730)
$form.StartPosition = 'CenterScreen'
$form.BackColor = [System.Drawing.Color]::FromArgb(28, 30, 38)
$form.ForeColor = [System.Drawing.Color]::FromArgb(238, 240, 245)
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false

$fontTitle = New-Object System.Drawing.Font('Microsoft YaHei UI', 16, [System.Drawing.FontStyle]::Bold)
$fontSub   = New-Object System.Drawing.Font('Microsoft YaHei UI', 9)
$fontCard  = New-Object System.Drawing.Font('Microsoft YaHei UI', 11, [System.Drawing.FontStyle]::Bold)
$fontDesc  = New-Object System.Drawing.Font('Microsoft YaHei UI', 8)

$title = New-Object System.Windows.Forms.Label
$title.Text = '小钠鼠标指针 · 试用测试台'
$title.Font = $fontTitle
$title.ForeColor = [System.Drawing.Color]::FromArgb(255, 214, 110)
$title.Location = New-Object System.Drawing.Point(22, 14)
$title.AutoSize = $true
$form.Controls.Add($title)

$sub = New-Object System.Windows.Forms.Label
$sub.Text = '把鼠标移进下方任意卡片，即可看到该状态的真实光标与动画；红圈标记的是实际点击位置（热点）。'
$sub.Font = $fontSub
$sub.ForeColor = [System.Drawing.Color]::FromArgb(185, 190, 202)
$sub.Location = New-Object System.Drawing.Point(24, 48)
$sub.AutoSize = $true
$form.Controls.Add($sub)

# 尺寸切换：直接按指定像素从多尺寸 .ani 加载，不改动系统指针大小设置
$sizeLabel = New-Object System.Windows.Forms.Label
$sizeLabel.Text = '预览尺寸：'
$sizeLabel.Font = $fontSub
$sizeLabel.Location = New-Object System.Drawing.Point(24, 78)
$sizeLabel.AutoSize = $true
$form.Controls.Add($sizeLabel)

$sizeButtons = @{}
$curSize = 32
$sizes = @(32, 48, 64)
for ($si = 0; $si -lt $sizes.Count; $si++) {
    $sz = $sizes[$si]
    $b = New-Object System.Windows.Forms.Button
    $b.Text = "${sz}px" + $(if ($sz -eq 32) { '（默认）' } else { '' })
    $b.Font = $fontSub
    $b.Location = New-Object System.Drawing.Point((100 + $si * 105), 74)
    $b.Size = New-Object System.Drawing.Size(96, 28)
    $b.FlatStyle = 'Flat'
    $b.Tag = $sz
    $form.Controls.Add($b)
    $sizeButtons[$sz] = $b
}

$status = New-Object System.Windows.Forms.Label
$status.Text = '将鼠标移入上方卡片开始测试。'
$status.Font = $fontSub
$status.ForeColor = [System.Drawing.Color]::FromArgb(180, 220, 180)
$status.Location = New-Object System.Drawing.Point(24, 502)
$status.AutoSize = $true
$form.Controls.Add($status)

$onCardEnter = {
    param($s, $e)
    $r = [string]$s.Tag
    if (-not $meta.Contains($r)) { return }
    $i = $meta[$r]
    $hx = [int][math]::Round($i[2][0] * $curSize / 48.0)
    $hy = [int][math]::Round($i[2][1] * $curSize / 48.0)
    $status.Text = "当前光标：$($i[0])（$r.ani） · 预览尺寸 ${curSize}px · 热点 ($hx, $hy)"
}

$cards = @{}
$cardOrder = @()
[int]$colW = 166
[int]$rowH = 108
[int]$gapX = 12
[int]$gapY = 12
for ($i = 0; $i -lt $roles.Count; $i++) {
    $role = $roles[$i]
    $info = $meta[$role]
    $col = $i % 5
    $row = [math]::Floor($i / 5)
    $cx = 24 + $col * ($colW + $gapX)
    $cy = 118 + $row * ($rowH + $gapY)

    $card = New-Object System.Windows.Forms.Panel
    $card.Location = New-Object System.Drawing.Point($cx, $cy)
    $card.Size = New-Object System.Drawing.Size($colW, $rowH)
    $card.BackColor = [System.Drawing.Color]::FromArgb(46, 50, 61)
    $card.BorderStyle = 'FixedSingle'
    $card.Tag = $role

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $info[0]
    $lbl.Font = $fontCard
    $lbl.ForeColor = [System.Drawing.Color]::FromArgb(255, 231, 175)
    $lbl.Location = New-Object System.Drawing.Point(10, 10)
    $lbl.AutoSize = $true
    $lbl.BackColor = [System.Drawing.Color]::Transparent
    $card.Controls.Add($lbl)

    $fn = New-Object System.Windows.Forms.Label
    $fn.Text = $role + '.ani'
    $fn.Font = $fontDesc
    $fn.ForeColor = [System.Drawing.Color]::FromArgb(150, 180, 215)
    $fn.Location = New-Object System.Drawing.Point(10, 36)
    $fn.AutoSize = $true
    $fn.BackColor = [System.Drawing.Color]::Transparent
    $card.Controls.Add($fn)

    $desc = New-Object System.Windows.Forms.Label
    $desc.Text = $info[1]
    $desc.Font = $fontDesc
    $desc.ForeColor = [System.Drawing.Color]::FromArgb(190, 194, 205)
    $desc.Location = New-Object System.Drawing.Point(10, 60)
    [int]$descW = $colW - 20
    $desc.Size = New-Object System.Drawing.Size($descW, 40)
    $desc.BackColor = [System.Drawing.Color]::Transparent
    $card.Controls.Add($desc)

    $card.Add_MouseEnter($onCardEnter)
    foreach ($child in $card.Controls) {
        $child.Tag = $role
        $child.Add_MouseEnter($onCardEnter)
    }

    $form.Controls.Add($card)
    $cards[$role] = $card
    $cardOrder += $card
}

$note = New-Object System.Windows.Forms.Label
$note.Text = '提示：动画状态（等待、后台、帮助等）会循环播放；关闭本窗口会自动恢复你原来的鼠标指针。'
$note.Font = $fontSub
$note.ForeColor = [System.Drawing.Color]::FromArgb(160, 165, 178)
$note.Location = New-Object System.Drawing.Point(24, 532)
$note.AutoSize = $true
$form.Controls.Add($note)

$exitBtn = New-Object System.Windows.Forms.Button
$exitBtn.Text = '恢复原指针并退出'
$exitBtn.Font = $fontSub
$exitBtn.Location = New-Object System.Drawing.Point(24, 576)
$exitBtn.Size = New-Object System.Drawing.Size(180, 36)
$exitBtn.FlatStyle = 'Flat'
$exitBtn.BackColor = [System.Drawing.Color]::FromArgb(78, 60, 60)
$exitBtn.ForeColor = [System.Drawing.Color]::FromArgb(255, 225, 220)
$form.Controls.Add($exitBtn)

function Set-PreviewSize([int]$sz) {
    $script:curSize = $sz
    foreach ($role in $roles) {
        $path = Join-Path $CurDir ($role + '.ani')
        $h = [XiaoNa.Native]::LoadImage([IntPtr]::Zero, $path, 2, $sz, $sz, 0x0010)
        if ($h -ne [IntPtr]::Zero) {
            $cur = [System.Windows.Forms.Cursor]::new($h)
            $cards[$role].Cursor = $cur
            foreach ($child in $cards[$role].Controls) {
                $child.Cursor = $cur
            }
        }
    }
    foreach ($sz2 in @(32, 48, 64)) {
        $b = $sizeButtons[$sz2]
        if ($sz2 -eq $sz) {
            $b.BackColor = [System.Drawing.Color]::FromArgb(255, 190, 82)
            $b.ForeColor = [System.Drawing.Color]::FromArgb(30, 32, 38)
        } else {
            $b.BackColor = [System.Drawing.Color]::FromArgb(52, 56, 68)
            $b.ForeColor = [System.Drawing.Color]::FromArgb(230, 232, 238)
        }
    }
    $status.Text = "已切换到 ${sz}px 预览（从多尺寸 .ani 中直接加载对应尺寸，不影响系统指针大小设置）。"
}

foreach ($sz in @(32, 48, 64)) {
    $sizeButtons[$sz].Add_Click({ param($s, $e) Set-PreviewSize ([int]$s.Tag) })
}

$exitBtn.Add_Click({ $form.Close() })

$form.Add_FormClosed({
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Uninstaller -Silent | Out-Null
})

Set-PreviewSize 32
[void][System.Windows.Forms.Application]::Run($form)
