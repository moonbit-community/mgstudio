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
// Bevy source: `bevy/crates/bevy_core_pipeline/src/blit/mod.rs`.

///|
const BLIT_PLUGIN_NAME : String = "mgstudio.core_pipeline.blit.BlitPlugin"

///|
const BLIT_SHADER_PATH : String = "core_pipeline/blit/blit.wgsl"

///|
pub const BLIT_PASS_LABEL : String = "blit"

///|
pub struct BlitPipeline {
  layout : @render_resource.BindGroupLayoutDescriptor
  mut sampler : @wgpu.Sampler?
  fullscreen_shader : @fullscreen_vertex_shader.FullscreenShader
  fragment_shader : String
  pipeline_keys : Array[String]
  pipeline_ids : Array[@render_resource.CachedRenderPipelineId]
}

///|
pub fn BlitPipeline::BlitPipeline() -> BlitPipeline {
  {
    layout: blit_bind_group_layout_descriptor(),
    sampler: None,
    fullscreen_shader: FullscreenShader(),
    fragment_shader: BLIT_SHADER_PATH,
    pipeline_keys: [],
    pipeline_ids: [],
  }
}

///|
fn BlitPipeline::release(self : BlitPipeline) -> Unit {
  if self.sampler is Some(sampler) {
    sampler.release()
    self.sampler = None
  }
  self.pipeline_keys.clear()
  self.pipeline_ids.clear()
}

///|
pub let ecs_key_blit_pipeline : @ecs.ResourceKey[BlitPipeline] = @ecs.register_resource(
  debug_name="mgstudio_core_pipeline::blit::BlitPipeline",
  finalizer=fn(pipeline : BlitPipeline) { pipeline.release() },
)

///|
pub impl @app.Resource for BlitPipeline with fn resource() {
  ecs_key_blit_pipeline
}

///|
pub struct BlitPipelineKey {
  target_format : UInt
  blend_state : @render_resource.BlendState?
  samples : UInt
  source_space : @camera_compositing_space.CompositingSpace?
}

///|
pub fn BlitPipelineKey::new(
  target_format? : UInt = @wgpu.TEXTURE_FORMAT_BGRA8_UNORM,
  blend_state? : @render_resource.BlendState? = None,
  samples? : UInt = 1U,
  source_space? : @camera_compositing_space.CompositingSpace? = None,
) -> BlitPipelineKey {
  {
    target_format,
    blend_state,
    samples: if samples == 0U {
      1U
    } else {
      samples
    },
    source_space,
  }
}

///|
pub struct BlitPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn BlitPlugin::BlitPlugin() -> BlitPlugin {
  BlitPlugin::{ }
}

///|
pub fn blit_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  app.add_plugins(BlitPlugin::BlitPlugin())
}

///|
pub impl @app.Plugin for BlitPlugin with fn name(_self) {
  BLIT_PLUGIN_NAME
}

///|
pub impl @app.Plugin for BlitPlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  blit_plugin_install_with(app, self)
}

///|
pub fn blit_plugin_with(
  app : @app.App[@ecs.World],
  plugin : BlitPlugin,
) -> @app.App[@ecs.World] {
  app.add_plugins(plugin)
}

///|
fn blit_plugin_install_with(
  app : @app.App[@ecs.World],
  _plugin : BlitPlugin,
) -> @app.App[@ecs.World] {
  @render.try_with_render_app(app, fn(sub_app) {
    if sub_app.world().get_resource(ecs_key_blit_pipeline) is None {
      sub_app.world().insert_resource(ecs_key_blit_pipeline, BlitPipeline())
    }
    sub_app
  })
}

///|
fn blit_bind_group_layout_descriptor() -> @render_resource.BindGroupLayoutDescriptor {
  let fragment = @wgpu.SHADER_STAGE_FRAGMENT.to_uint()
  @render_resource.BindGroupLayoutDescriptor::new("blit_bind_group_layout", [
    @render_resource.BindGroupLayoutEntry::new(
      0,
      fragment,
      TextureBinding(Float(false), D2, false),
    ),
    @render_resource.BindGroupLayoutEntry::new(
      1,
      fragment,
      SamplerBinding(NonFiltering),
    ),
  ])
}

