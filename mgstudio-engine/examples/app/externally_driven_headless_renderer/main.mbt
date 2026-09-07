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
priv struct CaptureState {
  mut target : @asset.Handle[@asset.Image]?
  mut frame : Int
}

///|
let capture_state_resource_key : @ecs.ResourceKey[CaptureState] = @ecs.register_resource(
  debug_name="examples.app.externally_driven_headless_renderer.CaptureState",
)

///|
impl @app.Resource for CaptureState with fn resource() {
  capture_state_resource_key
}

///|
fn setup(world : @ecs.World) -> Unit {
  let target = @sprite_render.render2d_create_render_target_ecs(
    world, 500, 500, false,
  )
  if world.get_resource_mut(capture_state_resource_key) is Some(state) {
    state.modify(fn(value) { value.target = Some(target) })
  }

  // Keep minimal scene entities on the ECS world path until render3d ECS
  // bundle/runtime parity lands.
  let scene_entity = world.spawn_empty()
  try! world.set_by_key(
    scene_entity,
    @transform.ecs_key_transform,
    @transform.Transform::from_xyz(0.0F, 0.0F, -5.0F),
  )

  try! (world.spawn_bundle(
    (
      @camera_components2d.Camera2d::Camera2d(),
      @camera_camera.Camera::Camera().with_order(-1),
      @transform.Transform::identity(),
    ),
  )
  |> ignore)

  // Keep a visible camera on screen for web runtime.
  try! (world.spawn_bundle(
    (
      @camera_components2d.Camera2d::Camera2d(),
      @camera_camera.Camera::Camera(),
      @transform.Transform::identity(),
    ),
  )
  |> ignore)
}

///|
fn capture_system(
  state : @app.ResMut[CaptureState],
  app_exit : @ecs.MessageWriter[@app.AppExit],
) -> Unit {
  let capture = state.modify(fn(value) {
    match value.target {
      Some(target) => {
        let frame = value.frame
        value.frame = value.frame + 1
        Some((target, frame))
      }
      None => None
    }
  })
  guard capture is Some((target, frame)) else { return }
  if frame < 10 {
    let path = "test_images/screenshot\{frame.to_string()}.png"
    @asset.asset_save_texture_png(target, path)
  }
  if frame + 1 >= 12 {
    ignore(app_exit.write(Success))
  }
}

///|
fn raw_handle_for_host(
  world : @ecs.World,
  host_window : @window.HostWindow,
) -> @window.RawHandleWrapper? {
  for entry in @window.window_host_entries(world) {
    if entry.host_window == host_window {
      return try! world.get_by_key(
        entry.entity,
        @window.ecs_key_raw_handle_wrapper,
      )
    }
  }
  None
}

///|
fn externally_driven_runner_builder(
  app : @app.App[@ecs.World],
) -> @app.RunnerFn {
  fn() {
    guard @window.window_ensure_primary_host(app.world()) is Some(window) else {
      return
    }
    let raw_handle = match raw_handle_for_host(app.world(), window) {
      Some(handle) => handle
      None => return
    }
    let surface = @render_view_window.create_surface_for_world(
      app.world(),
      raw_handle,
    )
    let width = @window.host_window_get_width(window)
    let height = @window.host_window_get_height(window)
    @render_view_window.configure_surface_for_world(
      app.world(),
      surface~,
      width~,
      height~,
    )

    let mut runtime_app = app.run_startup()
    for _ in 0..<120 {
      @window.window_poll_host_events(runtime_app.world())
      ignore(
        @render_view_window.begin_frame_for_world(runtime_app.world(), surface),
      )
      runtime_app = runtime_app.update()
      if runtime_app.should_exit() is Some(_) {
        break
      }
      if @window.host_window_should_close(window) {
        break
      }
    }
    @window.host_window_request_close(window)
  }
}

///|
fn main {
  @app.App::new(@ecs.World::new())
  .add_plugins(@mgstudio.DefaultPlugins::DefaultPlugins())
  .insert_resource(CaptureState::{ target: None, frame: 0, })
  .add_systems_world(Startup, setup)
  .add_systems_param2(Update, capture_system)
  .set_runner(externally_driven_runner_builder)
  .run()
}
