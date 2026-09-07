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
// Bevy source: `bevy/crates/bevy_ui_render/src/color_space.rs`.
pub(all) enum UiAntiAlias {
  Off
  On
} derive(Eq, Debug, ToJson, FromJson)

///|
pub let ecs_key_ui_anti_alias : @ecs.ComponentKey[UiAntiAlias] = @ecs.register_component(
  debug_name="ui.ui_anti_alias",
)

///|
pub impl @ecs.Component for UiAntiAlias with fn component() {
  ecs_key_ui_anti_alias
}

///|
pub extend UiAntiAlias with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend UiAntiAlias with @json.FromJson::{from_json}

///|
pub extend UiAntiAlias with Debug::{to_repr}

///|
pub extend UiAntiAlias with Eq::{not_equal, equal}

///|
pub extend UiAntiAlias with ToJson::{to_json}
