# ============================================================
#  XX网盘捆绑彻底清理工具（图形界面版 v2）
#  清理目标：智能看图（ImageViewer）+ 智能播放器（BaiduNetdiskPlayer）
#  特点：按"两项全部完整存在"的最坏情况设计，含深度扫描：
#    · 全部已知注册点（含"打开方式"的 Applications / OpenWithList 注册）
#    · 各扩展名下 OpenWithList / OpenWithProgids / FileExts 残留引用
#    · 智能看图程序文件夹、VastPlayer 内核、播放器启动器
#  说明：无需管理员权限；不碰网盘主程序其他文件
#  注意：清理后立刻打开XX网盘会把组件重新注册回来
# ============================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
try {
    Add-Type -TypeDefinition 'using System.Runtime.InteropServices; public class DpiHelper { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); }' -ErrorAction SilentlyContinue
    [DpiHelper]::SetProcessDPIAware() | Out-Null
} catch { }

$script:Green   = [System.Drawing.Color]::ForestGreen
$script:Red     = [System.Drawing.Color]::Firebrick
$script:Gray    = [System.Drawing.Color]::Gray
$script:Ink     = [System.Drawing.Color]::Black
# 匹配两个组件的键名/值名；不会误伤主程序（BaiduNetdisk.exe / BaiduNetdisk.open）
$script:Pattern = '^BaiduNetdisk(ImageViewer|Player)'

# ---------------- 界面 ----------------
$form = New-Object System.Windows.Forms.Form
$form.Text = 'XX网盘捆绑彻底清理工具（智能看图 + 智能播放器）'
$form.ClientSize = New-Object System.Drawing.Size(560, 452)
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
$form.MaximizeBox = $false
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
try { $form.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9) } catch { }

$lblDir = New-Object System.Windows.Forms.Label
$lblDir.Location = New-Object System.Drawing.Point(15, 14)
$lblDir.AutoSize = $true
$form.Controls.Add($lblDir)

$gb1 = New-Object System.Windows.Forms.GroupBox
$gb1.Text = '① 智能看图（ImageViewer）'
$gb1.Location = New-Object System.Drawing.Point(15, 40)
$gb1.Size = New-Object System.Drawing.Size(530, 78)
$form.Controls.Add($gb1)

$chkViewer = New-Object System.Windows.Forms.CheckBox
$chkViewer.Text = '彻底清除（注册表 + 程序文件夹 + 残留引用）'
$chkViewer.Location = New-Object System.Drawing.Point(14, 22)
$chkViewer.AutoSize = $true
$gb1.Controls.Add($chkViewer)

$lblViewer = New-Object System.Windows.Forms.Label
$lblViewer.Location = New-Object System.Drawing.Point(34, 50)
$lblViewer.AutoSize = $true
$lblViewer.ForeColor = $script:Gray
$gb1.Controls.Add($lblViewer)

$gb2 = New-Object System.Windows.Forms.GroupBox
$gb2.Text = '② 智能播放器（BaiduNetdiskPlayer）'
$gb2.Location = New-Object System.Drawing.Point(15, 126)
$gb2.Size = New-Object System.Drawing.Size(530, 106)
$form.Controls.Add($gb2)

$chkPlayer = New-Object System.Windows.Forms.CheckBox
$chkPlayer.Text = '彻底注销（注册表 + “打开方式”列表残留引用）'
$chkPlayer.Location = New-Object System.Drawing.Point(14, 22)
$chkPlayer.AutoSize = $true
$gb2.Controls.Add($chkPlayer)

$chkPlayerFiles = New-Object System.Windows.Forms.CheckBox
$chkPlayerFiles.Text = '同时删除播放器程序文件（VastPlayer 内核 + 启动器）——网盘内置视频预览会失效'
$chkPlayerFiles.Location = New-Object System.Drawing.Point(14, 46)
$chkPlayerFiles.AutoSize = $true
$gb2.Controls.Add($chkPlayerFiles)

$lblPlayer = New-Object System.Windows.Forms.Label
$lblPlayer.Location = New-Object System.Drawing.Point(34, 74)
$lblPlayer.AutoSize = $true
$lblPlayer.ForeColor = $script:Gray
$gb2.Controls.Add($lblPlayer)

