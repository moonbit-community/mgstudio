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
pub(all) enum PlaybackMode {
  Once
  Loop
  Despawn
  Remove
} derive(Eq, Debug, ToJson, FromJson)

///|
pub struct PlaybackSettings {
  mode : PlaybackMode
  volume : Volume
  speed : Float
  paused : Bool
  muted : Bool
  spatial : Bool
  spatial_scale : SpatialScale?
  start_position : @core.Duration?
  duration : @core.Duration?
} derive(ToJson, FromJson)

///|
pub fn PlaybackSettings::PlaybackSettings() -> PlaybackSettings {
  PlaybackSettings::once()
}

///|
pub fn PlaybackSettings::once() -> PlaybackSettings {
  {
    mode: Once,
    volume: Volume::default(),
    speed: 1.0F,
    paused: false,
    muted: false,
    spatial: false,
    spatial_scale: None,
    start_position: None,
    duration: None,
  }
}

///|
pub fn PlaybackSettings::looped() -> PlaybackSettings {
  { ..PlaybackSettings::once(), mode: Loop, }
}

///|
pub fn PlaybackSettings::despawn() -> PlaybackSettings {
  { ..PlaybackSettings::once(), mode: Despawn, }
}

///|
pub fn PlaybackSettings::remove() -> PlaybackSettings {
  { ..PlaybackSettings::once(), mode: Remove, }
}

///|
pub fn PlaybackSettings::paused(self : PlaybackSettings) -> PlaybackSettings {
  { ..self, paused: true, }
}

///|
pub fn PlaybackSettings::muted(self : PlaybackSettings) -> PlaybackSettings {
  { ..self, muted: true, }
}

///|
pub fn PlaybackSettings::with_volume(
  self : PlaybackSettings,
  volume : Volume,
) -> PlaybackSettings {
  { ..self, volume, }
}

///|
pub fn PlaybackSettings::with_speed(
  self : PlaybackSettings,
  speed : Float,
) -> PlaybackSettings {
  { ..self, speed, }
}

///|
pub fn PlaybackSettings::with_spatial(
  self : PlaybackSettings,
  spatial : Bool,
) -> PlaybackSettings {
  { ..self, spatial, }
}

///|
pub fn PlaybackSettings::with_spatial_scale(
  self : PlaybackSettings,
  spatial_scale : SpatialScale,
) -> PlaybackSettings {
  { ..self, spatial_scale: Some(spatial_scale), }
}

///|
pub fn PlaybackSettings::with_start_position(
  self : PlaybackSettings,
  start_position : @core.Duration,
) -> PlaybackSettings {
  { ..self, start_position: Some(start_position), }
}

///|
pub fn PlaybackSettings::with_duration(
  self : PlaybackSettings,
  duration : @core.Duration,
) -> PlaybackSettings {
  { ..self, duration: Some(duration), }
}

///|
pub struct SpatialListener {
  left_ear_offset : @math.Vec3
  right_ear_offset : @math.Vec3
} derive(ToJson, FromJson)

///|
pub fn SpatialListener::new(gap : Float) -> SpatialListener {
  let half_gap = gap / 2.0F
  {
    left_ear_offset: @math.Vec3::new(0.0F - half_gap, 0.0F, 0.0F),
    right_ear_offset: @math.Vec3::new(half_gap, 0.0F, 0.0F),
  }
}

///|
pub fn SpatialListener::SpatialListener() -> SpatialListener {
  SpatialListener::new(4.0F)
}

///|
pub struct SpatialScale {
  scale : @math.Vec3
} derive(ToJson, FromJson)

///|
pub fn SpatialScale::new(scale : Float) -> SpatialScale {
  { scale: @math.Vec3::splat(scale), }
}

///|
pub fn SpatialScale::new_2d(scale : Float) -> SpatialScale {
  { scale: @math.Vec3::new(scale, scale, 0.0F), }
}

///|
pub fn SpatialScale::SpatialScale() -> SpatialScale {
  SpatialScale::new(1.0F)
}

///|
pub struct DefaultSpatialScale {
  scale : SpatialScale
} derive(ToJson, FromJson)

///|
pub fn DefaultSpatialScale::new(scale : SpatialScale) -> DefaultSpatialScale {
  { scale, }
}

///|
pub fn DefaultSpatialScale::DefaultSpatialScale() -> DefaultSpatialScale {
  DefaultSpatialScale::new(SpatialScale())
}

