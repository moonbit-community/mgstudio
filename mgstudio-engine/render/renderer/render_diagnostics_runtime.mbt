// Copyright 2025 International Digital Economy Academy
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

///|
/// Runtime diagnostics counters and per-pass CPU timing.
pub struct RenderDiagnosticsSnapshot {
  mesh2d_draw_calls : Int
  mesh2d_executed_draw_calls : Int
  mesh3d_draw_calls : Int
  mesh3d_executed_draw_calls : Int
  pass_total_count : Int
  pass_2d_count : Int
  pass_3d_main_count : Int
  pass_3d_motion_vector_count : Int
  pass_3d_point_shadow_count : Int
  pass_total_cpu_ms : Float
  pass_2d_cpu_ms : Float
  pass_3d_main_cpu_ms : Float
  pass_3d_motion_vector_cpu_ms : Float
  pass_3d_point_shadow_cpu_ms : Float
}

///|
pub fn RenderDiagnosticsSnapshot::RenderDiagnosticsSnapshot() -> RenderDiagnosticsSnapshot {
  {
    mesh2d_draw_calls: 0,
    mesh2d_executed_draw_calls: 0,
    mesh3d_draw_calls: 0,
    mesh3d_executed_draw_calls: 0,
    pass_total_count: 0,
    pass_2d_count: 0,
    pass_3d_main_count: 0,
    pass_3d_motion_vector_count: 0,
    pass_3d_point_shadow_count: 0,
    pass_total_cpu_ms: 0.0F,
    pass_2d_cpu_ms: 0.0F,
    pass_3d_main_cpu_ms: 0.0F,
    pass_3d_motion_vector_cpu_ms: 0.0F,
    pass_3d_point_shadow_cpu_ms: 0.0F,
  }
}

///|
pub fn RenderDiagnosticsSnapshot::new(
  mesh2d_draw_calls : Int,
  mesh2d_executed_draw_calls : Int,
  mesh3d_draw_calls : Int,
  mesh3d_executed_draw_calls : Int,
) -> RenderDiagnosticsSnapshot {
  {
    mesh2d_draw_calls,
    mesh2d_executed_draw_calls,
    mesh3d_draw_calls,
    mesh3d_executed_draw_calls,
    pass_total_count: 0,
    pass_2d_count: 0,
    pass_3d_main_count: 0,
    pass_3d_motion_vector_count: 0,
    pass_3d_point_shadow_count: 0,
    pass_total_cpu_ms: 0.0F,
    pass_2d_cpu_ms: 0.0F,
    pass_3d_main_cpu_ms: 0.0F,
    pass_3d_motion_vector_cpu_ms: 0.0F,
    pass_3d_point_shadow_cpu_ms: 0.0F,
  }
}

///|
const RENDER_PASS_PHASE_NONE : Int = 0

///|
const RENDER_PASS_PHASE_2D : Int = 1

///|
const RENDER_PASS_PHASE_3D_MAIN : Int = 2

///|
const RENDER_PASS_PHASE_3D_MOTION_VECTOR : Int = 3

///|
const RENDER_PASS_PHASE_3D_POINT_SHADOW : Int = 4

///|
struct RenderDiagnosticsRuntimeState {
  mut debug_frame_counter : Int
  mut debug_mesh2d_draw_calls : Int
  mut debug_mesh3d_draw_calls : Int
  mut debug_mesh2d_invalid_id_calls : Int
  mut debug_mesh3d_invalid_id_calls : Int
  mut debug_mesh2d_executed_draw_calls : Int
  mut debug_mesh3d_executed_draw_calls : Int
  mut current_frame_mesh2d_draw_calls : Int
  mut current_frame_mesh2d_executed_draw_calls : Int
  mut current_frame_mesh3d_draw_calls : Int
  mut current_frame_mesh3d_executed_draw_calls : Int
  mut debug_mesh2d_drop_no_frame : Int
  mut debug_mesh2d_drop_no_pass : Int
  mut debug_mesh2d_drop_no_pass_state : Int
  mut debug_mesh2d_drop_missing_mesh : Int
  mut debug_mesh2d_drop_bad_stride : Int
  mut debug_mesh2d_drop_no_pipeline : Int
  mut debug_mesh2d_drop_no_uniform_buf : Int
  mut last_frame_render_diagnostics_snapshot : RenderDiagnosticsSnapshot
  mut pass_total_count : Int
  mut pass_2d_count : Int
  mut pass_3d_main_count : Int
  mut pass_3d_motion_vector_count : Int
  mut pass_3d_point_shadow_count : Int
  mut pass_total_cpu_ms : Float
  mut pass_2d_cpu_ms : Float
  mut pass_3d_main_cpu_ms : Float
  mut pass_3d_motion_vector_cpu_ms : Float
  mut pass_3d_point_shadow_cpu_ms : Float
  mut active_pass_phase : Int
  mut active_pass_start_time : Float?
}

