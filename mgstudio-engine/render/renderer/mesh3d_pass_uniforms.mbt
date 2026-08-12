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
  let motion_view_buffer = backend.device.create_buffer(
    size=MESH2D_VIEW_BUFFER_SIZE,
    usage~,
  )
  let motion_previous_view_buffer = backend.device.create_buffer(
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
    motion_view_buffer,
    0UL,
    mesh3d_motion_vector_view_uniform_bytes(pass_state),
  )
  backend.queue.write_buffer(
    motion_previous_view_buffer,
    0UL,
    mesh3d_motion_vector_previous_view_uniform_bytes(pass_state),
  )
  frame.transient_buffers.push(view_buffer)
  frame.transient_buffers.push(lights_buffer)
  frame.transient_buffers.push(motion_view_buffer)
  frame.transient_buffers.push(motion_previous_view_buffer)
  let state = Mesh3dPassUniformState::{
    frame_count: pass_state.frame_count,
    camera_key_hi,
    camera_key_lo,
    pass_kind,
    view_buffer,
    lights_buffer,
    motion_view_buffer,
    motion_previous_view_buffer,
    shadow_view_bind_group: None,
  }
  frame.mesh3d.pass_uniform_states.push(state)
  Some(state)
}

///|
fn mesh3d_shadow_view_bind_group_for_pass_uniforms(
  backend : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  uniforms : Mesh3dPassUniformState,
) -> @wgpu.BindGroup? raise RenderContextError {
  match uniforms.shadow_view_bind_group {
    Some(bind_group) => return Some(bind_group)
    None => ()
  }
  ensure_mesh3d_shadow_pipeline_layout_resources(backend, mesh3d_resources)
  guard backend.active_frame() is Some(frame) else { return None }
  guard mesh3d_resources.state.val.mesh3d_shadow_bgl_view is Some(view_bgl) else {
    return None
  }
  let globals_buf = match backend.active_pass_state() {
    Some(pass_state) =>
      match pass_state.globals_buffer {
        Some(buffer) => buffer
        None => uniforms.lights_buffer
      }
    None => uniforms.lights_buffer
  }
  guard backend.active_pass_state() is Some(pass_state) else { return None }
  guard pass_state.visibility_ranges_binding is Some(visibility_ranges) else {
    return None
  }
  let builder = @wgpu.BindGroupBuilder::new(max_entries=3UL)
  let ok = builder.add_buffer(
      0U,
      uniforms.view_buffer,
      size=MESH3D_VIEW_BUFFER_SIZE,
    ) &&
    builder.add_buffer(1U, globals_buf, size=MESH3D_GLOBALS_BUFFER_SIZE) &&
    builder.add_buffer(
      14U,
      visibility_ranges.buffer,
      size=visibility_ranges.size,
    )
  if !ok {
    builder.free()
    return None
  }
  let bind_group = builder.finish(
    backend.device,
    view_bgl,
    label="mgstudio_mesh3d_shadow_view_bg",
  )
  frame.transient_bind_groups.push(bind_group)
  uniforms.shadow_view_bind_group = Some(bind_group)
  Some(bind_group)
}
