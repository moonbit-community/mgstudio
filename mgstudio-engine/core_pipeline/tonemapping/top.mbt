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
// Bevy source: `bevy/crates/bevy_core_pipeline/src/tonemapping/mod.rs`.
// Tonemapping plugin owner surface.

///|
const TONEMAPPING_PLUGIN_NAME : String = "mgstudio.core_pipeline.tonemapping.TonemappingPlugin"

///|
pub struct TonemappingPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn TonemappingPlugin::TonemappingPlugin() -> TonemappingPlugin {
  TonemappingPlugin::{ }
}

///|
pub type Tonemapping = @post_process.Tonemapping

///|
pub type DebandDither = @post_process.DebandDither

///|
pub let ecs_key_tonemapping : @ecs.ComponentKey[Tonemapping] = @post_process.ecs_key_tonemapping

///|
pub let ecs_key_deband_dither : @ecs.ComponentKey[DebandDither] = @post_process.ecs_key_deband_dither

///|
const TONEMAPPING_LUT_BLENDER_FILMIC_PATH : String = "textures/tonemapping/Blender_-11_12.ktx2"

///|
const TONEMAPPING_LUT_AGX_PATH : String = "textures/tonemapping/AgX-default_contrast.ktx2"

///|
const TONEMAPPING_LUT_TONY_MC_MAPFACE_PATH : String = "textures/tonemapping/tony_mc_mapface.ktx2"

///|
const TONEMAPPING_SHADER_PATH : String = "core_pipeline/tonemapping/tonemapping.wgsl"

///|
pub struct TonemappingLuts {
  blender_filmic : @asset.Handle[@asset.Image]
  agx : @asset.Handle[@asset.Image]
  tony_mc_mapface : @asset.Handle[@asset.Image]
}

///|
pub fn TonemappingLuts::from_asset_server(
  asset_server : @asset.AssetServer,
) -> TonemappingLuts {
  {
    blender_filmic: asset_server.load(TONEMAPPING_LUT_BLENDER_FILMIC_PATH),
    agx: asset_server.load(TONEMAPPING_LUT_AGX_PATH),
    tony_mc_mapface: asset_server.load(TONEMAPPING_LUT_TONY_MC_MAPFACE_PATH),
  }
}

///|
fn TonemappingLuts::from_world(world : @ecs.World) -> TonemappingLuts {
  let asset_server = match
    world.get_resource(@asset.asset_server_resource_key) {
    Some(server) => server
    None => @asset.AssetServer::new()
  }
  @asset.asset_with_world(world, fn() {
    TonemappingLuts::from_asset_server(asset_server)
  })
}

///|
fn TonemappingLuts::has_valid_handles(self : TonemappingLuts) -> Bool {
  self.blender_filmic.id() > 0 &&
  self.agx.id() > 0 &&
  self.tony_mc_mapface.id() > 0
}

///|
pub let ecs_key_tonemapping_luts : @ecs.ResourceKey[TonemappingLuts] = @ecs.register_resource(
  debug_name="mgstudio_core_pipeline::TonemappingLuts",
)

///|
pub impl @app.Resource for TonemappingLuts with fn resource() {
  ecs_key_tonemapping_luts
}

///|
pub struct TonemappingPipeline {
  texture_bind_group : @render_resource.BindGroupLayoutDescriptor
  mut sampler : @wgpu.Sampler?
  fullscreen_shader : @fullscreen_vertex_shader.FullscreenShader
  fragment_shader : String
  pipeline_keys : Array[TonemappingPipelineKey]
  pipeline_ids : Array[@render_resource.CachedRenderPipelineId]
}

///|
pub fn TonemappingPipeline::TonemappingPipeline() -> TonemappingPipeline {
  {
    texture_bind_group: tonemapping_bind_group_layout_descriptor(),
    sampler: None,
    fullscreen_shader: FullscreenShader(),
    fragment_shader: TONEMAPPING_SHADER_PATH,
    pipeline_keys: [],
    pipeline_ids: [],
  }
}

///|
fn TonemappingPipeline::release(self : TonemappingPipeline) -> Unit {
  if self.sampler is Some(sampler) {
    sampler.release()
    self.sampler = None
  }
  self.pipeline_keys.clear()
  self.pipeline_ids.clear()
}