///|
fn render_diagnostics_runtime_state_default() -> RenderDiagnosticsRuntimeState {
  {
    debug_frame_counter: 0,
    debug_mesh2d_draw_calls: 0,
    debug_mesh3d_draw_calls: 0,
    debug_mesh2d_invalid_id_calls: 0,
    debug_mesh3d_invalid_id_calls: 0,
    debug_mesh2d_executed_draw_calls: 0,
    debug_mesh3d_executed_draw_calls: 0,
    current_frame_mesh2d_draw_calls: 0,
    current_frame_mesh2d_executed_draw_calls: 0,
    current_frame_mesh3d_draw_calls: 0,
    current_frame_mesh3d_executed_draw_calls: 0,
    debug_mesh2d_drop_no_frame: 0,
    debug_mesh2d_drop_no_pass: 0,
    debug_mesh2d_drop_no_pass_state: 0,
    debug_mesh2d_drop_missing_mesh: 0,
    debug_mesh2d_drop_bad_stride: 0,
    debug_mesh2d_drop_no_pipeline: 0,
    debug_mesh2d_drop_no_uniform_buf: 0,
    last_frame_render_diagnostics_snapshot: RenderDiagnosticsSnapshot(),
    pass_total_count: 0,
    pass_2d_count: 0,
    pass_3d_main_count: 0,
    pass_3d_motion_vector_count: 0,
    pass_3d_point_shadow_count: 0,
    pass_total_cpu_ms: 0.0F,
    pass_2d_cpu_ms: 0.0F,
    pass_3d_main_cpu_ms: 0.0F,
    pass_3d_motion_vector_cpu_ms: 0.0F,
    pass_3d_point_shadow_cpu_ms: 0.0F,
    active_pass_phase: RENDER_PASS_PHASE_NONE,
    active_pass_start_time: None,
  }
}

///|
fn render_pass_timing_reset_counters(backend : RenderContext) -> Unit {
  let state = backend.diagnostics
  state.pass_total_count = 0
  state.pass_2d_count = 0
  state.pass_3d_main_count = 0
  state.pass_3d_motion_vector_count = 0
  state.pass_3d_point_shadow_count = 0
  state.pass_total_cpu_ms = 0.0F
  state.pass_2d_cpu_ms = 0.0F
  state.pass_3d_main_cpu_ms = 0.0F
  state.pass_3d_motion_vector_cpu_ms = 0.0F
  state.pass_3d_point_shadow_cpu_ms = 0.0F
}

///|
fn render_pass_timing_phase_from_3d_pass_kind(pass_kind : Int) -> Int {
  match pass_kind_base_kind(pass_kind) {
    PASS_KIND_BASE_MOTION_VECTOR => RENDER_PASS_PHASE_3D_MOTION_VECTOR
    PASS_KIND_BASE_PREPASS => RENDER_PASS_PHASE_3D_MOTION_VECTOR
    PASS_KIND_BASE_POINT_SHADOW => RENDER_PASS_PHASE_3D_POINT_SHADOW
    _ => RENDER_PASS_PHASE_3D_MAIN
  }
}

