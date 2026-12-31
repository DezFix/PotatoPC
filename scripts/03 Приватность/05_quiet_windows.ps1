# NAME: Диагностические данные на минимум
# DESC: Ставит минимальный уровень AllowTelemetry, гасит подсказки отзывов и отключает отправку отчётов об ошибках в Microsoft и задачи сбора данных в Планировщике (CEIP, Appraiser и др.)
# TAGS: 1
# ICON: 🕵️
# PRESET: potato,office,game
# CHECK: (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name AllowTelemetry -ErrorAction Stop).AllowTelemetry -le 1 -and (Test-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting' 'Disabled' 1)

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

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
    $telemetryValue = 1
    try {
        $edition = [string](Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name EditionID -ErrorAction Stop).EditionID
        if ($edition -match '(?i)(Enterprise|Education|Server|IoT)') { $telemetryValue = 0 }
    } catch {
        # Раньше здесь был throw - и до отключения пяти задач планировщика
        # управление не доходило вовсе, хотя они к редакции Windows отношения
        # не имеют. Теперь предупреждение и работа продолжается.
        Write-Output ("[!] Не удалось определить редакцию (" + $_.Exception.Message + "); ставлю AllowTelemetry=1")
    }
    # Только политика. Ветка ...\CurrentVersion\Policies\DataCollection - это
    # устаревшее зеркало, при наличии настоящей политики оно игнорируется, а
    # любой будущий аудит может по нему ошибочно судить о настройке.
    $p = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
    if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
    Set-ItemProperty -LiteralPath $p -Name "AllowTelemetry" -Value $telemetryValue -Type DWord -Force
    if ([int](Get-ItemProperty -LiteralPath $p -Name "AllowTelemetry" -ErrorAction Stop).AllowTelemetry -ne $telemetryValue) {
        throw "AllowTelemetry не записался"
    }
    Set-ItemProperty -LiteralPath $p -Name "DoNotShowFeedbackNotifications" -Value 1 -Type DWord -Force

    # Отчёты о сбоях программ в Microsoft. Дампы синего экрана пишет не эта
    # служба, поэтому C:\Windows\Minidump остаётся.
    $wer = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting"
    if (-not (Test-Path -LiteralPath $wer)) { New-Item -Path $wer -Force | Out-Null }
    Set-ItemProperty -LiteralPath $wer -Name "Disabled" -Value 1 -Type DWord -Force

    $tasks = @(
        @{ TaskName = "Microsoft Compatibility Appraiser"; TaskPath = "\Microsoft\Windows\Application Experience\" },
        @{ TaskName = "ProgramDataUpdater"; TaskPath = "\Microsoft\Windows\Application Experience\" },
        @{ TaskName = "Consolidator"; TaskPath = "\Microsoft\Windows\Customer Experience Improvement Program\" },
        @{ TaskName = "UsbCeip"; TaskPath = "\Microsoft\Windows\Customer Experience Improvement Program\" },
        @{ TaskName = "DmClient"; TaskPath = "\Microsoft\Windows\Feedback\Siuf\" },
        @{ TaskName = "DmClientOnScenarioDownload"; TaskPath = "\Microsoft\Windows\Feedback\Siuf\" },
        # Windows 11 24H2: второй экземпляр Appraiser.
        @{ TaskName = "Microsoft Compatibility Appraiser Exp"; TaskPath = "\Microsoft\Windows\Application Experience\" },
        @{ TaskName = "Proxy"; TaskPath = "\Microsoft\Windows\Autochk\" },
        @{ TaskName = "Microsoft-Windows-DiskDiagnosticDataCollector"; TaskPath = "\Microsoft\Windows\DiskDiagnostic\" },
        @{ TaskName = "QueueReporting"; TaskPath = "\Microsoft\Windows\Windows Error Reporting\" }
        # MareBackup не трогаем: он собирает список программ для «Архивации Windows».
    )
    $off = 0; $found = 0; $changed = @()
    foreach ($t in $tasks) {
        $task = $null
        try { $task = Get-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop } catch { $task = $null }
        if ($null -eq $task) { continue }
        $found++
        if ($task.State -eq 'Disabled') { $off++; continue }
        try { Disable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop | Out-Null; $off++; $changed += [pscustomobject]$t }
        catch { Write-Output ("[!] Задача " + $t.TaskName + ": " + $_.Exception.Message) }
    }
    # Откат включит только то, что выключили мы: часть задач бывает выключена с завода.
    if ($changed.Count) { Save-Snapshot 'diagtasks' $changed }
    Write-Output ("[OK] Диагностические данные на минимуме (AllowTelemetry=" + $telemetryValue + "), задач сбора отключено: " + $off + " из " + $found + ". Отчёты об ошибках не отправляются.")
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
