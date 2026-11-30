# NAME: Откат: Вернуть Microsoft Teams
# DESC: Переподключает Teams, если его файлы ещё в системе. Иначе открывает страницу Teams в Microsoft Store
# TAGS: 1
# ICON: undo

#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
try {
    $pkgs = @(Get-AppxPackage -AllUsers -Name 'MSTeams' -ErrorAction Stop)
    $n = 0
    foreach ($pkg in $pkgs) {
        try {
            $manifest = Join-Path ([string]$pkg.InstallLocation) "AppXManifest.xml"
            if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) { throw "нет AppXManifest.xml" }
            Add-AppxPackage -Register $manifest -DisableDevelopmentMode -ErrorAction Stop | Out-Null
            $n++
        } catch { Write-Output ("[!] " + $pkg.Name + ": " + $_.Exception.Message) }
    }
    if ($n -gt 0) { Write-Output "[OK] Teams переподключён."; exit 0 }
    Write-Output "[=] Файлов Teams в системе нет - открываю Microsoft Store."
    try { Start-Process 'ms-windows-store://search/?query=Microsoft%20Teams' } catch {}
    Write-Output "[OK] Установи Teams из открывшегося окна Store."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
