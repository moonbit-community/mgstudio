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

// Bevy source: `bevy/crates/bevy_pbr/src/render/fog.rs`.

///|
const FOG_PLUGIN_NAME : String = "mgstudio.pbr.render.fog.FogPlugin"

///|
pub const GPU_FOG_MODE_OFF : UInt = 0U

///|
pub const GPU_FOG_MODE_LINEAR : UInt = 1U

///|
pub const GPU_FOG_MODE_EXPONENTIAL : UInt = 2U

///|
pub const GPU_FOG_MODE_EXPONENTIAL_SQUARED : UInt = 3U

///|
pub const GPU_FOG_MODE_ATMOSPHERIC : UInt = 4U

///|
pub const RENDER3D_GPU_FOG_MODE_OFF : UInt = GPU_FOG_MODE_OFF

///|
pub const RENDER3D_GPU_FOG_MODE_LINEAR : UInt = GPU_FOG_MODE_LINEAR

///|
pub const RENDER3D_GPU_FOG_MODE_EXPONENTIAL : UInt = GPU_FOG_MODE_EXPONENTIAL

///|
pub const RENDER3D_GPU_FOG_MODE_EXPONENTIAL_SQUARED : UInt = GPU_FOG_MODE_EXPONENTIAL_SQUARED

///|
pub const RENDER3D_GPU_FOG_MODE_ATMOSPHERIC : UInt = GPU_FOG_MODE_ATMOSPHERIC

///|
pub struct GpuFog {
  base_color : @math.Vec4
  directional_light_color : @math.Vec4
  be : @math.Vec3
  directional_light_exponent : Float
  bi : @math.Vec3
  mode : UInt
} derive(ToJson, FromJson)

///|
pub fn GpuFog::GpuFog() -> GpuFog {
  {
    base_color: @math.Vec4::new(0.0F, 0.0F, 0.0F, 0.0F),
    directional_light_color: @math.Vec4::new(0.0F, 0.0F, 0.0F, 0.0F),
    be: @math.Vec3::new(0.0F, 0.0F, 0.0F),
    directional_light_exponent: 0.0F,
    bi: @math.Vec3::new(0.0F, 0.0F, 0.0F),
    mode: GPU_FOG_MODE_OFF,
  }
}

///|
pub fn GpuFog::off() -> GpuFog {
  GpuFog()
}

///|
pub fn GpuFog::mode(self : GpuFog) -> UInt {
  self.mode
}

///|
pub fn GpuFog::base_color(self : GpuFog) -> @math.Vec4 {
  self.base_color
}

///|
pub fn GpuFog::directional_light_color(self : GpuFog) -> @math.Vec4 {
  self.directional_light_color
}

///|
pub fn GpuFog::be(self : GpuFog) -> @math.Vec3 {
  self.be
}

///|
pub fn GpuFog::bi(self : GpuFog) -> @math.Vec3 {
  self.bi
}

///|
pub fn GpuFog::directional_light_exponent(self : GpuFog) -> Float {
  self.directional_light_exponent
}

///|
pub type GpuFog3d = GpuFog

///|
pub struct ViewFogUniformOffset {
  offset : UInt
} derive(ToJson, FromJson)

///|
pub let ecs_key_view_fog_uniform_offset : @ecs.ComponentKey[
  ViewFogUniformOffset,
] = @ecs.register_component(
  debug_name="mgstudio.pbr.render.view_fog_uniform_offset",
)

///|
pub fn ViewFogUniformOffset::new(offset : UInt) -> ViewFogUniformOffset {
  { offset, }
}

///|
pub fn ViewFogUniformOffset::offset(self : ViewFogUniformOffset) -> UInt {
  self.offset
}

///|
pub impl @ecs.Component for ViewFogUniformOffset with fn component() {
  ecs_key_view_fog_uniform_offset
}

///|
pub struct FogMeta {
  gpu_fogs : Array[GpuFog]
  mut alignment : Int
  mut gpu_buffer : @wgpu.Buffer?
  mut gpu_capacity : UInt64
}

