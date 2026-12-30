# Plugins

**English** · [Русский](PLUGINS.ru.md)

PotatoPC consists of two kinds of plugins:

1. **Tweaks** are separate `.ps1` files in `scripts\<NN Section>\`. They appear on the **Твики** (Tweaks) page.
2. **Tabs** are `.ps1` files in `pages\`. They appear in the side menu.

Put the file in the folder and press **Обновить** (Refresh) on the tweaks page. For a tab, restart the program.

## Tweak

`scripts\06 Мои\01_no_bluetooth.ps1`:

```powershell
# NAME: Отключить службы Bluetooth
# DESC: Если Bluetooth не нужен - минус две службы в фоне
# TAGS: 2
# ICON: plug
# PRESET: potato
# CHECK: (Get-Service bthserv -ErrorAction Stop).StartType -eq 'Disabled'
# TIMEOUT: 120

#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
try {
    Set-Service bthserv -StartupType Disabled
    Stop-Service bthserv -Force -ErrorAction SilentlyContinue
    Write-Output '[OK] Bluetooth отключён'
    exit 0
} catch {
    Write-Output ('[X] Ошибка: ' + $_)
    exit 1
}
```

| Field | Required | What it means |
|---|---|---|
| `NAME` | yes | Name in the list |
| `DESC` | yes | One line: what it does and what it may break |
| `TAGS` | yes | `1` is safe, `2` is careful, `3` is risky. Add `win11` if the tweak is only for Windows 11, `nodomain` if it must not run on PCs in a domain or with WSUS, `nolaptop` if it is not for laptops |
| `ICON` | no | Icon name: `bolt`, `broom`, `shield`, `eye`, `mem`, `disk`, `power`, `plug`, `lock`… Without it, the icon of the section is used |
| `PRESET` | no | Presets it belongs to: `potato`, `office`, `game`, separated by commas |
| `CHECK` | no | PowerShell expression: `$true` if the tweak is already applied. Helper: `Test-Reg 'HKCU:\Path' 'Name' value` |
| `UNDO` | no | Path to the rollback script relative to `scripts\`, if it is not in the `Откат` folder (see below) |
| `UNDOFOR` | no | Section number (`01`) for a rollback outside the `Откат` folder |
| `TIMEOUT` | no | How many seconds to wait, 300 by default |

### Rollback

Every tweak that changes a setting has its own rollback. It is in the `Откат` (Rollback) subfolder of the same section, under **the same file name**:

```text
scripts\06 Мои\01_no_bluetooth.ps1          твик
scripts\06 Мои\Откат\01_no_bluetooth.ps1    его откат
```

- A rollback button appears in the row of the tweak, next to the code button.
- All rollbacks of a section together are **Откатить раздел** (Roll back the section) on the tweaks page and the row of this section on the history page.
- Header of a rollback: `NAME` (better to begin with "Откат: "), `DESC`, `TAGS: 1`. It does not need `CHECK` and `PRESET`.
- One-time actions, such as cleaning or a cache reset, have no rollback. Their button is gray with a hint.
- If a tweak saves the old state to `ProgramData\PotatoPC\backups\<kind>-<date>.json`, the rollback takes **the earliest** copy, because a second run of the tweak would save an already changed state. After a successful rollback the copies of this kind are deleted.

### Rules

- The script runs in a separate `powershell.exe` process as administrator. The result is the exit code: `0` is success, anything else is an error.
- Everything the script writes with `Write-Output` is shown in the log at the bottom of the window.
- Save the file in **UTF-8 with BOM**, otherwise Windows PowerShell 5.1 spoils Cyrillic.
- Make the script repeatable: a second run must not break what the first one did.
- Before changing a setting, save the old value to `$env:ProgramData\PotatoPC\backups`. Then the rollback returns exactly what was there.
- Files that are not in `SHA256SUMS` are marked as third-party plugins. The program lists them separately before running.
- Folders whose names begin with `_` are not shown on the tweaks page. `scripts\_fixes\` holds one-time fixes for the **Ремонт** (Repair) tab: `<name>.ps1` with the same header (`NAME`, `DESC`, `ICON`, `CHECK`) and `<name>.undo.ps1` to return. Button labels can be set with the optional `# RUN:` and `# BACK:`, the time with `# TIMEOUT:`. `scripts\_workshop\` holds scripts for the workshop on the **Программы** (Programs) page.

## Tab

`pages\85_hello.ps1`:

```powershell
# PAGE: hello
# TITLE: Привет
# ICON: info
# ORDER: 85

function Build-Page_hello {
    $L = New-PageLayout -Title 'Привет' -Subtitle 'Моя вкладка'
    $btn = New-Button -Text 'Посчитать процессы' -Kind Primary -OnClick {
        Start-BgTask -Name 'Процессы' -Script { @(Get-Process).Count } -OnDone {
            param($n) Show-Info ('Процессов: ' + $n)
        } | Out-Null
    }
    [void]$L.Body.Children.Add($btn)
    return $L.Root
}

# Необязательно: вызывается при каждом открытии вкладки.
function Show-Page_hello { param($Arg) }
```

- `ORDER` sets the place in the menu. Built-in tabs use 10 to 95.
- `# NAV: footer` puts the item at the bottom of the menu.
- Run long work in `Start-BgTask`, otherwise the window freezes. `-OnDone` runs in the window, so you can change its elements there.
- Interface elements are in `core\Ui.ps1`:
  - blocks: `New-Card`, `New-Section`, `New-Row`, `New-Button`, `New-CheckBox`, `New-Toggle`, `New-Badge`, `New-StatCard`, `New-Meter`, `New-Hint`;
  - dialogs: `Show-Confirm`, `Show-Info`, `Show-FormDialog`.
- Log: `Write-Log 'text' 'ok'` (levels `info`, `ok`, `warn`, `err`). History of actions: `Add-History -Kind 'my' -Name 'what was done'`.
- Keep the state of the page in a `$script:` variable: button handlers see only it.
