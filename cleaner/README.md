# Cleaning rules

**English** · [Русский](README.ru.md)

Where the paths in `rules.json` come from, how masks work and what PotatoPC never cleans.

## Sources

| Source | What was taken | License |
|---|---|---|
| [Kudu](https://github.com/AdventDevInc/kudu), `rules/win32/*.json` | Part of the paths, reworked: Russian names, a safe selection, our format | MIT, (c) AdventDevInc |
| [Winapp2.ini](https://github.com/MoscaDotTo/Winapp2) | Paths for Yandex Browser, WhatsApp, Adobe, Office, OneDrive, NVIDIA App, Logitech, Razer, Corsair, SteelSeries and others, chosen by hand | CC BY-SA 4.0, (c) winapp2 project |

Only caches, logs and crash reports are taken from Winapp2. Passwords, cookies, history, recent files, document backups and registry keys are not.

## Masks

A path can end with a mask, as in the `FileKey` of winapp2:

```text
"${APPDATA}/Adobe|*.log|RECURSE"   all *.log files in the folder and its subfolders
"${APPDATA}/AnyDesk|ad.trace"      only this file
```

- Without `RECURSE` only the folder itself is checked.
- Separate several masks with `;`.
- A mask for the whole item is set by the `"Mask"` field, and `"Recurse": true` adds subfolders.
- With a mask, only matching files are deleted and folders stay.
- `CleanGuard` protects user folders, Documents and links with a mask and without it.

## What is never cleaned

| What | Why |
|---|---|
| Prefetch | It speeds up the start of programs |
| Windows.old | Needed to return to the previous version of Windows |
| Minidump | Needed to find the cause of blue screens |
| Installer `$PatchCache$` | Without it programs cannot be removed |
| WinSxS | Cleaned only with DISM, not by deleting files |
| Event logs (`.evtx`) | Needed for diagnostics |
| Microsoft Defender data | The antivirus is not touched |
| Sessions and passwords | Telegram, browser passwords and cookies. Only caches are cleaned |
