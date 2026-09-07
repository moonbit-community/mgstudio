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
// Bevy sources: `bevy/crates/bevy_ui_render/src/pipeline.rs`,
// `box_shadow.rs`, and `ui_texture_slice_pipeline.rs`.
priv struct UiSpecializedPipelineEntry {
  key : String
  id : @render_resource.CachedRenderPipelineId
}

///|
priv struct UiPipelines {
  specialized_pipelines : Array[UiSpecializedPipelineEntry]
}

///|
let ui_pipelines_resource_key : @ecs.ResourceKey[UiPipelines] = @ecs.register_resource(
  debug_name="mgstudio_ui_render::UiPipelines",
)

///|
fn ui_pipelines_owner(world : @ecs.World) -> UiPipelines {
  match world.get_resource(ui_pipelines_resource_key) {
    Some(owner) => owner
    None => {
      let owner = UiPipelines::{ specialized_pipelines: [], }
      world.insert_resource(ui_pipelines_resource_key, owner)
      owner
    }
  }
}

///|
fn ui_cached_pipeline_id(
  world : @ecs.World,
  key : String,
  descriptor : @render.RenderPipelineDescriptor,
) -> @render_resource.CachedRenderPipelineId? {
  guard world.get_resource(@render.pipeline_cache_resource_key) is Some(cache) else {
    return None
  }
  let owner = ui_pipelines_owner(world)
  for entry in owner.specialized_pipelines {
    if entry.key == key {
      return Some(entry.id)
    }
  }
  let id = cache.queue_render_pipeline(descriptor)
  owner.specialized_pipelines.push({ key, id, })
  Some(id)
}

///|
fn ui_vertex_layout() -> @mesh.VertexBufferLayout {
  @mesh.VertexBufferLayout::new(array_stride=88, step_mode=Vertex, attributes=[
    @mesh.VertexAttribute::new(offset=0, format=Float32x3, shader_location=0),
    @mesh.VertexAttribute::new(offset=12, format=Float32x2, shader_location=1),
    @mesh.VertexAttribute::new(offset=20, format=Float32x4, shader_location=2),
    @mesh.VertexAttribute::new(offset=36, format=Uint32, shader_location=3),
    @mesh.VertexAttribute::new(offset=40, format=Float32x4, shader_location=4),
    @mesh.VertexAttribute::new(offset=56, format=Float32x4, shader_location=5),
    @mesh.VertexAttribute::new(offset=72, format=Float32x2, shader_location=6),
    @mesh.VertexAttribute::new(offset=80, format=Float32x2, shader_location=7),
  ])
}

///|
fn ui_shadow_vertex_layout() -> @mesh.VertexBufferLayout {
  @mesh.VertexBufferLayout::new(array_stride=72, step_mode=Vertex, attributes=[
    @mesh.VertexAttribute::new(offset=0, format=Float32x3, shader_location=0),
    @mesh.VertexAttribute::new(offset=12, format=Float32x2, shader_location=1),
    @mesh.VertexAttribute::new(offset=20, format=Float32x4, shader_location=2),
    @mesh.VertexAttribute::new(offset=36, format=Float32x2, shader_location=3),
    @mesh.VertexAttribute::new(offset=44, format=Float32x4, shader_location=4),
    @mesh.VertexAttribute::new(offset=60, format=Float32, shader_location=5),
    @mesh.VertexAttribute::new(offset=64, format=Float32x2, shader_location=6),
  ])
}

///|
fn ui_slice_vertex_layout() -> @mesh.VertexBufferLayout {
  @mesh.VertexBufferLayout::new(array_stride=100, step_mode=Vertex, attributes=[
    @mesh.VertexAttribute::new(offset=0, format=Float32x3, shader_location=0),
    @mesh.VertexAttribute::new(offset=12, format=Float32x2, shader_location=1),
    @mesh.VertexAttribute::new(offset=20, format=Float32x4, shader_location=2),
    @mesh.VertexAttribute::new(offset=36, format=Float32x4, shader_location=3),
    @mesh.VertexAttribute::new(offset=52, format=Float32x4, shader_location=4),
    @mesh.VertexAttribute::new(offset=68, format=Float32x4, shader_location=5),
    @mesh.VertexAttribute::new(offset=84, format=Float32x4, shader_location=6),
  ])
}

