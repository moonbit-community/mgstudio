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
// Bevy source: `bevy/crates/bevy_camera/src/visibility/range.rs`.

///|
const VISIBILITY_RANGE_PLUGIN_NAME : String = "mgstudio.camera.visibility.range.VisibilityRangePlugin"

///|
pub struct VisibilityRangePlugin {}

///|
// Bevy source: `bevy/crates/bevy_camera/src/camera.rs::ShadowLodOrigin`.
pub struct ShadowLodOrigin {} derive(Eq, Debug)

///|
#warnings("-unnecessary_annotation")
pub fn ShadowLodOrigin::ShadowLodOrigin() -> ShadowLodOrigin {
  ShadowLodOrigin::{ }
}

///|
pub let visibility_range_set_check : @app.SystemSet = @app.system_set(
  "mgstudio.camera.visibility.range.check",
)

///|
#warnings("-unnecessary_annotation")
pub fn VisibilityRangePlugin::VisibilityRangePlugin() -> VisibilityRangePlugin {
  VisibilityRangePlugin::{ }
}

///|
pub fn visibility_range_plugin(
  app : @app.App[@ecs.World],
) -> @app.App[@ecs.World] {
  visibility_range_plugin_with(app, VisibilityRangePlugin())
}

///|
pub fn visibility_range_plugin_with(
  app : @app.App[@ecs.World],
  plugin : VisibilityRangePlugin,
) -> @app.App[@ecs.World] {
  ignore(plugin)
  app
  .init_resource(fn() { VisibleEntityRanges::VisibleEntityRanges() })
  .add_post_update_system_config(
    @app.system(check_visibility_ranges).in_set(visibility_range_set_check),
  )
}

///|
pub impl @app.Plugin for VisibilityRangePlugin with fn name(_self) {
  VISIBILITY_RANGE_PLUGIN_NAME
}

///|
pub impl @app.Plugin for VisibilityRangePlugin with fn build(self, app) {
  visibility_range_plugin_with(app, self)
}

///|
pub struct VisibleEntityRanges {
  views : @hashmap.HashMap[Int, Int]
  entities : @hashmap.HashMap[Int, Int]
}

///|
pub fn VisibleEntityRanges::VisibleEntityRanges() -> VisibleEntityRanges {
  { views: HashMap([]), entities: HashMap([]), }
}

///|
pub fn VisibleEntityRanges::clear(self : VisibleEntityRanges) -> Unit {
  self.views.clear()
  self.entities.clear()
}

///|
pub fn VisibleEntityRanges::entity_is_in_range_of_view(
  self : VisibleEntityRanges,
  entity : @core.Entity,
  view : @core.Entity,
) -> Bool {
  let visibility_bitmask = match self.entities.get(entity.id) {
    Some(value) => value
    None => return false
  }
  let view_index = match self.views.get(view.id) {
    Some(value) => value
    None => return false
  }
  (visibility_bitmask & (1 << view_index)) != 0
}

