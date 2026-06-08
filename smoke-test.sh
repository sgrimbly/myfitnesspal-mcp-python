#!/bin/bash
# Quick auth check: authenticate and print today's diary totals.
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HOME/.mfp_mcp/creds.env"
exec "$DIR/venv/bin/python" - <<'PY'
from datetime import date
from mfp_mcp.server import get_mfp_client
c = get_mfp_client()
print("AUTH OK")
d = c.get_date(date.today())
print("Date:", date.today())
print("Diary totals:", dict(d.totals) if d.totals else "(nothing logged yet)")
PY
