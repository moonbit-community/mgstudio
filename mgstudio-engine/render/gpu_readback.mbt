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
// Bevy source: `bevy/crates/bevy_render/src/gpu_readback.rs`.

///|
pub fn screenshot_capture_surface_request(world : @ecs.World) -> Int {
  @render_view_window.screenshot_capture_surface_request(world)
}

///|
pub fn screenshot_capture_surface_target_request(
  world : @ecs.World,
  target_id~ : Int,
) -> Int {
  @render_view_window.screenshot_capture_surface_target_request(
    world,
    target_id~,
  )
}

///|
pub fn screenshot_capture_texture_request(
  world : @ecs.World,
  texture_id~ : Int,
) -> Int {
  @render_view_window.screenshot_capture_texture_request(world, texture_id~)
}

///|
pub fn screenshot_take_capture_result(
  world : @ecs.World,
  capture_id : Int,
) -> @renderer.ScreenshotCaptureResult? {
  @render_view_window.screenshot_take_capture_result(world, capture_id)
}

///|
pub fn screenshot_capture_texture_sync(
  world : @ecs.World,
  texture_id~ : Int,
) -> @renderer.ScreenshotCaptureResult? {
  @render_view_window.screenshot_capture_texture_sync(world, texture_id~)
}

///|
pub fn screenshot_parity_capture_completed(world : @ecs.World) -> Bool {
  @render_view_window.screenshot_parity_capture_completed(world)
}