///|
pub let ecs_key_tonemapping_pipeline : @ecs.ResourceKey[TonemappingPipeline] = @ecs.register_resource(
  debug_name="mgstudio_core_pipeline::TonemappingPipeline",
  finalizer=fn(pipeline : TonemappingPipeline) { pipeline.release() },
)

///|
pub impl @app.Resource for TonemappingPipeline with fn resource() {
  ecs_key_tonemapping_pipeline
}

///|
pub fn tonemapping_luts_from_world_or_init(
  world : @ecs.World,
) -> TonemappingLuts {
  match world.get_resource(ecs_key_tonemapping_luts) {
    Some(luts) if luts.has_valid_handles() => luts
    Some(_) | None => {
      let luts = TonemappingLuts::from_world(world)
      world.insert_resource(ecs_key_tonemapping_luts, luts)
      luts
    }
  }
}

///|
pub fn tonemapping_is_enabled(tonemapping : Tonemapping) -> Bool {
  tonemapping != None
}

///|
pub struct TonemappingPipelineKeyFlags {
  hue_rotate : Bool
  white_balance : Bool
  sectional_color_grading : Bool
} derive(Eq, Debug)

///|
pub fn TonemappingPipelineKeyFlags::TonemappingPipelineKeyFlags() -> TonemappingPipelineKeyFlags {
  { hue_rotate: false, white_balance: false, sectional_color_grading: false, }
}

///|
pub fn TonemappingPipelineKeyFlags::new(
  hue_rotate? : Bool = false,
  white_balance? : Bool = false,
  sectional_color_grading? : Bool = false,
) -> TonemappingPipelineKeyFlags {
  { hue_rotate, white_balance, sectional_color_grading, }
}

///|
pub struct TonemappingPipelineKey {
  target_format : UInt
  deband_dither : DebandDither
  tonemapping : Tonemapping
  flags : TonemappingPipelineKeyFlags
} derive(Eq, Debug)

///|
pub fn TonemappingPipelineKey::new(
  target_format? : UInt = @wgpu.TEXTURE_FORMAT_BGRA8_UNORM,
  deband_dither? : DebandDither = DebandDither::default(),
  tonemapping? : Tonemapping = Tonemapping::default(),
  flags? : TonemappingPipelineKeyFlags = TonemappingPipelineKeyFlags(),
) -> TonemappingPipelineKey {
  { target_format, deband_dither, tonemapping, flags, }
}

///|
pub fn TonemappingPipelineKey::TonemappingPipelineKey() -> TonemappingPipelineKey {
  TonemappingPipelineKey::new()
}

