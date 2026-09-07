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
// Bevy source: `bevy/crates/bevy_ui/src/focus.rs`.
pub(all) enum FocusPolicy {
  Block
  Pass
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn FocusPolicy::default() -> FocusPolicy {
  Pass
}

///|
pub extend FocusPolicy with @json.FromJson::{from_json}

///|
pub extend FocusPolicy with Debug::{to_repr}

///|
pub extend FocusPolicy with Eq::{not_equal, equal}

///|
pub extend FocusPolicy with ToJson::{to_json}
