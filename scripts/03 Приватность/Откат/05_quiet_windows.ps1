# NAME: Откат: Диагностические данные
# DESC: Снимает политику уровня диагностики (Windows вернётся к своему уровню) и включает задачи сбора и отчёты об ошибках
# TAGS: 1
# ICON: undo

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

function Del-Prop($Path, $Name) {
    try { Remove-ItemProperty -LiteralPath $Path -Name $Name -Force -ErrorAction Stop } catch {}
}
function Clear-Snapshots([string]$Kind) {
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    Get-ChildItem -LiteralPath $dir -Filter ($Kind + '-*.json') -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
}

try {
    $p = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
    Del-Prop $p "AllowTelemetry"
    Del-Prop $p "DoNotShowFeedbackNotifications"
    Del-Prop "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting" "Disabled"
    $tasks = @(
        @{ TaskName = "Microsoft Compatibility Appraiser"; TaskPath = "\Microsoft\Windows\Application Experience\" },
        @{ TaskName = "ProgramDataUpdater"; TaskPath = "\Microsoft\Windows\Application Experience\" },
        @{ TaskName = "Consolidator"; TaskPath = "\Microsoft\Windows\Customer Experience Improvement Program\" },
        @{ TaskName = "UsbCeip"; TaskPath = "\Microsoft\Windows\Customer Experience Improvement Program\" },
        @{ TaskName = "DmClient"; TaskPath = "\Microsoft\Windows\Feedback\Siuf\" }
    )
    # Остальные задачи - только те, что выключил твик (записаны в снимках).
    $dir = Join-Path $env:ProgramData 'PotatoPC\backups'
    foreach ($f in @(Get-ChildItem -LiteralPath $dir -Filter 'diagtasks-*.json' -File -ErrorAction SilentlyContinue)) {
        try { $saved = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop } catch { continue }
        foreach ($s in @($saved)) {
            if ($s.TaskName -and @($tasks | Where-Object { $_.TaskName -eq $s.TaskName }).Count -eq 0) { $tasks += @{ TaskName = $s.TaskName; TaskPath = $s.TaskPath } }
        }
    }
    $on = 0
    foreach ($t in $tasks) {
        $task = $null
        try { $task = Get-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop } catch {}
        if (-not $task) { continue }
        try { if ($task.State -eq 'Disabled') { Enable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop | Out-Null }; $on++ }
        catch { Write-Output ("[!] " + $t.TaskName + ": " + $_.Exception.Message) }
    }
    Clear-Snapshots 'diagtasks'
    Write-Output ("[*] Задач включено: " + $on)
    Write-Output "[OK] Диагностика возвращена к заводской."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
