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
// Bevy source: `bevy/crates/bevy_post_process/src/effect_stack/mod.rs`.

///|
const EFFECT_STACK_PLUGIN_NAME : String = "mgstudio.post_process.effect_stack.EffectStackPlugin"

///|
pub struct EffectStackPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn EffectStackPlugin::EffectStackPlugin() -> EffectStackPlugin {
  EffectStackPlugin::{ }
}

///|
pub impl @app.Plugin for EffectStackPlugin with fn name(_self) {
  EFFECT_STACK_PLUGIN_NAME
}

///|
pub impl @app.Plugin for EffectStackPlugin with fn build(_self, app) {
  effect_stack_plugin(app)
}

///|
pub fn effect_stack_build_chromatic_aberration_uniform(
  settings : ChromaticAberration,
) -> ChromaticAberrationUniform {
  ChromaticAberrationUniform::from_settings(settings)
}

///|
pub fn effect_stack_build_vignette_uniform(
  settings : Vignette,
) -> VignetteUniform {
  VignetteUniform::from_settings(settings)
}

///|
pub extend EffectStackPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
