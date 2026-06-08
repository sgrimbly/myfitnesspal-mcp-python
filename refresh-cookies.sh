#!/bin/bash
# Extract your logged-in MyFitnessPal session cookie from a browser and cache it for the MCP server.
# Usage: ./refresh-cookies.sh [browser]   (default: arc; also chrome, brave, edge, vivaldi, firefox, safari)
# Run whenever auth stops working (cookies last ~30 days). Approve any Keychain prompt.
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BROWSER="${1:-arc}"
exec "$DIR/venv/bin/python" - "$BROWSER" <<'PY'
import sys, os, json, glob, browser_cookie3
from datetime import datetime, date

browser = sys.argv[1]
fn = getattr(browser_cookie3, browser, None)
if fn is None:
    sys.exit(f"Unsupported browser: {browser}")

TOKEN = '__Secure-next-auth.session-token'

def extract(cookie_file=None):
    if cookie_file:
        cj = fn(domain_name='.myfitnesspal.com', cookie_file=cookie_file)
    else:
        cj = fn(domain_name='.myfitnesspal.com')
    return {c.name: c.value for c in cj}

# 1) default profile
cookies = {}
try:
    cookies = extract()
except Exception as e:
    print(f"default profile read failed ({e}); scanning profiles...")

# 2) if no MFP session, scan every Chromium profile's Cookies DB for the token
if TOKEN not in cookies and browser not in ('firefox', 'safari'):
    roots = {
        'arc':     '~/Library/Application Support/Arc/User Data',
        'chrome':  '~/Library/Application Support/Google/Chrome',
        'brave':   '~/Library/Application Support/BraveSoftware/Brave-Browser',
        'edge':    '~/Library/Application Support/Microsoft Edge',
        'vivaldi': '~/Library/Application Support/Vivaldi',
    }
    root = os.path.expanduser(roots.get(browser, ''))
    for cf in glob.glob(os.path.join(root, '*', 'Cookies')) + glob.glob(os.path.join(root, 'Cookies')):
        try:
            c = extract(cf)
        except Exception as e:
            print(f"  {cf}: {e}")
            continue
        if TOKEN in c:
            cookies = c
            print(f"  found MFP session in: {cf}")
            break

if TOKEN not in cookies:
    sys.exit(f"No MyFitnessPal session token found in {browser}. "
             "Make sure you're logged into myfitnesspal.com in that browser, then re-run.")

os.makedirs(os.path.expanduser('~/.mfp_mcp'), exist_ok=True)
path = os.path.expanduser('~/.mfp_mcp/cookies.json')
with open(path, 'w') as f:
    json.dump({'cookies': cookies, 'saved_at': datetime.now().isoformat()}, f, indent=2)
os.chmod(path, 0o600)
print(f"Saved {len(cookies)} cookies -> {path}")

import myfitnesspal
from mfp_mcp.server import dict_to_cookiejar
client = myfitnesspal.Client(cookiejar=dict_to_cookiejar(cookies))
d = client.get_date(date.today())
print("VERIFIED. Today's logged calories:", dict(d.totals).get('calories') if d.totals else "(nothing logged yet)")
PY