$rtb = New-Object System.Windows.Forms.RichTextBox
$rtb.Location = New-Object System.Drawing.Point(15, 242)
$rtb.Size = New-Object System.Drawing.Size(530, 148)
$rtb.ReadOnly = $true
$rtb.BackColor = [System.Drawing.Color]::White
$rtb.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$form.Controls.Add($rtb)

$btnRefresh = New-Object System.Windows.Forms.Button
$btnRefresh.Text = '重新检测'
$btnRefresh.Location = New-Object System.Drawing.Point(15, 402)
$btnRefresh.Size = New-Object System.Drawing.Size(96, 30)
$form.Controls.Add($btnRefresh)

$lblNote = New-Object System.Windows.Forms.Label
$lblNote.Text = '无需管理员权限'
$lblNote.Location = New-Object System.Drawing.Point(122, 409)
$lblNote.AutoSize = $true
$lblNote.ForeColor = $script:Gray
$form.Controls.Add($lblNote)

$btnClean = New-Object System.Windows.Forms.Button
$btnClean.Text = '开始清理'
$btnClean.Location = New-Object System.Drawing.Point(328, 402)
$btnClean.Size = New-Object System.Drawing.Size(104, 30)
try { $btnClean.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9, [System.Drawing.FontStyle]::Bold) } catch { }
$form.Controls.Add($btnClean)

$btnExit = New-Object System.Windows.Forms.Button
$btnExit.Text = '退出'
$btnExit.Location = New-Object System.Drawing.Point(444, 402)
$btnExit.Size = New-Object System.Drawing.Size(76, 30)
$form.Controls.Add($btnExit)

# ---------------- 逻辑 ----------------
$script:InstallDir = ''
$script:ViewerDir  = ''
$script:VastDir    = ''
$script:PlayerExe  = ''

function Get-InstallDir {
    $v = (Get-ItemProperty -Path 'HKCU\Software\Baidu\BaiduYunGuanjia' -Name installDir -ErrorAction SilentlyContinue).installDir
    if ([string]::IsNullOrWhiteSpace($v)) { return '' }
    return $v.Trim()
}

function Test-RegVal([string]$path, [string]$name) {
    return $null -ne (Get-ItemProperty -Path $path -Name $name -ErrorAction SilentlyContinue)
}

function Get-OwlCount {
    # 统计各扩展名 OpenWithList 下播放器/看图的残留条目数
    $c = 0
    Get-ChildItem 'HKCU:\Software\Classes' -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $p = 'HKCU:\Software\Classes\' + $_.PSChildName + '\OpenWithList'
        if (Test-Path -LiteralPath $p) {
            $c += (Get-ChildItem -LiteralPath $p -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match $script:Pattern }).Count
        }
    }
    return $c
}

function Add-Log([string]$text, [System.Drawing.Color]$color) {
    $rtb.SelectionStart = $rtb.TextLength
    $rtb.SelectionLength = 0
    $rtb.SelectionColor = $color
    $rtb.AppendText($text + [Environment]::NewLine)
    $rtb.SelectionColor = $rtb.ForeColor
    $rtb.ScrollToCaret()
    [System.Windows.Forms.Application]::DoEvents()
}

function Remove-RegKey([string]$path, [string]$desc) {
    if (Test-Path -LiteralPath $path) {
        try {
            Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction Stop
            Add-Log "    √ $desc：已删除" $script:Green
        } catch {
            Add-Log "    × $desc 删除失败：$($_.Exception.Message)" $script:Red
        }
    } else {
        Add-Log "    - $desc：不存在，跳过" $script:Gray
    }
}

function Remove-RegVal([string]$path, [string]$name, [string]$desc) {
    if ($null -ne (Get-ItemProperty -Path $path -Name $name -ErrorAction SilentlyContinue)) {
        try {
            Remove-ItemProperty -Path $path -Name $name -Force -ErrorAction Stop
            Add-Log "    √ $desc：已删除" $script:Green
        } catch {
            Add-Log "    × $desc 删除失败：$($_.Exception.Message)" $script:Red
        }
    } else {
        Add-Log "    - $desc：不存在，跳过" $script:Gray
    }
}

function Y($b) { if ($b) { '√' } else { '无' } }

