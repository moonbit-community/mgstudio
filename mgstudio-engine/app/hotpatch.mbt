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
// Bevy source: `bevy/crates/bevy_app/src/hotpatch.rs`.

///|
pub struct HotPatchPlugin {}

///|
pub struct HotPatched {}

///|
pub struct HotPatchChanges {
  mut revision : Int
}

///|
#warnings("-unnecessary_annotation")
pub fn HotPatchPlugin::HotPatchPlugin() -> HotPatchPlugin {
  HotPatchPlugin::{ }
}

///|
#warnings("-unnecessary_annotation")
pub fn HotPatched::HotPatched() -> HotPatched {
  HotPatched::{ }
}

///|
pub fn HotPatchChanges::HotPatchChanges() -> HotPatchChanges {
  { revision: 0, }
}

///|
let hot_patch_changes_key : @ecs.ResourceKey[HotPatchChanges] = @ecs.register_resource(
  debug_name="mgstudio_app::HotPatchChanges",
)

///|
pub impl Resource for HotPatchChanges with fn resource() {
  hot_patch_changes_key
}

///|
let hot_patched_message_key : @ecs.MessageKey[HotPatched] = @ecs.register_message(
  debug_name="mgstudio_app::HotPatched",
)

///|
pub impl @ecs.Message for HotPatched with fn message() {
  hot_patched_message_key
}

///|
fn hotpatch_ensure_resource(
  world : @ecs.World,
) -> @ecs.ResourceMut[HotPatchChanges] {
  if world.get_resource(HotPatchChanges::resource()) is None {
    world.insert_resource(HotPatchChanges::resource(), HotPatchChanges())
  }
  match world.get_resource_mut(HotPatchChanges::resource()) {
    Some(state) => state
    None => abort("Missing HotPatchChanges resource")
  }
}

///|
pub fn hotpatch_mark_patched(world : @ecs.World) -> Unit {
  let state = hotpatch_ensure_resource(world)
  state.modify(fn(value) { value.revision = value.revision + 1 })
  let key = HotPatched::message()
  if !world.contains_message(key) {
    world.init_message(key)
  }
  ignore(world.send_message(key, HotPatched()))
}

///|

///|
pub fn hotpatch_plugin(app : App[@ecs.World]) -> App[@ecs.World] {
  app
  .init_resource(fn() { HotPatchChanges::HotPatchChanges() })
  .add_message(HotPatched::message())
}

///|
pub fn hotpatch_reset_runtime() -> Unit {
  app_runtime_reset()
}

///|
pub fn hotpatch_restart_runtime() -> Unit {
  app_runtime_reset()
}

///|
pub extend HotPatchChanges with Resource::{resource}

///|
pub extend HotPatched with @Milky2018/mgstudio/ecs.Message::{message}
