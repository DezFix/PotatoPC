# NAME: Защитить пароли в памяти Windows (LSA)
# DESC: Программы для кражи паролей (Mimikatz) не смогут прочитать их из памяти, даже с правами админа. Сначала проверяет журнал: если смарт-карта, криптопровайдер или другая программа перестала бы работать, твик не включается. Windows 11 22H2 и новее, нужна перезагрузка
# TAGS: 2,win11
# ICON: lock
# PRESET: office
# CHECK: (Test-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'RunAsPPL' 2) -or (Test-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'RunAsPPL' 1)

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
function Get-LsaBlockedFiles([object[]]$EventXml) {
    # Файлы, которые защищённый lsass.exe не загрузил бы. Остальные программы не интересны.
    $files = @()
    foreach ($x in $EventXml) {
        $data = @{}
        foreach ($n in @(([xml]$x).Event.EventData.Data)) { $data[[string]$n.Name] = [string]$n.'#text' }
        if ($data['ProcessNameBuffer'] -match '(?i)\\lsass\.exe$' -and $data['FileNameBuffer']) { $files += ($data['FileNameBuffer'] -replace '^.*\\', '') }
    }
    return @($files | Sort-Object -Unique)
}
try {
    # Значение 2 (без записи в UEFI) понимает только Windows 11 22H2+. Значение 1 на старых
    # версиях при Secure Boot пишется в прошивку, и через реестр его уже не снять - не ставим.
    if ([Environment]::OSVersion.Version.Build -lt 22621) { Write-Output "[=] Нужна Windows 11 22H2 или новее. Ничего не менял."; exit 0 }
    $k = "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa"
    $before = @(Get-RegState @(,@($k, 'RunAsPPL')))
    if ($before[0].Exists -and @(1, 2) -contains [int]$before[0].Value) { Write-Output "[=] Защита LSA уже включена. Ничего не менял."; exit 0 }
    # Windows 11 22H2+ сама записывает, что сломалось бы: 3065 и 3066.
    $xml = @()
    try {
        $xml = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-CodeIntegrity/Operational'; Id = 3065, 3066; StartTime = (Get-Date).AddDays(-60) } -ErrorAction Stop | ForEach-Object { $_.ToXml() })
    } catch {
        if ($_.FullyQualifiedErrorId -notmatch 'NoMatchingEventsFound') { throw ("журнал CodeIntegrity не прочитан, проверить совместимость нельзя: " + $_.Exception.Message) }
    }
    $blocked = @(Get-LsaBlockedFiles $xml)
    if ($blocked.Count -gt 0) {
        Write-Output ("[X] Не включаю: с защитой перестали бы загружаться " + ($blocked -join ', ') + ". Обновите программу, которой они принадлежат, и попробуйте снова.")
        exit 1
    }
    Save-Snapshot 'lsa' $before
    Set-Reg $k 'RunAsPPL' 2
    if ([int](Get-ItemProperty -LiteralPath $k -Name 'RunAsPPL' -ErrorAction Stop).RunAsPPL -ne 2) { throw "RunAsPPL не записался" }
    Write-Output "[OK] Защита LSA включена. Перезагрузи ПК и проверь вход и смарт-карты."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
