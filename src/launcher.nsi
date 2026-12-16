; Tiny ColumnCheck.exe: runs launcher.ps1 hidden (no console window flash)
Unicode true
!ifndef VERSION
  !define VERSION "1.0.0"
!endif
!ifndef OUTFILE
  !define OUTFILE "ColumnCheck.exe"
!endif
Name "ColumnCheck"
OutFile "${OUTFILE}"
Icon "ColumnCheck.ico"
RequestExecutionLevel user
SilentInstall silent
XPStyle on
VIProductVersion "${VIVERSION}"
VIAddVersionKey "ProductName" "ColumnCheck"
VIAddVersionKey "FileDescription" "ColumnCheck - RC column design to AS 3600"
VIAddVersionKey "ProductVersion" "V${VERSION}"
VIAddVersionKey "FileVersion" "V${VERSION}"
VIAddVersionKey "LegalCopyright" "See LICENSE.txt"

Section
  nsExec::Exec '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "$EXEDIR\launcher.ps1"'
  Pop $0
SectionEnd
