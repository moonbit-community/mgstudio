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
// Bevy source: `bevy/crates/bevy_camera/src/components.rs::CompositingSpace`.

///|
pub(all) enum CompositingSpace {
  Srgb
  Linear
  Oklab
} derive(Eq, Hash, Debug, ToJson, FromJson)

///|
pub let ecs_key_compositing_space : @ecs.ComponentKey[CompositingSpace] = @ecs.register_component(
  debug_name="mgstudio.camera.CompositingSpace",
)

///|
pub impl @ecs.Component for CompositingSpace with fn component() {
  ecs_key_compositing_space
}

///|
pub extend CompositingSpace with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend CompositingSpace with @json.FromJson::{from_json}

///|
pub extend CompositingSpace with Debug::{to_repr}

///|
pub extend CompositingSpace with Eq::{not_equal, equal}

///|
pub extend CompositingSpace with Hash::{hash, hash_combine}

///|
pub extend CompositingSpace with ToJson::{to_json}
