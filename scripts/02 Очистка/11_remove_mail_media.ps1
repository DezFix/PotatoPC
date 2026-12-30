# NAME: Удалить Почту, Outlook, OneNote, медиаплеер и диктофон
# DESC: Встроенные приложения, которыми многие пользуются: «Почта и Календарь», новый Outlook, OneNote из Магазина, медиаплеер Windows, «Запись голоса». Если почта настроена в них - сначала настройте её в другой программе. Программы из пакета Office не трогает
# TAGS: 2
# ICON: broom
# PRESET: potato,game
# CHECK: -not (Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object { @('Microsoft.windowscommunicationsapps','Microsoft.OutlookForWindows','Microsoft.Office.OneNote','Microsoft.ZuneMusic','Microsoft.WindowsSoundRecorder') -contains $_.Name })
# TIMEOUT: 900

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    # Отдельно от 04_remove_bloat: в офисе этим работают, поэтому в пресет «Офис» не входит.
    $apps = @(
        "Microsoft.windowscommunicationsapps","Microsoft.OutlookForWindows","Microsoft.Office.OneNote","Microsoft.ZuneMusic","Microsoft.WindowsSoundRecorder"
    )
    $n = 0; $nProv = 0
    $errors = 0
    $provisioned = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop)
    foreach ($app in $apps) {
        $pkgs = @(Get-AppxPackage -Name $app -ErrorAction Stop)
        foreach ($pkg in $pkgs) {
            try {
                Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction Stop
                $remaining = @(Get-AppxPackage -Name $app -ErrorAction Stop | Where-Object { $_.PackageFullName -eq $pkg.PackageFullName })
                if ($remaining.Count -gt 0) { throw "пакет остался после удаления" }
                $n++
            } catch {
                $errors++
                Write-Output ("[!] " + $app + ": " + $_)
            }
        }
        $provs = @($provisioned | Where-Object { $_.DisplayName -eq $app })
        foreach ($prov in $provs) {
            try {
                Remove-AppxProvisionedPackage -Online -PackageName $prov.PackageName -ErrorAction Stop | Out-Null
                $remaining = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop | Where-Object { $_.PackageName -eq $prov.PackageName })
                if ($remaining.Count -gt 0) { throw "пакет остался в образе" }
                $nProv++
            } catch {
                $errors++
                Write-Output ("[!] " + $app + " (образ): " + $_)
            }
        }
    }
    $summary = "[OK] Удалено приложений: " + $n + "; из образа: " + $nProv
    if ($errors -gt 0) {
        # Часть пакетов занята работающими программами - это не провал всей
        # операции, раньше из-за одного такого пакета скрипт светил "✗ Ошибка".
        $summary += "; не удалось: " + $errors + " (занято программами - закрой их и прогони ещё раз)"
    }
    Write-Output $summary
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