///|
let fog_meta_resource_key : @ecs.ResourceKey[FogMeta] = @ecs.register_resource(
  debug_name="mgstudio.pbr.render.FogMeta",
  finalizer=fn(meta : FogMeta) { meta.release() },
)

///|
pub impl @app.Resource for FogMeta with fn resource() {
  fog_meta_resource_key
}

///|
pub struct FogPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn FogPlugin::FogPlugin() -> FogPlugin {
  FogPlugin::{ }
}

///|
pub impl @app.Plugin for FogPlugin with fn name(_self) {
  FOG_PLUGIN_NAME
}

///|
pub impl @app.Plugin for FogPlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  fog_plugin_install_with(app, self)
}

///|
pub fn fog_plugin_install(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  fog_plugin_install_with(app, FogPlugin())
}

///|
pub fn fog_plugin_install_with(
  app : @app.App[@ecs.World],
  _plugin : FogPlugin,
) -> @app.App[@ecs.World] {
  @render_gpu.with_render_app(app, fn(sub_app : @app.SubApp[@ecs.World]) {
    let world = sub_app.world()
    if world.get_resource(FogMeta::resource()) is None {
      world.insert_resource(FogMeta::resource(), FogMeta())
    }
    sub_app
  })
}

///|
pub fn FogMeta::FogMeta() -> FogMeta {
  { gpu_fogs: [], alignment: 256, gpu_buffer: None, gpu_capacity: 0UL, }
}

///|
fn FogMeta::release(self : FogMeta) -> Unit {
  if self.gpu_buffer is Some(buffer) {
    buffer.release()
    self.gpu_buffer = None
  }
  self.gpu_capacity = 0UL
}

///|
fn fog_meta_aligned_size(size : Int, alignment : Int) -> Int {
  if alignment <= 1 {
    return size
  }
  (size + alignment - 1) / alignment * alignment
}

///|
pub fn FogMeta::set_alignment(self : FogMeta, alignment : UInt) -> Unit {
  self.alignment = if alignment == 0U {
    1
  } else {
    alignment.reinterpret_as_int()
  }
}

///|
pub fn FogMeta::stride(self : FogMeta) -> Int {
  fog_meta_aligned_size(64, self.alignment)
}

///|
pub fn FogMeta::clear(self : FogMeta) -> Unit {
  self.gpu_fogs.clear()
}

///|
pub fn FogMeta::push(self : FogMeta, fog : GpuFog) -> UInt {
  let offset = (self.gpu_fogs.length() * self.stride()).reinterpret_as_uint()
  self.gpu_fogs.push(fog)
  offset
}

///|
pub fn FogMeta::len(self : FogMeta) -> Int {
  self.gpu_fogs.length()
}

///|
pub fn FogMeta::fog_at(self : FogMeta, offset : UInt) -> GpuFog? {
  let byte_offset = offset.reinterpret_as_int()
  let stride = self.stride()
  if byte_offset < 0 || byte_offset % stride != 0 {
    return None
  }
  let index = byte_offset / stride
  if index < 0 || index >= self.gpu_fogs.length() {
    None
  } else {
    Some(self.gpu_fogs[index])
  }
}

///|
fn fog_meta_push_u32_le(out : Array[Byte], value : UInt) -> Unit {
  out.push((value & 0xFFU).to_byte())
  out.push(((value >> 8) & 0xFFU).to_byte())
  out.push(((value >> 16) & 0xFFU).to_byte())
  out.push(((value >> 24) & 0xFFU).to_byte())
}

///|
fn fog_meta_push_f32_le(out : Array[Byte], value : Float) -> Unit {
  fog_meta_push_u32_le(out, value.reinterpret_as_uint())
}