function Refresh-Status {
    $script:InstallDir = Get-InstallDir
    if ([string]::IsNullOrWhiteSpace($script:InstallDir)) {
        $lblDir.Text = '未检测到网盘安装目录（可能未安装或已卸载干净）'
        $lblViewer.Text = '未检测到'
        $lblPlayer.Text = '未检测到'
        $chkViewer.Enabled = $false; $chkViewer.Checked = $false
        $chkPlayer.Enabled = $false; $chkPlayer.Checked = $false
        $chkPlayerFiles.Enabled = $false; $chkPlayerFiles.Checked = $false
        $btnClean.Enabled = $false
        return
    }
    $script:ViewerDir  = Join-Path $script:InstallDir 'module\ImageViewer'
    $script:VastDir    = Join-Path $script:InstallDir 'module\VastPlayer'
    $script:PlayerExe  = Join-Path $script:InstallDir 'module\BrowserEngine\BaiduNetdiskPlayerLaunch.exe'
    $lblDir.Text = "网盘安装目录：$script:InstallDir"

    $vFolder = Test-Path -LiteralPath $script:ViewerDir
    $v1 = Test-Path 'HKCU:\Software\Classes\BaiduNetdiskImageViewerAssociations'
    $v2 = Test-Path 'HKCU:\Software\Baidu\BaiduNetdiskImageViewer'
    $v3 = Test-RegVal 'HKCU:\Software\RegisteredApplications' 'BaiduNetdiskImageViewer'
    $viewerExists = $vFolder -or $v1 -or $v2 -or $v3
    $chkViewer.Enabled = $viewerExists
    $chkViewer.Checked = $viewerExists
    if ($viewerExists) {
        $lblViewer.Text = "文件夹：$(Y $vFolder)  ProgID：$(Y $v1)  设置键：$(Y $v2)  默认应用注册：$(Y $v3)"
    } else {
        $lblViewer.Text = '未检测到任何残留'
    }

    $p1 = Test-Path 'HKCU:\Software\Classes\BaiduNetdiskPlayerAssociations'
    $p2 = Test-Path 'HKCU:\Software\Baidu\BaiduNetdiskPlayer'
    $p3 = Test-RegVal 'HKCU:\Software\RegisteredApplications' 'BaiduNetdiskPlayer'
    $p4 = Test-Path 'HKCU:\Software\Classes\Applications\BaiduNetdiskPlayer.open'
    $p5 = Get-OwlCount
    $playerExists = $p1 -or $p2 -or $p3 -or $p4 -or ($p5 -gt 0)
    $chkPlayer.Enabled = $playerExists
    $chkPlayer.Checked = $playerExists
    if ($playerExists) {
        $lblPlayer.Text = "ProgID：$(Y $p1)  设置键：$(Y $p2)  默认应用：$(Y $p3)  打开方式条目：$(Y $p4)  OpenWithList 残留：$p5 处"
    } else {
        $lblPlayer.Text = '未检测到任何残留'
    }
    $chkPlayerFiles.Enabled = $playerExists
    if ($playerExists) {
        $chkPlayerFiles.Checked = (Test-Path -LiteralPath $script:VastDir) -or (Test-Path -LiteralPath $script:PlayerExe)
    }

    $btnClean.Enabled = ($viewerExists -or $playerExists)
}

