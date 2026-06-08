#!/bin/bash
# Load MFP creds from the chmod-600 env file, then launch the MCP server over stdio.
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HOME/.mfp_mcp/creds.env"
exec "$DIR/venv/bin/python" -m mfp_mcp.server
