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
test "winit: runner keeps event loop alive for logical windows awaiting host creation" {
  let world = @ecs.World::new()
  defer world.close()
  debug_inspect(runner_has_logical_windows(world), content="false")

  let entity = world.spawn()
  try! (world.entity_mut(entity).insert_component(@window.Window::Window())
  |> ignore)

  debug_inspect(runner_has_logical_windows(world), content="true")
}

///|
test "winit: runner excludes closing windows before releasing their surfaces" {
  let world = @ecs.World::new()
  defer world.close()
  let entity = world.spawn()
  let entry = @window.WindowHostEntry::new(entity, 17)
  debug_inspect(runner_host_entry_is_closing(world, entry), content="false")
  try! (world.entity_mut(entity).insert_component(@window.ClosingWindow::{  })
  |> ignore)
  debug_inspect(runner_host_entry_is_closing(world, entry), content="true")
}
