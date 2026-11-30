# NAME: Вернуть доступ к старым NAS и роутерам
# DESC: Только если после обновления перестали открываться сетевые папки на NAS, роутере или старом ПК («Нет доступа», ошибка 0x80070035). Разрешает гостевой вход и вход без подписи SMB. Минус: в чужой сети такой вход легче подменить
# TAGS: 2
# ICON: router
# CHECK: Test-Reg 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters' 'AllowInsecureGuestAuth' 1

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
    $p = "HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters"
    $pol = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\LanmanWorkstation"
    $set = @(
        # Гостевой вход без пароля (большинство NAS и роутеров с флешкой).
        @($p, 'AllowInsecureGuestAuth', 1),
        @($pol, 'AllowInsecureGuestAuth', 1),
        # Windows 11 24H2 требует подпись SMB, а старые устройства её не умеют.
        @($p, 'RequireSecuritySignature', 0)
    )
    Save-Snapshot 'nasguest' @(Get-RegState @($set | ForEach-Object { ,@($_[0], $_[1]) }))
    foreach ($s in $set) { Set-Reg $s[0] $s[1] $s[2] }
    try { Set-SmbClientConfiguration -EnableInsecureGuestLogons $true -RequireSecuritySignature $false -Force -Confirm:$false -ErrorAction Stop }
    catch { Write-Output "[*] Настройка записана в реестр - заработает после перезагрузки." }
    Write-Output "[OK] Доступ к старым сетевым устройствам разрешён. Если папка не открылась - перезагрузи ПК."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
