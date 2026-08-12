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
// Native compute command for the auto-exposure source owner. The caller
// supplies the exact tracked pass and all feature-owned GPU resources.
pub fn execute_auto_exposure_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  histogram_pipeline : @render_resource.ComputePipeline,
  average_pipeline : @render_resource.ComputePipeline,
  globals_buffer : @wgpu.Buffer,
  settings_buffer : @wgpu.Buffer,
  mask_view : @wgpu.TextureView,
  curve_view : @wgpu.TextureView,
  curve_extents_buffer : @wgpu.Buffer,
  histogram_buffer : @wgpu.Buffer,
  state_buffer : @wgpu.Buffer,
  view_uniform_buffer : @wgpu.Buffer,
  view_uniform_offset : UInt,
  view_width : Int,
  view_height : Int,
) -> Bool raise RenderContextError {
  let backend = tracked_pass.backend
  let frame = tracked_pass.frame
  guard frame.pass is Some(active_pass) else { return false }
  guard backend.active_pass_state() is Some(pass_state) else { return false }
  guard find_texture(backend, scene_texture_id) is Some(scene_texture) else {
    return false
  }
  flush_mesh2d_batches(backend)
  flush_ui_shadow_batches(backend)
  flush_ui_slice_batches(backend)
  flush_ui_batches(backend)
  flush_sprite_batches(backend)

  let layout = histogram_pipeline.get_bind_group_layout(0U).into_inner()
  let builder = @wgpu.BindGroupBuilder::new(max_entries=9UL)
  let ok = builder.add_buffer(0U, globals_buffer, size=16UL) &&
    builder.add_buffer(1U, settings_buffer, size=32UL) &&
    builder.add_texture_view(2U, scene_texture.view) &&
    builder.add_texture_view(3U, mask_view) &&
    builder.add_texture_view(4U, curve_view) &&
    builder.add_buffer(5U, curve_extents_buffer, size=16UL) &&
    builder.add_buffer(6U, histogram_buffer, size=256UL) &&
    builder.add_buffer(7U, state_buffer, size=4UL) &&
    builder.add_buffer(8U, view_uniform_buffer, size=784UL)
  if !ok {
    builder.free()
    layout.release()
    return false
  }
  let bind_group = builder.finish(
    backend.device,
    layout,
    label="mgstudio_auto_exposure_bg",
  )
  layout.release()

  active_pass.end()
  active_pass.release()
  frame.pass = None
  let width = if pass_state.viewport_w > 0U {
    pass_state.viewport_w
  } else if view_width > 0 {
    view_width.reinterpret_as_uint()
  } else {
    scene_texture.width.max(1).reinterpret_as_uint()
  }
  let height = if pass_state.viewport_h > 0U {
    pass_state.viewport_h
  } else if view_height > 0 {
    view_height.reinterpret_as_uint()
  } else {
    scene_texture.height.max(1).reinterpret_as_uint()
  }
  let compute_pass = frame.encoder.begin_compute_pass()
  compute_pass.set_pipeline(histogram_pipeline.into_inner())
  compute_pass.set_bind_group(0U, bind_group, [view_uniform_offset])
  compute_pass.dispatch_workgroups(
    (width + 15U) / 16U,
    (height + 15U) / 16U,
    1U,
  )
  compute_pass.set_pipeline(average_pipeline.into_inner())
  compute_pass.set_bind_group(0U, bind_group, [view_uniform_offset])
  compute_pass.dispatch_workgroups(1U, 1U, 1U)
  compute_pass.end()
  compute_pass.release()
  bind_group.release()
  reopen_saved_pass(backend, pass_state)
  true
}
