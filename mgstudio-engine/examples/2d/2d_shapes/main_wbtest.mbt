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
test "examples 2d shapes: scheduled update queues visible 2d draw items" {
  let lifecycle_world_15_0 = @ecs.World::new()
  defer lifecycle_world_15_0.close()
  let mut app = @app.App::new(lifecycle_world_15_0)
    .add_plugins(@mgstudio.DefaultPlugins::DefaultPlugins())
    .add_plugins(
      @sprite_render_mesh2d_wireframe2d.Wireframe2dPlugin::Wireframe2dPlugin(),
    )
    .add_systems_param3(Startup, setup)

  app = app.update()

  let world = app.world()
  let camera_query : @ecs.Query[
    @ecs.Read[@camera_components2d.Camera2d],
    @ecs.All,
  ] = @ecs.query(world)
  let mesh_query : @ecs.Query[@ecs.Read[@mesh.Mesh2d], @ecs.All] = @ecs.query(
    world,
  )
  debug_inspect(camera_query.count(), content="1")
  debug_inspect(mesh_query.count() > 0, content="true")
  debug_inspect(
    @sprite_render.render2d_diagnostic_prepared_camera_count(world) > 0,
    content="true",
  )
  debug_inspect(
    @sprite_render.render2d_diagnostic_queued_draw_item_count(world) > 0,
    content="true",
  )
}