///|
fn FogMeta::gpu_bytes(self : FogMeta) -> Bytes {
  let bytes : Array[Byte] = []
  let stride = self.stride()
  for fog in self.gpu_fogs {
    fog_meta_push_f32_le(bytes, fog.base_color.x)
    fog_meta_push_f32_le(bytes, fog.base_color.y)
    fog_meta_push_f32_le(bytes, fog.base_color.z)
    fog_meta_push_f32_le(bytes, fog.base_color.w)
    fog_meta_push_f32_le(bytes, fog.directional_light_color.x)
    fog_meta_push_f32_le(bytes, fog.directional_light_color.y)
    fog_meta_push_f32_le(bytes, fog.directional_light_color.z)
    fog_meta_push_f32_le(bytes, fog.directional_light_color.w)
    fog_meta_push_f32_le(bytes, fog.be.x)
    fog_meta_push_f32_le(bytes, fog.be.y)
    fog_meta_push_f32_le(bytes, fog.be.z)
    fog_meta_push_f32_le(bytes, fog.directional_light_exponent)
    fog_meta_push_f32_le(bytes, fog.bi.x)
    fog_meta_push_f32_le(bytes, fog.bi.y)
    fog_meta_push_f32_le(bytes, fog.bi.z)
    fog_meta_push_u32_le(bytes, fog.mode)
    for _ in 64..<stride {
      bytes.push(0)
    }
  }
  Bytes::from_array(bytes)
}

///|
pub fn FogMeta::write_buffer(
  self : FogMeta,
  device : @wgpu.Device,
  queue : @wgpu.Queue,
) -> Unit {
  let bytes = self.gpu_bytes()
  let required_size = if bytes.length() == 0 {
    64UL
  } else {
    bytes.length().to_uint64()
  }
  let buffer = match self.gpu_buffer {
    Some(existing) if self.gpu_capacity >= required_size => existing
    Some(existing) => {
      existing.release()
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("fog uniforms")
      self.gpu_capacity = required_size
      next
    }
    None => {
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("fog uniforms")
      self.gpu_capacity = required_size
      next
    }
  }
  if bytes.length() > 0 {
    queue.write_buffer(buffer, 0UL, bytes)
  }
  self.gpu_buffer = Some(buffer)
}

///|
pub fn fog_gpu_binding_for_view(
  world : @ecs.World,
  view_entity : @core.Entity,
) -> @render_gpu.GpuFogBinding? {
  guard (try! world.get_by_key(view_entity, ViewFogUniformOffset::component()))
    is Some(offset) else {
    return None
  }
  guard world.get_resource(FogMeta::resource()) is Some(meta) else {
    return None
  }
  guard meta.gpu_buffer is Some(buffer) else { return None }
  Some(@render_gpu.new_gpu_fog_binding(buffer, offset.offset()))
}

///|
fn render3d_color_to_vec4(color : @color.Color) -> @math.Vec4 {
  @math.Vec4::new(color.r, color.g, color.b, color.a)
}

///|
pub enum Render3dFogFalloff {
  Linear(Float, Float)
  Exponential(Float)
  ExponentialSquared(Float)
  Atmospheric(@math.Vec3, @math.Vec3)
} derive(ToJson, FromJson)

///|
pub fn Render3dFogFalloff::linear(
  start : Float,
  end_ : Float,
) -> Render3dFogFalloff {
  Linear(start, end_)
}

///|
pub fn Render3dFogFalloff::exponential(density : Float) -> Render3dFogFalloff {
  Exponential(density)
}

///|
pub fn Render3dFogFalloff::exponential_squared(
  density : Float,
) -> Render3dFogFalloff {
  ExponentialSquared(density)
}

///|
pub fn Render3dFogFalloff::atmospheric(
  extinction : @math.Vec3,
  inscattering : @math.Vec3,
) -> Render3dFogFalloff {
  Atmospheric(extinction, inscattering)
}

///|
pub struct Render3dViewFogData {
  color : @color.Color
  directional_light_color : @color.Color
  directional_light_exponent : Float
  falloff : Render3dFogFalloff
} derive(ToJson, FromJson)