///|
pub struct ViewTonemappingPipeline {
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
pub fn ViewTonemappingPipeline::new(
  pipeline_id : @render_resource.CachedRenderPipelineId,
) -> ViewTonemappingPipeline {
  { pipeline_id, }
}

///|
pub fn ViewTonemappingPipeline::pipeline_id(
  self : ViewTonemappingPipeline,
) -> @render_resource.CachedRenderPipelineId {
  self.pipeline_id
}

///|
pub let ecs_key_view_tonemapping_pipeline : @ecs.ComponentKey[
  ViewTonemappingPipeline,
] = @ecs.register_component(
  debug_name="mgstudio_core_pipeline::ViewTonemappingPipeline",
)

///|
pub impl @ecs.Component for ViewTonemappingPipeline with fn component() {
  ecs_key_view_tonemapping_pipeline
}

///|
pub fn tonemapping_pipeline_key_shader_defs(
  key : TonemappingPipelineKey,
) -> Array[String] {
  let shader_defs : Array[String] = []
  shader_defs.push("TONEMAPPING_LUT_TEXTURE_BINDING_INDEX=3")
  shader_defs.push("TONEMAPPING_LUT_SAMPLER_BINDING_INDEX=4")

  if key.deband_dither == Enabled {
    shader_defs.push("DEBAND_DITHER")
  }
  if key.flags.hue_rotate {
    shader_defs.push("HUE_ROTATE")
  }
  if key.flags.white_balance {
    shader_defs.push("WHITE_BALANCE")
  }
  if key.flags.sectional_color_grading {
    shader_defs.push("SECTIONAL_COLOR_GRADING")
  }

  match key.tonemapping {
    None => shader_defs.push("TONEMAP_METHOD_NONE")
    Reinhard => shader_defs.push("TONEMAP_METHOD_REINHARD")
    ReinhardLuminance => shader_defs.push("TONEMAP_METHOD_REINHARD_LUMINANCE")
    AcesFitted => shader_defs.push("TONEMAP_METHOD_ACES_FITTED")
    AgX => shader_defs.push("TONEMAP_METHOD_AGX")
    SomewhatBoringDisplayTransform =>
      shader_defs.push("TONEMAP_METHOD_SOMEWHAT_BORING_DISPLAY_TRANSFORM")
    TonyMcMapface => shader_defs.push("TONEMAP_METHOD_TONY_MC_MAPFACE")
    BlenderFilmic => shader_defs.push("TONEMAP_METHOD_BLENDER_FILMIC")
    PbrNeutral => shader_defs.push("TONEMAP_METHOD_PBR_NEUTRAL")
  }
  shader_defs
}

///|
fn tonemapping_section_is_default(
  section : @post_process.ColorGradingSection,
) -> Bool {
  section.saturation == 1.0F &&
  section.contrast == 1.0F &&
  section.gamma == 1.0F &&
  section.gain == 1.0F &&
  section.lift == 0.0F
}

///|
pub fn tonemapping_pipeline_key_flags(
  color_grading : @post_process.ColorGrading?,
) -> TonemappingPipelineKeyFlags {
  guard color_grading is Some(grading) else {
    return TonemappingPipelineKeyFlags()
  }
  {
    hue_rotate: grading.global.hue != 0.0F,
    white_balance: grading.global.temperature != 0.0F ||
    grading.global.tint != 0.0F,
    sectional_color_grading: !tonemapping_section_is_default(grading.shadows) ||
    !tonemapping_section_is_default(grading.midtones) ||
    !tonemapping_section_is_default(grading.highlights),
  }
}

///|
fn tonemapping_bind_group_layout_descriptor() -> @render_resource.BindGroupLayoutDescriptor {
  let fragment = @wgpu.SHADER_STAGE_FRAGMENT.to_uint()
  @render_resource.BindGroupLayoutDescriptor::new(
    "tonemapping_hdr_texture_bind_group_layout",
    [
      @render_resource.BindGroupLayoutEntry::new(
        0,
        fragment,
        BufferBinding(
          Uniform,
          true,
          @render_view.VIEW_UNIFORM_SIZE_BYTES.to_uint64(),
        ),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        1,
        fragment,
        TextureBinding(Float(false), D2, false),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        2,
        fragment,
        SamplerBinding(NonFiltering),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        3,
        fragment,
        TextureBinding(Float(true), D3, false),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        4,
        fragment,
        SamplerBinding(Filtering),
      ),
    ],
  )
}

///|
fn tonemapping_pipeline_shader_defs(
  key : TonemappingPipelineKey,
) -> Array[@render_resource.ShaderDefVal] {
  let shader_defs : Array[@render_resource.ShaderDefVal] = [
    UInt("TONEMAPPING_LUT_TEXTURE_BINDING_INDEX", 3U),
    UInt("TONEMAPPING_LUT_SAMPLER_BINDING_INDEX", 4U),
  ]
  if key.deband_dither == Enabled {
    shader_defs.push(Flag("DEBAND_DITHER"))
  }
  if key.flags.hue_rotate {
    shader_defs.push(Flag("HUE_ROTATE"))
  }
  if key.flags.white_balance {
    shader_defs.push(Flag("WHITE_BALANCE"))
  }
  if key.flags.sectional_color_grading {
    shader_defs.push(Flag("SECTIONAL_COLOR_GRADING"))
  }
  match key.tonemapping {
    None => shader_defs.push(Flag("TONEMAP_METHOD_NONE"))
    Reinhard => shader_defs.push(Flag("TONEMAP_METHOD_REINHARD"))
    ReinhardLuminance =>
      shader_defs.push(Flag("TONEMAP_METHOD_REINHARD_LUMINANCE"))
    AcesFitted => shader_defs.push(Flag("TONEMAP_METHOD_ACES_FITTED"))
    AgX => shader_defs.push(Flag("TONEMAP_METHOD_AGX"))
    SomewhatBoringDisplayTransform =>
      shader_defs.push(Flag("TONEMAP_METHOD_SOMEWHAT_BORING_DISPLAY_TRANSFORM"))
    TonyMcMapface => shader_defs.push(Flag("TONEMAP_METHOD_TONY_MC_MAPFACE"))
    BlenderFilmic => shader_defs.push(Flag("TONEMAP_METHOD_BLENDER_FILMIC"))
    PbrNeutral => shader_defs.push(Flag("TONEMAP_METHOD_PBR_NEUTRAL"))
  }
  shader_defs
}

///|
fn TonemappingPipeline::specialize(
  self : TonemappingPipeline,
  key : TonemappingPipelineKey,
) -> @render_resource.RenderPipelineDescriptor {
  let shader_defs = tonemapping_pipeline_shader_defs(key)
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some("tonemapping pipeline"))
  .with_layout([self.texture_bind_group])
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
  .with_multisample(@render_resource.MultisampleState::new(1U))
  .with_fragment(
    Some(
      @render_resource.FragmentState::new(
        Some(self.fragment_shader),
        shader_defs,
        Some("fragment"),
        [
          Some(
            @render_resource.ColorTargetState::new(
              key.target_format,
              @wgpu.COLOR_WRITE_MASK_ALL,
            ),
          ),
        ],
      ),
    ),
  )
}

