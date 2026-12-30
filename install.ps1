param(
    [switch]$Silent
)

$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$Src = Join-Path $Root 'cursors'
$Dest = Join-Path $env:LOCALAPPDATA 'XiaoNaCursors\cursors'
$BackupDir = Join-Path $env:LOCALAPPDATA 'XiaoNaCursors'
$BackupFile = Join-Path $BackupDir 'backup.json'
$SchemeName = '小钠 XiaoNa'

if (-not (Test-Path $Src)) {
    Write-Host "找不到光标目录: $Src" -ForegroundColor Red
    exit 1
}
New-Item -ItemType Directory -Force -Path $Dest | Out-Null
Copy-Item -Path (Join-Path $Src '*.ani') -Destination $Dest -Force

$roles = @(
    'Arrow','Help','AppStarting','Wait','Crosshair','IBeam','NWPen',
    'No','SizeNS','SizeWE','SizeNWSE','SizeNESW','SizeAll','UpArrow','Hand'
)
$slots = $roles + @('Pin','Person')

$basePath = 'Control Panel\Cursors'
$curKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($basePath, $true)
if ($null -eq $curKey) { throw "无法打开注册表 $basePath" }

try {
    # 首次安装时备份原有指针配置，卸载时可原样恢复
    if (-not (Test-Path $BackupFile)) {
        $bak = [ordered]@{ DefaultName = [string]$curKey.GetValue(''); Values = [ordered]@{} }
        foreach ($role in $roles) {
            $bak.Values[$role] = [string]$curKey.GetValue($role, '')
        }
        try { $bak.CursorBaseSize = [int]$curKey.GetValue('CursorBaseSize', -1) }
        catch { $bak.CursorBaseSize = -1 }
        $bak | ConvertTo-Json -Depth 4 | Set-Content -Path $BackupFile -Encoding UTF8
    }
    $curKey.SetValue('', $SchemeName, [Microsoft.Win32.RegistryValueKind]::String)
    $curKey.SetValue('Scheme Source', 1, [Microsoft.Win32.RegistryValueKind]::DWord)
    foreach ($role in $roles) {
        $curKey.SetValue($role, (Join-Path $Dest ($role + '.ani')),
                         [Microsoft.Win32.RegistryValueKind]::ExpandString)
    }
} finally {
    $curKey.Close()
}

$schemeKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey((Join-Path $basePath 'Schemes'), $true)
if ($null -eq $schemeKey) {
    $schemeKey = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey((Join-Path $basePath 'Schemes'))
}
try {
    $line = ($slots | ForEach-Object {
        if ($roles -contains $_) { Join-Path $Dest ($_ + '.ani') } else { '' }
    }) -join ','
    $schemeKey.SetValue($SchemeName, $line, [Microsoft.Win32.RegistryValueKind]::ExpandString)
} finally {
    $schemeKey.Close()
}

Add-Type -Namespace Win32 -Name User32 -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true)]
public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
'@
# SPI_SETCURSORS = 0x0057, SPIF_UPDATEINIFILE | SPIF_SENDCHANGE = 3
[void][Win32.User32]::SystemParametersInfo(0x0057, 0, [IntPtr]::Zero, 3)

if (-not $Silent) {
    Write-Host ""
    Write-Host "小钠鼠标指针已安装并生效（单文件内嵌 32/48/64 三套精修图）" -ForegroundColor Green
    Write-Host "文件位置：$Dest"
    Write-Host "方案名称：$SchemeName"
    Write-Host "想换回系统默认，请双击「卸载小钠指针.bat」。"
}
