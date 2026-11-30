# NAME: Оптимизация игр в оконном режиме
# DESC: Старые игры на DirectX 10/11 в окне и «окне без рамки» выводят кадры так же быстро, как в полноэкранном: меньше задержка, работает VRR. Только Windows 11
# TAGS: 1,win11
# ICON: gpu
# PRESET: game
# CHECK: ([string](Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' -ErrorAction SilentlyContinue).DirectXUserGlobalSettings) -match 'SwapEffectUpgradeEnable=1'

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
    $k = "HKCU:\Software\Microsoft\DirectX\UserGpuPreferences"
    $n = "DirectXUserGlobalSettings"
    $before = @(Get-RegState @(,@($k, $n)))
    Save-Snapshot 'dxwindowed' $before
    # В этой строке Windows хранит и другие настройки графики («VRROptimizeEnable=0;...») - их сохраняем.
    $pairs = [ordered]@{}
    if ($before[0].Exists) {
        foreach ($p in ([string]$before[0].Value -split ';')) {
            if ($p -match '^\s*([^=]+?)\s*=\s*(.*?)\s*$') { $pairs[$Matches[1]] = $Matches[2] }
        }
    }
    $pairs['SwapEffectUpgradeEnable'] = '1'
    $text = (@($pairs.Keys | ForEach-Object { $_ + '=' + $pairs[$_] }) -join ';') + ';'
    Set-Reg $k $n $text 'String'
    Write-Output "[OK] Оптимизация оконных игр включена. Перезапусти игры."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