///|
pub fn Render3dViewFogData::new(
  color : @color.Color,
  directional_light_color : @color.Color,
  directional_light_exponent : Float,
  falloff : Render3dFogFalloff,
) -> Render3dViewFogData {
  { color, directional_light_color, directional_light_exponent, falloff, }
}

///|
pub fn render3d_gpu_fog_from_view_fog(fog : Render3dViewFogData) -> GpuFog {
  let base_color = render3d_color_to_vec4(fog.color)
  let directional_light_color = render3d_color_to_vec4(
    fog.directional_light_color,
  )
  match fog.falloff {
    Linear(start, end_) =>
      {
        ..GpuFog(),
        mode: GPU_FOG_MODE_LINEAR,
        base_color,
        directional_light_color,
        directional_light_exponent: fog.directional_light_exponent,
        be: @math.Vec3::new(start, end_, 0.0F),
      }
    Exponential(density) =>
      {
        ..GpuFog(),
        mode: GPU_FOG_MODE_EXPONENTIAL,
        base_color,
        directional_light_color,
        directional_light_exponent: fog.directional_light_exponent,
        be: @math.Vec3::new(density, 0.0F, 0.0F),
      }
    ExponentialSquared(density) =>
      {
        ..GpuFog(),
        mode: GPU_FOG_MODE_EXPONENTIAL_SQUARED,
        base_color,
        directional_light_color,
        directional_light_exponent: fog.directional_light_exponent,
        be: @math.Vec3::new(density, 0.0F, 0.0F),
      }
    Atmospheric(extinction, inscattering) =>
      {
        mode: GPU_FOG_MODE_ATMOSPHERIC,
        base_color,
        directional_light_color,
        be: extinction,
        directional_light_exponent: fog.directional_light_exponent,
        bi: inscattering,
      }
  }
}

///|
pub fn render3d_prepare_fog_uniforms(
  view_fogs : Array[(@core.Entity, Render3dViewFogData?)],
  fog_meta : FogMeta,
) -> Array[(@core.Entity, ViewFogUniformOffset)] {
  prepare_fog(view_fogs, fog_meta)
}

///|
pub fn prepare_fog(
  view_fogs : Array[(@core.Entity, Render3dViewFogData?)],
  fog_meta : FogMeta,
) -> Array[(@core.Entity, ViewFogUniformOffset)] {
  fog_meta.clear()
  let offsets = []
  for item in view_fogs {
    let (entity, fog) = item
    let gpu_fog = match fog {
      Some(value) => render3d_gpu_fog_from_view_fog(value)
      None => GpuFog::off()
    }
    let offset = fog_meta.push(gpu_fog)
    offsets.push((entity, ViewFogUniformOffset::new(offset)))
  }
  offsets
}

///|
pub fn render3d_fog_meta_mut_or_init(
  world : @ecs.World,
) -> @ecs.ResourceMut[FogMeta] {
  if world.get_resource(FogMeta::resource()) is None {
    world.insert_resource(FogMeta::resource(), FogMeta())
  }
  match world.get_resource_mut(FogMeta::resource()) {
    Some(value) => value
    None => abort("missing FogMeta resource")
  }
}

///|
pub fn render3d_apply_view_fog_uniform_offsets(
  world : @ecs.World,
  offsets : Array[(@core.Entity, ViewFogUniformOffset)],
) -> Unit {
  for item in offsets {
    let (entity, offset) = item
    if !world.is_alive(entity) {
      continue
    }
    try
      world.set_by_key(entity, ecs_key_view_fog_uniform_offset, offset)
    catch {
      _ => ()
    } noraise {
      _ => ()
    }
  }
}

///|
const FOG_FALLOFF_E : Float = 2.718281828459045F

///|
fn render3d_fog_sanitize_distance(distance : Float) -> Float {
  if distance < 0.0F {
    0.0F
  } else {
    distance
  }
}

///|
fn render3d_fog_sanitize_density(density : Float) -> Float {
  if density < 0.0F {
    0.0F
  } else {
    density
  }
}

