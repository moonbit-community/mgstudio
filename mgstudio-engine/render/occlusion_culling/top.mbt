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
// Bevy source: `bevy/crates/bevy_render/src/occlusion_culling/mod.rs`.

///|
const OCCLUSION_CULLING_PLUGIN_NAME : String = "mgstudio.render.occlusion_culling.OcclusionCullingPlugin"

///|
pub struct OcclusionCullingPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn OcclusionCullingPlugin::OcclusionCullingPlugin() -> OcclusionCullingPlugin {
  OcclusionCullingPlugin::{ }
}

///|
pub fn occlusion_culling_plugin(
  app : @app.App[@ecs.World],
) -> @app.App[@ecs.World] {
  occlusion_culling_plugin_with(app, OcclusionCullingPlugin())
}

///|
pub impl @app.Plugin for OcclusionCullingPlugin with fn name(_self) {
  OCCLUSION_CULLING_PLUGIN_NAME
}

///|
pub impl @app.Plugin for OcclusionCullingPlugin with fn build(self, app) {
  occlusion_culling_plugin_with(app, self)
}

///|
pub fn occlusion_culling_plugin_with(
  app : @app.App[@ecs.World],
  plugin : OcclusionCullingPlugin,
) -> @app.App[@ecs.World] {
  ignore(plugin)
  register_embedded_wgsl_sources()
  app
}

///|
pub struct OcclusionCulling {} derive(Eq, Debug, ToJson, FromJson)

///|
#warnings("-unnecessary_annotation")
pub fn OcclusionCulling::OcclusionCulling() -> OcclusionCulling {
  OcclusionCulling::{ }
}

///|
pub let ecs_key_occlusion_culling : @ecs.ComponentKey[OcclusionCulling] = @ecs.register_component(
  debug_name="render.occlusion_culling",
)

///|
pub impl @ecs.Component for OcclusionCulling with fn component() {
  ecs_key_occlusion_culling
}

///|
pub struct OcclusionCullingSubview {
  depth_texture_view_id : Int
  depth_texture_size : Int
} derive(Eq, Debug)

///|
pub fn OcclusionCullingSubview::new(
  depth_texture_view_id~ : Int,
  depth_texture_size~ : Int,
) -> OcclusionCullingSubview {
  {
    depth_texture_view_id,
    depth_texture_size: if depth_texture_size <= 0 {
      1
    } else {
      depth_texture_size
    },
  }
}

///|
pub fn OcclusionCullingSubview::depth_texture_view_id(
  self : OcclusionCullingSubview,
) -> Int {
  self.depth_texture_view_id
}

///|
pub fn OcclusionCullingSubview::depth_texture_size(
  self : OcclusionCullingSubview,
) -> Int {
  self.depth_texture_size
}

///|
pub struct OcclusionCullingSubviewEntities {
  entity_ids : Array[Int]
} derive(Eq, Debug)

///|
pub fn OcclusionCullingSubviewEntities::new(
  entity_ids : Array[Int],
) -> OcclusionCullingSubviewEntities {
  { entity_ids, }
}

///|
pub fn OcclusionCullingSubviewEntities::iter(
  self : OcclusionCullingSubviewEntities,
) -> Iter[Int] {
  self.entity_ids.iter()
}

///|
pub fn OcclusionCullingSubviewEntities::is_empty(
  self : OcclusionCullingSubviewEntities,
) -> Bool {
  self.entity_ids.is_empty()
}

///|
pub extend OcclusionCulling with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend OcclusionCulling with @json.FromJson::{from_json}

///|
pub extend OcclusionCulling with Debug::{to_repr}

///|
pub extend OcclusionCulling with Eq::{not_equal, equal}

///|
pub extend OcclusionCulling with ToJson::{to_json}

///|
pub extend OcclusionCullingPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend OcclusionCullingSubview with Debug::{to_repr}

///|
pub extend OcclusionCullingSubview with Eq::{not_equal, equal}

///|
pub extend OcclusionCullingSubviewEntities with Debug::{to_repr}

///|
pub extend OcclusionCullingSubviewEntities with Eq::{not_equal, equal}