///|
fn ui_pipeline_descriptor(
  label : String,
  shader_path : String,
  shader_defs : Array[@render_resource.ShaderDefVal],
  native_layout : Array[@wgpu.BindGroupLayout],
  vertex_layout : @mesh.VertexBufferLayout,
  target_format : UInt,
  sample_count : UInt,
) -> @render.RenderPipelineDescriptor {
  @render.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some(label))
  .with_native_layout(native_layout)
  .with_vertex(
    @render.VertexState::new(
      Some(shader_path),
      shader_defs.copy(),
      Some("vertex"),
      [vertex_layout],
    ),
  )
  .with_fragment(
    Some(
      @render.FragmentState::new(
        Some(shader_path),
        shader_defs,
        Some("fragment"),
        [
          Some(
            @render_resource.ColorTargetState::new(
              target_format,
              @wgpu.COLOR_WRITE_MASK_ALL,
              blend=Some(@render_resource.BlendState::alpha_blending()),
            ),
          ),
        ],
      ),
    ),
  )
  .with_primitive(
    @render.PrimitiveState::PrimitiveState()
    .with_topology(@wgpu.PRIMITIVE_TOPOLOGY_TRIANGLE_LIST)
    .with_cull_mode(Some(@wgpu.CULL_MODE_NONE)),
  )
  .with_multisample(@render_resource.MultisampleState::new(sample_count))
}

///|
fn ui_pipeline_id(
  world : @ecs.World,
  anti_alias : Bool,
) -> @render_resource.CachedRenderPipelineId? {
  guard @render.ui_pipeline_bind_group_layouts(world) is Some(native_layout) else {
    return None
  }
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return None
  }
  guard tracked_pass.color_format_raw() is Some(target_format) else {
    return None
  }
  let sample_count = tracked_pass.msaa_sample_count()
  let shader_defs : Array[@render_resource.ShaderDefVal] = if anti_alias {
    [Flag("ANTI_ALIAS")]
  } else {
    []
  }
  let key = "ui:\{target_format.to_string()}:\{sample_count.to_string()}:\{anti_alias.to_string()}"
  ui_cached_pipeline_id(
    world,
    key,
    ui_pipeline_descriptor(
      "mgstudio_ui_pipeline",
      "ui_render/ui.wgsl",
      shader_defs,
      native_layout,
      ui_vertex_layout(),
      target_format,
      sample_count,
    ),
  )
}

///|
fn ui_effective_shadow_samples(samples : Int) -> Int {
  if samples < 1 {
    1
  } else if samples > 64 {
    64
  } else {
    samples
  }
}

///|
fn ui_shadow_pipeline_id(
  world : @ecs.World,
  samples : Int,
) -> @render_resource.CachedRenderPipelineId? {
  guard @render.ui_shadow_pipeline_bind_group_layouts(world)
    is Some(native_layout) else {
    return None
  }
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return None
  }
  guard tracked_pass.color_format_raw() is Some(target_format) else {
    return None
  }
  let sample_count = tracked_pass.msaa_sample_count()
  let effective_samples = ui_effective_shadow_samples(samples)
  let key = "ui-shadow:\{target_format.to_string()}:\{sample_count.to_string()}:\{effective_samples.to_string()}"
  ui_cached_pipeline_id(
    world,
    key,
    ui_pipeline_descriptor(
      "mgstudio_ui_box_shadow_pipeline",
      "ui_render/box_shadow.wgsl",
      [Int("SHADOW_SAMPLES", effective_samples)],
      native_layout,
      ui_shadow_vertex_layout(),
      target_format,
      sample_count,
    ),
  )
}

