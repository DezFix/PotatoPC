# NAME: Без окна «Залипание клавиш» в играх
# DESC: Убирает сочетания 5×Shift, долгий Shift и 5 секунд NumLock: окно «Включить залипание клавиш?» больше не выкидывает из игры. Сами функции доступны в Параметрах. После перезахода
# TAGS: 1
# ICON: key
# PRESET: game
# CHECK: (([int](Get-ItemProperty -LiteralPath 'HKCU:\Control Panel\Accessibility\StickyKeys' -Name 'Flags' -ErrorAction Stop).Flags) -band 4) -eq 0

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
    $base = "HKCU:\Control Panel\Accessibility"
    # Флаг 4 (…_HOTKEYACTIVE) - «включать сочетанием клавиш». Снимаем только его,
    # включённое пользователем залипание (флаг 1) не трогаем.
    $keys = @(
        @("$base\StickyKeys", 'Flags', 510),
        @("$base\ToggleKeys", 'Flags', 62),
        @("$base\Keyboard Response", 'Flags', 126)
    )
    Save-Snapshot 'stickykeys' @(Get-RegState @($keys | ForEach-Object { ,@($_[0], $_[1]) }))
    foreach ($s in $keys) {
        $cur = $s[2]
        try { $cur = [int](Get-ItemProperty -LiteralPath $s[0] -Name $s[1] -ErrorAction Stop).($s[1]) } catch {}
        Set-Reg $s[0] $s[1] ([string]($cur -band (-bnot 4))) 'String'
    }
    Write-Output "[OK] Сочетания залипания клавиш выключены. Сработает после перезахода в систему."
    exit 0
} catch {
    Write-Output ("[X] Ошибка: " + $_)
    exit 1
}
