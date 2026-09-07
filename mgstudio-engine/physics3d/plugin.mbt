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
pub struct Physics3dPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn Physics3dPlugin::Physics3dPlugin() -> Physics3dPlugin {
  Physics3dPlugin::{ }
}

///|
pub impl @app.Plugin for Physics3dPlugin with fn name(_self) {
  "mgstudio.physics3d.Physics3dPlugin"
}

///|
pub impl @app.Plugin for Physics3dPlugin with fn build(_self, app) {
  physics3d_plugin(app)
}

///|
pub extend Physics3dPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
