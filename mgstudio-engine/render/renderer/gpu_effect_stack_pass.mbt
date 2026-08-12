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
// Native draw command for Bevy's effect-stack source owner. The caller
// supplies the exact tracked pass and all feature-owned GPU resources.
pub fn execute_effect_stack_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  common_sampler : @wgpu.Sampler,
  lut_view : @wgpu.TextureView,
  chromatic_aberration_uniform : @wgpu.Buffer,
  vignette_uniform : @wgpu.Buffer,
  lens_distortion_uniform : @wgpu.Buffer,
) -> Bool raise RenderContextError {
  let backend = tracked_pass.backend
  let frame = tracked_pass.frame
  guard frame.pass is Some(active_pass) else { return false }
  flush_mesh2d_batches(backend)
  flush_ui_shadow_batches(backend)
  flush_ui_slice_batches(backend)
  flush_ui_batches(backend)
  flush_sprite_batches(backend)
  guard find_texture(backend, scene_texture_id) is Some(scene_texture) else {
    return false
  }

  let layout = pipeline.get_bind_group_layout(0U).into_inner()
  let builder = @wgpu.BindGroupBuilder::new(max_entries=6UL)
  let ok = builder.add_texture_view(0U, scene_texture.view) &&
    builder.add_sampler(1U, common_sampler) &&
    builder.add_texture_view(2U, lut_view) &&
    builder.add_buffer(3U, chromatic_aberration_uniform, size=16UL) &&
    builder.add_buffer(4U, vignette_uniform, size=48UL) &&
    builder.add_buffer(5U, lens_distortion_uniform, size=32UL)
  guard ok else {
    builder.free()
    layout.release()
    return false
  }
  let bind_group = builder.finish(
    backend.device,
    layout,
    label="mgstudio_postprocessing_bind_group",
  )
  active_pass.set_pipeline(pipeline.into_inner())
  active_pass.set_bind_group(0U, bind_group, [])
  active_pass.draw(3U, 1U, 0U, 0U)
  bind_group.release()
  layout.release()
  true
}
