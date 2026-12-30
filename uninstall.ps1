param(
    [switch]$Silent
)

$ErrorActionPreference = 'Stop'
$BackupDir = Join-Path $env:LOCALAPPDATA 'XiaoNaCursors'
$BackupFile = Join-Path $BackupDir 'backup.json'

$roles = @(
    'Arrow','Help','AppStarting','Wait','Crosshair','IBeam','NWPen',
    'No','SizeNS','SizeWE','SizeNWSE','SizeNESW','SizeAll','UpArrow','Hand'
)
$basePath = 'Control Panel\Cursors'

if (Test-Path $BackupFile) {
    $bak = Get-Content -Path $BackupFile -Raw -Encoding UTF8 | ConvertFrom-Json
} else {
    $bak = [pscustomobject]@{ DefaultName = 'Windows Default'; Values = [pscustomobject]@{} }
}

$curKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($basePath, $true)
if ($null -ne $curKey) {
    try {
        $curKey.SetValue('', [string]$bak.DefaultName, [Microsoft.Win32.RegistryValueKind]::String)
        foreach ($role in $roles) {
            $old = ''
            if ($null -ne $bak.Values -and $null -ne $bak.Values.PSObject.Properties[$role]) {
                $old = [string]$bak.Values.$role
            }
            if ($old) {
                $curKey.SetValue($role, $old, [Microsoft.Win32.RegistryValueKind]::ExpandString)
            } else {
                $curKey.DeleteValue($role, $false)
            }
        }
        if ($null -ne $bak.PSObject.Properties['CursorBaseSize'] -and [int]$bak.CursorBaseSize -ge 0) {
            $curKey.SetValue('CursorBaseSize', [int]$bak.CursorBaseSize, [Microsoft.Win32.RegistryValueKind]::DWord)
        }
    } finally {
        $curKey.Close()
    }
}

$schemeKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey((Join-Path $basePath 'Schemes'), $true)
if ($null -ne $schemeKey) {
    try {
        foreach ($name in @('小钠 XiaoNa', '小钠 XiaoNa (32px)', '小钠 XiaoNa (48px)', 'XiaoNa')) {
            $schemeKey.DeleteValue($name, $false)
        }
    } finally {
        $schemeKey.Close()
    }
}

Add-Type -Namespace Win32 -Name User32 -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true)]
public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
'@
[void][Win32.User32]::SystemParametersInfo(0x0057, 0, [IntPtr]::Zero, 3)

if (Test-Path $BackupDir) {
    Remove-Item -Path $BackupDir -Recurse -Force
}

if (-not $Silent) {
    Write-Host '已卸载小钠鼠标指针，并恢复安装前的指针设置。' -ForegroundColor Green
}