///|
pub fn render3d_fog_pow_e(value : Float) -> Float {
  @math.pow(FOG_FALLOFF_E, value)
}

///|
pub fn render3d_fog_channel_factor(density : Float, distance : Float) -> Float {
  let safe_density = render3d_fog_sanitize_density(density)
  let safe_distance = render3d_fog_sanitize_distance(distance)
  1.0F - render3d_fog_pow_e(-(safe_density * safe_distance))
}

///|
pub fn render3d_fog_linear_factor(
  start : Float,
  end_ : Float,
  distance : Float,
) -> Float {
  let safe_distance = render3d_fog_sanitize_distance(distance)
  let safe_start = if start < 0.0F { 0.0F } else { start }
  let safe_end = if end_ < safe_start { safe_start } else { end_ }
  if safe_end <= safe_start {
    if safe_distance >= safe_end {
      1.0F
    } else {
      0.0F
    }
  } else if safe_distance <= safe_start {
    0.0F
  } else if safe_distance >= safe_end {
    1.0F
  } else {
    (safe_distance - safe_start) / (safe_end - safe_start)
  }
}

///|
pub fn render3d_fog_exponential_factor(
  density : Float,
  distance : Float,
) -> Float {
  render3d_fog_channel_factor(density, distance)
}

///|
pub fn render3d_fog_exponential_squared_factor(
  density : Float,
  distance : Float,
) -> Float {
  let safe_density = render3d_fog_sanitize_density(density)
  let safe_distance = render3d_fog_sanitize_distance(distance)
  let d = safe_density * safe_distance
  1.0F - render3d_fog_pow_e(-(d * d))
}

///|
pub fn render3d_fog_atmospheric_presence(
  extinction : @math.Vec3,
  inscattering : @math.Vec3,
  distance : Float,
) -> Float {
  let extinction_max = maxf(maxf(extinction.x, extinction.y), extinction.z)
  let inscattering_max = maxf(
    maxf(inscattering.x, inscattering.y),
    inscattering.z,
  )
  let extinction_factor = render3d_fog_channel_factor(extinction_max, distance)
  let inscattering_factor = render3d_fog_channel_factor(
    inscattering_max, distance,
  )
  clamp01((extinction_factor + inscattering_factor) * 0.5F)
}

///|
pub fn render3d_fog_directional_mix(
  directional_light_alpha : Float,
  directional_light_exponent : Float,
  directional_dir : @math.Vec3,
  directional_illuminance : Float,
  fog_presence : Float,
  camera_position : @math.Vec3,
  mesh_position : @math.Vec3,
) -> Float {
  let safe_alpha = clamp01(directional_light_alpha)
  if safe_alpha <= 0.0F {
    return 0.0F
  }
  if directional_light_exponent <= 0.0F {
    return 0.0F
  }
  if directional_illuminance <= 0.0F {
    return 0.0F
  }

  let view_direction = mesh_position.sub(camera_position).normalize_or_zero()
  let light_direction = directional_dir.neg().normalize_or_zero()
  let alignment = clamp01(light_direction.dot(view_direction) * 0.5F + 0.5F)
  let phase = @math.pow(alignment, directional_light_exponent)
  let illuminance_mix = clamp01(directional_illuminance / 50_000.0F)
  clamp01(phase * safe_alpha * illuminance_mix * fog_presence)
}

///|
pub extend FogMeta with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend FogPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend GpuFog with @json.FromJson::{from_json}

///|
pub extend GpuFog with ToJson::{to_json}

///|
pub extend Render3dFogFalloff with @json.FromJson::{from_json}

///|
pub extend Render3dFogFalloff with ToJson::{to_json}

///|
pub extend Render3dViewFogData with @json.FromJson::{from_json}

///|
pub extend Render3dViewFogData with ToJson::{to_json}

///|
pub extend ViewFogUniformOffset with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend ViewFogUniformOffset with @json.FromJson::{from_json}

///|
pub extend ViewFogUniformOffset with ToJson::{to_json}