///|
fn[T] audio_resource_get(world : @ecs.World, key : @ecs.ResourceKey[T]) -> T? {
  world.get_resource(key)
}

///|
fn[T] audio_resource_mut(
  world : @ecs.World,
  key : @ecs.ResourceKey[T],
) -> @ecs.ResourceMut[T]? {
  world.get_resource_mut(key)
}

///|
fn[T] audio_resource_ensure_mut(
  world : @ecs.World,
  key : @ecs.ResourceKey[T],
  init : () -> T,
) -> @ecs.ResourceMut[T] {
  if world.get_resource(key) is None {
    world.insert_resource(key, init())
  }
  match audio_resource_mut(world, key) {
    Some(value) => value
    None => abort("Missing audio resource after initialization")
  }
}

///|
let default_spatial_scale_resource_key : @ecs.ResourceKey[DefaultSpatialScale] = @ecs.register_resource(
  debug_name="mgstudio_audio::DefaultSpatialScale",
)

///|
pub impl @app.Resource for DefaultSpatialScale with fn resource() {
  default_spatial_scale_resource_key
}

///|
pub struct AudioPlayer[Source] {
  source : @asset.Handle[Source]
}

///|
pub fn[Source] AudioPlayer::new(
  source : @asset.Handle[Source],
) -> AudioPlayer[Source] {
  { source, }
}

///|
pub fn[Source] AudioPlayer::handle(
  self : AudioPlayer[Source],
) -> @asset.Handle[Source] {
  self.source
}

///|
pub impl[Source] ToJson for AudioPlayer[Source] with fn to_json(self) {
  self.source |> ToJson::to_json
}

///|
pub impl[Source] @json.FromJson for AudioPlayer[Source] with fn from_json(
  json,
  path,
) {
  { source: @json.from_json(json, path~), }
}

///|
pub struct AudioPlugin {
  global_volume : GlobalVolume
  default_spatial_scale : SpatialScale
}

///|
pub fn AudioPlugin::AudioPlugin() -> AudioPlugin {
  { global_volume: GlobalVolume(), default_spatial_scale: SpatialScale(), }
}

///|
pub impl @app.Plugin for AudioPlugin with fn name(_self) {
  "mgstudio.audio.AudioPlugin"
}

///|
pub impl @app.Plugin for AudioPlugin with fn build(self, app) {
  audio_plugin_with(app, self)
}

///|
pub fn audio_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  audio_plugin_with(app, AudioPlugin())
}

///|
pub fn audio_plugin_with(
  app : @app.App[@ecs.World],
  plugin : AudioPlugin,
) -> @app.App[@ecs.World] {
  @asset.asset_with_world(app.world(), fn() {
    @asset.asset_register_loader(fn(asset_server, path) {
      audio_source_load_registered(asset_server, path)
    })
  })
  @asset.init_asset(
    @asset.init_asset(app, fn() { AudioSource::new(Bytes::from_array([])) }),
    fn() { Pitch::new(440.0F, 1.0F) },
  )
  .insert_resource(plugin.global_volume)
  .insert_resource(DefaultSpatialScale::new(plugin.default_spatial_scale))
  .init_resource(fn() { AudioOutput::AudioOutput() })
  .init_resource(fn() { AudioSourceAssetPaths::new() })
  .add_post_update_system_param(audio_playback_system)
}

///|
pub extend AudioPlayer with @json.FromJson::{from_json}

///|
pub extend AudioPlayer with ToJson::{to_json}

///|
pub extend AudioPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend DefaultSpatialScale with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend DefaultSpatialScale with @json.FromJson::{from_json}

///|
pub extend DefaultSpatialScale with ToJson::{to_json}

///|
pub extend PlaybackMode with @json.FromJson::{from_json}

///|
pub extend PlaybackMode with Debug::{to_repr}

///|
pub extend PlaybackMode with Eq::{not_equal, equal}

///|
pub extend PlaybackMode with ToJson::{to_json}

///|
pub extend PlaybackSettings with @json.FromJson::{from_json}

///|
pub extend PlaybackSettings with ToJson::{to_json}

///|
pub extend SpatialListener with @json.FromJson::{from_json}

///|
pub extend SpatialListener with ToJson::{to_json}

///|
pub extend SpatialScale with @json.FromJson::{from_json}

///|
pub extend SpatialScale with ToJson::{to_json}
