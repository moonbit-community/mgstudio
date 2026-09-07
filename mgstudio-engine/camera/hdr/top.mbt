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
// Bevy source: `bevy/crates/bevy_camera/src/components.rs::Hdr`.

///|
pub struct Hdr {} derive(Eq, Debug, ToJson, FromJson)

///|
#warnings("-unnecessary_annotation")
pub fn Hdr::Hdr() -> Hdr {
  Hdr::{ }
}

///|
pub let ecs_key_hdr : @ecs.ComponentKey[Hdr] = @ecs.register_component(
  debug_name="mgstudio.camera.Hdr",
)

///|
pub impl @ecs.Component for Hdr with fn component() {
  ecs_key_hdr
}

///|
pub extend Hdr with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend Hdr with @json.FromJson::{from_json}

///|
pub extend Hdr with Debug::{to_repr}

///|
pub extend Hdr with Eq::{not_equal, equal}

///|
pub extend Hdr with ToJson::{to_json}
