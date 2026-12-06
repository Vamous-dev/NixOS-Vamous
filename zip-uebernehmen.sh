#!/usr/bin/env bash
# Old name of zip-import.sh (older config-uebernehmen commands call this file).
exec bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/zip-import.sh" "$@"
