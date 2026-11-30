# NAME: Аппаратное планирование GPU (HAGS)
# DESC: Видеокарта сама распределяет свою память: меньше задержка ввода, нужно для генерации кадров DLSS 3. Windows 10 2004+ и 11, видеокарты NVIDIA GTX 10xx / AMD RX 5000 и новее. Нужна перезагрузка
# TAGS: 1
# ICON: gpu
# PRESET: game
# CHECK: Test-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

function Set-Reg($Path, $Name, $Value, $Type = "DWord") {
    if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Type -Force
}
function Get-RegState([object[]]$Items) {
    # Как было: для каждой пары [путь, имя] - есть ли значение, само значение и его тип.
    foreach ($i in $Items) {
        $o = [ordered]@{ Path = $i[0]; Name = $i[1]; Exists = $false; Value = $null; Kind = 'DWord' }
        try {
            $k = Get-Item -LiteralPath $i[0] -ErrorAction Stop
            if (@($k.GetValueNames()) -contains $i[1]) {
                $o.Exists = $true
                $o.Value = $k.GetValue($i[1], $null, 'DoNotExpandEnvironmentNames')
                $o.Kind = [string]$k.GetValueKind($i[1])
            }
        } catch {}
        [pscustomobject]$o
    }
}
function Save-Snapshot([string]$Kind, $Data) {
    try {
        $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        $f = Join-Path $dir ($Kind + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
        ConvertTo-Json -InputObject @($Data) -Depth 5 | Out-File -LiteralPath $f -Encoding UTF8 -Force
        Write-Output ("[*] Как было - сохранено: " + $f)
    } catch { Write-Output ("[!] Снимок не сохранён: " + $_.Exception.Message) }
}
try {
    $build = [Environment]::OSVersion.Version.Build
    if ($build -lt 19041) { Write-Output ("[=] Нужна Windows 10 версии 2004 или новее (сейчас сборка " + $build + ") - пропускаю."); exit 0 }
    $k = "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"
    Save-Snapshot 'hags' @(Get-RegState @(,@($k, 'HwSchMode')))
    Set-Reg $k 'HwSchMode' 2
    Write-Output "[*] Если видеокарта или драйвер не умеют HAGS, Windows просто не включит его - вреда нет."
    Write-Output "[OK] Аппаратное планирование GPU включено. Перезагрузи ПК."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
