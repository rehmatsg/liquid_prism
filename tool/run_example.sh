#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../example"
exec flutter run --debug --target lib/showcase_main.dart ${1:+-d "$1"}
