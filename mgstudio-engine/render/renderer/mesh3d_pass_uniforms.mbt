// Copyright 2026 International Digital Economy Academy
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
fn mesh3d_pass_uniform_state_matches(
  state : Mesh3dPassUniformState,
  frame_count : UInt,
  camera_key_hi : Int,
  camera_key_lo : Int,
  pass_kind : Int,
) -> Bool {
  state.frame_count == frame_count &&
  state.camera_key_hi == camera_key_hi &&
  state.camera_key_lo == camera_key_lo &&
  state.pass_kind == pass_kind
}

///|
fn mesh3d_pass_uniform_state_get_or_create(
  backend : RenderContext,
  pass_state : GpuPassState,
  camera_key_hi : Int,
  camera_key_lo : Int,
  pass_kind : Int,
) -> Mesh3dPassUniformState? {
  guard backend.active_frame() is Some(frame) else { return None }
  for state in frame.mesh3d.pass_uniform_states {
    if mesh3d_pass_uniform_state_matches(
        state,
        pass_state.frame_count,
        camera_key_hi,
        camera_key_lo,
        pass_kind,
      ) {
      return Some(state)
    }
  }
  let usage = bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST)
  let view_buffer = backend.device.create_buffer(
    size=MESH3D_VIEW_BUFFER_SIZE,
    usage~,
  )
  let lights_buffer = backend.device.create_buffer(
    size=MESH3D_LIGHTS_BUFFER_SIZE,
    usage~,
  )
  let prepass_view_buffer = backend.device.create_buffer(
    size=MESH2D_VIEW_BUFFER_SIZE,
    usage~,
  )
  let prepass_previous_view_buffer = backend.device.create_buffer(
    size=MESH3D_PREPASS_PREVIOUS_VIEW_BUFFER_SIZE,
    usage~,
  )
  backend.queue.write_buffer(
    view_buffer,
    0UL,
    mesh3d_view_uniform_bytes(pass_state),
  )
  backend.queue.write_buffer(
    lights_buffer,
    0UL,
    mesh3d_lights_uniform_bytes(pass_state),
  )
  backend.queue.write_buffer(
    prepass_view_buffer,
    0UL,
    mesh3d_prepass_view_uniform_bytes(pass_state),
  )
  backend.queue.write_buffer(
    prepass_previous_view_buffer,
    0UL,
    mesh3d_prepass_previous_view_uniform_bytes(pass_state),
  )
  frame.transient_buffers.push(view_buffer)
  frame.transient_buffers.push(lights_buffer)
  frame.transient_buffers.push(prepass_view_buffer)
  frame.transient_buffers.push(prepass_previous_view_buffer)
  let state = Mesh3dPassUniformState::{
    frame_count: pass_state.frame_count,
    camera_key_hi,
    camera_key_lo,
    pass_kind,
    view_buffer,
    lights_buffer,
    prepass_view_buffer,
    prepass_previous_view_buffer,
  }
  frame.mesh3d.pass_uniform_states.push(state)
  Some(state)
}
