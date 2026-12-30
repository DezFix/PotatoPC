# NAME: Отключить изоляцию ядра (VBS и «Целостность памяти»)
# DESC: В Win11 включена по умолчанию и съедает 5-15% FPS, а на старых процессорах тормозит всю систему. Минус: слабее защита от вредоносных драйверов, в «Безопасности Windows» будет предупреждение. Поэтому не входит в пресеты - решайте сами. Нужна перезагрузка
# TAGS: 3
# ICON: cpu
# CHECK: (Test-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled' 0) -and (Test-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard' 'EnableVirtualizationBasedSecurity' 0)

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
    $dg = "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard"
    $hv = "$dg\Scenarios\HypervisorEnforcedCodeIntegrity"
    $pol = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard"
    $items = @(@($dg, 'EnableVirtualizationBasedSecurity'), @($hv, 'Enabled'),
               @($pol, 'EnableVirtualizationBasedSecurity'), @($pol, 'HypervisorEnforcedCodeIntegrity'))
    $before = @(Get-RegState $items)
    Save-Snapshot 'vbs' $before

    $locked = $false
    try { $locked = ([int](Get-ItemProperty -LiteralPath $hv -Name 'Locked' -ErrorAction Stop).Locked -eq 1) } catch {}

    Set-Reg $dg 'EnableVirtualizationBasedSecurity' 0
    Set-Reg $hv 'Enabled' 0
    # Групповую политику трогаем, только если её кто-то уже включил - иначе её просто нет.
    foreach ($s in @($before | Where-Object { $_.Path -eq $pol -and $_.Exists })) { Set-Reg $pol $s.Name 0 }

    $running = $null
    try {
        $info = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop
        $running = ([int]$info.VirtualizationBasedSecurityStatus -eq 2)
    } catch {}
    if ($locked) { Write-Output "[!] «Целостность памяти» закреплена в UEFI (Locked=1): Windows может включить её снова. Тогда выключи вручную: Безопасность Windows > Безопасность устройства > Изоляция ядра." }
    if ($running -eq $true) { Write-Output "[*] Сейчас VBS работает - выключится после перезагрузки." }
    elseif ($running -eq $false) { Write-Output "[=] VBS и так не работал - прироста скорости не будет, но и включиться сам он теперь не должен." }
    Write-Output "[OK] Изоляция ядра выключена. Перезагрузи ПК."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
