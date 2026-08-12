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
fn fxaa_test_spawn_camera(world : @ecs.World) -> @core.Entity {
  let entity = world.spawn_empty()
  try! world.set_by_key(entity, @camera_camera.ecs_key_camera, Camera())
  entity
}

///|
test "anti_alias/fxaa: runtime state counts only camera entities with Fxaa" {
  let lifecycle_world_26_0 = @ecs.World::new()
  defer lifecycle_world_26_0.close()
  let app = @app.App::new(lifecycle_world_26_0).add_plugins(
    FxaaPlugin::FxaaPlugin(),
  )
  let camera_entity = fxaa_test_spawn_camera(app.world())
  let disabled_camera_entity = fxaa_test_spawn_camera(app.world())
  let non_camera_entity = app.world().spawn_empty()
  try! app
  .world()
  .set_by_key(camera_entity, ecs_key_fxaa, Fxaa::Fxaa().with_enabled(true))
  try! app
  .world()
  .set_by_key(
    disabled_camera_entity,
    ecs_key_fxaa,
    Fxaa::Fxaa().with_enabled(false),
  )
  try! app
  .world()
  .set_by_key(non_camera_entity, ecs_key_fxaa, Fxaa::Fxaa().with_enabled(true))
  let app = app.update()
  let runtime = app.world().get_resource(ecs_key_fxaa_runtime_state).unwrap()
  debug_inspect(runtime.enabled_camera_count, content="1")
}

///|
test "anti_alias/fxaa: node requires camera component and enabled=true" {
  let world = @ecs.World::new()
  defer world.close()
  let camera_entity = fxaa_test_spawn_camera(world)
  let non_camera_entity = world.spawn_empty()
  try! world.set_by_key(
    camera_entity,
    ecs_key_fxaa,
    Fxaa::Fxaa().with_enabled(false),
  )
  try! world.set_by_key(
    non_camera_entity,
    ecs_key_fxaa,
    Fxaa::Fxaa().with_enabled(true),
  )
  debug_inspect(fxaa_node_enabled(world, camera_entity), content="false")
  debug_inspect(fxaa_node_enabled(world, non_camera_entity), content="false")
  try! (world.replace(
    camera_entity,
    ecs_key_fxaa,
    Fxaa::Fxaa().with_enabled(true),
  )
  |> ignore)
  debug_inspect(fxaa_node_enabled(world, camera_entity), content="true")
}

///|
test "anti_alias/fxaa: RenderWorld owns GPU state and common pipeline ids" {
  let lifecycle_world = @ecs.World::new()
  defer lifecycle_world.close()
  let app = @app.App::new(lifecycle_world)
    .add_plugins(@render.RenderPlugin::RenderPlugin())
    .add_plugins(FxaaPlugin::FxaaPlugin())
  let render_world = app.sub_app(RenderApp).world()
  let resources = render_world
    .get_resource(fxaa_gpu_resources_resource_key)
    .unwrap()
  let pipeline_cache = @render_resource.PipelineCache::new()
  let high = fxaa_pipeline_id(
    resources,
    pipeline_cache,
    @wgpu.TEXTURE_FORMAT_RGBA8_UNORM,
    High,
    High,
  )
  let high_again = fxaa_pipeline_id(
    resources,
    pipeline_cache,
    @wgpu.TEXTURE_FORMAT_RGBA8_UNORM,
    High,
    High,
  )
  let ultra = fxaa_pipeline_id(
    resources,
    pipeline_cache,
    @wgpu.TEXTURE_FORMAT_RGBA8_UNORM,
    Ultra,
    High,
  )

  inspect(high.id() == high_again.id(), content="true")
  inspect(high.id() != ultra.id(), content="true")
  inspect(pipeline_cache.queued_pipeline_count(), content="2")
}
