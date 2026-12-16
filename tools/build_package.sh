#!/usr/bin/env bash
# Builds the ColumnCheck package.
#   tools/build_package.sh <version e.g. 1.261216> <update base URL> [notes file]
# Output in dist/:
#   ColumnCheck.zip             full package (used by the installer and by updates)
#   ColumnCheck_V<ver>.zip      same package with the version in its name (for sharing)
#   Install_ColumnCheck.bat     stand-alone installer: downloads the latest package and installs it
#   version.json                what the launcher reads to warn about updates
set -euo pipefail
VER="${1#[vV]}"; BASE="$2"; NOTES="${3:-}"
cd "$(dirname "$0")/.."
[[ "$VER" =~ ^[0-9]+\.[0-9]{6}(\.[0-9]+)?$ ]] || { echo "Version must look like 1.261216 (or 1.261216.2)"; exit 1; }
rm -rf build dist; mkdir -p build/ColumnCheck/app dist
P=build/ColumnCheck

# app files, with the version stamped into the title bar / About box
python3 - "$VER" <<'EOF'
import re, sys
s = open('src/ColumnCheck.html', encoding='utf-8').read()
s, n = re.subn(r'ColumnCheck [vV]\d+(?:\.\d+)*', 'ColumnCheck V' + sys.argv[1], s)
if n == 0: sys.exit('version text "ColumnCheck vX" not found in src/ColumnCheck.html')
open('build/ColumnCheck/app/ColumnCheck.html', 'w', encoding='utf-8', newline='').write(s)
EOF
printf '%s' "$VER" > $P/app/version.txt
cp src/licence_public.xml src/ColumnCheck.ico $P/app/
printf '{\n  "updateBase": "%s"\n}\n' "$BASE" > $P/config.json
cp src/launcher.ps1 src/install.ps1 LICENSE.txt $P/
# Windows PowerShell 5.1 needs a UTF-8 BOM to read the dash/ellipsis characters correctly
for f in launcher.ps1 install.ps1; do printf '\xEF\xBB\xBF' > $P/$f; sed 's/\r$//; s/$/\r/' src/$f >> $P/$f; done
for b in Install_ColumnCheck Uninstall_ColumnCheck; do
  sed "s#__UPDATE_BASE__#$BASE#g" src/$b.bat | sed 's/\r$//; s/$/\r/' > $P/$b.bat
done
sed -i 's/\r$//; s/$/\r/' $P/LICENSE.txt
cp $P/Install_ColumnCheck.bat dist/

# ColumnCheck.exe (hidden launcher with the app icon)
IFS=. read -r A B C <<< "$VER"; C="${C:-0}"
( cd src && makensis -V2 -DVERSION="$VER" -DVIVERSION="$A.${B:0:2}.${B:2:4}.$C" -DOUTFILE="../$P/ColumnCheck.exe" launcher.nsi )

( cd build && zip -qr -X ../dist/ColumnCheck.zip ColumnCheck )
cp dist/ColumnCheck.zip "dist/ColumnCheck_V$VER.zip"

python3 - "$VER" "$NOTES" <<'EOF'
import hashlib, json, sys, datetime
ver, notes = sys.argv[1], sys.argv[2]
txt = open(notes, encoding='utf-8').read().strip() if notes else ''
d = ver.split('.')[1]
json.dump({'version': ver,
           'date': f'{d[4:6]}/{d[2:4]}/20{d[0:2]}',
           'notes': txt or 'No release notes.',
           'zip_sha256': hashlib.sha256(open('dist/ColumnCheck.zip', 'rb').read()).hexdigest().upper()},
          open('dist/version.json', 'w'), indent=2)
EOF
echo "Built V$VER:"; ls -l dist
