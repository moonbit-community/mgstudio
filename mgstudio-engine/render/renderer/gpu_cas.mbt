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
// Native draw command for the CAS source owner. The caller supplies the exact
// tracked pass and all feature-owned GPU resources.
pub fn execute_contrast_adaptive_sharpening_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  sampler : @wgpu.Sampler,
  uniform_buffer : @wgpu.Buffer,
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

  active_pass.end()
  active_pass.release()
  frame.pass = None

  let mut drew = false
  if target_view(backend, pass_state.target_id, pass_state.target_layer)
    is Some(dst_view) {
    let layout = pipeline.get_bind_group_layout(0U).into_inner()
    let builder = @wgpu.BindGroupBuilder::new(max_entries=3UL)
    let ok = builder.add_texture_view(0U, scene_texture.view) &&
      builder.add_sampler(1U, sampler) &&
      builder.add_buffer(2U, uniform_buffer)
    if ok {
      let bind_group = builder.finish(
        backend.device,
        layout,
        label="mgstudio_cas_bind_group",
      )
      let pass = frame.encoder.begin_render_pass_color_load(dst_view)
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
      drew = true
    } else {
      builder.free()
    }
    layout.release()
  }
  reopen_saved_pass(backend, pass_state)
  drew
}
