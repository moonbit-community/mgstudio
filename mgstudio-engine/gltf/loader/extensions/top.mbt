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
// Bevy source: `bevy/crates/bevy_gltf/src/loader/extensions/mod.rs`.
pub struct GltfExtensionHandler {
  on_animations_collected : ((
    String,
    Array[@asset.Handle[@animation.AnimationClip]],
    Array[(String, @asset.Handle[@animation.AnimationClip])],
    Array[Int],
  ) -> Unit)?
  on_node_spawned : ((String, Int, @core.Entity, @ecs.World) -> Unit)?
  on_mesh_spawned : ((String, Int, Int, @core.Entity, @ecs.World) -> Unit)?
  on_spawn_light_directional : ((String, Int, @core.Entity, @ecs.World) -> Unit)?
  on_spawn_light_point : ((String, Int, @core.Entity, @ecs.World) -> Unit)?
  on_spawn_light_spot : ((String, Int, @core.Entity, @ecs.World) -> Unit)?
  on_scene_completed : ((String, Int, @core.Entity, @ecs.World) -> Unit)?
}

///|
pub fn GltfExtensionHandler::new(
  on_animations_collected? : ((
    String,
    Array[@asset.Handle[@animation.AnimationClip]],
    Array[(String, @asset.Handle[@animation.AnimationClip])],
    Array[Int],
  ) -> Unit)? = None,
  on_node_spawned? : ((String, Int, @core.Entity, @ecs.World) -> Unit)? = None,
  on_mesh_spawned? : ((String, Int, Int, @core.Entity, @ecs.World) -> Unit)? = None,
  on_spawn_light_directional? : ((String, Int, @core.Entity, @ecs.World) -> Unit)? = None,
  on_spawn_light_point? : ((String, Int, @core.Entity, @ecs.World) -> Unit)? = None,
  on_spawn_light_spot? : ((String, Int, @core.Entity, @ecs.World) -> Unit)? = None,
  on_scene_completed? : ((String, Int, @core.Entity, @ecs.World) -> Unit)? = None,
) -> GltfExtensionHandler {
  {
    on_animations_collected,
    on_node_spawned,
    on_mesh_spawned,
    on_spawn_light_directional,
    on_spawn_light_point,
    on_spawn_light_spot,
    on_scene_completed,
  }
}

///|
pub struct GltfExtensionHandlers {
  handlers : Array[GltfExtensionHandler]
}

///|
pub fn GltfExtensionHandlers::new(
  handlers : Array[GltfExtensionHandler],
) -> GltfExtensionHandlers {
  { handlers, }
}

///|
pub fn GltfExtensionHandlers::handlers(
  self : GltfExtensionHandlers,
) -> Array[GltfExtensionHandler] {
  self.handlers
}

///|
let gltf_extension_handlers_registry_bootstrap : Array[GltfExtensionHandler] = []

///|
priv struct GltfExtensionBootstrapState {
  mut pbr_material_handler_enabled : Bool
}

///|
let gltf_extension_bootstrap_state : GltfExtensionBootstrapState = {
  pbr_material_handler_enabled: true,
}

///|
pub struct GltfExtensionRuntimeState {
  handlers : Array[GltfExtensionHandler]
  mut pbr_material_handler_enabled : Bool
}

///|
fn GltfExtensionRuntimeState::from_bootstrap() -> GltfExtensionRuntimeState {
  let handlers : Array[GltfExtensionHandler] = []
  for handler in gltf_extension_handlers_registry_bootstrap {
    handlers.push(handler)
  }
  {
    handlers,
    pbr_material_handler_enabled: gltf_extension_bootstrap_state.pbr_material_handler_enabled,
  }
}

///|
pub let ecs_key_gltf_extension_runtime_state : @ecs.ResourceKey[
  GltfExtensionRuntimeState,
] = @ecs.register_resource(debug_name="gltf.loader.extensions.runtime_state")

///|
pub impl @app.Resource for GltfExtensionRuntimeState with fn resource() {
  ecs_key_gltf_extension_runtime_state
}

///|
pub fn gltf_extension_runtime_plugin(
  app : @app.App[@ecs.World],
) -> @app.App[@ecs.World] {
  if app.contains_resource(ecs_key_gltf_extension_runtime_state) {
    app
  } else {
    let next = app.insert_world_resource(
      ecs_key_gltf_extension_runtime_state,
      GltfExtensionRuntimeState::from_bootstrap(),
    )
    gltf_extension_handlers_registry_bootstrap.clear()
    gltf_extension_bootstrap_state.pbr_material_handler_enabled = true
    next
  }
}