function Invoke-Clean {
    $confirm = [System.Windows.Forms.MessageBox]::Show("确定开始清理勾选的项目吗？`n`n将删除对应的注册表项和程序文件（仅限两个组件相关目标）。`n注意：清理后立刻打开XX网盘会把组件重新注册回来。", '确认清理', 'YesNo', 'Question')
    if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    $btnClean.Enabled = $false
    $btnRefresh.Enabled = $false
    $rtb.Clear()
    Add-Log "──── 清理开始 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ────" $script:Gray

    # ---------- 智能看图 ----------
    if ($chkViewer.Checked) {
        Add-Log '' $script:Gray
        Add-Log '【1】智能看图：结束进程 + 注销注册项' $script:Ink
        if (Test-Path -LiteralPath $script:ViewerDir) {
            Get-ChildItem -LiteralPath $script:ViewerDir -Filter '*.exe' -ErrorAction SilentlyContinue | ForEach-Object {
                $n = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
                Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
                Add-Log "    已尝试结束进程：$n" $script:Gray
            }
        }
        Remove-RegKey 'HKCU:\Software\Classes\BaiduNetdiskImageViewerAssociations' '文件关联 ProgID'
        if (Test-Path 'HKLM:\SOFTWARE\Classes\BaiduNetdiskImageViewerAssociations') {
            try {
                Remove-Item 'HKLM:\SOFTWARE\Classes\BaiduNetdiskImageViewerAssociations' -Recurse -Force -ErrorAction Stop
                Add-Log '    √ HKLM ProgID：已删除' $script:Green
            } catch {
                Add-Log '    × HKLM ProgID 删除失败：需要管理员权限' $script:Red
            }
        }
        Remove-RegKey 'HKCU:\Software\Baidu\BaiduNetdiskImageViewer' '设置键'
        Remove-RegVal 'HKCU:\Software\RegisteredApplications' 'BaiduNetdiskImageViewer' '默认应用注册'
    }

    # ---------- 智能播放器 ----------
    if ($chkPlayer.Checked) {
        Add-Log '' $script:Gray
        Add-Log '【2】智能播放器：结束进程 + 注销注册项' $script:Ink
        if (Test-Path -LiteralPath $script:PlayerExe) {
            Get-Process -Name 'BaiduNetdiskPlayerLaunch' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        }
        Remove-RegKey 'HKCU:\Software\Classes\BaiduNetdiskPlayerAssociations' '文件关联 ProgID'
        Remove-RegKey 'HKCU:\Software\Baidu\BaiduNetdiskPlayer' '设置键'
        Remove-RegVal 'HKCU:\Software\RegisteredApplications' 'BaiduNetdiskPlayer' '默认应用注册'
        Remove-RegKey 'HKCU:\Software\Classes\Applications\BaiduNetdiskPlayer.open' '打开方式条目（Applications）'
    }

    # ---------- 深度扫描 ----------
    Add-Log '' $script:Gray
    Add-Log '【3】深度扫描：清理残留引用' $script:Ink

    # 3a. Classes 顶层键名匹配（兜底）
    $topKeys = @(Get-ChildItem 'HKCU:\Software\Classes' -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match $script:Pattern })
    foreach ($k in $topKeys) {
        try {
            Remove-Item -LiteralPath $k.PSPath -Recurse -Force -ErrorAction Stop
            Add-Log "    √ 删除残留键：$($k.PSChildName)" $script:Green
        } catch {
            Add-Log "    × 删除 $($k.PSChildName) 失败：$($_.Exception.Message)" $script:Red
        }
    }

    # 3b. 各扩展名下 OpenWithList 子键 + OpenWithProgids 值
    $owlHits = 0
    $owpHits = 0
    foreach ($ek in @(Get-ChildItem 'HKCU:\Software\Classes' -Directory -ErrorAction SilentlyContinue)) {
        $owl = "$($ek.PSPath)\OpenWithList"
        if (Test-Path -LiteralPath $owl) {
            foreach ($c in @(Get-ChildItem -LiteralPath $owl -ErrorAction SilentlyContinue)) {
                if ($c.PSChildName -match $script:Pattern) {
                    try {
                        Remove-Item -LiteralPath $c.PSPath -Recurse -Force -ErrorAction Stop
                        $owlHits++
                        Add-Log "    √ 打开方式残留：$($ek.PSChildName) → $($c.PSChildName)" $script:Green
                    } catch {
                        Add-Log "    × $($ek.PSChildName) → $($c.PSChildName)：$($_.Exception.Message)" $script:Red
                    }
                }
            }
        }
        $owp = "$($ek.PSPath)\OpenWithProgids"
        if (Test-Path -LiteralPath $owp) {
            $item = Get-Item -LiteralPath $owp
            foreach ($vn in @($item.Property)) {
                if ($vn -match $script:Pattern) {
                    try {
                        Remove-ItemProperty -LiteralPath $owp -Name $vn -Force -ErrorAction Stop
                        $owpHits++
                        Add-Log "    √ 关联引用：$($ek.PSChildName) → $vn" $script:Green
                    } catch {
                        Add-Log "    × $($ek.PSChildName) → ${vn}：$($_.Exception.Message)" $script:Red
                    }
                }
            }
        }
    }
    Add-Log "    OpenWithList 清理 $owlHits 处，OpenWithProgids 清理 $owpHits 处" $script:Gray

    # 3c. FileExts（UserChoice 默认打开方式 + OpenWithProgids）
    $feHits = 0
    $feRoot = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts'
    foreach ($ext in @(Get-ChildItem $feRoot -Directory -ErrorAction SilentlyContinue)) {
        $uc = "$($ext.PSPath)\UserChoice"
        if (Test-Path -LiteralPath $uc) {
            $progid = (Get-ItemProperty -LiteralPath $uc -ErrorAction SilentlyContinue).ProgID
            if ($progid -match $script:Pattern) {
                try {
                    Remove-Item -LiteralPath $uc -Recurse -Force -ErrorAction Stop
                    $feHits++
                    Add-Log "    √ 重置默认打开方式：$($ext.PSChildName)（曾被设为默认）" $script:Green
                } catch {
                    Add-Log "    × 重置 $($ext.PSChildName) 默认打开方式失败：$($_.Exception.Message)" $script:Red
                }
            }
        }
        $owp2 = "$($ext.PSPath)\OpenWithProgids"
        if (Test-Path -LiteralPath $owp2) {
            $item2 = Get-Item -LiteralPath $owp2
            foreach ($vn2 in @($item2.Property)) {
                if ($vn2 -match $script:Pattern) {
                    try {
                        Remove-ItemProperty -LiteralPath $owp2 -Name $vn2 -Force -ErrorAction Stop
                        $feHits++
                    } catch { }
                }
            }
        }
    }
    Add-Log "    文件关联缓存 FileExts 清理 $feHits 处" $script:Gray

    # 3d. RegisteredApplications 兜底扫描
    $ra = Get-Item 'HKCU:\Software\RegisteredApplications' -ErrorAction SilentlyContinue
    if ($ra) {
        foreach ($vn3 in @($ra.Property)) {
            if ($vn3 -match $script:Pattern) {
                try {
                    Remove-ItemProperty -Path 'HKCU:\Software\RegisteredApplications' -Name $vn3 -Force -ErrorAction Stop
                    Add-Log "    √ 默认应用注册：$vn3" $script:Green
                } catch {
                    Add-Log "    × 默认应用注册 $vn3：$($_.Exception.Message)" $script:Red
                }
            }
        }
    }

    # ---------- 文件 ----------
    if ($chkViewer.Checked) {
        Add-Log '' $script:Gray
        Add-Log '【4】智能看图：删除程序文件夹' $script:Ink
        if (Test-Path -LiteralPath $script:ViewerDir) {
            try {
                Remove-Item -LiteralPath $script:ViewerDir -Recurse -Force -ErrorAction Stop
                Add-Log '    √ 已删除（释放约 388 MB）' $script:Green
            } catch {
                Add-Log "    × 删除失败：$($_.Exception.Message)" $script:Red
                Add-Log '      请完全退出XX网盘后点“重新检测”再试' $script:Red
            }
        } else {
            Add-Log '    - 文件夹不存在，跳过' $script:Gray
        }
    }

    if ($chkPlayer.Checked -and $chkPlayerFiles.Checked) {
        Add-Log '' $script:Gray
        Add-Log '【5】智能播放器：删除程序文件' $script:Ink
        if (Test-Path -LiteralPath $script:VastDir) {
            try {
                Remove-Item -LiteralPath $script:VastDir -Recurse -Force -ErrorAction Stop
                Add-Log '    √ VastPlayer 内核已删除（网盘内置视频预览将失效）' $script:Green
            } catch {
                Add-Log "    × VastPlayer 删除失败：$($_.Exception.Message)" $script:Red
            }
        } else {
            Add-Log '    - VastPlayer 不存在，跳过' $script:Gray
        }
        if (Test-Path -LiteralPath $script:PlayerExe) {
            try {
                Remove-Item -LiteralPath $script:PlayerExe -Force -ErrorAction Stop
                Add-Log '    √ 播放器启动器已删除' $script:Green
            } catch {
                Add-Log "    × 启动器删除失败：$($_.Exception.Message)" $script:Red
            }
        } else {
            Add-Log '    - 播放器启动器不存在，跳过' $script:Gray
        }
    }

    # ---------- 复检 ----------
    Add-Log '' $script:Gray
    Add-Log '──── 复检 ────' $script:Gray
    if ($chkViewer.Checked) {
        $r1 = -not (Test-Path 'HKCU:\Software\Classes\BaiduNetdiskImageViewerAssociations')
        $r2 = -not (Test-Path 'HKCU:\Software\Baidu\BaiduNetdiskImageViewer')
        $r3 = -not (Test-RegVal 'HKCU:\Software\RegisteredApplications' 'BaiduNetdiskImageViewer')
        $r4 = -not (Test-Path -LiteralPath $script:ViewerDir)
        Add-Log "$(if ($r1) {'√'} else {'×'}) 看图 ProgID：$(if ($r1) {'已清除'} else {'仍存在'})" $(if ($r1) { $script:Green } else { $script:Red })
        Add-Log "$(if ($r2) {'√'} else {'×'}) 看图设置键：$(if ($r2) {'已清除'} else {'仍存在'})" $(if ($r2) { $script:Green } else { $script:Red })
        Add-Log "$(if ($r3) {'√'} else {'×'}) 看图默认应用注册：$(if ($r3) {'已清除'} else {'仍存在'})" $(if ($r3) { $script:Green } else { $script:Red })
        Add-Log "$(if ($r4) {'√'} else {'×'}) 看图程序文件夹：$(if ($r4) {'已清除'} else {'仍存在'})" $(if ($r4) { $script:Green } else { $script:Red })
    }
    if ($chkPlayer.Checked) {
        $q1 = -not (Test-Path 'HKCU:\Software\Classes\BaiduNetdiskPlayerAssociations')
        $q2 = -not (Test-Path 'HKCU:\Software\Baidu\BaiduNetdiskPlayer')
        $q3 = -not (Test-RegVal 'HKCU:\Software\RegisteredApplications' 'BaiduNetdiskPlayer')
        $q4 = -not (Test-Path 'HKCU:\Software\Classes\Applications\BaiduNetdiskPlayer.open')
        $q5 = (Get-OwlCount) -eq 0
        Add-Log "$(if ($q1) {'√'} else {'×'}) 播放器 ProgID：$(if ($q1) {'已清除'} else {'仍存在'})" $(if ($q1) { $script:Green } else { $script:Red })
        Add-Log "$(if ($q2) {'√'} else {'×'}) 播放器设置键：$(if ($q2) {'已清除'} else {'仍存在'})" $(if ($q2) { $script:Green } else { $script:Red })
        Add-Log "$(if ($q3) {'√'} else {'×'}) 播放器默认应用注册：$(if ($q3) {'已清除'} else {'仍存在'})" $(if ($q3) { $script:Green } else { $script:Red })
        Add-Log "$(if ($q4) {'√'} else {'×'}) 播放器打开方式条目：$(if ($q4) {'已清除'} else {'仍存在'})" $(if ($q4) { $script:Green } else { $script:Red })
        Add-Log "$(if ($q5) {'√'} else {'×'}) OpenWithList 残留：$(if ($q5) {'已清除'} else {'仍有残留'})" $(if ($q5) { $script:Green } else { $script:Red })
    }

    Add-Log '' $script:Gray
    Add-Log '清理结束。请【不要立刻打开XX网盘】，否则组件会被重新注册。' $script:Ink
    Add-Log '“打开方式”列表可能需要注销或重启电脑后才完全刷新。' $script:Ink
    [System.Windows.Forms.MessageBox]::Show('清理完成！详情见窗口日志。', '完成', 'OK', 'Information') | Out-Null
    $btnClean.Enabled = $true
    $btnRefresh.Enabled = $true
    Refresh-Status
}

$btnClean.Add_Click({ Invoke-Clean })
$btnRefresh.Add_Click({ Refresh-Status; Add-Log '已重新检测。' $script:Gray })
$btnExit.Add_Click({ $form.Close() })
$form.Add_Shown({
    Refresh-Status
    Add-Log '工具已就绪：状态已按当前系统检测，直接点击“开始清理”即可。' $script:Ink
    Add-Log '提示：清理后请勿立刻打开XX网盘，否则它会重新注册这些组件。' $script:Ink
})

[System.Windows.Forms.Application]::Run($form)
