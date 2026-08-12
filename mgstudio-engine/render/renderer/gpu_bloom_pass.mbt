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
// Transitional pass adapter for Bevy's Bloom source owner. Pipeline,
// sampler, uniform, texture-cache, mip-view, and per-view ownership live in
// `post_process/bloom`; this adapter only uses the still-unmigrated active
// command encoder and target lookup.
fn bloom_pass_bind_group(
  backend : RenderContext,
  layout : @wgpu.BindGroupLayout,
  input_view : @wgpu.TextureView,
  sampler : @wgpu.Sampler,
  uniform_buffer : @wgpu.Buffer,
  label : String,
) -> @wgpu.BindGroup? {
  let builder = @wgpu.BindGroupBuilder::new(max_entries=3UL)
  let ok = builder.add_texture_view(0U, input_view) &&
    builder.add_sampler(1U, sampler) &&
    builder.add_buffer(2U, uniform_buffer, size=48UL)
  guard ok else {
    builder.free()
    return None
  }
  Some(builder.finish(backend.device, layout, label~))
}

///|
fn bloom_pass_mip_dimension(base : Int, mip : Int) -> Int {
  let mut value = base.max(1)
  for _ in 0..<mip {
    value = (value / 2).max(1)
  }
  value
}

///|
pub fn execute_bloom_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  downsampling_first : @render_resource.RenderPipeline,
  downsampling_main : @render_resource.RenderPipeline,
  upsampling_main : @render_resource.RenderPipeline,
  upsampling_final : @render_resource.RenderPipeline,
  sampler : @wgpu.Sampler,
  uniform_buffer : @wgpu.Buffer,
  mip_views : Array[@wgpu.TextureView],
  bloom_width : Int,
  bloom_height : Int,
  upsample_blends : Array[Float],
  final_blend : Float,
) -> Bool raise RenderContextError {
  guard !mip_views.is_empty() else { return false }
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
  guard target_view(backend, pass_state.target_id, pass_state.target_layer)
    is Some(destination_view) else {
    return false
  }

  let layout = downsampling_first.get_bind_group_layout(0U).into_inner()
  guard bloom_pass_bind_group(
      backend,
      layout,
      scene_texture.view,
      sampler,
      uniform_buffer,
      "bloom_downsampling_first_bind_group",
    )
    is Some(first_bind_group) else {
    layout.release()
    return false
  }

  active_pass.end()
  active_pass.release()
  frame.pass = None

  let first_pass = frame.encoder.begin_render_pass_color_clear(
    mip_views[0],
    0.0F,
    0.0F,
    0.0F,
    1.0F,
  )
  first_pass.set_viewport(
    0.0F,
    0.0F,
    Float::from_double(bloom_width.max(1).to_double()),
    Float::from_double(bloom_height.max(1).to_double()),
    0.0F,
    1.0F,
  )
  first_pass.set_scissor_rect(
    0U,
    0U,
    bloom_width.max(1).reinterpret_as_uint(),
    bloom_height.max(1).reinterpret_as_uint(),
  )
  first_pass.set_pipeline(downsampling_first.into_inner())
  first_pass.set_bind_group(0U, first_bind_group, [])
  first_pass.draw(3U, 1U, 0U, 0U)
  first_pass.end()
  first_pass.release()
  first_bind_group.release()

  let mut completed = true
  for mip in 1..<mip_views.length() {
    if !completed {
      break
    }
    match
      bloom_pass_bind_group(
        backend,
        layout,
        mip_views[mip - 1],
        sampler,
        uniform_buffer,
        "bloom_downsampling_bind_group",
      ) {
      Some(bind_group) => {
        let width = bloom_pass_mip_dimension(bloom_width, mip)
        let height = bloom_pass_mip_dimension(bloom_height, mip)
        let pass = frame.encoder.begin_render_pass_color_clear(
          mip_views[mip],
          0.0F,
          0.0F,
          0.0F,
          1.0F,
        )
        pass.set_viewport(
          0.0F,
          0.0F,
          Float::from_double(width.to_double()),
          Float::from_double(height.to_double()),
          0.0F,
          1.0F,
        )
        pass.set_scissor_rect(
          0U,
          0U,
          width.reinterpret_as_uint(),
          height.reinterpret_as_uint(),
        )
        pass.set_pipeline(downsampling_main.into_inner())
        pass.set_bind_group(0U, bind_group, [])
        pass.draw(3U, 1U, 0U, 0U)
        pass.end()
        pass.release()
        bind_group.release()
      }
      None => completed = false
    }
  }

  let mut blend_index = 0
  let mut mip = mip_views.length() - 1
  while completed && mip >= 1 {
    match
      bloom_pass_bind_group(
        backend,
        layout,
        mip_views[mip],
        sampler,
        uniform_buffer,
        "bloom_upsampling_bind_group",
      ) {
      Some(bind_group) => {
        let width = bloom_pass_mip_dimension(bloom_width, mip - 1)
        let height = bloom_pass_mip_dimension(bloom_height, mip - 1)
        let pass = frame.encoder.begin_render_pass_color_load(
          mip_views[mip - 1],
        )
        pass.set_viewport(
          0.0F,
          0.0F,
          Float::from_double(width.to_double()),
          Float::from_double(height.to_double()),
          0.0F,
          1.0F,
        )
        pass.set_scissor_rect(
          0U,
          0U,
          width.reinterpret_as_uint(),
          height.reinterpret_as_uint(),
        )
        pass.set_pipeline(upsampling_main.into_inner())
        pass.set_bind_group(0U, bind_group, [])
        let blend = if blend_index < upsample_blends.length() {
          upsample_blends[blend_index]
        } else {
          0.0F
        }
        pass.set_blend_constant_rgba(
          blend.to_double(),
          blend.to_double(),
          blend.to_double(),
          1.0,
        )
        pass.draw(3U, 1U, 0U, 0U)
        pass.end()
        pass.release()
        bind_group.release()
        blend_index = blend_index + 1
      }
      None => completed = false
    }
    mip = mip - 1
  }

  if completed {
    match
      bloom_pass_bind_group(
        backend,
        layout,
        mip_views[0],
        sampler,
        uniform_buffer,
        "bloom_upsampling_final_bind_group",
      ) {
      Some(bind_group) => {
        let pass = frame.encoder.begin_render_pass_color_load(destination_view)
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
        pass.set_pipeline(upsampling_final.into_inner())
        pass.set_bind_group(0U, bind_group, [])
        pass.set_blend_constant_rgba(
          final_blend.to_double(),
          final_blend.to_double(),
          final_blend.to_double(),
          1.0,
        )
        pass.draw(3U, 1U, 0U, 0U)
        pass.end()
        pass.release()
        bind_group.release()
      }
      None => completed = false
    }
  }
  layout.release()
  reopen_saved_pass(backend, pass_state)
  completed
}