///|
fn render_pass_timing_end_active_pass(backend : RenderContext) -> Unit {
  let state = backend.diagnostics
  if state.active_pass_start_time is Some(start_time) {
    let elapsed_ms = (@time.host_time_now() - start_time) * 1000.0F
    state.pass_total_count = state.pass_total_count + 1
    state.pass_total_cpu_ms = state.pass_total_cpu_ms + elapsed_ms
    match state.active_pass_phase {
      RENDER_PASS_PHASE_2D => {
        state.pass_2d_count = state.pass_2d_count + 1
        state.pass_2d_cpu_ms = state.pass_2d_cpu_ms + elapsed_ms
      }
      RENDER_PASS_PHASE_3D_MOTION_VECTOR => {
        state.pass_3d_motion_vector_count = state.pass_3d_motion_vector_count +
          1
        state.pass_3d_motion_vector_cpu_ms = state.pass_3d_motion_vector_cpu_ms +
          elapsed_ms
      }
      RENDER_PASS_PHASE_3D_POINT_SHADOW => {
        state.pass_3d_point_shadow_count = state.pass_3d_point_shadow_count + 1
        state.pass_3d_point_shadow_cpu_ms = state.pass_3d_point_shadow_cpu_ms +
          elapsed_ms
      }
      RENDER_PASS_PHASE_3D_MAIN => {
        state.pass_3d_main_count = state.pass_3d_main_count + 1
        state.pass_3d_main_cpu_ms = state.pass_3d_main_cpu_ms + elapsed_ms
      }
      _ => ()
    }
  }
  state.active_pass_start_time = None
  state.active_pass_phase = RENDER_PASS_PHASE_NONE
}

///|
fn render_pass_timing_begin_active_pass(
  backend : RenderContext,
  phase : Int,
) -> Unit {
  let state = backend.diagnostics
  state.active_pass_phase = phase
  state.active_pass_start_time = Some(@time.host_time_now())
}

///|
fn render_diagnostics_reset_debug_counters_if_needed(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_frame_counter = state.debug_frame_counter + 1
  if state.debug_frame_counter % 60 == 0 {
    state.debug_mesh2d_draw_calls = 0
    state.debug_mesh3d_draw_calls = 0
    state.debug_mesh2d_invalid_id_calls = 0
    state.debug_mesh3d_invalid_id_calls = 0
    state.debug_mesh2d_executed_draw_calls = 0
    state.debug_mesh3d_executed_draw_calls = 0
    state.debug_mesh2d_drop_no_frame = 0
    state.debug_mesh2d_drop_no_pass = 0
    state.debug_mesh2d_drop_no_pass_state = 0
    state.debug_mesh2d_drop_missing_mesh = 0
    state.debug_mesh2d_drop_bad_stride = 0
    state.debug_mesh2d_drop_no_pipeline = 0
    state.debug_mesh2d_drop_no_uniform_buf = 0
  }
}

///|
fn render_diagnostics_begin_frame(backend : RenderContext) -> Unit {
  let state = backend.diagnostics
  state.active_pass_phase = RENDER_PASS_PHASE_NONE
  state.active_pass_start_time = None
  state.current_frame_mesh2d_draw_calls = 0
  state.current_frame_mesh2d_executed_draw_calls = 0
  state.current_frame_mesh3d_draw_calls = 0
  state.current_frame_mesh3d_executed_draw_calls = 0
  render_pass_timing_reset_counters(backend)
}

///|
fn render_diagnostics_end_frame(backend : RenderContext) -> Unit {
  render_diagnostics_commit_current_frame_snapshot_for_context(backend)
  render_diagnostics_reset_debug_counters_if_needed(backend)
}

///|
fn render_diagnostics_record_mesh2d_draw(
  backend : RenderContext,
  mesh_id : Int,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh2d_draw_calls = state.debug_mesh2d_draw_calls + 1
  state.current_frame_mesh2d_draw_calls = state.current_frame_mesh2d_draw_calls +
    1
  if mesh_id <= 0 {
    state.debug_mesh2d_invalid_id_calls = state.debug_mesh2d_invalid_id_calls +
      1
  }
}

///|
fn render_diagnostics_record_mesh3d_draw(
  backend : RenderContext,
  mesh_id : Int,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh3d_draw_calls = state.debug_mesh3d_draw_calls + 1
  state.current_frame_mesh3d_draw_calls = state.current_frame_mesh3d_draw_calls +
    1
  if mesh_id <= 0 {
    state.debug_mesh3d_invalid_id_calls = state.debug_mesh3d_invalid_id_calls +
      1
  }
}

///|
fn render_diagnostics_record_mesh2d_executed_draw(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh2d_executed_draw_calls = state.debug_mesh2d_executed_draw_calls +
    1
  state.current_frame_mesh2d_executed_draw_calls = state.current_frame_mesh2d_executed_draw_calls +
    1
}

