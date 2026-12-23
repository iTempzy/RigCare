# How RigCare is put together

`RigCare.bat` is one file, so people can download it, read it and start it with a double-click. It is joined from the PowerShell files in this folder, in the order of their numbers.

| Files | What is in them |
| --- | --- |
| `00` | The first lines: they start PowerShell and ask Windows for admin rights. |
| `10` to `22` | Settings, helpers and the text version (`RigCare.bat /text`). |
| `30` to `32` | The lists of tweaks, apps and repairs. |
| `40` to `46` | The work behind the window: tweaks with their undo, apps, clean up, repairs. |
| `50` to `61` | The window, page by page. |
| `90` | The start. |

After a change here, this writes a new `RigCare.bat`:

```powershell
powershell -ExecutionPolicy Bypass -File src\build.ps1
```

`RigCare.bat` itself is never changed by hand. GitHub checks that it fits these files before each release.

These files have the same license as RigCare: all rights reserved. You may read them, but not reuse them. See [LICENSE](../LICENSE).