///|
fn ui_slice_pipeline_id(
  world : @ecs.World,
) -> @render_resource.CachedRenderPipelineId? {
  guard @render.ui_slice_pipeline_bind_group_layouts(world)
    is Some(native_layout) else {
    return None
  }
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return None
  }
  guard tracked_pass.color_format_raw() is Some(target_format) else {
    return None
  }
  let sample_count = tracked_pass.msaa_sample_count()
  let key = "ui-slice:\{target_format.to_string()}:\{sample_count.to_string()}"
  ui_cached_pipeline_id(
    world,
    key,
    ui_pipeline_descriptor(
      "mgstudio_ui_texture_slice_pipeline",
      "ui_render/ui_texture_slice.wgsl",
      [],
      native_layout,
      ui_slice_vertex_layout(),
      target_format,
      sample_count,
    ),
  )
}

///|
pub fn draw_ui_rect(
  world : @ecs.World,
  texture_id~ : Int,
  x~ : Float,
  y~ : Float,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
  uv_min_x~ : Float,
  uv_min_y~ : Float,
  uv_max_x~ : Float,
  uv_max_y~ : Float,
  flags~ : Int,
  radius_tl~ : Float,
  radius_tr~ : Float,
  radius_br~ : Float,
  radius_bl~ : Float,
  border_left~ : Float,
  border_top~ : Float,
  border_right~ : Float,
  border_bottom~ : Float,
) -> Unit {
  guard ui_pipeline_id(world, (flags & 4) != 0) is Some(pipeline_id) else {
    return
  }
  @render.draw_ui_rect(
    world,
    pipeline_id=pipeline_id.id(),
    texture_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    uv_min_x~,
    uv_min_y~,
    uv_max_x~,
    uv_max_y~,
    flags~,
    radius_tl~,
    radius_tr~,
    radius_br~,
    radius_bl~,
    border_left~,
    border_top~,
    border_right~,
    border_bottom~,
  )
}

///|
pub fn draw_ui_rect_uv_slices(
  world : @ecs.World,
  texture_id~ : Int,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
  slices_xy_uv~ : Array[Float],
) -> Unit {
  guard ui_pipeline_id(world, false) is Some(pipeline_id) else { return }
  @render.draw_ui_rect_uv_slices(
    world,
    pipeline_id=pipeline_id.id(),
    texture_id~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    slices_xy_uv~,
  )
}

///|
pub fn draw_ui_box_shadow(
  world : @ecs.World,
  texture_id~ : Int,
  x~ : Float,
  y~ : Float,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
  size_x~ : Float,
  size_y~ : Float,
  radius_tl~ : Float,
  radius_tr~ : Float,
  radius_br~ : Float,
  radius_bl~ : Float,
  blur~ : Float,
  samples~ : Int,
) -> Unit {
  guard ui_shadow_pipeline_id(world, samples) is Some(pipeline_id) else {
    return
  }
  @render.draw_ui_box_shadow(
    world,
    pipeline_id=pipeline_id.id(),
    texture_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    size_x~,
    size_y~,
    radius_tl~,
    radius_tr~,
    radius_br~,
    radius_bl~,
    blur~,
    samples~,
  )
}

///|
pub fn draw_ui_texture_slice(
  world : @ecs.World,
  texture_id~ : Int,
  x~ : Float,
  y~ : Float,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
  texture_slice_l~ : Float,
  texture_slice_t~ : Float,
  texture_slice_r~ : Float,
  texture_slice_b~ : Float,
  target_slice_l~ : Float,
  target_slice_t~ : Float,
  target_slice_r~ : Float,
  target_slice_b~ : Float,
  repeat_side_x~ : Float,
  repeat_side_y~ : Float,
  repeat_center_x~ : Float,
  repeat_center_y~ : Float,
  atlas_l~ : Float,
  atlas_t~ : Float,
  atlas_r~ : Float,
  atlas_b~ : Float,
) -> Unit {
  guard ui_slice_pipeline_id(world) is Some(pipeline_id) else { return }
  @render.draw_ui_texture_slice(
    world,
    pipeline_id=pipeline_id.id(),
    texture_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    texture_slice_l~,
    texture_slice_t~,
    texture_slice_r~,
    texture_slice_b~,
    target_slice_l~,
    target_slice_t~,
    target_slice_r~,
    target_slice_b~,
    repeat_side_x~,
    repeat_side_y~,
    repeat_center_x~,
    repeat_center_y~,
    atlas_l~,
    atlas_t~,
    atlas_r~,
    atlas_b~,
  )
}
