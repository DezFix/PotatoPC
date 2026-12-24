# Development

**English** · [Русский](DEVELOPMENT.ru.md)

How the project is arranged and what to do before a commit.

## Structure

| Path | What it holds |
|---|---|
| `menu.ps1` | Start: rights, download, window |
| `core` | Settings, background tasks, plugins, winget, interface elements |
| `pages` | Tabs, each one is a plugin |
| `scripts` | Tweaks, also plugins |
| `cleaner` | Cleaning engine and rules |
| `assets` | Theme, window, performance tests in C# |
| `tests`, `tools` | Tests and `SHA256SUMS` update. They do not get into the archive downloaded by link |

## Before a commit

1. Keep all `.ps1` files in UTF-8 with BOM, otherwise Windows PowerShell 5.1 spoils Cyrillic.
2. Run the tests, you need Pester 5:

```powershell
Invoke-Pester .\tests
```

3. Update the list of hashes, also after a change in the documents:

```powershell
tools\New-ReleaseHashes.ps1
```

**The start by link uses the `main` branch.** If a file does not match `SHA256SUMS`, the program will not start for anyone who runs it by link.

## PC test

100 points is an average new laptop of 2025. The reference values are in `Get-TestReference`. You can replace them with the file `assets\test-reference.json`:

```json
{ "CpuSingle": 300000000 }
```
