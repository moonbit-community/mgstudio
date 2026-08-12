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

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
RENDER_DIR="$ROOT_DIR/mgstudio-engine/render"
RENDERER_DIR="$RENDER_DIR/renderer"
BACKEND_STATE="$RENDERER_DIR/backend_state.mbt"
FEATURE_DIRS=(
  "$RENDER_DIR"
  "$ROOT_DIR/mgstudio-engine/pbr"
  "$ROOT_DIR/mgstudio-engine/sprite_render"
  "$ROOT_DIR/mgstudio-engine/ui_render"
  "$ROOT_DIR/mgstudio-engine/gizmos_render"
  "$ROOT_DIR/mgstudio-engine/core_pipeline"
  "$ROOT_DIR/mgstudio-engine/post_process"
  "$ROOT_DIR/mgstudio-engine/anti_alias"
)

# These are permanent absence gates. Reintroducing any matching symbol revives
# a renderer ownership path that has already been migrated to its source owner.
EXPECTED_GPU_BACKEND_FIELDS=0
EXPECTED_GPU_BACKEND_REFERENCES=0
EXPECTED_ENSURE_BACKEND_CALLS=0
EXPECTED_HOST_GPU_PUBLIC_FUNCTIONS=0
EXPECTED_GLOBAL_RUNTIME_STATE_REFERENCES=0
EXPECTED_PROCESS_GLOBAL_RUNTIME_STATE_BINDINGS=0
EXPECTED_PROCESS_GLOBAL_MUTABLE_REF_BINDINGS=0
EXPECTED_GLOBAL_RENDER_RESOURCE_ACCESS_CALLS=0
EXPECTED_SYNTHETIC_GPU_HANDLE_ALIASES=0

gpu_backend_fields="$({
  awk '
    BEGIN { inside = 0; count = 0; printed = 0 }
    /^pub struct GpuBackend \{/ { inside = 1; next }
    inside && /^}/ { print count; printed = 1; exit }
    inside && /^[[:space:]]+(mut )?[A-Za-z0-9_]+[[:space:]]*:/ { count++ }
    END { if (!printed) print count }
  ' "$BACKEND_STATE"
})"

gpu_backend_references="$({
  rg -n 'GpuBackend|gpu_backend' "$RENDER_DIR" --glob '*.mbt' || true
} | wc -l | tr -d ' ')"

ensure_backend_calls="$({
  rg -n 'ensure_backend\(\)' "$RENDERER_DIR" --glob '*.mbt' || true
} | wc -l | tr -d ' ')"

host_gpu_public_functions="$({
  rg -n '^pub fn host_gpu_' "$RENDER_DIR" --glob '*.mbt' || true
} | wc -l | tr -d ' ')"

global_runtime_state_references="$({
  rg -n 'render_context_runtime_state' "$RENDERER_DIR" --glob '*.mbt' || true
} | wc -l | tr -d ' ')"

process_global_runtime_state_bindings="$({
  rg --pcre2 -n '^let (?![A-Za-z0-9_]*key)[A-Za-z0-9_]*runtime_state[[:space:]]*:' \
    "${FEATURE_DIRS[@]}" --glob '*.mbt' || true
} | wc -l | tr -d ' ')"

process_global_mutable_ref_bindings="$({
  rg -n '^let [A-Za-z0-9_]+[[:space:]]*:[[:space:]]*Ref\[' \
    "${FEATURE_DIRS[@]}" --glob '*.mbt' || true
} | wc -l | tr -d ' ')"

global_render_resource_access_calls="$({
  rg -n '@renderer\.primary_render_(device|queue|adapter_info|adapter|instance)\(\)' \
    "$RENDER_DIR" --glob '*.mbt' || true
} | wc -l | tr -d ' ')"

synthetic_gpu_handle_aliases="$({
  rg -n '^pub type (Host|Native)Gpu(Device|Queue) = Int$' \
    "$RENDER_DIR" --glob '*.mbt' || true
} | wc -l | tr -d ' ')"

status=0

check_exact() {
  local name="$1"
  local actual="$2"
  local expected="$3"

  if [[ "$actual" != "$expected" ]]; then
    echo "[renderer-legacy-surface] $name: expected $expected, found $actual" >&2
    echo "[renderer-legacy-surface] migrated renderer ownership paths must remain absent" >&2
    status=1
  else
    echo "[renderer-legacy-surface] $name=$actual"
  fi
}

check_exact "GpuBackend fields" "$gpu_backend_fields" "$EXPECTED_GPU_BACKEND_FIELDS"
check_exact "GpuBackend references" "$gpu_backend_references" "$EXPECTED_GPU_BACKEND_REFERENCES"
check_exact "ensure_backend() calls" "$ensure_backend_calls" "$EXPECTED_ENSURE_BACKEND_CALLS"
check_exact "public host_gpu_* functions" "$host_gpu_public_functions" "$EXPECTED_HOST_GPU_PUBLIC_FUNCTIONS"
check_exact "global runtime-state references" "$global_runtime_state_references" "$EXPECTED_GLOBAL_RUNTIME_STATE_REFERENCES"
check_exact "process-global runtime-state bindings" "$process_global_runtime_state_bindings" "$EXPECTED_PROCESS_GLOBAL_RUNTIME_STATE_BINDINGS"
check_exact "process-global mutable Ref bindings" "$process_global_mutable_ref_bindings" "$EXPECTED_PROCESS_GLOBAL_MUTABLE_REF_BINDINGS"
check_exact "global render-resource accessor calls" "$global_render_resource_access_calls" "$EXPECTED_GLOBAL_RENDER_RESOURCE_ACCESS_CALLS"
check_exact "synthetic GPU handle aliases" "$synthetic_gpu_handle_aliases" "$EXPECTED_SYNTHETIC_GPU_HANDLE_ALIASES"

if [[ $status -ne 0 ]]; then
  echo "renderer legacy surface gate failed" >&2
  exit $status
fi

echo "renderer legacy surface remains absent"