///|
fn render_diagnostics_record_mesh3d_executed_draw(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh3d_executed_draw_calls = state.debug_mesh3d_executed_draw_calls +
    1
  state.current_frame_mesh3d_executed_draw_calls = state.current_frame_mesh3d_executed_draw_calls +
    1
}

///|
fn render_diagnostics_record_mesh2d_drop_no_frame(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh2d_drop_no_frame = state.debug_mesh2d_drop_no_frame + 1
}

///|
fn render_diagnostics_record_mesh2d_drop_no_pass(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh2d_drop_no_pass = state.debug_mesh2d_drop_no_pass + 1
}

///|
fn render_diagnostics_record_mesh2d_drop_no_pass_state(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh2d_drop_no_pass_state = state.debug_mesh2d_drop_no_pass_state +
    1
}

///|
fn render_diagnostics_record_mesh2d_drop_missing_mesh(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh2d_drop_missing_mesh = state.debug_mesh2d_drop_missing_mesh +
    1
}

///|
fn render_diagnostics_record_mesh2d_drop_bad_stride(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh2d_drop_bad_stride = state.debug_mesh2d_drop_bad_stride + 1
}

///|
fn render_diagnostics_record_mesh2d_drop_no_pipeline(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh2d_drop_no_pipeline = state.debug_mesh2d_drop_no_pipeline + 1
}

///|
fn render_diagnostics_record_mesh2d_drop_no_uniform_buf(
  backend : RenderContext,
) -> Unit {
  let state = backend.diagnostics
  state.debug_mesh2d_drop_no_uniform_buf = state.debug_mesh2d_drop_no_uniform_buf +
    1
}

///|
pub fn render_diagnostics_snapshot(
  world : @ecs.World,
) -> RenderDiagnosticsSnapshot {
  match render_context_for_world(world) {
    Some(backend) => backend.diagnostics.last_frame_render_diagnostics_snapshot
    None => RenderDiagnosticsSnapshot()
  }
}

///|
fn render_diagnostics_commit_current_frame_snapshot_for_context(
  backend : RenderContext,
) -> Unit {
  render_pass_timing_end_active_pass(backend)
  let state = backend.diagnostics
  state.last_frame_render_diagnostics_snapshot = {
    mesh2d_draw_calls: state.current_frame_mesh2d_draw_calls,
    mesh2d_executed_draw_calls: state.current_frame_mesh2d_executed_draw_calls,
    mesh3d_draw_calls: state.current_frame_mesh3d_draw_calls,
    mesh3d_executed_draw_calls: state.current_frame_mesh3d_executed_draw_calls,
    pass_total_count: state.pass_total_count,
    pass_2d_count: state.pass_2d_count,
    pass_3d_main_count: state.pass_3d_main_count,
    pass_3d_motion_vector_count: state.pass_3d_motion_vector_count,
    pass_3d_point_shadow_count: state.pass_3d_point_shadow_count,
    pass_total_cpu_ms: state.pass_total_cpu_ms,
    pass_2d_cpu_ms: state.pass_2d_cpu_ms,
    pass_3d_main_cpu_ms: state.pass_3d_main_cpu_ms,
    pass_3d_motion_vector_cpu_ms: state.pass_3d_motion_vector_cpu_ms,
    pass_3d_point_shadow_cpu_ms: state.pass_3d_point_shadow_cpu_ms,
  }
}

///|
pub fn render_diagnostics_commit_current_frame_snapshot(
  world : @ecs.World,
) -> Unit {
  if render_context_for_world(world) is Some(backend) {
    render_diagnostics_commit_current_frame_snapshot_for_context(backend)
  }
}

///|
pub fn render_diagnostics_reset_current_frame_counters(
  world : @ecs.World,
) -> Unit {
  guard render_context_for_world(world) is Some(backend) else { return }
  let state = backend.diagnostics
  state.active_pass_phase = RENDER_PASS_PHASE_NONE
  state.active_pass_start_time = None
  state.current_frame_mesh2d_draw_calls = 0
  state.current_frame_mesh2d_executed_draw_calls = 0
  state.current_frame_mesh3d_draw_calls = 0
  state.current_frame_mesh3d_executed_draw_calls = 0
  render_pass_timing_reset_counters(backend)
  state.last_frame_render_diagnostics_snapshot = RenderDiagnosticsSnapshot()
}
