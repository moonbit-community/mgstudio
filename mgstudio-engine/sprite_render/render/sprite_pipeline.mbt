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
// Bevy source: `bevy/crates/bevy_sprite_render/src/render/mod.rs`.
priv struct SpriteSpecializedPipelineEntry {
  key : String
  id : @render_resource.CachedRenderPipelineId
}

///|
priv struct SpritePipeline {
  specialized_pipelines : Array[SpriteSpecializedPipelineEntry]
}

///|
let sprite_pipeline_resource_key : @ecs.ResourceKey[SpritePipeline] = @ecs.register_resource(
  debug_name="mgstudio_sprite_render::SpritePipeline",
)

///|
fn sprite_pipeline_owner(world : @ecs.World) -> SpritePipeline {
  match world.get_resource(sprite_pipeline_resource_key) {
    Some(owner) => owner
    None => {
      let owner = SpritePipeline::{ specialized_pipelines: [], }
      world.insert_resource(sprite_pipeline_resource_key, owner)
      owner
    }
  }
}

///|
fn sprite_instance_vertex_layout() -> @mesh.VertexBufferLayout {
  @mesh.VertexBufferLayout::new(array_stride=80, step_mode=Instance, attributes=[
    @mesh.VertexAttribute::new(offset=0, format=Float32x4, shader_location=0),
    @mesh.VertexAttribute::new(offset=16, format=Float32x4, shader_location=1),
    @mesh.VertexAttribute::new(offset=32, format=Float32x4, shader_location=2),
    @mesh.VertexAttribute::new(offset=48, format=Float32x4, shader_location=3),
    @mesh.VertexAttribute::new(offset=64, format=Float32x4, shader_location=4),
  ])
}

///|
fn sprite_pipeline_id_for_current_pass(
  world : @ecs.World,
) -> @render_resource.CachedRenderPipelineId? {
  guard world.get_resource(@renderer.pipeline_cache_resource_key) is Some(cache) else {
    return None
  }
  guard @renderer.sprite_pipeline_bind_group_layouts(world)
    is Some(native_layout) else {
    return None
  }
  guard @renderer.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return None
  }
  guard tracked_pass.color_format_raw() is Some(target_format) else {
    return None
  }
  let sample_count = tracked_pass.msaa_sample_count()
  let with_depth = tracked_pass.has_depth()
  let key = "\{target_format.to_string()}:\{sample_count.to_string()}:\{with_depth.to_string()}"
  let owner = sprite_pipeline_owner(world)
  for entry in owner.specialized_pipelines {
    if entry.key == key {
      return Some(entry.id)
    }
  }
  let shader_path = "sprite_render/render/sprite.wgsl"
  let base = @renderer.RenderPipelineDescriptor::RenderPipelineDescriptor()
    .with_label(Some("mgstudio_sprite_pipeline"))
    .with_native_layout(native_layout)
    .with_vertex(
      @renderer.VertexState::new(Some(shader_path), [], Some("vertex"), [
        sprite_instance_vertex_layout(),
      ]),
    )
    .with_fragment(
      Some(
        @renderer.FragmentState::new(Some(shader_path), [], Some("fragment"), [
          Some(
            @render_resource.ColorTargetState::new(
              target_format,
              @wgpu.COLOR_WRITE_MASK_ALL,
              blend=Some(@render_resource.BlendState::alpha_blending()),
            ),
          ),
        ]),
      ),
    )
    .with_primitive(
      @renderer.PrimitiveState::PrimitiveState()
      .with_topology(@wgpu.PRIMITIVE_TOPOLOGY_TRIANGLE_LIST)
      .with_cull_mode(Some(@wgpu.CULL_MODE_NONE)),
    )
    .with_multisample(@render_resource.MultisampleState::new(sample_count))
  let descriptor = if with_depth {
    base.with_depth_stencil(
      Some(
        @render_resource.DepthStencilState::new(
          @wgpu.TEXTURE_FORMAT_DEPTH32_FLOAT,
          false,
          @wgpu.COMPARE_FUNCTION_GREATER_EQUAL,
        ),
      ),
    )
  } else {
    base
  }
  let id = cache.queue_render_pipeline(descriptor)
  owner.specialized_pipelines.push({ key, id, })
  Some(id)
}

///|
pub fn draw_sprite_uv(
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
) -> Unit {
  guard sprite_pipeline_id_for_current_pass(world) is Some(pipeline_id) else {
    return
  }
  @renderer.draw_sprite_uv(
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
  )
}

///|
pub fn draw_sprite_uv_slices(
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
  guard sprite_pipeline_id_for_current_pass(world) is Some(pipeline_id) else {
    return
  }
  @renderer.draw_sprite_uv_slices(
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