///|
pub fn check_visibility_ranges(world : @ecs.World) -> Unit {
  let view_entries : Array[(Int, Int)] = []
  let view_positions : Array[(Int, @math.Vec3)] = []
  let view_query : @ecs.Query[
    (
      @core.Entity,
      @ecs.Read[@transform.GlobalTransform],
      @ecs.Read[@camera_camera.Camera],
    ),
    @ecs.All,
  ] = @ecs.query(world)
  try! view_query.view(fn(_, data) {
    if view_positions.length() >= 32 {
      return
    }
    let (entity, global_transform_component, _camera) = data
    let view_index = view_positions.length()
    view_entries.push((entity.id, view_index))
    let view_position = global_transform_component.value().translation()
    view_positions.push((view_index, view_position))
  })
  let shadow_lod_origin_query : @ecs.Query[
    (
      @core.Entity,
      @ecs.Read[@transform.GlobalTransform],
      @ecs.Read[ShadowLodOrigin],
    ),
    @ecs.All,
  ] = @ecs.query(world)
  try! shadow_lod_origin_query.view(fn(_, data) {
    if view_positions.length() >= 32 {
      return
    }
    let (entity, global_transform_component, _origin) = data
    let mut already_added = false
    for entry in view_entries {
      if entry.0 == entity.id {
        already_added = true
        break
      }
    }
    if already_added {
      return
    }
    let view_index = view_positions.length()
    view_entries.push((entity.id, view_index))
    view_positions.push(
      (view_index, global_transform_component.value().translation()),
    )
  })
  let visible_ranges = world
    .get_resource_mut(ecs_key_visible_entity_ranges)
    .unwrap()
  visible_ranges.modify(fn(visible_ranges_value) {
    visible_ranges_value.clear()
    for entry in view_entries {
      visible_ranges_value.views.set(entry.0, entry.1)
    }
    if view_positions.length() == 0 {
      return
    }
    if world.component_count(@root_visibility.ecs_key_visibility_range) == 0 {
      return
    }

    let entity_query : @ecs.Query[
      (
        @core.Entity,
        @ecs.Read[@transform.GlobalTransform],
        @ecs.Read[@root_visibility.VisibilityRange],
        @ecs.Read[@camera_primitives.Aabb]?,
      ),
      @ecs.All,
    ] = @ecs.query(world)
    try! entity_query.view(fn(_, data) {
      let (
        entity,
        global_transform_component,
        visibility_range_component,
        aabb_component,
      ) = data
      if (try! world.contains_by_key(
          entity, @root_visibility.ecs_key_no_cpu_culling,
        )) {
        return
      }
      let global_transform = global_transform_component.value()
      let visibility_range = visibility_range_component.value()
      let model_position = if visibility_range.use_aabb() {
        match aabb_component {
          Some(aabb) => global_transform.transform_point(aabb.value().center())
          None => global_transform.translation()
        }
      } else {
        global_transform.translation()
      }
      let mut visibility = 0
      for index in 0..<view_positions.length() {
        let (view_index, view_position) = view_positions[index]
        if visibility_range.is_visible_at_all(
            view_position.sub(model_position).length(),
          ) {
          visibility = visibility | (1 << view_index)
        }
      }
      if visibility != 0 {
        visible_ranges_value.entities.set(entity.id, visibility)
      }
    })
  })
}

///|
pub fn visibility_range_always_visible() -> @root_visibility.VisibilityRange {
  @root_visibility.VisibilityRange::always_visible()
}

///|
pub fn visibility_range_invisible() -> @root_visibility.VisibilityRange {
  @root_visibility.VisibilityRange::invisible()
}

///|
pub fn visibility_range_new(
  start_margin_min : Float,
  start_margin_max : Float,
  end_margin_min : Float,
  end_margin_max : Float,
  use_aabb : Bool,
) -> @root_visibility.VisibilityRange {
  @root_visibility.VisibilityRange::new(
    start_margin_min, start_margin_max, end_margin_min, end_margin_max, use_aabb,
  )
}

///|
pub fn visibility_range_abrupt(
  start : Float,
  end : Float,
) -> @root_visibility.VisibilityRange {
  @root_visibility.VisibilityRange::abrupt(start, end)
}

///|
pub fn visibility_range_is_visible_at_all(
  visibility_range : @root_visibility.VisibilityRange,
  camera_distance : Float,
) -> Bool {
  visibility_range.is_visible_at_all(camera_distance)
}

///|
pub fn visibility_range_is_culled(
  visibility_range : @root_visibility.VisibilityRange,
  camera_distance : Float,
) -> Bool {
  visibility_range.is_culled(camera_distance)
}

///|
pub fn visibility_range_component_key() -> @ecs.ComponentKey[
  @root_visibility.VisibilityRange,
] {
  @root_visibility.VisibilityRange::component()
}

///|
pub let ecs_key_visible_entity_ranges : @ecs.ResourceKey[VisibleEntityRanges] = @ecs.register_resource(
  debug_name="mgstudio.camera.visibility.range.visible_entity_ranges",
)

///|
pub let ecs_key_shadow_lod_origin : @ecs.ComponentKey[ShadowLodOrigin] = @ecs.register_component(
  debug_name="mgstudio.camera.visibility.range.ShadowLodOrigin",
)

///|
pub impl @app.Resource for VisibleEntityRanges with fn resource() {
  ecs_key_visible_entity_ranges
}

///|
pub impl @ecs.Component for ShadowLodOrigin with fn component() {
  ecs_key_shadow_lod_origin
}

///|
pub extend ShadowLodOrigin with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend ShadowLodOrigin with Debug::{to_repr}

///|
pub extend ShadowLodOrigin with Eq::{not_equal, equal}

///|
pub extend VisibilityRangePlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend VisibleEntityRanges with @Milky2018/mgstudio/app.Resource::{resource}