///|
fn TonemappingPipeline::pipeline_id(
  self : TonemappingPipeline,
  pipeline_cache : @render_resource.PipelineCache,
  key : TonemappingPipelineKey,
) -> @render_resource.CachedRenderPipelineId {
  for index, cached_key in self.pipeline_keys {
    if cached_key == key {
      return self.pipeline_ids[index]
    }
  }
  let pipeline_id = pipeline_cache.queue_render_pipeline(self.specialize(key))
  self.pipeline_keys.push(key)
  self.pipeline_ids.push(pipeline_id)
  pipeline_id
}

///|
fn tonemapping_gpu_lut_for_handle(
  images : @render.RenderAssets[@render_texture.GpuImage],
  handle : @asset.Handle[@asset.Image],
) -> (@wgpu.TextureView, @wgpu.Sampler)? {
  guard images.get(handle.id()) is Some(image) else { return None }
  guard image.view_dimension_raw() == @wgpu.TEXTURE_VIEW_DIMENSION_3D else {
    return None
  }
  guard image.view() is Some(view) else { return None }
  guard image.sampler() is Some(sampler) else { return None }
  Some((view, sampler))
}

///|
fn tonemapping_gpu_lut(
  world : @ecs.World,
  tonemapping : Tonemapping,
) -> (@wgpu.TextureView, @wgpu.Sampler)? {
  let source_world = @render.render_source_world(world)
  let luts = tonemapping_luts_from_world_or_init(source_world)
  let images_key : @ecs.ResourceKey[
    @render.RenderAssets[@render_texture.GpuImage],
  ] = @render.RenderAssets::resource()
  guard world.get_resource(images_key) is Some(images) else { return None }
  let primary = match tonemapping {
    TonyMcMapface => luts.tony_mc_mapface
    BlenderFilmic => luts.blender_filmic
    _ => luts.agx
  }
  match tonemapping_gpu_lut_for_handle(images, primary) {
    Some(binding) => Some(binding)
    None =>
      match tonemapping_gpu_lut_for_handle(images, luts.agx) {
        Some(binding) => Some(binding)
        None =>
          match tonemapping_gpu_lut_for_handle(images, luts.tony_mc_mapface) {
            Some(binding) => Some(binding)
            None => tonemapping_gpu_lut_for_handle(images, luts.blender_filmic)
          }
      }
  }
}

///|
pub fn prepare_view_tonemapping_pipeline(
  world : @ecs.World,
  view_entity : @core.Entity,
  tonemapping : Tonemapping,
  deband_dither : DebandDither,
  color_grading : @post_process.ColorGrading?,
) -> Unit {
  guard (try! world.get_by_key(view_entity, @render_view.ecs_key_extracted_view))
    is Some(extracted_view) else {
    return
  }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return
  }
  guard world.get_resource(ecs_key_tonemapping_pipeline)
    is Some(tonemapping_pipeline) else {
    return
  }
  let key = TonemappingPipelineKey::new(
    target_format=extracted_view.target_format_raw(),
    deband_dither~,
    tonemapping~,
    flags=tonemapping_pipeline_key_flags(color_grading),
  )
  let pipeline_id = tonemapping_pipeline.pipeline_id(pipeline_cache, key)
  try! world.set_by_key(
    view_entity,
    ecs_key_view_tonemapping_pipeline,
    ViewTonemappingPipeline::new(pipeline_id),
  )
}

