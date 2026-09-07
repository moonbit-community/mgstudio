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
/// Bevy-light-aligned ownership boundary.
///
/// This package owns light-facing component/resource APIs and corresponding ECS
/// keys. `Milky2018/mgstudio/pbr` consumes these types/keys.

///|
fn light_min_entity(
  current : @core.Entity?,
  candidate : @core.Entity,
) -> @core.Entity? {
  match current {
    Some(entity) =>
      if candidate.to_bits() < entity.to_bits() {
        Some(candidate)
      } else {
        current
      }
    None => Some(candidate)
  }
}

///|
fn light_render_target_is_window(target : @camera_camera.RenderTarget) -> Bool {
  match target {
    Screen => true
    Window(_) => true
    Image(_) => false
  }
}

///|
fn light_has_point_or_spot_light(world : @ecs.World) -> Bool {
  let mut present = false
  world.for_each_component(ecs_key_point_light, fn(_entity, _light) {
    present = true
  })
  if present {
    return true
  }
  world.for_each_component(ecs_key_spot_light, fn(_entity, _light) {
    present = true
  })
  present
}

///|
// Bevy source: `bevy/crates/bevy_light/src/cluster/mod.rs::ClusterVisibilityClass`.
pub struct ClusterVisibilityClass {} derive(Eq, Debug)

///|
#warnings("-unnecessary_annotation")
pub fn ClusterVisibilityClass::ClusterVisibilityClass() -> ClusterVisibilityClass {
  ClusterVisibilityClass::{ }
}

///|
pub let ecs_key_cluster_visibility_class : @ecs.ComponentKey[
  ClusterVisibilityClass,
] = @ecs.register_component(debug_name="mgstudio.light.ClusterVisibilityClass")

///|
pub impl @ecs.Component for ClusterVisibilityClass with fn component() {
  ecs_key_cluster_visibility_class
}

///|
pub fn cluster_visibility_class_id() -> Int {
  ecs_key_cluster_visibility_class.id()
}

///|
// Bevy source: `bevy/crates/bevy_light/src/lib.rs::get_shadow_lod_origin`.
pub fn get_shadow_lod_origin(world : @ecs.World) -> @core.Entity? {
  let mut lod_origin : @core.Entity? = None
  world.for_each_component(@camera_visibility.ecs_key_shadow_lod_origin, fn(
    entity,
    _origin,
  ) {
    lod_origin = light_min_entity(lod_origin, entity)
  })
  if lod_origin is Some(_) {
    return lod_origin
  }

  world.for_each_component(@camera_camera.ecs_key_camera, fn(entity, _camera) {
    let target = match
      (try! world.get_by_key(entity, @camera_camera.ecs_key_render_target)) {
      Some(value) => value
      None => Screen
    }
    if light_render_target_is_window(target) {
      lod_origin = light_min_entity(lod_origin, entity)
    }
  })
  if lod_origin is Some(_) {
    return lod_origin
  }

  world.for_each_component(@camera_camera.ecs_key_camera, fn(entity, _camera) {
    lod_origin = light_min_entity(lod_origin, entity)
  })
  if lod_origin is Some(_) {
    if light_has_point_or_spot_light(world) {
      @log.warn_once(
        "mgstudio.light.get_shadow_lod_origin.no_window_camera", "Point lights and/or spot lights are present, but no entity has `ShadowLodOrigin`, and no camera that renders to the window has been found. Consider using the `ShadowLodOrigin` component to set a LOD origin.",
      )
    }
    return lod_origin
  }

  None
}

///|
/// Marker component aligned with Bevy's `NotShadowCaster`.
pub struct NotShadowCaster {} derive(ToJson, FromJson)

///|
#warnings("-unnecessary_annotation")
pub fn NotShadowCaster::NotShadowCaster() -> NotShadowCaster {
  NotShadowCaster::{ }
}

///|
/// Marker component aligned with Bevy's `NotShadowReceiver`.
pub struct NotShadowReceiver {} derive(ToJson, FromJson)

///|
#warnings("-unnecessary_annotation")
pub fn NotShadowReceiver::NotShadowReceiver() -> NotShadowReceiver {
  NotShadowReceiver::{ }
}

///|
/// Marker component aligned with Bevy's `TransmittedShadowReceiver`.
pub struct TransmittedShadowReceiver {} derive(ToJson, FromJson)

///|
#warnings("-unnecessary_annotation")
pub fn TransmittedShadowReceiver::TransmittedShadowReceiver() -> TransmittedShadowReceiver {
  TransmittedShadowReceiver::{ }
}

