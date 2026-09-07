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
pub let ecs_key_scene_root : @ecs.ComponentKey[SceneRoot] = @ecs.register_component(
  debug_name="scene.scene_root",
)

///|
pub let ecs_key_world_asset_root : @ecs.ComponentKey[WorldAssetRoot] = @ecs.register_component(
  debug_name="scene.world_asset_root",
)

///|
pub let ecs_key_scene_instance : @ecs.ComponentKey[SceneInstance] = @ecs.register_component(
  debug_name="scene.scene_instance",
)

///|
pub let event_key_scene_instance_ready : @ecs.EventKey[SceneInstanceReady] = @ecs.register_event(
  debug_name="scene.scene_instance_ready",
)

///|
pub impl @ecs.Component for SceneRoot with fn component() {
  ecs_key_scene_root
}

///|
pub impl @ecs.Component for WorldAssetRoot with fn component() {
  ecs_key_world_asset_root
}

///|
pub impl @ecs.Component for SceneInstance with fn component() {
  ecs_key_scene_instance
}

///|
pub impl @ecs.TriggerEvent for SceneInstanceReady with fn observer_event() {
  event_key_scene_instance_ready
}

///|
pub impl @ecs.TriggerEvent for SceneInstanceReady with fn observer_entity(self) {
  self.entity
}

///|
pub impl @ecs.TriggerEvent for SceneInstanceReady with fn set_observer_entity(
  self,
  entity,
) {
  { ..self, entity: Some(entity), }
}

///|
pub impl @ecs.TriggerEvent for SceneInstanceReady with fn auto_propagate(_self) {
  false
}

///|
pub impl @ecs.TriggerEvent for SceneInstanceReady with fn debug_name() {
  "SceneInstanceReady"
}

///|
priv struct SceneEcsRuntimeState {
  mut component_metadata_installed : Bool
}

///|
let scene_ecs_runtime_state : SceneEcsRuntimeState = {
  component_metadata_installed: false,
}

///|
pub fn scene_install_component_metadata() -> Unit {
  if scene_ecs_runtime_state.component_metadata_installed {
    return
  }
  ignore(
    @ecs.component_metadata_builder(ecs_key_scene_root)
    .on_insert(scene_root_on_insert)
    .on_replace(scene_root_on_replace)
    .on_remove(scene_root_on_remove)
    .require_with(@transform.ecs_key_transform, fn() {
      @transform.Transform::identity()
    })
    .require_with(@visibility.ecs_key_visibility, fn() { Inherited }),
  )
  ignore(
    @ecs.component_metadata_builder(ecs_key_world_asset_root)
    .on_insert(scene_root_on_insert)
    .on_replace(scene_root_on_replace)
    .on_remove(scene_root_on_remove)
    .require_with(@transform.ecs_key_transform, fn() {
      @transform.Transform::identity()
    })
    .require_with(@visibility.ecs_key_visibility, fn() { Inherited }),
  )
  ignore(
    @ecs.component_metadata_builder(ecs_key_scene_instance).on_remove(
      scene_instance_on_remove,
    ),
  )
  scene_ecs_runtime_state.component_metadata_installed = true
}

///|
pub extend SceneInstance with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend SceneInstanceReady with @Milky2018/mgstudio/ecs.TriggerEvent::{
  debug_name,
  observer_event,
  observer_entity,
  auto_propagate,
  set_observer_entity,
}

///|
pub extend SceneRoot with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend WorldAssetRoot with @Milky2018/mgstudio/ecs.Component::{component}
