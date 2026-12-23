# NAME: Компоненты для старых игр и программ
# DESC: Ставит .NET Framework 3.5 и DirectPlay - без них многие старые игры и программы (бухгалтерия, учётные системы) пишут об ошибке или не запускаются. Нужен интернет, займёт 5-15 минут
# ICON: box
# RUN: Установить
# BACK: Удалить
# TIMEOUT: 2400
# CHECK: Test-Reg 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v3.5' 'Install' 1

#Requires -RunAsAdministrator
# Continue: при Stop перенаправление 2>&1 у нативной команды обрывает скрипт до проверки $LASTEXITCODE.
$ErrorActionPreference = "Continue"

try {
    $dism = Join-Path $env:WINDIR 'System32\dism.exe'
    $fail = @()
    # LegacyComponents - родитель DirectPlay; без него DirectPlay не включится.
    foreach ($f in @(@('NetFx3', '.NET Framework 3.5'), @('LegacyComponents', 'Компоненты прежних версий'), @('DirectPlay', 'DirectPlay'))) {
        Write-Output ("[*] " + $f[1] + "...")
        $out = & $dism /Online /Enable-Feature /FeatureName:$($f[0]) /All /NoRestart /Quiet 2>&1 | Out-String
        # 3010 - установлено, нужна перезагрузка.
        if ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 3010) { Write-Output ("    готово") }
        else {
            $fail += $f[1]
            Write-Output ("    не получилось, код " + $LASTEXITCODE + ": " + ($out.Trim() -split "`r?`n" | Where-Object { $_ } | Select-Object -Last 1))
        }
    }
    if ($fail.Count) {
        Write-Output ("[X] Не установлено: " + ($fail -join ', ') + ". Частая причина - нет интернета или Центр обновления выключен (его можно вернуть на этой же вкладке).")
        exit 1
    }
    Write-Output "[OK] Компоненты установлены. Если игра всё равно не запускается - перезагрузите ПК."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
