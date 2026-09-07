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
// Bevy source: `bevy/crates/bevy_camera_controller/src/lib.rs`.
// Canonical camera-controller plugin set for mgstudio examples/tools.

///|
pub struct CameraControllerPlugins {}

///|
#warnings("-unnecessary_annotation")
pub fn CameraControllerPlugins::CameraControllerPlugins() -> CameraControllerPlugins {
  CameraControllerPlugins::{ }
}

///|
pub fn CameraControllerPlugins::build() -> @app.PluginGroupBuilder[@ecs.World] {
  @app.PluginGroupBuilder::start_named("CameraControllerPlugins")
  .add(FreeCameraPlugin::FreeCameraPlugin())
  .add(PanCameraPlugin::PanCameraPlugin())
}

///|
pub impl @app.Plugin for CameraControllerPlugins with fn name(_self) {
  "mgstudio.camera_controller.CameraControllerPlugins"
}

///|
pub impl @app.Plugin for CameraControllerPlugins with fn build(_self, app) {
  app.add_plugins(CameraControllerPlugins::build())
}

///|
pub fn camera_controller_plugins() -> CameraControllerPlugins {
  CameraControllerPlugins()
}

///|
pub extend CameraControllerPlugins with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  cleanup,
  is_unique,
}
