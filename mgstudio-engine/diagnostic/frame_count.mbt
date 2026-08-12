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
pub type FrameCount = @frame_count.FrameCount

///|
pub type FrameCountPlugin = @frame_count.FrameCountPlugin

///|
pub fn frame_count_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  @frame_count.frame_count_plugin(app)
}

///|
pub fn frame_count_plugin_with(
  app : @app.App[@ecs.World],
  plugin : FrameCountPlugin,
) -> @app.App[@ecs.World] {
  @frame_count.frame_count_plugin_with(app, plugin)
}

///|
pub fn update_frame_count(frame_count : @app.ResMut[FrameCount]) -> Unit {
  @frame_count.update_frame_count(frame_count)
}
