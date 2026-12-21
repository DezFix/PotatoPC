# NAME: Контроль памяти: авточистка диска Windows
# DESC: Включает Storage Sense: раз в месяц Windows сама удаляет ненужные временные файлы, а из Корзины - то, что лежит больше 30 дней
# TAGS: 1
# ICON: 🧽
# PRESET: potato,office,game
# CHECK: Test-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy' '01' 1

$ErrorActionPreference = "Stop"
try {
    $p = "HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy"
    if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
    # 01 - включено, 04 - удалять временные файлы, 256 - сколько дней хранить Корзину,
    # 2048 - как часто запускать (30 = раз в месяц).
    Set-ItemProperty -LiteralPath $p -Name "01" -Value 1 -Type DWord -Force
    Set-ItemProperty -LiteralPath $p -Name "04" -Value 1 -Type DWord -Force
    Set-ItemProperty -LiteralPath $p -Name "256" -Value 30 -Type DWord -Force
    Set-ItemProperty -LiteralPath $p -Name "2048" -Value 30 -Type DWord -Force
    foreach ($n in @("01","04","256","2048")) {
        $v = Get-ItemProperty -LiteralPath $p -Name $n -ErrorAction SilentlyContinue
        if ($null -eq $v) { throw ("параметр не записался: " + $n) }
    }
    Write-Output "[OK] Контроль памяти включён: чистка раз в месяц, Корзина - старше 30 дней."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
