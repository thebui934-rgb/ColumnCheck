#!/usr/bin/env bash
# Builds the ColumnCheck package.
#   tools/build_package.sh <version e.g. 1.261216> <update base URL> [notes file]
# Output in dist/:
#   ColumnCheck.zip             full package (used by the installer)
#   ColumnCheck_V<ver>.zip      same package with the version in its name (for sharing)
#   Install_ColumnCheck.bat     stand-alone installer/updater: downloads the latest package and installs it
#   version.json                version, date and release notes
# No .exe is built: the shortcuts open the app in an Edge/Chrome app window, and the licence
# and update checks run inside the app (src/desktop.js).
set -euo pipefail
VER="${1#[vV]}"; BASE="$2"; NOTES="${3:-}"
cd "$(dirname "$0")/.."
[[ "$VER" =~ ^[0-9]+\.[0-9]{6}(\.[0-9]+)?$ ]] || { echo "Version must look like 1.261216 (or 1.261216.2)"; exit 1; }
REPO=$(sed -E 's#^https://github.com/([^/]+/[^/]+)/releases.*#\1#' <<< "$BASE")
rm -rf build dist; mkdir -p build/ColumnCheck/app dist
P=build/ColumnCheck

# app: stamp the version, add the logo as window icon, insert the licence/update add-on
python3 - "$VER" "$REPO" <<'EOF'
import re, sys, base64
ver, repo = sys.argv[1], sys.argv[2]
s = open('src/ColumnCheck.html', encoding='utf-8').read()
s, n = re.subn(r'ColumnCheck [vV]\d+(?:\.\d+)*', 'ColumnCheck V' + ver, s)
if n == 0: sys.exit('version text "ColumnCheck vX" not found in src/ColumnCheck.html')
x = open('src/licence_public.xml').read()
b64u = lambda t: base64.urlsafe_b64encode(base64.b64decode(t)).decode().rstrip('=')
n_ = b64u(re.search('<Modulus>(.*?)</Modulus>', x)[1]); e_ = b64u(re.search('<Exponent>(.*?)</Exponent>', x)[1])
js = open('src/desktop.js', encoding='utf-8').read()
js = js.replace('__VERSION__', ver).replace('__REPO__', repo).replace('__JWK_N__', n_).replace('__JWK_E__', e_)
head = '<link rel="icon" href="ColumnCheck.ico">\n<script src="machine.js"></script>\n'
i = s.find('</head>')
if i < 0: sys.exit('</head> not found')
s = s[:i] + head + s[i:]
j = s.rfind('</body>')
if j < 0: sys.exit('</body> not found')
s = s[:j] + '<script>\n' + js + '\n</script>\n' + s[j:]
open('build/ColumnCheck/app/ColumnCheck.html', 'w', encoding='utf-8', newline='').write(s)
EOF
printf '%s' "$VER" > $P/app/version.txt
printf "window.CC_MACHINE='';window.CC_SAVED_KEY='';\n" > $P/app/machine.js   # rewritten by install.ps1
cp src/ColumnCheck.ico $P/app/
cp LICENSE.txt $P/
# Windows PowerShell 5.1 needs a UTF-8 BOM and CRLF
printf '\xEF\xBB\xBF' > $P/install.ps1; sed 's/\r$//; s/$/\r/' src/install.ps1 >> $P/install.ps1
for b in Install_ColumnCheck Uninstall_ColumnCheck; do
  sed "s#__UPDATE_BASE__#$BASE#g" src/$b.bat | sed 's/\r$//; s/$/\r/' > $P/$b.bat
done
sed -i 's/\r$//; s/$/\r/' $P/LICENSE.txt
cp $P/Install_ColumnCheck.bat dist/

( cd build && zip -qr -X ../dist/ColumnCheck.zip ColumnCheck )
cp dist/ColumnCheck.zip "dist/ColumnCheck_V$VER.zip"

python3 - "$VER" "$NOTES" <<'EOF'
import hashlib, json, sys
ver, notes = sys.argv[1], sys.argv[2]
txt = open(notes, encoding='utf-8').read().strip() if notes else ''
d = ver.split('.')[1]
json.dump({'version': ver, 'date': f'{d[4:6]}/{d[2:4]}/20{d[0:2]}', 'notes': txt or 'No release notes.',
           'zip_sha256': hashlib.sha256(open('dist/ColumnCheck.zip', 'rb').read()).hexdigest().upper()},
          open('dist/version.json', 'w'), indent=2)
EOF
echo "Built V$VER for $REPO:"; ls -l dist
