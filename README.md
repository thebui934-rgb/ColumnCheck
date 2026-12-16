# ColumnCheck desktop

RC column design to AS 3600-2018, packaged as a Windows desktop app with:
- **one-click install** from `Install_ColumnCheck.bat` (per user, no admin rights)
- **update warning** every time it opens, when a newer version is on GitHub
- **licence key** (signed, with name and expiry date, optionally locked to one PC)

Version format: `V1.YYMMDD`, e.g. `V1.261216` = version 1, 16 Dec 2026.
A second release on the same day: `V1.261216.2`.

## Repo layout
| Path | What it is |
|---|---|
| `src/ColumnCheck.html` | **The app.** Replace this file with each new version. |
| `src/desktop.js` | Licence check and update check, inserted into the app when it is built |
| `src/ColumnCheck.ico`, `src/ColumnCheck_logo.svg` | App logo (shortcuts and window icon) |
| `src/launcher.ps1`, `src/launcher.nsi` | Old starter program, **no longer used** (Windows Defender flagged ColumnCheck.exe). Safe to delete. |
| `src/Install_ColumnCheck.bat`, `src/install.ps1` | Installer |
| `src/Uninstall_ColumnCheck.bat` | Uninstaller (keeps licence and saved work) |
| `src/licence_public.xml` | Public key used to check licence keys (safe to share) |
| `tools/build_package.sh` | Builds the package (run by GitHub Actions) |
| `.github/workflows/release.yml` | Builds and attaches the package when you publish a release |

The **private key and licence maker are NOT in this repo** and must never be added.

## Publish an update
1. Upload the new `ColumnCheck.html` over `src/ColumnCheck.html` (GitHub: open `src` › Add file › Upload files) and commit.
2. Releases › **Draft a new release** › Choose a tag › type the new version, e.g. `V1.261220` › Create new tag.
3. In the description write what's new (users see this in the update warning). Click **Publish release**.
4. Wait about 1 minute (Actions tab shows progress). The release gets `ColumnCheck.zip`, `ColumnCheck_V1.261220.zip`, `Install_ColumnCheck.bat` and `version.json`.
5. Next time anyone opens ColumnCheck, a yellow bar at the bottom says a new version is available, with the release notes and a **Download update** button. They run the downloaded `Install_ColumnCheck.bat`, then reopen ColumnCheck.

## Install on a computer
- Download `Install_ColumnCheck.bat` from the latest release and double-click it (downloads and installs the latest version), **or**
- unzip `ColumnCheck_V….zip` and double-click `Install_ColumnCheck.bat` inside it (works offline).

Installed to `%LOCALAPPDATA%\Programs\ColumnCheck`. The shortcuts open the app in an Edge (or Chrome) app window with its own profile in `%APPDATA%\ColumnCheck\browser`, which holds the licence key and saved work and survives updates. No .exe is installed.

## Licence keys
On a new PC the app asks for a key and shows the PC's Machine ID. Make a key with the private licence maker:
```
python make_licence.py --name "Jane Smith" --company "Northrop" [--machine 1A2B3C4D5E6F]   (365 days unless --expires is given)
```
Send the printed key to the user to paste in. The app warns 30 days before expiry.

## Notes
- The repo (or at least its Releases) must be **public** for update checks and the stand-alone installer to download without a password.
- Files are unsigned, so Windows SmartScreen may show "Windows protected your PC" the first time: click **More info › Run anyway**. Company IT may need to allow it.
- The licence stops casual copying, not a determined user: the HTML can still be opened directly in a browser.