///|
/// Camera shadow filtering mode aligned with Bevy's `ShadowFilteringMethod`.
pub(all) enum ShadowFilteringMethod {
  Hardware2x2
  Gaussian
  Temporal
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn ShadowFilteringMethod::default() -> ShadowFilteringMethod {
  Gaussian
}

///|
/// Bevy-aligned marker component for directional volumetric lighting.
pub struct VolumetricLight {}

///|
#warnings("-unnecessary_annotation")
pub fn VolumetricLight::VolumetricLight() -> VolumetricLight {
  VolumetricLight::{ }
}

///|
/// Bevy-aligned camera component that controls volumetric fog rendering.
pub struct VolumetricFog {
  ambient_color : @color.Color
  ambient_intensity : Float
  jitter : Float
  step_count : Int
} derive(ToJson, FromJson)

///|
pub fn VolumetricFog::VolumetricFog() -> VolumetricFog {
  {
    ambient_color: @color.Color::white(),
    ambient_intensity: 0.1F,
    jitter: 0.0F,
    step_count: 64,
  }
}

///|
pub fn VolumetricFog::with_ambient_color(
  self : VolumetricFog,
  ambient_color : @color.Color,
) -> VolumetricFog {
  { ..self, ambient_color, }
}

///|
pub fn VolumetricFog::with_ambient_intensity(
  self : VolumetricFog,
  ambient_intensity : Float,
) -> VolumetricFog {
  { ..self, ambient_intensity, }
}

///|
pub fn VolumetricFog::with_jitter(
  self : VolumetricFog,
  jitter : Float,
) -> VolumetricFog {
  { ..self, jitter, }
}

///|
pub fn VolumetricFog::with_step_count(
  self : VolumetricFog,
  step_count : Int,
) -> VolumetricFog {
  { ..self, step_count, }
}

///|
/// Bevy-aligned local fog volume component.
pub struct FogVolume {
  fog_color : @color.Color
  density_factor : Float
  density_texture : @asset.Handle[@asset.Image]?
  density_texture_offset : @math.Vec3
  absorption : Float
  scattering : Float
  scattering_asymmetry : Float
  light_tint : @color.Color
  light_intensity : Float
} derive(ToJson, FromJson)

///|
pub fn FogVolume::FogVolume() -> FogVolume {
  {
    fog_color: @color.Color::white(),
    density_factor: 0.1F,
    density_texture: None,
    density_texture_offset: @math.Vec3::new(0.0F, 0.0F, 0.0F),
    absorption: 0.3F,
    scattering: 0.3F,
    scattering_asymmetry: 0.5F,
    light_tint: @color.Color::white(),
    light_intensity: 1.0F,
  }
}

///|
pub fn FogVolume::with_fog_color(
  self : FogVolume,
  fog_color : @color.Color,
) -> FogVolume {
  { ..self, fog_color, }
}

///|
pub fn FogVolume::with_density_factor(
  self : FogVolume,
  density_factor : Float,
) -> FogVolume {
  { ..self, density_factor, }
}

///|
pub fn FogVolume::with_density_texture(
  self : FogVolume,
  density_texture : @asset.Handle[@asset.Image]?,
) -> FogVolume {
  { ..self, density_texture, }
}

///|
pub fn FogVolume::with_density_texture_offset(
  self : FogVolume,
  density_texture_offset : @math.Vec3,
) -> FogVolume {
  { ..self, density_texture_offset, }
}

///|
pub fn FogVolume::with_absorption(
  self : FogVolume,
  absorption : Float,
) -> FogVolume {
  { ..self, absorption, }
}

///|
pub fn FogVolume::with_scattering(
  self : FogVolume,
  scattering : Float,
) -> FogVolume {
  { ..self, scattering, }
}

///|
pub fn FogVolume::with_scattering_asymmetry(
  self : FogVolume,
  scattering_asymmetry : Float,
) -> FogVolume {
  { ..self, scattering_asymmetry, }
}

///|
pub fn FogVolume::with_light_tint(
  self : FogVolume,
  light_tint : @color.Color,
) -> FogVolume {
  { ..self, light_tint, }
}

///|
pub fn FogVolume::with_light_intensity(
  self : FogVolume,
  light_intensity : Float,
) -> FogVolume {
  { ..self, light_intensity, }
}

///|
pub(all) enum AtmosphereMode {
  LookupTexture
  Raymarched
} derive(ToJson, FromJson)

///|
pub fn AtmosphereMode::default() -> AtmosphereMode {
  LookupTexture
}

///|
/// Bevy-shaped atmosphere settings component.
pub struct AtmosphereSettings {
  transmittance_lut_size : @math.UVec2
  multiscattering_lut_size : @math.UVec2
  sky_view_lut_size : @math.UVec2
  aerial_view_lut_size : (@math.UVec2, Int)
  transmittance_lut_samples : Int
  multiscattering_lut_dirs : Int
  multiscattering_lut_samples : Int
  sky_view_lut_samples : Int
  aerial_view_lut_samples : Int
  aerial_view_lut_max_distance : Float
  sky_max_samples : Int
  rendering_method : AtmosphereMode
} derive(ToJson, FromJson)

///|
pub fn AtmosphereSettings::AtmosphereSettings() -> AtmosphereSettings {
  {
    transmittance_lut_size: @math.UVec2::new(256, 128),
    multiscattering_lut_size: @math.UVec2::new(32, 32),
    sky_view_lut_size: @math.UVec2::new(400, 200),
    aerial_view_lut_size: (@math.UVec2::new(32, 32), 32),
    transmittance_lut_samples: 40,
    multiscattering_lut_dirs: 64,
    multiscattering_lut_samples: 20,
    sky_view_lut_samples: 16,
    aerial_view_lut_samples: 10,
    aerial_view_lut_max_distance: 32_000.0F,
    sky_max_samples: 16,
    rendering_method: LookupTexture,
  }
}

///|
pub fn AtmosphereSettings::with_transmittance_lut_size(
  self : AtmosphereSettings,
  transmittance_lut_size : @math.UVec2,
) -> AtmosphereSettings {
  { ..self, transmittance_lut_size, }
}

///|
pub fn AtmosphereSettings::with_multiscattering_lut_size(
  self : AtmosphereSettings,
  multiscattering_lut_size : @math.UVec2,
) -> AtmosphereSettings {
  { ..self, multiscattering_lut_size, }
}

///|
pub fn AtmosphereSettings::with_sky_view_lut_size(
  self : AtmosphereSettings,
  sky_view_lut_size : @math.UVec2,
) -> AtmosphereSettings {
  { ..self, sky_view_lut_size, }
}

///|
pub fn AtmosphereSettings::with_aerial_view_lut_size(
  self : AtmosphereSettings,
  aerial_view_lut_size : (@math.UVec2, Int),
) -> AtmosphereSettings {
  { ..self, aerial_view_lut_size, }
}

///|
pub fn AtmosphereSettings::with_transmittance_lut_samples(
  self : AtmosphereSettings,
  transmittance_lut_samples : Int,
) -> AtmosphereSettings {
  { ..self, transmittance_lut_samples, }
}

///|
pub fn AtmosphereSettings::with_multiscattering_lut_dirs(
  self : AtmosphereSettings,
  multiscattering_lut_dirs : Int,
) -> AtmosphereSettings {
  { ..self, multiscattering_lut_dirs, }
}

///|
pub fn AtmosphereSettings::with_multiscattering_lut_samples(
  self : AtmosphereSettings,
  multiscattering_lut_samples : Int,
) -> AtmosphereSettings {
  { ..self, multiscattering_lut_samples, }
}

///|
pub fn AtmosphereSettings::with_sky_view_lut_samples(
  self : AtmosphereSettings,
  sky_view_lut_samples : Int,
) -> AtmosphereSettings {
  { ..self, sky_view_lut_samples, }
}

///|
pub fn AtmosphereSettings::with_aerial_view_lut_samples(
  self : AtmosphereSettings,
  aerial_view_lut_samples : Int,
) -> AtmosphereSettings {
  { ..self, aerial_view_lut_samples, }
}

///|
pub fn AtmosphereSettings::with_aerial_view_lut_max_distance(
  self : AtmosphereSettings,
  aerial_view_lut_max_distance : Float,
) -> AtmosphereSettings {
  { ..self, aerial_view_lut_max_distance, }
}

///|
pub fn AtmosphereSettings::with_sky_max_samples(
  self : AtmosphereSettings,
  sky_max_samples : Int,
) -> AtmosphereSettings {
  { ..self, sky_max_samples, }
}

///|
pub fn AtmosphereSettings::with_rendering_method(
  self : AtmosphereSettings,
  rendering_method : AtmosphereMode,
) -> AtmosphereSettings {
  { ..self, rendering_method, }
}

///|
pub fn AtmosphereSettings::sky_max_samples(self : AtmosphereSettings) -> Int {
  self.sky_max_samples
}

///|
pub fn AtmosphereSettings::rendering_method(
  self : AtmosphereSettings,
) -> AtmosphereMode {
  self.rendering_method
}

///|
pub struct ScatteringTerm {
  absorption : @math.Vec3
  scattering : @math.Vec3
  falloff : Falloff
  phase : PhaseFunction
} derive(ToJson, FromJson)

///|
pub struct SampledFloatCurve {
  domain_start : Float
  domain_end : Float
  samples : Array[Float]
} derive(ToJson, FromJson)

///|
pub struct SampledVec3Curve {
  domain_start : Float
  domain_end : Float
  samples : Array[@math.Vec3]
} derive(ToJson, FromJson)

///|
pub enum Falloff {
  Linear
  Exponential(Float)
  Tent(Float, Float)
  Curve(SampledFloatCurve)
} derive(ToJson, FromJson)

///|
pub enum PhaseFunction {
  Isotropic
  Rayleigh
  Mie(Float)
  Curve(SampledFloatCurve)
  ChromaticCurve(SampledVec3Curve)
  ChromaticTexture(@asset.Handle[@asset.Image])
} derive(ToJson, FromJson)

///|
pub fn SampledFloatCurve::new(
  domain_start : Float,
  domain_end : Float,
  samples : Array[Float],
) -> SampledFloatCurve {
  { domain_start, domain_end, samples, }
}

///|
pub fn SampledVec3Curve::new(
  domain_start : Float,
  domain_end : Float,
  samples : Array[@math.Vec3],
) -> SampledVec3Curve {
  { domain_start, domain_end, samples, }
}

///|
fn sampled_curve_index(
  domain_start : Float,
  domain_end : Float,
  sample_count : Int,
  t : Float,
) -> (Int, Int, Float)? {
  if sample_count < 2 ||
    domain_start >= domain_end ||
    t < domain_start ||
    t > domain_end {
    return None
  }
  let subdivisions = sample_count - 1
  let position = (t - domain_start) /
    (domain_end - domain_start) *
    Float::from_int(subdivisions)
  if position <= 0.0F {
    return Some((0, 0, 0.0F))
  }
  if position >= Float::from_int(subdivisions) {
    return Some((subdivisions, subdivisions, 0.0F))
  }
  let lower = position.floor().to_int()
  let upper = lower + 1
  Some((lower, upper, position - Float::from_int(lower)))
}

///|
pub fn SampledFloatCurve::sample(self : SampledFloatCurve, t : Float) -> Float? {
  match
    sampled_curve_index(
      self.domain_start,
      self.domain_end,
      self.samples.length(),
      t,
    ) {
    None => None
    Some((lower, upper, factor)) =>
      Some(
        self.samples[lower] +
        (self.samples[upper] - self.samples[lower]) * factor,
      )
  }
}

///|
pub fn SampledVec3Curve::sample(
  self : SampledVec3Curve,
  t : Float,
) -> @math.Vec3? {
  match
    sampled_curve_index(
      self.domain_start,
      self.domain_end,
      self.samples.length(),
      t,
    ) {
    None => None
    Some((lower, upper, factor)) =>
      Some(
        self.samples[lower].add(
          self.samples[upper].sub(self.samples[lower]).mul_scalar(factor),
        ),
      )
  }
}

///|
pub fn Falloff::Falloff() -> Falloff {
  Linear
}

///|
pub fn Falloff::linear() -> Falloff {
  Linear
}

///|
pub fn Falloff::exponential(scale : Float) -> Falloff {
  Exponential(scale)
}

///|
pub fn Falloff::tent(center : Float, width : Float) -> Falloff {
  Tent(center, width)
}

///|
pub fn Falloff::from_curve(curve : SampledFloatCurve) -> Falloff {
  Curve(curve)
}

///|
pub fn PhaseFunction::isotropic() -> PhaseFunction {
  Isotropic
}

///|
pub fn PhaseFunction::rayleigh() -> PhaseFunction {
  Rayleigh
}

///|
pub fn PhaseFunction::mie(asymmetry : Float) -> PhaseFunction {
  Mie(asymmetry)
}

///|
pub fn PhaseFunction::from_curve(curve : SampledFloatCurve) -> PhaseFunction {
  Curve(curve)
}

///|
pub fn PhaseFunction::from_chromatic_curve(
  curve : SampledVec3Curve,
) -> PhaseFunction {
  ChromaticCurve(curve)
}

///|
pub fn PhaseFunction::from_chromatic_texture(
  image : @asset.Handle[@asset.Image],
) -> PhaseFunction {
  ChromaticTexture(image)
}

///|
pub fn PhaseFunction::PhaseFunction() -> PhaseFunction {
  PhaseFunction::mie(0.8F)
}

///|
pub struct ScatteringMedium {
  label : String?
  falloff_resolution : Int
  phase_resolution : Int
  terms : Array[ScatteringTerm]
} derive(ToJson, FromJson)

///|
pub impl @asset.Asset for ScatteringMedium with fn asset_debug_name() {
  "mgstudio_light::ScatteringMedium"
}

///|
pub impl @asset.Asset for ScatteringMedium with fn asset_as_image(_self) {
  None
}

///|
let scattering_medium_asset_resource_keys : @asset.AssetResourceKeys[
  ScatteringMedium,
] = @asset.register_asset_resource_keys(ScatteringMedium::asset_debug_name())

///|
pub impl @asset.Asset for ScatteringMedium with fn asset_resource_keys() {
  scattering_medium_asset_resource_keys
}

///|
pub fn ScatteringMedium::ScatteringMedium() -> ScatteringMedium {
  ScatteringMedium::earth(256, 256)
}

///|
pub fn ScatteringTerm::new(
  absorption : @math.Vec3,
  scattering : @math.Vec3,
  falloff : Falloff,
  phase : PhaseFunction,
) -> ScatteringTerm {
  { absorption, scattering, falloff, phase, }
}

///|
pub fn ScatteringTerm::ScatteringTerm() -> ScatteringTerm {
  ScatteringTerm::new(
    @math.Vec3::zero(),
    @math.Vec3::zero(),
    Falloff(),
    PhaseFunction(),
  )
}

///|
pub fn ScatteringMedium::new(
  falloff_resolution : Int,
  phase_resolution : Int,
  terms : Array[ScatteringTerm],
) -> ScatteringMedium {
  { label: None, falloff_resolution, phase_resolution, terms, }
}

///|
pub fn ScatteringMedium::with_label(
  self : ScatteringMedium,
  label : String,
) -> ScatteringMedium {
  { ..self, label: Some(label), }
}

///|
pub fn ScatteringMedium::with_terms(
  self : ScatteringMedium,
  terms : Array[ScatteringTerm],
) -> ScatteringMedium {
  { ..self, terms, }
}

///|
pub fn ScatteringMedium::earth(
  falloff_resolution : Int,
  phase_resolution : Int,
) -> ScatteringMedium {
  ScatteringMedium::new(falloff_resolution, phase_resolution, [
    ScatteringTerm::new(
      @math.Vec3::zero(),
      @math.Vec3::new(5.802e-6F, 13.558e-6F, 33.100e-6F),
      Falloff::exponential(8.0F / 60.0F),
      PhaseFunction::rayleigh(),
    ),
    ScatteringTerm::new(
      @math.Vec3::splat(3.996e-6F),
      @math.Vec3::splat(0.444e-6F),
      Falloff::exponential(1.2F / 60.0F),
      PhaseFunction::mie(0.8F),
    ),
    ScatteringTerm::new(
      @math.Vec3::new(0.650e-6F, 1.881e-6F, 0.085e-6F),
      @math.Vec3::zero(),
      Falloff::tent(0.75F, 0.3F),
      PhaseFunction::isotropic(),
    ),
  ]).with_label("earth_atmosphere")
}

///|
fn scattering_medium_mars_dust_falloff_sample(p : Float) -> Float {
  let mars_atmosphere_height = 120_000.0F
  let h = (1.0F - p) * mars_atmosphere_height
  0.75F * @math.exp(1.0F - @math.exp(h / 4_000.0F)) +
  0.25F * @math.exp(1.0F - @math.exp(h / 20_000.0F))
}

///|
fn scattering_medium_mars_dust_falloff_curve(
  falloff_resolution : Int,
) -> SampledFloatCurve {
  let samples : Array[Float] = []
  let count = if falloff_resolution < 2 { 2 } else { falloff_resolution }
  for index in 0..<count {
    let p = Float::from_int(index) / Float::from_int(count - 1)
    samples.push(scattering_medium_mars_dust_falloff_sample(p))
  }
  SampledFloatCurve::new(0.0F, 1.0F, samples)
}

///|
pub fn ScatteringMedium::mars(
  falloff_resolution : Int,
  phase_resolution : Int,
  dust_phase : @asset.Handle[@asset.Image],
) -> ScatteringMedium {
  let mars_atmosphere_height = 120_000.0F
  let rayleigh_scale_height = 8_000.0F
  let dust_falloff = Falloff::from_curve(
    scattering_medium_mars_dust_falloff_curve(falloff_resolution),
  )
  ScatteringMedium::new(falloff_resolution, phase_resolution, [
    ScatteringTerm::new(
      @math.Vec3::zero(),
      @math.Vec3::new(9.91e-8F, 2.32e-7F, 5.65e-7F),
      Falloff::exponential(rayleigh_scale_height / mars_atmosphere_height),
      PhaseFunction::rayleigh(),
    ),
    ScatteringTerm::new(
      @math.Vec3::new(1.26e-6F, 5.25e-6F, 9.33e-6F),
      @math.Vec3::new(30.67e-6F, 25.39e-6F, 20.93e-6F),
      dust_falloff,
      PhaseFunction::from_chromatic_texture(dust_phase),
    ),
  ]).with_label("mars_atmosphere")
}

///|
pub fn ScatteringMedium::with_density_multiplier(
  self : ScatteringMedium,
  multiplier : Float,
) -> ScatteringMedium {
  let terms : Array[ScatteringTerm] = []
  for term in self.terms {
    terms.push({
      ..term,
      absorption: term.absorption.mul_scalar(multiplier),
      scattering: term.scattering.mul_scalar(multiplier),
    })
  }
  { ..self, terms, }
}

///|
pub fn Falloff::sample(self : Falloff, p : Float) -> Float {
  match self {
    Linear => p
    Exponential(scale) =>
      if scale == 0.0F {
        p
      } else {
        let s = -1.0F / scale
        let exp_p_s = @math.exp((1.0F - p) * s)
        let exp_s = @math.exp(s)
        (exp_p_s - exp_s) / (1.0F - exp_s)
      }
    Tent(center, width) => {
      let value = 1.0F - (p - center).abs() / (0.5F * width)
      if value < 0.0F {
        0.0F
      } else {
        value
      }
    }
    Curve(curve) =>
      match curve.sample(p) {
        Some(value) => value
        None => 0.0F
      }
  }
}

///|
pub fn PhaseFunction::sample(
  self : PhaseFunction,
  neg_l_dot_v : Float,
) -> @math.Vec3? {
  let frac_4_pi = 0.25F / @math.pi()
  let frac_3_16_pi = 0.1875F / @math.pi()
  match self {
    Isotropic => Some(@math.Vec3::splat(frac_4_pi))
    Rayleigh =>
      Some(@math.Vec3::splat(frac_3_16_pi * (1.0F + neg_l_dot_v * neg_l_dot_v)))
    Mie(asymmetry) => {
      let denom = 1.0F + asymmetry * asymmetry - 2.0F * asymmetry * neg_l_dot_v
      Some(
        @math.Vec3::splat(
          frac_4_pi *
          (1.0F - asymmetry * asymmetry) /
          (denom * @math.sqrt(denom)),
        ),
      )
    }
    Curve(curve) =>
      match curve.sample(neg_l_dot_v) {
        Some(value) => Some(@math.Vec3::splat(value))
        None => Some(@math.Vec3::zero())
      }
    ChromaticCurve(curve) =>
      match curve.sample(neg_l_dot_v) {
        Some(value) => Some(value)
        None => Some(@math.Vec3::zero())
      }
    ChromaticTexture(_) => None
  }
}

///|
/// Bevy-shaped atmosphere component.
pub struct Atmosphere {
  inner_radius : Float
  outer_radius : Float
  ground_albedo : @math.Vec3
  medium : @asset.Handle[ScatteringMedium]
} derive(ToJson, FromJson)

///|
pub fn Atmosphere::Atmosphere() -> Atmosphere {
  Atmosphere::earth(@asset.Handle::new(0))
}

///|
pub fn Atmosphere::earth(
  medium : @asset.Handle[ScatteringMedium],
) -> Atmosphere {
  {
    inner_radius: 6_360_000.0F,
    outer_radius: 6_460_000.0F,
    ground_albedo: @math.Vec3::new(0.3F, 0.3F, 0.3F),
    medium,
  }
}

///|
pub fn Atmosphere::mars(medium : @asset.Handle[ScatteringMedium]) -> Atmosphere {
  {
    inner_radius: 3_389_500.0F,
    outer_radius: 3_509_500.0F,
    ground_albedo: @math.Vec3::new(0.1F, 0.1F, 0.1F),
    medium,
  }
}

///|
pub fn Atmosphere::with_radii(
  self : Atmosphere,
  inner_radius : Float,
  outer_radius : Float,
) -> Atmosphere {
  { ..self, inner_radius, outer_radius, }
}

///|
pub fn Atmosphere::with_ground_albedo(
  self : Atmosphere,
  ground_albedo : @math.Vec3,
) -> Atmosphere {
  { ..self, ground_albedo, }
}

///|
pub fn Atmosphere::with_medium(
  self : Atmosphere,
  medium : @asset.Handle[ScatteringMedium],
) -> Atmosphere {
  { ..self, medium, }
}

///|
/// Lets atmosphere contribute environment-map lighting (camera/probe-level).
pub struct AtmosphereEnvironmentMapLight {
  intensity : Float
  affects_lightmapped_mesh_diffuse : Bool
  size : @math.UVec2
} derive(ToJson, FromJson)

///|
pub fn AtmosphereEnvironmentMapLight::AtmosphereEnvironmentMapLight() -> AtmosphereEnvironmentMapLight {
  {
    intensity: 1.0F,
    affects_lightmapped_mesh_diffuse: true,
    size: @math.UVec2::new(512, 512),
  }
}

///|
pub fn AtmosphereEnvironmentMapLight::new(
  intensity : Float,
  affects_lightmapped_mesh_diffuse : Bool,
  size : @math.UVec2,
) -> AtmosphereEnvironmentMapLight {
  { intensity, affects_lightmapped_mesh_diffuse, size, }
}

///|
pub fn AtmosphereEnvironmentMapLight::with_intensity(
  self : AtmosphereEnvironmentMapLight,
  intensity : Float,
) -> AtmosphereEnvironmentMapLight {
  { ..self, intensity, }
}

///|
pub fn AtmosphereEnvironmentMapLight::with_affects_lightmapped_mesh_diffuse(
  self : AtmosphereEnvironmentMapLight,
  affects_lightmapped_mesh_diffuse : Bool,
) -> AtmosphereEnvironmentMapLight {
  { ..self, affects_lightmapped_mesh_diffuse, }
}

///|
pub fn AtmosphereEnvironmentMapLight::with_size(
  self : AtmosphereEnvironmentMapLight,
  size : @math.UVec2,
) -> AtmosphereEnvironmentMapLight {
  { ..self, size, }
}

///|
const POINT_LIGHT_DEFAULT_SHADOW_DEPTH_BIAS : Float = 0.08F

///|
const POINT_LIGHT_DEFAULT_SHADOW_NORMAL_BIAS : Float = 0.6F

///|
const POINT_LIGHT_DEFAULT_SHADOW_MAP_NEAR_Z : Float = 0.1F

///|
const DIRECTIONAL_LIGHT_DEFAULT_SHADOW_DEPTH_BIAS : Float = 0.02F

///|
const DIRECTIONAL_LIGHT_DEFAULT_SHADOW_NORMAL_BIAS : Float = 1.8F

///|
const SPOT_LIGHT_DEFAULT_SHADOW_DEPTH_BIAS : Float = 0.02F

///|
const SPOT_LIGHT_DEFAULT_SHADOW_NORMAL_BIAS : Float = 1.8F

///|
const SPOT_LIGHT_DEFAULT_SHADOW_MAP_NEAR_Z : Float = 0.1F

///|
const SPOT_LIGHT_DEFAULT_OUTER_ANGLE : Float = 0.7853981633974483F

///|
pub struct PointLight {
  color : @color.Color
  intensity : Float
  range : Float
  radius : Float
  shadow_maps_enabled : Bool
  contact_shadows_enabled : Bool
  soft_shadows_enabled : Bool
  affects_lightmapped_mesh_diffuse : Bool
  shadow_depth_bias : Float
  shadow_normal_bias : Float
  shadow_map_near_z : Float
} derive(ToJson, FromJson)

///|
pub fn PointLight::PointLight() -> PointLight {
  {
    color: @color.Color::white(),
    intensity: 1_000_000.0F,
    range: 20.0F,
    radius: 0.0F,
    shadow_maps_enabled: false,
    contact_shadows_enabled: false,
    soft_shadows_enabled: false,
    affects_lightmapped_mesh_diffuse: true,
    shadow_depth_bias: POINT_LIGHT_DEFAULT_SHADOW_DEPTH_BIAS,
    shadow_normal_bias: POINT_LIGHT_DEFAULT_SHADOW_NORMAL_BIAS,
    shadow_map_near_z: POINT_LIGHT_DEFAULT_SHADOW_MAP_NEAR_Z,
  }
}

///|
pub fn PointLight::new(
  color : @color.Color,
  intensity : Float,
  range : Float,
  shadow_maps_enabled : Bool,
) -> PointLight {
  {
    color,
    intensity,
    range,
    radius: 0.0F,
    shadow_maps_enabled,
    contact_shadows_enabled: false,
    soft_shadows_enabled: false,
    affects_lightmapped_mesh_diffuse: true,
    shadow_depth_bias: POINT_LIGHT_DEFAULT_SHADOW_DEPTH_BIAS,
    shadow_normal_bias: POINT_LIGHT_DEFAULT_SHADOW_NORMAL_BIAS,
    shadow_map_near_z: POINT_LIGHT_DEFAULT_SHADOW_MAP_NEAR_Z,
  }
}

///|
pub fn PointLight::with_color(
  self : PointLight,
  color : @color.Color,
) -> PointLight {
  { ..self, color, }
}

///|
pub fn PointLight::with_range(self : PointLight, range : Float) -> PointLight {
  { ..self, range, }
}

///|
pub fn PointLight::with_intensity(
  self : PointLight,
  intensity : Float,
) -> PointLight {
  { ..self, intensity, }
}

///|
pub fn PointLight::with_radius(self : PointLight, radius : Float) -> PointLight {
  { ..self, radius, }
}

///|
pub fn PointLight::with_contact_shadows_enabled(
  self : PointLight,
  contact_shadows_enabled : Bool,
) -> PointLight {
  { ..self, contact_shadows_enabled, }
}

///|
pub fn PointLight::with_soft_shadows_enabled(
  self : PointLight,
  soft_shadows_enabled : Bool,
) -> PointLight {
  { ..self, soft_shadows_enabled, }
}

///|
pub fn PointLight::with_shadow_maps_enabled(
  self : PointLight,
  shadow_maps_enabled : Bool,
) -> PointLight {
  { ..self, shadow_maps_enabled, }
}

///|
pub fn PointLight::with_affects_lightmapped_mesh_diffuse(
  self : PointLight,
  affects_lightmapped_mesh_diffuse : Bool,
) -> PointLight {
  { ..self, affects_lightmapped_mesh_diffuse, }
}

///|
pub fn PointLight::with_shadow_depth_bias(
  self : PointLight,
  shadow_depth_bias : Float,
) -> PointLight {
  { ..self, shadow_depth_bias, }
}

///|
pub fn PointLight::with_shadow_normal_bias(
  self : PointLight,
  shadow_normal_bias : Float,
) -> PointLight {
  { ..self, shadow_normal_bias, }
}

///|
pub fn PointLight::with_shadow_map_near_z(
  self : PointLight,
  shadow_map_near_z : Float,
) -> PointLight {
  { ..self, shadow_map_near_z, }
}

///|
/// Point-light shadow map resource aligned with Bevy's `PointLightShadowMap`.
pub struct PointLightShadowMap {
  size : Int
} derive(ToJson, FromJson)

///|
pub fn PointLightShadowMap::PointLightShadowMap() -> PointLightShadowMap {
  { size: 1024, }
}

///|
pub fn PointLightShadowMap::new(size : Int) -> PointLightShadowMap {
  { size, }
}

///|
pub fn PointLightShadowMap::with_size(
  self : PointLightShadowMap,
  size : Int,
) -> PointLightShadowMap {
  self |> ignore
  { size, }
}

///|
/// Directional/spot-light shadow map resource aligned with Bevy's
/// `DirectionalLightShadowMap`.
pub struct DirectionalLightShadowMap {
  size : Int
} derive(ToJson, FromJson)

///|
pub fn DirectionalLightShadowMap::DirectionalLightShadowMap() -> DirectionalLightShadowMap {
  { size: 2048, }
}

///|
pub fn DirectionalLightShadowMap::new(size : Int) -> DirectionalLightShadowMap {
  { size, }
}

///|
pub fn DirectionalLightShadowMap::with_size(
  self : DirectionalLightShadowMap,
  size : Int,
) -> DirectionalLightShadowMap {
  self |> ignore
  { size, }
}

///|
pub struct CascadeShadowConfig {
  bounds : Array[Float]
  overlap_proportion : Float
  minimum_distance : Float
} derive(ToJson, FromJson)

///|
pub struct CascadeShadowConfigBuilder {
  num_cascades : Int
  minimum_distance : Float
  maximum_distance : Float
  first_cascade_far_bound : Float
  overlap_proportion : Float
}

///|
fn cascade_shadow_config_calculate_bounds(
  num_cascades : Int,
  nearest_bound : Float,
  maximum_distance : Float,
) -> Array[Float] {
  if num_cascades <= 1 {
    return [maximum_distance]
  }
  let exponent = 1.0F / Float::from_double((num_cascades - 1).to_double())
  let base = @math.pow(maximum_distance / nearest_bound, exponent)
  let bounds : Array[Float] = []
  for i in 0..<num_cascades {
    bounds.push(
      nearest_bound * @math.pow(base, Float::from_double(i.to_double())),
    )
  }
  bounds
}

///|
pub fn CascadeShadowConfigBuilder::CascadeShadowConfigBuilder() -> CascadeShadowConfigBuilder {
  {
    num_cascades: 4,
    minimum_distance: 0.1F,
    maximum_distance: 150.0F,
    first_cascade_far_bound: 10.0F,
    overlap_proportion: 0.2F,
  }
}

///|
pub fn CascadeShadowConfigBuilder::new() -> CascadeShadowConfigBuilder {
  CascadeShadowConfigBuilder()
}

///|
pub fn CascadeShadowConfigBuilder::with_num_cascades(
  self : CascadeShadowConfigBuilder,
  num_cascades : Int,
) -> CascadeShadowConfigBuilder {
  { ..self, num_cascades, }
}

///|
pub fn CascadeShadowConfigBuilder::with_minimum_distance(
  self : CascadeShadowConfigBuilder,
  minimum_distance : Float,
) -> CascadeShadowConfigBuilder {
  { ..self, minimum_distance, }
}

///|
pub fn CascadeShadowConfigBuilder::with_maximum_distance(
  self : CascadeShadowConfigBuilder,
  maximum_distance : Float,
) -> CascadeShadowConfigBuilder {
  { ..self, maximum_distance, }
}

///|
pub fn CascadeShadowConfigBuilder::with_first_cascade_far_bound(
  self : CascadeShadowConfigBuilder,
  first_cascade_far_bound : Float,
) -> CascadeShadowConfigBuilder {
  { ..self, first_cascade_far_bound, }
}

///|
pub fn CascadeShadowConfigBuilder::with_overlap_proportion(
  self : CascadeShadowConfigBuilder,
  overlap_proportion : Float,
) -> CascadeShadowConfigBuilder {
  { ..self, overlap_proportion, }
}

///|
pub fn CascadeShadowConfigBuilder::build(
  self : CascadeShadowConfigBuilder,
) -> CascadeShadowConfig {
  if self.num_cascades <= 0 {
    abort("num_cascades must be positive, but was \{self.num_cascades}")
  }
  if self.minimum_distance < 0.0F {
    abort(
      "minimum_distance must be non-negative, but was \{self.minimum_distance}",
    )
  }
  if self.num_cascades != 1 &&
    self.minimum_distance >= self.first_cascade_far_bound {
    abort(
      "minimum_distance must be less than first_cascade_far_bound, but was \{self.minimum_distance}",
    )
  }
  if self.maximum_distance <= self.minimum_distance {
    abort(
      "maximum_distance must be greater than minimum_distance, but was \{self.maximum_distance}",
    )
  }
  if self.overlap_proportion < 0.0F || self.overlap_proportion >= 1.0F {
    abort(
      "overlap_proportion must be in [0.0, 1.0) but was \{self.overlap_proportion}",
    )
  }
  {
    bounds: cascade_shadow_config_calculate_bounds(
      self.num_cascades,
      self.first_cascade_far_bound,
      self.maximum_distance,
    ),
    overlap_proportion: self.overlap_proportion,
    minimum_distance: self.minimum_distance,
  }
}

///|
pub fn CascadeShadowConfig::CascadeShadowConfig() -> CascadeShadowConfig {
  CascadeShadowConfigBuilder::CascadeShadowConfigBuilder().build()
}

///|
// Bevy source: `bevy/crates/bevy_light/src/cascade.rs::Cascade`.
pub struct Cascade {
  world_from_cascade : @math.Mat4
  clip_from_cascade : @math.Mat4
  clip_from_world : @math.Mat4
  texel_size : Float
}

///|
pub fn Cascade::Cascade() -> Cascade {
  {
    world_from_cascade: @math.Mat4::identity(),
    clip_from_cascade: @math.Mat4::identity(),
    clip_from_world: @math.Mat4::identity(),
    texel_size: 0.0F,
  }
}

///|
pub fn Cascade::new(
  world_from_cascade : @math.Mat4,
  clip_from_cascade : @math.Mat4,
  clip_from_world : @math.Mat4,
  texel_size : Float,
) -> Cascade {
  { world_from_cascade, clip_from_cascade, clip_from_world, texel_size, }
}

///|
fn cascade_max_float(a : Float, b : Float) -> Float {
  if a > b {
    a
  } else {
    b
  }
}

///|
// Bevy source: `bevy/crates/bevy_light/src/cascade.rs::calculate_cascade`.
pub fn calculate_directional_light_cascade(
  frustum_corners : Array[@math.Vec3],
  cascade_texture_size : Float,
  world_from_light : @math.Mat4,
  light_from_camera : @math.Mat4,
) -> Cascade {
  let mut min = @math.Vec3::splat(3.402823e38F)
  let mut max = @math.Vec3::splat(-3.402823e38F)
  for corner_camera_view in frustum_corners {
    let corner_light_view = light_from_camera.transform_point3(
      corner_camera_view,
    )
    min = min.min(corner_light_view)
    max = max.max(corner_light_view)
  }

  let body_diagonal = frustum_corners[0]
    .sub(frustum_corners[6])
    .length_squared()
  let far_plane_diagonal = frustum_corners[4]
    .sub(frustum_corners[6])
    .length_squared()
  let cascade_diameter = cascade_max_float(body_diagonal, far_plane_diagonal)
    .sqrt()
    .ceil()
  let cascade_texel_size = cascade_diameter / cascade_texture_size
  let near_plane_center = @math.Vec3::new(
    (0.5F * (min.x + max.x) / cascade_texel_size).floor() * cascade_texel_size,
    (0.5F * (min.y + max.y) / cascade_texel_size).floor() * cascade_texel_size,
    max.z,
  )

  let world_from_light_transpose = world_from_light.transpose()
  let cascade_from_world = @math.Mat4::from_cols(
    world_from_light_transpose.x_axis(),
    world_from_light_transpose.y_axis(),
    world_from_light_transpose.z_axis(),
    @math.Vec4::new(
      -near_plane_center.x,
      -near_plane_center.y,
      -near_plane_center.z,
      1.0F,
    ),
  )
  let world_from_cascade = @math.Mat4::from_cols(
    world_from_light.x_axis(),
    world_from_light.y_axis(),
    world_from_light.z_axis(),
    world_from_light.mul_vec4(
      @math.Vec4::new(
        near_plane_center.x,
        near_plane_center.y,
        near_plane_center.z,
        1.0F,
      ),
    ),
  )
  let r = 1.0F / (max.z - min.z)
  let clip_from_cascade = @math.Mat4::from_cols(
    @math.Vec4::new(2.0F / cascade_diameter, 0.0F, 0.0F, 0.0F),
    @math.Vec4::new(0.0F, 2.0F / cascade_diameter, 0.0F, 0.0F),
    @math.Vec4::new(0.0F, 0.0F, r, 0.0F),
    @math.Vec4::new(0.0F, 0.0F, 1.0F, 1.0F),
  )
  {
    world_from_cascade,
    clip_from_cascade,
    clip_from_world: clip_from_cascade.mul(cascade_from_world),
    texel_size: cascade_texel_size,
  }
}

///|
// Bevy source: `bevy/crates/bevy_light/src/cascade.rs::Cascades`.
pub struct Cascades {
  cascades : @hashmap.HashMap[@core.Entity, Array[Cascade]]
}

///|
pub fn Cascades::Cascades() -> Cascades {
  { cascades: HashMap([]), }
}

///|
pub fn Cascades::get(self : Cascades, view : @core.Entity) -> Array[Cascade] {
  self.cascades.get(view).unwrap_or([])
}

///|
pub fn Cascades::set(
  self : Cascades,
  view : @core.Entity,
  cascades : Array[Cascade],
) -> Unit {
  self.cascades.set(view, cascades)
}

///|
pub fn Cascades::entries(
  self : Cascades,
) -> Array[(@core.Entity, Array[Cascade])] {
  let entries : Array[(@core.Entity, Array[Cascade])] = []
  self.cascades.each(fn(view, cascades) { entries.push((view, cascades)) })
  entries
}

///|
pub fn Cascades::clear(self : Cascades) -> Unit {
  self.cascades.clear()
}

///|
pub struct DirectionalLight {
  color : @color.Color
  illuminance : Float
  shadow_maps_enabled : Bool
  contact_shadows_enabled : Bool
  affects_lightmapped_mesh_diffuse : Bool
  soft_shadow_size : Float?
  shadow_depth_bias : Float
  shadow_normal_bias : Float
} derive(ToJson, FromJson)

///|
pub fn DirectionalLight::DirectionalLight() -> DirectionalLight {
  {
    color: @color.Color::white(),
    illuminance: 10000.0F,
    shadow_maps_enabled: false,
    contact_shadows_enabled: false,
    affects_lightmapped_mesh_diffuse: true,
    soft_shadow_size: None,
    shadow_depth_bias: DIRECTIONAL_LIGHT_DEFAULT_SHADOW_DEPTH_BIAS,
    shadow_normal_bias: DIRECTIONAL_LIGHT_DEFAULT_SHADOW_NORMAL_BIAS,
  }
}

///|
pub fn DirectionalLight::new(
  color : @color.Color,
  illuminance : Float,
  shadow_maps_enabled : Bool,
) -> DirectionalLight {
  {
    color,
    illuminance,
    shadow_maps_enabled,
    contact_shadows_enabled: false,
    affects_lightmapped_mesh_diffuse: true,
    soft_shadow_size: None,
    shadow_depth_bias: DIRECTIONAL_LIGHT_DEFAULT_SHADOW_DEPTH_BIAS,
    shadow_normal_bias: DIRECTIONAL_LIGHT_DEFAULT_SHADOW_NORMAL_BIAS,
  }
}

///|
pub fn DirectionalLight::with_illuminance(
  self : DirectionalLight,
  illuminance : Float,
) -> DirectionalLight {
  { ..self, illuminance, }
}

///|
pub fn DirectionalLight::with_contact_shadows_enabled(
  self : DirectionalLight,
  contact_shadows_enabled : Bool,
) -> DirectionalLight {
  { ..self, contact_shadows_enabled, }
}

///|
pub fn DirectionalLight::with_shadow_maps_enabled(
  self : DirectionalLight,
  shadow_maps_enabled : Bool,
) -> DirectionalLight {
  { ..self, shadow_maps_enabled, }
}

///|
pub fn DirectionalLight::with_affects_lightmapped_mesh_diffuse(
  self : DirectionalLight,
  affects_lightmapped_mesh_diffuse : Bool,
) -> DirectionalLight {
  { ..self, affects_lightmapped_mesh_diffuse, }
}

///|
pub fn DirectionalLight::with_soft_shadow_size(
  self : DirectionalLight,
  soft_shadow_size : Float?,
) -> DirectionalLight {
  { ..self, soft_shadow_size, }
}

///|
pub fn DirectionalLight::with_shadow_depth_bias(
  self : DirectionalLight,
  shadow_depth_bias : Float,
) -> DirectionalLight {
  { ..self, shadow_depth_bias, }
}

///|
pub fn DirectionalLight::with_shadow_normal_bias(
  self : DirectionalLight,
  shadow_normal_bias : Float,
) -> DirectionalLight {
  { ..self, shadow_normal_bias, }
}

///|
const SUN_DISK_EARTH_ANGULAR_SIZE : Float = 0.00930842F

///|
const SUN_DISK_EARTH_INTENSITY : Float = 1.0F

///|
pub struct SunDisk {
  angular_size : Float
  intensity : Float
} derive(ToJson, FromJson)

///|
pub fn SunDisk::SunDisk() -> SunDisk {
  SunDisk::earth()
}

///|
pub fn SunDisk::earth() -> SunDisk {
  {
    angular_size: SUN_DISK_EARTH_ANGULAR_SIZE,
    intensity: SUN_DISK_EARTH_INTENSITY,
  }
}

///|
pub fn SunDisk::off() -> SunDisk {
  { angular_size: 0.0F, intensity: 0.0F, }
}

///|
pub fn SunDisk::new(angular_size : Float, intensity : Float) -> SunDisk {
  { angular_size, intensity, }
}

///|
pub fn SunDisk::with_angular_size(
  self : SunDisk,
  angular_size : Float,
) -> SunDisk {
  { ..self, angular_size, }
}

///|
pub fn SunDisk::with_intensity(self : SunDisk, intensity : Float) -> SunDisk {
  { ..self, intensity, }
}

///|
pub struct SpotLight {
  color : @color.Color
  intensity : Float
  range : Float
  radius : Float
  inner_angle : Float
  outer_angle : Float
  shadow_maps_enabled : Bool
  contact_shadows_enabled : Bool
  soft_shadows_enabled : Bool
  affects_lightmapped_mesh_diffuse : Bool
  shadow_depth_bias : Float
  shadow_normal_bias : Float
  shadow_map_near_z : Float
} derive(ToJson, FromJson)

///|
pub fn SpotLight::SpotLight() -> SpotLight {
  {
    color: @color.Color::white(),
    intensity: 1_000_000.0F,
    range: 20.0F,
    radius: 0.0F,
    inner_angle: 0.0F,
    outer_angle: SPOT_LIGHT_DEFAULT_OUTER_ANGLE,
    shadow_maps_enabled: false,
    contact_shadows_enabled: false,
    soft_shadows_enabled: false,
    affects_lightmapped_mesh_diffuse: true,
    shadow_depth_bias: SPOT_LIGHT_DEFAULT_SHADOW_DEPTH_BIAS,
    shadow_normal_bias: SPOT_LIGHT_DEFAULT_SHADOW_NORMAL_BIAS,
    shadow_map_near_z: SPOT_LIGHT_DEFAULT_SHADOW_MAP_NEAR_Z,
  }
}

///|
pub fn SpotLight::new(
  color : @color.Color,
  intensity : Float,
  range : Float,
  inner_angle : Float,
  outer_angle : Float,
  shadow_maps_enabled : Bool,
) -> SpotLight {
  {
    color,
    intensity,
    range,
    radius: 0.0F,
    inner_angle,
    outer_angle,
    shadow_maps_enabled,
    contact_shadows_enabled: false,
    soft_shadows_enabled: false,
    affects_lightmapped_mesh_diffuse: true,
    shadow_depth_bias: SPOT_LIGHT_DEFAULT_SHADOW_DEPTH_BIAS,
    shadow_normal_bias: SPOT_LIGHT_DEFAULT_SHADOW_NORMAL_BIAS,
    shadow_map_near_z: SPOT_LIGHT_DEFAULT_SHADOW_MAP_NEAR_Z,
  }
}

///|
pub fn SpotLight::with_intensity(
  self : SpotLight,
  intensity : Float,
) -> SpotLight {
  { ..self, intensity, }
}

///|
pub fn SpotLight::with_inner_angle(
  self : SpotLight,
  inner_angle : Float,
) -> SpotLight {
  { ..self, inner_angle, }
}

///|
pub fn SpotLight::with_outer_angle(
  self : SpotLight,
  outer_angle : Float,
) -> SpotLight {
  { ..self, outer_angle, }
}

///|
pub fn SpotLight::with_radius(self : SpotLight, radius : Float) -> SpotLight {
  { ..self, radius, }
}

///|
pub fn SpotLight::with_contact_shadows_enabled(
  self : SpotLight,
  contact_shadows_enabled : Bool,
) -> SpotLight {
  { ..self, contact_shadows_enabled, }
}

///|
pub fn SpotLight::with_shadow_maps_enabled(
  self : SpotLight,
  shadow_maps_enabled : Bool,
) -> SpotLight {
  { ..self, shadow_maps_enabled, }
}

///|
pub fn SpotLight::with_soft_shadows_enabled(
  self : SpotLight,
  soft_shadows_enabled : Bool,
) -> SpotLight {
  { ..self, soft_shadows_enabled, }
}

///|
pub fn SpotLight::with_affects_lightmapped_mesh_diffuse(
  self : SpotLight,
  affects_lightmapped_mesh_diffuse : Bool,
) -> SpotLight {
  { ..self, affects_lightmapped_mesh_diffuse, }
}

///|
pub fn SpotLight::with_shadow_depth_bias(
  self : SpotLight,
  shadow_depth_bias : Float,
) -> SpotLight {
  { ..self, shadow_depth_bias, }
}

///|
pub fn SpotLight::with_shadow_normal_bias(
  self : SpotLight,
  shadow_normal_bias : Float,
) -> SpotLight {
  { ..self, shadow_normal_bias, }
}

///|
pub fn SpotLight::with_shadow_map_near_z(
  self : SpotLight,
  shadow_map_near_z : Float,
) -> SpotLight {
  { ..self, shadow_map_near_z, }
}

///|
pub(all) enum CubemapLayout3d {
  CrossVertical
  CrossHorizontal
  LineVertical
  LineHorizontal
  Equirectangular
  Faces
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn CubemapLayout3d::default() -> CubemapLayout3d {
  CrossVertical
}

///|
pub struct DirectionalLightTexture {
  image : @asset.Handle[@asset.Image]?
  tiled : Bool
} derive(ToJson, FromJson)

///|
pub fn DirectionalLightTexture::DirectionalLightTexture() -> DirectionalLightTexture {
  { image: None, tiled: false, }
}

///|
pub fn DirectionalLightTexture::new(
  image : @asset.Handle[@asset.Image]?,
  tiled : Bool,
) -> DirectionalLightTexture {
  { image, tiled, }
}

///|
pub fn DirectionalLightTexture::with_image(
  self : DirectionalLightTexture,
  image : @asset.Handle[@asset.Image]?,
) -> DirectionalLightTexture {
  { ..self, image, }
}

///|
pub fn DirectionalLightTexture::with_tiled(
  self : DirectionalLightTexture,
  tiled : Bool,
) -> DirectionalLightTexture {
  { ..self, tiled, }
}

///|
pub struct SpotLightTexture {
  image : @asset.Handle[@asset.Image]?
} derive(ToJson, FromJson)

///|
pub fn SpotLightTexture::SpotLightTexture() -> SpotLightTexture {
  { image: None, }
}

///|
pub fn SpotLightTexture::new(
  image : @asset.Handle[@asset.Image]?,
) -> SpotLightTexture {
  { image, }
}

///|
pub fn SpotLightTexture::with_image(
  self : SpotLightTexture,
  image : @asset.Handle[@asset.Image]?,
) -> SpotLightTexture {
  self |> ignore
  { image, }
}

///|
pub struct PointLightTexture {
  image : @asset.Handle[@asset.Image]?
  cubemap_layout : CubemapLayout3d
} derive(ToJson, FromJson)

///|
pub fn PointLightTexture::PointLightTexture() -> PointLightTexture {
  { image: None, cubemap_layout: CrossVertical, }
}

///|
pub fn PointLightTexture::new(
  image : @asset.Handle[@asset.Image]?,
  cubemap_layout : CubemapLayout3d,
) -> PointLightTexture {
  { image, cubemap_layout, }
}

///|
pub fn PointLightTexture::with_image(
  self : PointLightTexture,
  image : @asset.Handle[@asset.Image]?,
) -> PointLightTexture {
  { ..self, image, }
}

///|
pub fn PointLightTexture::with_cubemap_layout(
  self : PointLightTexture,
  cubemap_layout : CubemapLayout3d,
) -> PointLightTexture {
  { ..self, cubemap_layout, }
}

///|
pub struct LightProbe {
  falloff : @math.Vec3
} derive(ToJson, FromJson)

///|
pub fn LightProbe::LightProbe() -> LightProbe {
  { falloff: @math.Vec3::zero(), }
}

///|
pub fn LightProbe::new() -> LightProbe {
  LightProbe()
}

///|
pub fn LightProbe::with_falloff(
  self : LightProbe,
  falloff : @math.Vec3,
) -> LightProbe {
  self |> ignore
  { falloff, }
}

///|
pub struct EnvironmentMapLight {
  diffuse_map : @asset.Handle[@asset.Image]?
  specular_map : @asset.Handle[@asset.Image]?
  intensity : Float
  rotation : @math.Quat
  affects_lightmapped_mesh_diffuse : Bool
} derive(ToJson, FromJson)

///|
pub fn EnvironmentMapLight::EnvironmentMapLight() -> EnvironmentMapLight {
  {
    diffuse_map: None,
    specular_map: None,
    intensity: 0.0F,
    rotation: @math.Quat::identity(),
    affects_lightmapped_mesh_diffuse: true,
  }
}

///|
pub fn EnvironmentMapLight::new(
  diffuse_map : @asset.Handle[@asset.Image]?,
  specular_map : @asset.Handle[@asset.Image]?,
  intensity : Float,
) -> EnvironmentMapLight {
  EnvironmentMapLight::EnvironmentMapLight()
  .with_diffuse_map(diffuse_map)
  .with_specular_map(specular_map)
  .with_intensity(intensity)
}

///|
pub fn EnvironmentMapLight::with_diffuse_map(
  self : EnvironmentMapLight,
  diffuse_map : @asset.Handle[@asset.Image]?,
) -> EnvironmentMapLight {
  { ..self, diffuse_map, }
}

///|
pub fn EnvironmentMapLight::with_specular_map(
  self : EnvironmentMapLight,
  specular_map : @asset.Handle[@asset.Image]?,
) -> EnvironmentMapLight {
  { ..self, specular_map, }
}

///|
pub fn EnvironmentMapLight::with_intensity(
  self : EnvironmentMapLight,
  intensity : Float,
) -> EnvironmentMapLight {
  { ..self, intensity, }
}

///|
pub fn EnvironmentMapLight::with_rotation(
  self : EnvironmentMapLight,
  rotation : @math.Quat,
) -> EnvironmentMapLight {
  { ..self, rotation, }
}

///|
pub fn EnvironmentMapLight::with_affects_lightmapped_mesh_diffuse(
  self : EnvironmentMapLight,
  affects_lightmapped_mesh_diffuse : Bool,
) -> EnvironmentMapLight {
  { ..self, affects_lightmapped_mesh_diffuse, }
}

///|
pub struct GeneratedEnvironmentMapLight {
  environment_map : @asset.Handle[@asset.Image]?
  intensity : Float
  rotation : @math.Quat
  affects_lightmapped_mesh_diffuse : Bool
} derive(ToJson, FromJson)

///|
pub fn GeneratedEnvironmentMapLight::GeneratedEnvironmentMapLight() -> GeneratedEnvironmentMapLight {
  {
    environment_map: None,
    intensity: 0.0F,
    rotation: @math.Quat::identity(),
    affects_lightmapped_mesh_diffuse: true,
  }
}

///|
pub fn GeneratedEnvironmentMapLight::new(
  environment_map : @asset.Handle[@asset.Image]?,
  intensity : Float,
) -> GeneratedEnvironmentMapLight {
  GeneratedEnvironmentMapLight::GeneratedEnvironmentMapLight()
  .with_environment_map(environment_map)
  .with_intensity(intensity)
}

///|
pub fn GeneratedEnvironmentMapLight::with_environment_map(
  self : GeneratedEnvironmentMapLight,
  environment_map : @asset.Handle[@asset.Image]?,
) -> GeneratedEnvironmentMapLight {
  { ..self, environment_map, }
}

///|
pub fn GeneratedEnvironmentMapLight::with_intensity(
  self : GeneratedEnvironmentMapLight,
  intensity : Float,
) -> GeneratedEnvironmentMapLight {
  { ..self, intensity, }
}

///|
pub fn GeneratedEnvironmentMapLight::with_rotation(
  self : GeneratedEnvironmentMapLight,
  rotation : @math.Quat,
) -> GeneratedEnvironmentMapLight {
  { ..self, rotation, }
}

///|
pub fn GeneratedEnvironmentMapLight::with_affects_lightmapped_mesh_diffuse(
  self : GeneratedEnvironmentMapLight,
  affects_lightmapped_mesh_diffuse : Bool,
) -> GeneratedEnvironmentMapLight {
  { ..self, affects_lightmapped_mesh_diffuse, }
}

///|
pub(all) enum ParallaxCorrection {
  None
  Auto
  Custom(@math.Vec3)
} derive(ToJson, FromJson)

///|
pub fn ParallaxCorrection::default() -> ParallaxCorrection {
  Auto
}

///|
pub struct IrradianceVolume {
  voxels : @asset.Handle[@asset.Image]?
  intensity : Float
  affects_lightmapped_meshes : Bool
} derive(ToJson, FromJson)

///|
pub fn IrradianceVolume::IrradianceVolume() -> IrradianceVolume {
  { voxels: None, intensity: 0.0F, affects_lightmapped_meshes: true, }
}

///|
pub fn IrradianceVolume::new(
  voxels : @asset.Handle[@asset.Image]?,
  intensity : Float,
) -> IrradianceVolume {
  { voxels, intensity, affects_lightmapped_meshes: true, }
}

///|
pub fn IrradianceVolume::with_voxels(
  self : IrradianceVolume,
  voxels : @asset.Handle[@asset.Image]?,
) -> IrradianceVolume {
  { ..self, voxels, }
}

///|
pub fn IrradianceVolume::with_intensity(
  self : IrradianceVolume,
  intensity : Float,
) -> IrradianceVolume {
  { ..self, intensity, }
}

///|
pub fn IrradianceVolume::with_affects_lightmapped_meshes(
  self : IrradianceVolume,
  affects_lightmapped_meshes : Bool,
) -> IrradianceVolume {
  { ..self, affects_lightmapped_meshes, }
}

///|
/// Bevy source: `bevy/crates/bevy_light/src/cluster/mod.rs` (`ClusteredDecal`).
pub struct ClusteredDecal {
  base_color_texture : @asset.Handle[@asset.Image]?
  normal_map_texture : @asset.Handle[@asset.Image]?
  metallic_roughness_texture : @asset.Handle[@asset.Image]?
  emissive_texture : @asset.Handle[@asset.Image]?
  tag : UInt
} derive(ToJson, FromJson)

///|
pub fn ClusteredDecal::ClusteredDecal() -> ClusteredDecal {
  {
    base_color_texture: None,
    normal_map_texture: None,
    metallic_roughness_texture: None,
    emissive_texture: None,
    tag: 0U,
  }
}

///|
pub fn ClusteredDecal::new() -> ClusteredDecal {
  ClusteredDecal()
}

///|
pub fn ClusteredDecal::with_base_color_texture(
  self : ClusteredDecal,
  base_color_texture : @asset.Handle[@asset.Image]?,
) -> ClusteredDecal {
  { ..self, base_color_texture, }
}

///|
pub fn ClusteredDecal::with_normal_map_texture(
  self : ClusteredDecal,
  normal_map_texture : @asset.Handle[@asset.Image]?,
) -> ClusteredDecal {
  { ..self, normal_map_texture, }
}

///|
pub fn ClusteredDecal::with_metallic_roughness_texture(
  self : ClusteredDecal,
  metallic_roughness_texture : @asset.Handle[@asset.Image]?,
) -> ClusteredDecal {
  { ..self, metallic_roughness_texture, }
}

///|
pub fn ClusteredDecal::with_emissive_texture(
  self : ClusteredDecal,
  emissive_texture : @asset.Handle[@asset.Image]?,
) -> ClusteredDecal {
  { ..self, emissive_texture, }
}

///|
pub fn ClusteredDecal::with_tag(
  self : ClusteredDecal,
  tag : UInt,
) -> ClusteredDecal {
  { ..self, tag, }
}

///|
pub fn ClusteredDecal::base_color_texture_id(self : ClusteredDecal) -> Int? {
  self.base_color_texture.map(fn(handle) { handle.id() })
}

///|
pub fn ClusteredDecal::normal_map_texture_id(self : ClusteredDecal) -> Int? {
  self.normal_map_texture.map(fn(handle) { handle.id() })
}

///|
pub fn ClusteredDecal::metallic_roughness_texture_id(
  self : ClusteredDecal,
) -> Int? {
  self.metallic_roughness_texture.map(fn(handle) { handle.id() })
}

///|
pub fn ClusteredDecal::emissive_texture_id(self : ClusteredDecal) -> Int? {
  self.emissive_texture.map(fn(handle) { handle.id() })
}

///|
pub struct AmbientLight {
  color : @color.Color
  brightness : Float
  affects_lightmapped_meshes : Bool
} derive(ToJson, FromJson)

///|
pub fn AmbientLight::AmbientLight() -> AmbientLight {
  {
    color: @color.Color::white(),
    brightness: 80.0F,
    affects_lightmapped_meshes: true,
  }
}

///|
pub fn AmbientLight::new(
  color : @color.Color,
  brightness : Float,
) -> AmbientLight {
  { color, brightness, affects_lightmapped_meshes: true, }
}

///|
pub fn AmbientLight::with_affects_lightmapped_meshes(
  self : AmbientLight,
  affects_lightmapped_meshes : Bool,
) -> AmbientLight {
  { ..self, affects_lightmapped_meshes, }
}

///|
pub struct GlobalAmbientLight {
  color : @color.Color
  brightness : Float
  affects_lightmapped_meshes : Bool
} derive(ToJson, FromJson)

///|
pub fn GlobalAmbientLight::GlobalAmbientLight() -> GlobalAmbientLight {
  {
    color: @color.Color::white(),
    brightness: 80.0F,
    affects_lightmapped_meshes: true,
  }
}

///|
pub fn GlobalAmbientLight::none() -> GlobalAmbientLight {
  {
    color: @color.Color::white(),
    brightness: 0.0F,
    affects_lightmapped_meshes: true,
  }
}

///|
pub fn GlobalAmbientLight::new(
  color : @color.Color,
  brightness : Float,
) -> GlobalAmbientLight {
  { color, brightness, affects_lightmapped_meshes: true, }
}

///|
pub fn GlobalAmbientLight::with_affects_lightmapped_meshes(
  self : GlobalAmbientLight,
  affects_lightmapped_meshes : Bool,
) -> GlobalAmbientLight {
  { ..self, affects_lightmapped_meshes, }
}

///|
pub let ecs_key_point_light : @ecs.ComponentKey[PointLight] = @ecs.register_component(
  debug_name="render3d.point_light",
)

///|
pub let ecs_key_point_light_texture : @ecs.ComponentKey[PointLightTexture] = @ecs.register_component(
  debug_name="render3d.point_light_texture",
)

///|
pub let ecs_key_spot_light : @ecs.ComponentKey[SpotLight] = @ecs.register_component(
  debug_name="render3d.spot_light",
)

///|
pub let ecs_key_spot_light_texture : @ecs.ComponentKey[SpotLightTexture] = @ecs.register_component(
  debug_name="render3d.spot_light_texture",
)

///|
pub let ecs_key_directional_light : @ecs.ComponentKey[DirectionalLight] = @ecs.register_component(
  debug_name="render3d.directional_light",
)

///|
pub let ecs_key_cascades : @ecs.ComponentKey[Cascades] = @ecs.register_component(
  debug_name="render3d.cascades",
)

///|
pub let ecs_key_cascade_shadow_config : @ecs.ComponentKey[CascadeShadowConfig] = @ecs.register_component(
  debug_name="render3d.cascade_shadow_config",
)

///|
pub let ecs_key_sun_disk : @ecs.ComponentKey[SunDisk] = @ecs.register_component(
  debug_name="render3d.sun_disk",
)

///|
pub let ecs_key_ambient_light : @ecs.ComponentKey[AmbientLight] = @ecs.register_component(
  debug_name="render3d.ambient_light",
)

///|
pub let ecs_key_not_shadow_caster : @ecs.ComponentKey[NotShadowCaster] = @ecs.register_component(
  debug_name="render3d.not_shadow_caster",
)

///|
pub let ecs_key_not_shadow_receiver : @ecs.ComponentKey[NotShadowReceiver] = @ecs.register_component(
  debug_name="render3d.not_shadow_receiver",
)

///|
pub let ecs_key_transmitted_shadow_receiver : @ecs.ComponentKey[
  TransmittedShadowReceiver,
] = @ecs.register_component(debug_name="render3d.transmitted_shadow_receiver")

///|
pub let ecs_key_shadow_filtering_method : @ecs.ComponentKey[
  ShadowFilteringMethod,
] = @ecs.register_component(debug_name="render3d.shadow_filtering_method")

///|
pub let ecs_key_volumetric_light : @ecs.ComponentKey[VolumetricLight] = @ecs.register_component(
  debug_name="render3d.volumetric_light",
)

///|
pub let ecs_key_volumetric_fog : @ecs.ComponentKey[VolumetricFog] = @ecs.register_component(
  debug_name="render3d.volumetric_fog",
)

///|
pub let ecs_key_atmosphere : @ecs.ComponentKey[Atmosphere] = @ecs.register_component(
  debug_name="render3d.atmosphere",
)

///|
pub let ecs_key_atmosphere_settings : @ecs.ComponentKey[AtmosphereSettings] = @ecs.register_component(
  debug_name="render3d.atmosphere_settings",
)

///|
pub let ecs_key_fog_volume : @ecs.ComponentKey[FogVolume] = @ecs.register_component(
  debug_name="render3d.fog_volume",
)

///|
pub let ecs_key_directional_light_texture : @ecs.ComponentKey[
  DirectionalLightTexture,
] = @ecs.register_component(debug_name="render3d.directional_light_texture")

///|
pub let ecs_key_light_probe : @ecs.ComponentKey[LightProbe] = @ecs.register_component(
  debug_name="render3d.light_probe",
)

///|
pub let ecs_key_irradiance_volume : @ecs.ComponentKey[IrradianceVolume] = @ecs.register_component(
  debug_name="render3d.irradiance_volume",
)

///|
pub let ecs_key_clustered_decal : @ecs.ComponentKey[ClusteredDecal] = @ecs.register_component(
  debug_name="render3d.clustered_decal",
)

///|
pub let ecs_key_parallax_correction : @ecs.ComponentKey[ParallaxCorrection] = @ecs.register_component(
  debug_name="render3d.parallax_correction",
)

///|
pub let ecs_key_environment_map_light : @ecs.ComponentKey[EnvironmentMapLight] = @ecs.register_component(
  debug_name="render3d.environment_map_light",
)

///|
pub let ecs_key_generated_environment_map_light : @ecs.ComponentKey[
  GeneratedEnvironmentMapLight,
] = @ecs.register_component(
  debug_name="render3d.generated_environment_map_light",
)

///|
pub let ecs_key_atmosphere_environment_map_light : @ecs.ComponentKey[
  AtmosphereEnvironmentMapLight,
] = @ecs.register_component(
  debug_name="render3d.atmosphere_environment_map_light",
)

///|
pub impl @ecs.Component for PointLight with fn component() {
  ecs_key_point_light
}

///|
pub impl @ecs.Component for PointLightTexture with fn component() {
  ecs_key_point_light_texture
}

///|
pub impl @ecs.Component for SpotLight with fn component() {
  ecs_key_spot_light
}

///|
pub impl @ecs.Component for SpotLightTexture with fn component() {
  ecs_key_spot_light_texture
}

///|
pub impl @ecs.Component for DirectionalLight with fn component() {
  ecs_key_directional_light
}

///|
pub impl @ecs.Component for Cascades with fn component() {
  ecs_key_cascades
}

///|
pub impl @ecs.Component for CascadeShadowConfig with fn component() {
  ecs_key_cascade_shadow_config
}

///|
pub impl @ecs.Component for SunDisk with fn component() {
  ecs_key_sun_disk
}

///|
pub impl @ecs.Component for AmbientLight with fn component() {
  ecs_key_ambient_light
}

///|
pub impl @ecs.Component for NotShadowCaster with fn component() {
  ecs_key_not_shadow_caster
}

///|
pub impl @ecs.Component for NotShadowReceiver with fn component() {
  ecs_key_not_shadow_receiver
}

///|
pub impl @ecs.Component for TransmittedShadowReceiver with fn component() {
  ecs_key_transmitted_shadow_receiver
}

///|
pub impl @ecs.Component for ShadowFilteringMethod with fn component() {
  ecs_key_shadow_filtering_method
}

///|
pub impl @ecs.Component for VolumetricLight with fn component() {
  ecs_key_volumetric_light
}

///|
pub impl @ecs.Component for VolumetricFog with fn component() {
  ecs_key_volumetric_fog
}

///|
pub impl @ecs.Component for Atmosphere with fn component() {
  ecs_key_atmosphere
}

///|
pub impl @ecs.Component for AtmosphereSettings with fn component() {
  ecs_key_atmosphere_settings
}

///|
pub impl @ecs.Component for FogVolume with fn component() {
  ecs_key_fog_volume
}

///|
pub impl @ecs.Component for DirectionalLightTexture with fn component() {
  ecs_key_directional_light_texture
}

///|
pub impl @ecs.Component for LightProbe with fn component() {
  ecs_key_light_probe
}

///|
pub impl @ecs.Component for IrradianceVolume with fn component() {
  ecs_key_irradiance_volume
}

///|
pub impl @ecs.Component for ClusteredDecal with fn component() {
  ecs_key_clustered_decal
}

///|
pub impl @ecs.Component for ParallaxCorrection with fn component() {
  ecs_key_parallax_correction
}

///|
pub impl @ecs.Component for EnvironmentMapLight with fn component() {
  ecs_key_environment_map_light
}

///|
pub impl @ecs.Component for GeneratedEnvironmentMapLight with fn component() {
  ecs_key_generated_environment_map_light
}

///|
pub impl @ecs.Component for AtmosphereEnvironmentMapLight with fn component() {
  ecs_key_atmosphere_environment_map_light
}

///|
pub let ecs_key_global_ambient_light : @ecs.ResourceKey[GlobalAmbientLight] = @ecs.register_resource(
  debug_name="render3d.global_ambient_light",
)

///|
pub let ecs_key_point_light_shadow_map : @ecs.ResourceKey[PointLightShadowMap] = @ecs.register_resource(
  debug_name="render3d.point_light_shadow_map",
)

///|
pub let ecs_key_directional_light_shadow_map : @ecs.ResourceKey[
  DirectionalLightShadowMap,
] = @ecs.register_resource(debug_name="render3d.directional_light_shadow_map")

///|
pub impl @app.Resource for GlobalAmbientLight with fn resource() {
  ecs_key_global_ambient_light
}

///|
pub impl @app.Resource for PointLightShadowMap with fn resource() {
  ecs_key_point_light_shadow_map
}

///|
pub impl @app.Resource for DirectionalLightShadowMap with fn resource() {
  ecs_key_directional_light_shadow_map
}

///|
pub fn get_global_ambient_light_resource(
  world : @ecs.World,
) -> @ecs.ResourceAccess[GlobalAmbientLight] {
  world.resource(ecs_key_global_ambient_light)
}

///|
pub fn get_point_light_shadow_map_resource(
  world : @ecs.World,
) -> @ecs.ResourceAccess[PointLightShadowMap] {
  world.resource(ecs_key_point_light_shadow_map)
}

///|
pub fn get_directional_light_shadow_map_resource(
  world : @ecs.World,
) -> @ecs.ResourceAccess[DirectionalLightShadowMap] {
  world.resource(ecs_key_directional_light_shadow_map)
}

///|
pub extend AmbientLight with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend AmbientLight with @json.FromJson::{from_json}

///|
pub extend AmbientLight with ToJson::{to_json}

///|
pub extend Atmosphere with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend Atmosphere with @json.FromJson::{from_json}

///|
pub extend Atmosphere with ToJson::{to_json}

///|
pub extend AtmosphereEnvironmentMapLight with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend AtmosphereEnvironmentMapLight with @json.FromJson::{from_json}

///|
pub extend AtmosphereEnvironmentMapLight with ToJson::{to_json}

///|
pub extend AtmosphereMode with @json.FromJson::{from_json}

///|
pub extend AtmosphereMode with ToJson::{to_json}

///|
pub extend AtmosphereSettings with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend AtmosphereSettings with @json.FromJson::{from_json}

///|
pub extend AtmosphereSettings with ToJson::{to_json}

///|
pub extend CascadeShadowConfig with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend CascadeShadowConfig with @json.FromJson::{from_json}

///|
pub extend CascadeShadowConfig with ToJson::{to_json}

///|
pub extend Cascades with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend ClusterVisibilityClass with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend ClusterVisibilityClass with Debug::{to_repr}

///|
pub extend ClusterVisibilityClass with Eq::{not_equal, equal}

///|
pub extend ClusteredDecal with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend ClusteredDecal with @json.FromJson::{from_json}

///|
pub extend ClusteredDecal with ToJson::{to_json}

///|
pub extend CubemapLayout3d with @json.FromJson::{from_json}

///|
pub extend CubemapLayout3d with Debug::{to_repr}

///|
pub extend CubemapLayout3d with Eq::{not_equal, equal}

///|
pub extend CubemapLayout3d with ToJson::{to_json}

///|
pub extend DirectionalLight with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend DirectionalLight with @json.FromJson::{from_json}

///|
pub extend DirectionalLight with ToJson::{to_json}

///|
pub extend DirectionalLightShadowMap with @Milky2018/mgstudio/app.Resource::{
  resource,
}

///|
pub extend DirectionalLightShadowMap with @json.FromJson::{from_json}

///|
pub extend DirectionalLightShadowMap with ToJson::{to_json}

///|
pub extend DirectionalLightTexture with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend DirectionalLightTexture with @json.FromJson::{from_json}

///|
pub extend DirectionalLightTexture with ToJson::{to_json}

///|
pub extend EnvironmentMapLight with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend EnvironmentMapLight with @json.FromJson::{from_json}

///|
pub extend EnvironmentMapLight with ToJson::{to_json}

///|
pub extend Falloff with @json.FromJson::{from_json}

///|
pub extend Falloff with ToJson::{to_json}

///|
pub extend FogVolume with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend FogVolume with @json.FromJson::{from_json}

///|
pub extend FogVolume with ToJson::{to_json}

///|
pub extend GeneratedEnvironmentMapLight with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend GeneratedEnvironmentMapLight with @json.FromJson::{from_json}

///|
pub extend GeneratedEnvironmentMapLight with ToJson::{to_json}

///|
pub extend GlobalAmbientLight with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend GlobalAmbientLight with @json.FromJson::{from_json}

///|
pub extend GlobalAmbientLight with ToJson::{to_json}

///|
pub extend IrradianceVolume with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend IrradianceVolume with @json.FromJson::{from_json}

///|
pub extend IrradianceVolume with ToJson::{to_json}

///|
pub extend LightProbe with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend LightProbe with @json.FromJson::{from_json}

///|
pub extend LightProbe with ToJson::{to_json}

///|
pub extend NotShadowCaster with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend NotShadowCaster with @json.FromJson::{from_json}

///|
pub extend NotShadowCaster with ToJson::{to_json}

///|
pub extend NotShadowReceiver with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend NotShadowReceiver with @json.FromJson::{from_json}

///|
pub extend NotShadowReceiver with ToJson::{to_json}

///|
pub extend ParallaxCorrection with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend ParallaxCorrection with @json.FromJson::{from_json}

///|
pub extend ParallaxCorrection with ToJson::{to_json}

///|
pub extend PhaseFunction with @json.FromJson::{from_json}

///|
pub extend PhaseFunction with ToJson::{to_json}

///|
pub extend PointLight with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend PointLight with @json.FromJson::{from_json}

///|
pub extend PointLight with ToJson::{to_json}

///|
pub extend PointLightShadowMap with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend PointLightShadowMap with @json.FromJson::{from_json}

///|
pub extend PointLightShadowMap with ToJson::{to_json}

///|
pub extend PointLightTexture with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend PointLightTexture with @json.FromJson::{from_json}

///|
pub extend PointLightTexture with ToJson::{to_json}

///|
pub extend SampledFloatCurve with @json.FromJson::{from_json}

///|
pub extend SampledFloatCurve with ToJson::{to_json}

///|
pub extend SampledVec3Curve with @json.FromJson::{from_json}

///|
pub extend SampledVec3Curve with ToJson::{to_json}

///|
pub extend ScatteringMedium with @Milky2018/mgstudio/asset.Asset::{
  asset_as_image,
  asset_resource_keys,
  asset_debug_name,
}

///|
pub extend ScatteringMedium with @json.FromJson::{from_json}

///|
pub extend ScatteringMedium with ToJson::{to_json}

///|
pub extend ScatteringTerm with @json.FromJson::{from_json}

///|
pub extend ScatteringTerm with ToJson::{to_json}

///|
pub extend ShadowFilteringMethod with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend ShadowFilteringMethod with @json.FromJson::{from_json}

///|
pub extend ShadowFilteringMethod with Debug::{to_repr}

///|
pub extend ShadowFilteringMethod with Eq::{not_equal, equal}

///|
pub extend ShadowFilteringMethod with ToJson::{to_json}

///|
pub extend SpotLight with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend SpotLight with @json.FromJson::{from_json}

///|
pub extend SpotLight with ToJson::{to_json}

///|
pub extend SpotLightTexture with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend SpotLightTexture with @json.FromJson::{from_json}

///|
pub extend SpotLightTexture with ToJson::{to_json}

///|
pub extend SunDisk with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend SunDisk with @json.FromJson::{from_json}

///|
pub extend SunDisk with ToJson::{to_json}

///|
pub extend TransmittedShadowReceiver with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend TransmittedShadowReceiver with @json.FromJson::{from_json}

///|
pub extend TransmittedShadowReceiver with ToJson::{to_json}

///|
pub extend VolumetricFog with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend VolumetricFog with @json.FromJson::{from_json}

///|
pub extend VolumetricFog with ToJson::{to_json}

///|
pub extend VolumetricLight with @Milky2018/mgstudio/ecs.Component::{component}
