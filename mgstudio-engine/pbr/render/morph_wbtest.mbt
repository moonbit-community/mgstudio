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
test "morph descriptor indices remain stable and reuse retired slots" {
  let world = @ecs.World::new()
  defer world.close()
  let first = world.spawn()
  let second = world.spawn()
  let third = world.spawn()
  let indices = MorphIndices::new()

  let first_initial = indices.track_current_entity(first)
  let second_initial = indices.track_current_entity(second)
  morph_indices_swap_and_reset(indices)

  let second_reordered = indices.track_current_entity(second)
  let first_reordered = indices.track_current_entity(first)
  indices.sweep_descriptor_indices()
  morph_indices_swap_and_reset(indices)

  indices.track_current_entity(second) |> ignore
  indices.sweep_descriptor_indices()
  morph_indices_swap_and_reset(indices)

  let third_reused = indices.track_current_entity(third)

  debug_inspect(first_initial, content="0")
  debug_inspect(second_initial, content="1")
  debug_inspect(second_reordered, content="1")
  debug_inspect(first_reordered, content="0")
  debug_inspect(third_reused, content="0")
}
