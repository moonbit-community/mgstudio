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
// Bevy source: `bevy/crates/bevy_render/src/render_phase/draw_state.rs`.
//
// This is the feature-neutral render-pass boundary used while the remaining
// pass construction sites move out of the legacy renderer runtime. Feature
// packages receive an explicit pass and never reach into backend state.
pub struct TrackedRenderPass {
  backend : RenderContext
  frame : GpuFrameState
}

///|
pub fn TrackedRenderPass::color_format_raw(self : TrackedRenderPass) -> UInt? {
  guard self.frame.pass_state is Some(pass_state) else { return None }
  if pass_kind_base_kind(pass_state.pass_kind) == PASS_KIND_BASE_POINT_SHADOW {
    Some(@wgpu.TEXTURE_FORMAT_RGBA8_UNORM)
  } else if pass_state.target_id < 0 {
    surface_target_format(self.backend, pass_state.target_id).map(fn(format) {
      format.raw
    })
  } else {
    find_texture(self.backend, pass_state.target_id).map(fn(texture) {
      texture.format.raw
    })
  }
}

///|
pub fn TrackedRenderPass::msaa_sample_count(self : TrackedRenderPass) -> UInt {
  match self.frame.pass_state {
    Some(pass_state) => pass_state.msaa_sample_count.reinterpret_as_uint()
    None => 1U
  }
}

///|
pub fn TrackedRenderPass::has_depth(self : TrackedRenderPass) -> Bool {
  match self.frame.pass_state {
    Some(pass_state) => pass_state.view_depth_view is Some(_)
    None => false
  }
}

///|
pub fn TrackedRenderPass::set_render_pipeline(
  self : TrackedRenderPass,
  pipeline : @render_resource.RenderPipeline,
) -> Unit {
  guard self.frame.pass is Some(pass) else { return }
  pass.set_pipeline(pipeline.into_inner())
}

///|
pub fn TrackedRenderPass::set_bind_group(
  self : TrackedRenderPass,
  index : UInt,
  bind_group : @wgpu.BindGroup,
  dynamic_offsets : Array[UInt],
) -> Unit {
  guard self.frame.pass is Some(pass) else { return }
  pass.set_bind_group(index, bind_group, dynamic_offsets)
}

///|
pub fn TrackedRenderPass::draw(
  self : TrackedRenderPass,
  vertices : UInt,
  instances : UInt,
  first_vertex : UInt,
  first_instance : UInt,
) -> Unit {
  guard self.frame.pass is Some(pass) else { return }
  pass.draw(vertices, instances, first_vertex, first_instance)
}

///|
pub fn active_tracked_render_pass_for_world(
  world : @ecs.World,
) -> TrackedRenderPass? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard backend.active_frame() is Some(frame) else { return None }
  match frame.pass {
    Some(_) => Some({ backend, frame, })
    None => None
  }
}
