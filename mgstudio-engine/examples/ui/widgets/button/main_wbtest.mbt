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
fn seed_ui_context(world : @ecs.World) -> Unit {
  let mut camera_entity : @core.Entity? = None
  world.for_each_component(@camera_camera.ecs_key_camera, fn(entity, _camera) {
    if camera_entity is None {
      camera_entity = Some(entity)
    }
  })
  @ui.get_ui_context_resource(world).insert(
    @ui.UiContext::new(
      @asset.Handle::new(1),
      @math.Vec2::new(0.0F, 0.0F),
      @math.Vec2::new(1280.0F, 720.0F),
      camera_entity,
      @transform.Transform::identity(),
      1.0F,
      None,
      false,
    ),
  )
}

///|
fn seed_primary_window(world : @ecs.World) -> Unit {
  let entity = world.spawn()
  let window = @window.Window::Window()
  window.resolution.set_physical_resolution(1280, 720)
  window.resolution.set_scale_factor(1.0F)
  try! (world.entity_mut(entity).insert_component(window) |> ignore)
  try! (world.entity_mut(entity).insert_component(@window.PrimaryWindow::{  })
  |> ignore)
}

///|
fn run_ui_extract_pipeline(world : @ecs.World) -> Unit {
  @ui.ui_propagate_target_cameras_system(world)
  @text.ui_text_sync_ecs_system(world)
  @ui.ui_image_content_size_system(world)
  @ui.ui_layout_system(world)
  @ui.ui_clip_system(world)
  @ui.ui_stack_system(world)
  @ui_render.ui_render_extract_system(world)
  @sprite_render.render_extract_system_ecs(world)
  @sprite_render.render_prepare_system(world)
  @sprite_render.render_queue_system(world)
}

///|
test "examples ui button: seeded ui context produces queued ui draw items" {
  let lifecycle_world_62_0 = @ecs.World::new()
  defer lifecycle_world_62_0.close()
  let app = @app.App::new(lifecycle_world_62_0).add_plugins(
    @mgstudio.DefaultPlugins::DefaultPlugins(),
  )
  let world = app.world()
  @sprite_render.init_render_state_system(world)

  setup(world)
  seed_ui_context(world)

  let camera_count = Ref(0)
  world.for_each_component(@camera_components2d.ecs_key_camera2d, fn(
    _entity,
    _camera,
  ) {
    camera_count.val = camera_count.val + 1
  })
  debug_inspect(camera_count.val, content="1")
  let camera_query : @ecs.Query[
    @ecs.Read[@camera_components2d.Camera2d],
    @ecs.All,
  ] = @ecs.query(world)
  debug_inspect(camera_query.count(), content="1")

  run_ui_extract_pipeline(world)

  debug_inspect(
    @sprite_render.render2d_prepared_camera_count(world),
    content="Some(1)",
  )
  debug_inspect(
    @sprite_render.render2d_queued_draw_item_count(world),
    content="Some(2)",
  )
}

///|
test "examples ui button: runtime ui context also produces queued ui draw items" {
  let lifecycle_world_99_0 = @ecs.World::new()
  defer lifecycle_world_99_0.close()
  let app = @app.App::new(lifecycle_world_99_0).add_plugins(
    @mgstudio.DefaultPlugins::DefaultPlugins(),
  )
  let world = app.world()
  @sprite_render.init_render_state_system(world)
  seed_primary_window(world)
  setup(world)

  @ui.ui_update_context_system(world)
  debug_inspect(
    @ui.get_ui_context_resource(world).get().unwrap().camera_entity is Some(_),
    content="true",
  )

  run_ui_extract_pipeline(world)

  debug_inspect(
    @sprite_render.render2d_prepared_camera_count(world),
    content="Some(1)",
  )
  debug_inspect(
    @sprite_render.render2d_queued_draw_item_count(world),
    content="Some(2)",
  )
}

///|
test "examples ui button: scheduled update queues ui draw items" {
  let lifecycle_world_127_0 = @ecs.World::new()
  defer lifecycle_world_127_0.close()
  let mut app = @app.App::new(lifecycle_world_127_0)
    .add_plugins(@mgstudio.DefaultPlugins::DefaultPlugins())
    .add_systems_world(Startup, setup)
  app = app.update()

  let world = app.world()
  let button_entities : Array[@core.Entity] = []
  try! world
  .query_entities_filtered(@ecs.With::new(@ui.ecs_key_button))
  .view(fn(_query_entity, entity) { button_entities.push(entity) })
  let layout = try! world
    .get_by_key(button_entities[0], @ui.ecs_key_ui_layout)
    .unwrap()
  let layout_size = layout.rect.size()
  debug_inspect(
    @sprite_render.render2d_diagnostic_prepared_camera_count(world),
    content="1",
  )
  debug_inspect(
    @sprite_render.render2d_diagnostic_queued_draw_item_count(world) > 0,
    content="true",
  )
  debug_inspect(
    @ui.get_ui_context_resource(world).get().unwrap().camera_entity is Some(_),
    content="true",
  )
  debug_inspect(layout_size.x > 0.0F && layout_size.y > 0.0F, content="true")
}
