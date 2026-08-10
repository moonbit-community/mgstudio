#!/usr/bin/env bash
# Copyright 2026 International Digital Economy Academy
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "usage: $0 <examples/package> [-- app-args...]" >&2
  echo "example: $0 examples/picking/mesh_picking" >&2
  exit 2
fi

EXAMPLE_PACKAGE="$1"
shift

case "${EXAMPLE_PACKAGE}" in
  examples/*) ;;
  *)
    echo "example package must be relative to mgstudio-engine/examples: ${EXAMPLE_PACKAGE}" >&2
    exit 2
    ;;
esac

if [[ "${EXAMPLE_PACKAGE}" == *"/../"* || "${EXAMPLE_PACKAGE}" == ../* ]]; then
  echo "example package must not contain a parent-directory segment" >&2
  exit 2
fi

if [[ "${1:-}" == "--" ]]; then
  shift
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENGINE_DIR="${REPO_DIR}/mgstudio-engine"

cd "${REPO_DIR}"
export MGSTUDIO_ASSET_ROOT="${ENGINE_DIR}"
exec moon run --target native --release "mgstudio-engine/${EXAMPLE_PACKAGE}" "$@"