///|
fn blend_component_signature(
  component : @render_resource.BlendComponent,
) -> String {
  "\{component.src_factor()}:\{component.dst_factor()}:\{component.operation()}"
}

///|
fn blend_state_signature(blend : @render_resource.BlendState?) -> String {
  match blend {
    None => "none"
    Some(value) =>
      "\{blend_component_signature(value.color())}/\{blend_component_signature(value.alpha())}"
  }
}

///|
fn source_space_signature(
  source_space : @camera_compositing_space.CompositingSpace?,
) -> String {
  match source_space {
    Some(Srgb) => "srgb"
    Some(Linear) => "linear"
    Some(Oklab) => "oklab"
    None => "none"
  }
}

///|
fn BlitPipelineKey::signature(self : BlitPipelineKey) -> String {
  "\{self.target_format}|\{blend_state_signature(self.blend_state)}|\{self.samples}|\{source_space_signature(self.source_space)}"
}

///|
fn BlitPipeline::specialize(
  self : BlitPipeline,
  key : BlitPipelineKey,
) -> @render_resource.RenderPipelineDescriptor {
  let shader_defs : Array[@render_resource.ShaderDefVal] = match
    key.source_space {
    Some(Srgb) => [Flag("SRGB_TO_LINEAR")]
    Some(Oklab) => [Flag("OKLAB_TO_LINEAR")]
    _ => []
  }
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some("blit pipeline"))
  .with_layout([self.layout])
  .with_vertex(
    @render_resource.VertexState::new(
      Some(self.fullscreen_shader.path()),
      [],
      Some(self.fullscreen_shader.entry_point()),
      [],
    ),
  )
  .with_primitive(
    @render_resource.PrimitiveState::PrimitiveState().with_cull_mode(None),
  )
  .with_multisample(@render_resource.MultisampleState::new(key.samples))
  .with_fragment(
    Some(
      @render_resource.FragmentState::new(
        Some(self.fragment_shader),
        shader_defs,
        Some("fs_main"),
        [
          Some(
            @render_resource.ColorTargetState::new(
              key.target_format,
              @wgpu.COLOR_WRITE_MASK_ALL,
              blend=key.blend_state,
            ),
          ),
        ],
      ),
    ),
  )
}

///|
fn BlitPipeline::pipeline_id(
  self : BlitPipeline,
  pipeline_cache : @render_resource.PipelineCache,
  key : BlitPipelineKey,
) -> @render_resource.CachedRenderPipelineId {
  let key_signature = key.signature()
  for index, cached_key in self.pipeline_keys {
    if cached_key == key_signature {
      return self.pipeline_ids[index]
    }
  }
  let pipeline_id = pipeline_cache.queue_render_pipeline(self.specialize(key))
  self.pipeline_keys.push(key_signature)
  self.pipeline_ids.push(pipeline_id)
  pipeline_id
}

///|
pub fn blit_draw(
  world : @ecs.World,
  scene_texture_id : Int,
  source_space? : @camera_compositing_space.CompositingSpace? = None,
) -> Bool {
  guard scene_texture_id >= 0 else { return false }
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return false
  }
  guard tracked_pass.color_format_raw() is Some(target_format) else {
    return false
  }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return false
  }
  guard world.get_resource(ecs_key_blit_pipeline) is Some(blit_pipeline) else {
    return false
  }
  let pipeline_id = blit_pipeline.pipeline_id(
    pipeline_cache,
    BlitPipelineKey::new(target_format~, source_space~),
  )
  guard pipeline_cache.get_render_pipeline(pipeline_id) is Some(pipeline) else {
    return false
  }
  if blit_pipeline.sampler is None {
    guard world.get_resource(@render.render_device_resource_key)
      is Some(render_device) else {
      return false
    }
    blit_pipeline.sampler = Some(
      render_device.wgpu_device().create_sampler_nearest_clamp(),
    )
  }
  guard blit_pipeline.sampler is Some(sampler) else { return false }
  @render.execute_blit_pass(tracked_pass, scene_texture_id, pipeline, sampler) catch {
    _ => false
  }
}

///|
pub extend BlitPipeline with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend BlitPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
