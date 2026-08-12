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
// Native draw command for the TAA source owner. The caller supplies the exact
// tracked pass and all feature-owned GPU resources.
pub fn execute_temporal_anti_aliasing_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  motion_vector_texture_id : Int,
  depth_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  nearest_sampler : @wgpu.Sampler,
  linear_sampler : @wgpu.Sampler,
  history_read_view : @wgpu.TextureView,
  history_write_view : @wgpu.TextureView,
) -> Bool raise RenderContextError {
  let backend = tracked_pass.backend
  let frame = tracked_pass.frame
  guard frame.pass is Some(active_pass) else { return false }
  flush_mesh2d_batches(backend)
  flush_ui_shadow_batches(backend)
  flush_ui_slice_batches(backend)
  flush_ui_batches(backend)
  flush_sprite_batches(backend)
  guard backend.active_pass_state() is Some(pass_state) else { return false }
  guard find_texture(backend, scene_texture_id) is Some(scene_texture) else {
    return false
  }
  guard find_texture(backend, motion_vector_texture_id)
    is Some(motion_vector_texture) else {
    return false
  }
  guard find_prepass_depth_texture(backend, depth_texture_id)
    is Some(depth_texture) else {
    return false
  }

  active_pass.end()
  active_pass.release()
  frame.pass = None
  guard target_view(backend, pass_state.target_id, pass_state.target_layer)
    is Some(dst_view) else {
    reopen_saved_pass(backend, pass_state)
    return false
  }
  let layout = pipeline.get_bind_group_layout(0U).into_inner()
  let builder = @wgpu.BindGroupBuilder::new(max_entries=6UL)
  let ok = builder.add_texture_view(0U, scene_texture.view) &&
    builder.add_texture_view(1U, history_read_view) &&
    builder.add_texture_view(2U, motion_vector_texture.view) &&
    builder.add_texture_view(3U, depth_texture.view) &&
    builder.add_sampler(4U, nearest_sampler) &&
    builder.add_sampler(5U, linear_sampler)
  if !ok {
    builder.free()
    layout.release()
    reopen_saved_pass(backend, pass_state)
    return false
  }
  let bind_group = mesh3d_finish_bind_group_checked(
    backend, builder, layout, "mgstudio_taa_bind_group", "wgpu: failed to build TAA bind group",
  )
  layout.release()
  let pass = frame.encoder.begin_render_pass_color2(
    dst_view, history_write_view,
  )
  pass.set_viewport(
    Float::from_double(pass_state.viewport_x.to_double()),
    Float::from_double(pass_state.viewport_y.to_double()),
    Float::from_double(pass_state.viewport_w.to_double()),
    Float::from_double(pass_state.viewport_h.to_double()),
    pass_state.viewport_depth_min,
    pass_state.viewport_depth_max,
  )
  pass.set_scissor_rect(
    pass_state.viewport_x,
    pass_state.viewport_y,
    pass_state.viewport_w,
    pass_state.viewport_h,
  )
  pass.set_pipeline(pipeline.into_inner())
  pass.set_bind_group(0U, bind_group, [])
  pass.draw(3U, 1U, 0U, 0U)
  pass.end()
  pass.release()
  bind_group.release()
  reopen_saved_pass(backend, pass_state)
  true
}
