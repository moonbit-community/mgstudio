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
// Bevy source: `bevy/crates/bevy_post_process/src/lib.rs`.
// Root runtime boundary for the stable `Milky2018/mgstudio/post_process` API.

///|
pub const POST_PROCESS_RUNTIME_ROOT : String = "Milky2018/mgstudio/post_process"

///|
const POST_PROCESS_PLUGIN_NAME : String = "mgstudio.post_process.PostProcessPlugin"

///|
pub struct PostProcessPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn PostProcessPlugin::PostProcessPlugin() -> PostProcessPlugin {
  PostProcessPlugin::{ }
}

///|
pub impl @app.Plugin for PostProcessPlugin with fn name(_self) {
  POST_PROCESS_PLUGIN_NAME
}

///|
pub impl @app.Plugin for PostProcessPlugin with fn build(_self, app) {
  post_process_plugin(app)
}

///|
pub fn register_post_process_required_components(
  world : @ecs.World,
) -> Unit raise @ecs.RequiredComponentsError {
  world.register_required_components_with(
    ecs_key_bloom,
    @camera_hdr.ecs_key_hdr,
    fn() { Hdr() },
  )
}

///|
pub fn ensure_post_process_required_components(world : @ecs.World) -> Unit {
  register_post_process_required_components(world) catch {
    DuplicateRegistration(_, _) => ()
    ArchetypeExists(component_id) =>
      abort(
        "PostProcessPlugin required-component registration ran too late for component \{component_id}",
      )
    CyclicRequirement(requiree, required) =>
      abort(
        "PostProcessPlugin required-component cycle detected: \{requiree} -> \{required}",
      )
  }
}

///|
pub fn post_process_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  register_embedded_wgsl_sources()
  ensure_post_process_required_components(app.world())
  let next = app
    .add_plugins(
      @post_process_effect_stack.EffectStackPlugin::EffectStackPlugin(),
    )
    .add_plugins(@post_process_motion_blur.MotionBlurPlugin::MotionBlurPlugin())
    .add_plugins(@post_process_bloom.BloomPlugin::BloomPlugin())
    .add_plugins(
      @post_process_auto_exposure.AutoExposurePlugin::AutoExposurePlugin(),
    )
  @render.try_with_render_app(next, fn(sub_app) {
    if sub_app.world().get_resource(ecs_key_custom_post_process3d_pipeline)
      is None {
      sub_app
      .world()
      .insert_resource(
        ecs_key_custom_post_process3d_pipeline,
        CustomPostProcess3dPipeline(),
      )
    }
    sub_app
  })
}

///|
pub fn post_process_effect_count(
  bloom : Bloom?,
  vignette : Vignette?,
  motion_blur : MotionBlur?,
  chromatic_aberration : ChromaticAberration?,
  msaa_writeback : MsaaWriteback?,
) -> Int {
  let mut count = 0
  if bloom is Some(_) {
    count = count + 1
  }
  if vignette is Some(_) {
    count = count + 1
  }
  if motion_blur is Some(_) {
    count = count + 1
  }
  if chromatic_aberration is Some(_) {
    count = count + 1
  }
  match msaa_writeback {
    Some(Off) => ()
    Some(Auto) | Some(Always) => count = count + 1
    None => ()
  }
  count
}

///|
pub extend PostProcessPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