///|
pub fn draw_tonemapping(
  world : @ecs.World,
  view_entity : @core.Entity,
  scene_texture_id : Int,
  tonemapping : Tonemapping,
) -> Bool {
  guard scene_texture_id >= 0 else { return false }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return false
  }
  guard world.get_resource(ecs_key_tonemapping_pipeline)
    is Some(tonemapping_pipeline) else {
    return false
  }
  guard (try! world.get_by_key(view_entity, ecs_key_view_tonemapping_pipeline))
    is Some(view_pipeline) else {
    return false
  }
  guard pipeline_cache.get_render_pipeline(view_pipeline.pipeline_id())
    is Some(pipeline) else {
    return false
  }
  if tonemapping_pipeline.sampler is None {
    guard world.get_resource(@render.render_device_resource_key)
      is Some(render_device) else {
      return false
    }
    tonemapping_pipeline.sampler = Some(
      render_device.wgpu_device().create_sampler_nearest_clamp(),
    )
  }
  guard tonemapping_pipeline.sampler is Some(hdr_sampler) else { return false }
  guard world.get_resource(@render_view.ViewUniforms::resource())
    is Some(view_uniforms) else {
    return false
  }
  guard view_uniforms.binding() is Some(view_uniform_buffer) else {
    return false
  }
  guard (try! world.get_by_key(
      view_entity, @render_view.ecs_key_view_uniform_offset,
    ))
    is Some(view_uniform_offset) else {
    return false
  }
  guard tonemapping_gpu_lut(world, tonemapping) is Some((lut_view, lut_sampler)) else {
    return false
  }
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return false
  }
  @render.execute_tonemapping_pass(
    tracked_pass,
    scene_texture_id,
    pipeline,
    hdr_sampler,
    view_uniform_buffer,
    view_uniform_offset.offset(),
    lut_view,
    lut_sampler,
  ) catch {
    _ => false
  }
}

///|
pub fn tonemapping_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  app.add_plugins(TonemappingPlugin::TonemappingPlugin())
}

///|
pub impl @app.Plugin for TonemappingPlugin with fn name(_self) {
  TONEMAPPING_PLUGIN_NAME
}

///|
pub impl @app.Plugin for TonemappingPlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  tonemapping_plugin_install_with(app, self)
}

///|
pub fn tonemapping_plugin_with(
  app : @app.App[@ecs.World],
  plugin : TonemappingPlugin,
) -> @app.App[@ecs.World] {
  app.add_plugins(plugin)
}

///|
fn tonemapping_plugin_install_with(
  app : @app.App[@ecs.World],
  plugin : TonemappingPlugin,
) -> @app.App[@ecs.World] {
  ignore(plugin)
  let world = app.world()
  match world.get_resource(ecs_key_tonemapping_luts) {
    Some(luts) if luts.has_valid_handles() => ()
    Some(_) | None =>
      world.insert_resource(
        ecs_key_tonemapping_luts,
        TonemappingLuts::from_world(world),
      )
  }
  let next = app.init_resource(fn() {
    TonemappingPipelineKey::TonemappingPipelineKey()
  })
  @render.try_with_render_app(next, fn(sub_app) {
    if sub_app.world().get_resource(ecs_key_tonemapping_pipeline) is None {
      sub_app
      .world()
      .insert_resource(ecs_key_tonemapping_pipeline, TonemappingPipeline())
    }
    sub_app
  })
}

///|
pub let ecs_key_tonemapping_pipeline_key : @ecs.ResourceKey[
  TonemappingPipelineKey,
] = @ecs.register_resource(debug_name="core_pipeline.tonemapping.pipeline_key")

///|
pub impl @app.Resource for TonemappingPipelineKey with fn resource() {
  ecs_key_tonemapping_pipeline_key
}

///|
pub extend TonemappingLuts with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend TonemappingPipeline with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend TonemappingPipelineKey with @Milky2018/mgstudio/app.Resource::{
  resource,
}

///|
pub extend TonemappingPipelineKey with Debug::{to_repr}

///|
pub extend TonemappingPipelineKey with Eq::{not_equal, equal}

///|
pub extend TonemappingPipelineKeyFlags with Debug::{to_repr}

///|
pub extend TonemappingPipelineKeyFlags with Eq::{not_equal, equal}

///|
pub extend TonemappingPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend ViewTonemappingPipeline with @Milky2018/mgstudio/ecs.Component::{
  component,
}