///|
fn gltf_extension_runtime_state_mut_if_present() -> @ecs.ResourceMut[
  GltfExtensionRuntimeState,
]? {
  guard @app.current_world() is Some(world) else { return None }
  let state = world.get_resource_mut(ecs_key_gltf_extension_runtime_state)
  match state {
    Some(state) => Some(state)
    None => None
  }
}

///|
fn gltf_extension_runtime_handlers() -> Array[GltfExtensionHandler] {
  if gltf_extension_runtime_state_mut_if_present() is Some(state) {
    return state.peek().handlers
  }
  gltf_extension_handlers_registry_bootstrap
}

///|
pub fn gltf_register_extension_handler(handler : GltfExtensionHandler) -> Unit {
  if gltf_extension_runtime_state_mut_if_present() is Some(state) {
    state.modify(fn(value) { value.handlers.push(handler) })
  } else {
    gltf_extension_handlers_registry_bootstrap.push(handler)
  }
}

///|
pub fn gltf_extension_handlers() -> GltfExtensionHandlers {
  GltfExtensionHandlers::new(gltf_extension_runtime_handlers())
}

///|
pub fn gltf_clear_extension_handlers() -> Unit {
  if gltf_extension_runtime_state_mut_if_present() is Some(state) {
    state.modify(fn(value) { value.handlers.clear() })
  } else {
    gltf_extension_handlers_registry_bootstrap.clear()
  }
}

///|
pub fn gltf_extension_notify_animations_collected(
  asset_path : String,
  animations : Array[@asset.Handle[@animation.AnimationClip]],
  named_animations : Array[(String, @asset.Handle[@animation.AnimationClip])],
  animation_roots : Array[Int],
) -> Unit {
  for handler in gltf_extension_runtime_handlers() {
    if handler.on_animations_collected is Some(callback) {
      callback(asset_path, animations, named_animations, animation_roots)
    }
  }
}

///|
pub fn gltf_extension_notify_node_spawned(
  asset_path : String,
  node_index : Int,
  entity : @core.Entity,
  world : @ecs.World,
) -> Unit {
  for handler in gltf_extension_runtime_handlers() {
    if handler.on_node_spawned is Some(callback) {
      callback(asset_path, node_index, entity, world)
    }
  }
}

///|
pub fn gltf_extension_notify_mesh_spawned(
  asset_path : String,
  mesh_index : Int,
  primitive_index : Int,
  entity : @core.Entity,
  world : @ecs.World,
) -> Unit {
  for handler in gltf_extension_runtime_handlers() {
    if handler.on_mesh_spawned is Some(callback) {
      callback(asset_path, mesh_index, primitive_index, entity, world)
    }
  }
}

///|
pub fn gltf_extension_notify_spawn_light_directional(
  asset_path : String,
  node_index : Int,
  entity : @core.Entity,
  world : @ecs.World,
) -> Unit {
  for handler in gltf_extension_runtime_handlers() {
    if handler.on_spawn_light_directional is Some(callback) {
      callback(asset_path, node_index, entity, world)
    }
  }
}

///|
pub fn gltf_extension_notify_spawn_light_point(
  asset_path : String,
  node_index : Int,
  entity : @core.Entity,
  world : @ecs.World,
) -> Unit {
  for handler in gltf_extension_runtime_handlers() {
    if handler.on_spawn_light_point is Some(callback) {
      callback(asset_path, node_index, entity, world)
    }
  }
}

///|
pub fn gltf_extension_notify_spawn_light_spot(
  asset_path : String,
  node_index : Int,
  entity : @core.Entity,
  world : @ecs.World,
) -> Unit {
  for handler in gltf_extension_runtime_handlers() {
    if handler.on_spawn_light_spot is Some(callback) {
      callback(asset_path, node_index, entity, world)
    }
  }
}

///|
pub fn gltf_extension_notify_scene_completed(
  asset_path : String,
  scene_index : Int,
  root_entity : @core.Entity,
  world : @ecs.World,
) -> Unit {
  for handler in gltf_extension_runtime_handlers() {
    if handler.on_scene_completed is Some(callback) {
      callback(asset_path, scene_index, root_entity, world)
    }
  }
}

///|
pub fn gltf_set_pbr_material_handler_enabled(enabled : Bool) -> Unit {
  if gltf_extension_runtime_state_mut_if_present() is Some(state) {
    state.modify(fn(value) { value.pbr_material_handler_enabled = enabled })
  } else {
    gltf_extension_bootstrap_state.pbr_material_handler_enabled = enabled
  }
}

///|
pub fn gltf_pbr_material_handler_enabled() -> Bool {
  if gltf_extension_runtime_state_mut_if_present() is Some(state) {
    return state.peek().pbr_material_handler_enabled
  }
  gltf_extension_bootstrap_state.pbr_material_handler_enabled
}

///|
pub extend GltfExtensionRuntimeState with @Milky2018/mgstudio/app.Resource::{
  resource,
}
