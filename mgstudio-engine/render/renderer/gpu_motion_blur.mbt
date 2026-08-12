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
fn motion_blur_debug_enabled() -> Bool {
  match @env.get_env_var("MGSTUDIO_MOTION_BLUR_DEBUG") {
    Some(flag) => flag.trim().to_owned() == "1"
    _ => false
  }
}

///|
fn motion_blur_debug_log(message : String) -> Unit {
  if motion_blur_debug_enabled() {
    println("[motion_blur] \{message}")
  }
}

///|
const MOTION_BLUR_UNIFORM_BUFFER_SIZE : UInt64 = 16UL

///|
const MOTION_BLUR_GLOBALS_BUFFER_SIZE : UInt64 = 16UL

///|
pub fn execute_motion_blur_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  velocity_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  sampler : @render_resource.Sampler,
  settings_buffer : @wgpu.Buffer,
  settings_offset : UInt,
  globals_buffer : @wgpu.Buffer,
) -> Bool raise RenderContextError {
  let backend = tracked_pass.backend
  let frame = tracked_pass.frame
  guard frame.pass is Some(pass) else {
    motion_blur_debug_log("skip: no active render pass")
    return false
  }
  flush_mesh2d_batches(backend)
  flush_ui_shadow_batches(backend)
  flush_ui_slice_batches(backend)
  flush_ui_batches(backend)
  flush_sprite_batches(backend)
  if scene_texture_id < 0 || velocity_texture_id < 0 {
    motion_blur_debug_log(
      "skip: invalid texture ids scene=\{scene_texture_id}, velocity=\{velocity_texture_id}",
    )
    return false
  }
  guard find_texture(backend, scene_texture_id) is Some(scene_texture) else {
    motion_blur_debug_log(
      "skip: scene texture not found id=\{scene_texture_id}",
    )
    return false
  }
  guard find_texture(backend, velocity_texture_id) is Some(velocity_texture) else {
    motion_blur_debug_log(
      "skip: velocity texture not found id=\{velocity_texture_id}",
    )
    return false
  }
  let multisampled = velocity_texture.texture.sample_count_u32() > 1U
  let material_bgl = pipeline.get_bind_group_layout(0U).into_inner()
  guard backend.active_pass_state() is Some(pass_state) else {
    motion_blur_debug_log("skip: no pass state")
    return false
  }
  guard pass_state.view_depth_view is Some(depth_view) else {
    motion_blur_debug_log("skip: no depth_view")
    return false
  }
  let builder = @wgpu.BindGroupBuilder::new(max_entries=6UL)
  let ok = builder.add_texture_view(0U, scene_texture.view) &&
    builder.add_texture_view(1U, velocity_texture.view) &&
    builder.add_texture_view(2U, depth_view) &&
    builder.add_sampler(3U, sampler.into_inner()) &&
    builder.add_buffer(
      4U,
      settings_buffer,
      offset=settings_offset.to_uint64(),
      size=MOTION_BLUR_UNIFORM_BUFFER_SIZE,
    ) &&
    builder.add_buffer(5U, globals_buffer, size=MOTION_BLUR_GLOBALS_BUFFER_SIZE)
  if !ok {
    builder.free()
    return false
  }
  let material_bg = builder.finish(
    backend.device,
    material_bgl,
    label="mgstudio_motion_blur_bg",
  )
  motion_blur_debug_log(
    "draw: scene=\{scene_texture_id}, velocity=\{velocity_texture_id}, msaa=\{multisampled}",
  )
  pass.set_pipeline(pipeline.into_inner())
  pass.set_bind_group(0U, material_bg, [])
  pass.draw(3U, 1U, 0U, 0U)
  material_bg.release()
  true
}

///|
