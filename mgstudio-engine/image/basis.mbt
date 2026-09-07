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
// Bevy source: `bevy/crates/bevy_image/src/basis.rs`.

///|
pub(all) enum BasisContainer {
  Basis
  Ktx2Basis
} derive(Eq)

///|
pub fn image_is_basis_extension(extension : String) -> Bool {
  extension == "basis"
}

///|
pub fn basis_requires_transcode(container : BasisContainer) -> Bool {
  match container {
    Basis => true
    Ktx2Basis => false
  }
}

///|
pub extend BasisContainer with Eq::{not_equal, equal}
