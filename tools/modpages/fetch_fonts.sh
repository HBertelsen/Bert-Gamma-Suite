#!/usr/bin/env bash
# Downloads the Google Fonts used by render.js into tools/modpages/.fonts/ (latin subset).
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .fonts && cd .fonts
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36"
curl -s -A "$UA" "https://fonts.googleapis.com/css2?family=PT+Sans+Narrow:wght@400;700&family=PT+Serif:ital,wght@0,400;0,700;1,400&family=Chakra+Petch:wght@400;500&family=Marck+Script&family=Neucha&display=block" -o fonts.css
python3 - <<'PY'
import re, subprocess
css = open('fonts.css').read()
out = []
for subset, body in re.findall(r'/\* ([^*]+) \*/\s*@font-face\s*{([^}]*)}', css):
    if subset.strip() != 'latin':
        continue
    fam = re.search(r"font-family: '([^']+)'", body).group(1)
    style = re.search(r"font-style: (\w+)", body).group(1)
    weight = re.search(r"font-weight: (\d+)", body).group(1)
    url = re.search(r"url\((https://[^)]+)\)", body).group(1)
    fn = f"{fam.replace(' ', '_')}_{weight}_{style}.woff2"
    subprocess.run(["curl", "-s", "-o", fn, url], check=True)
    out.append("|".join((fam, style, weight, fn)))
open('index.txt', 'w').write("\n".join(out))
print(len(out), "fonts")
PY
