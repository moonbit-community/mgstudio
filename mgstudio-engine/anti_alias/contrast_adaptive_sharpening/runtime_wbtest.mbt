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
struct CasTestCamera {}

///|
let cas_test_camera_key : @ecs.ComponentKey[CasTestCamera] = @ecs.register_component(
  debug_name="anti_alias.cas.test_camera",
)

///|
#warnings("-unnecessary_annotation")
fn cas_test_spawn_camera(world : @ecs.World) -> @core.Entity {
  let entity = world.spawn_empty()
  try! world.set_by_key(entity, cas_test_camera_key, CasTestCamera::{  })
  entity
}

///|
test "anti_alias/cas: runtime state counts camera-only CAS components" {
  let lifecycle_world_30_0 = @ecs.World::new()
  defer lifecycle_world_30_0.close()
  let app = @app.App::new(lifecycle_world_30_0).add_plugins(
    CasPlugin::CasPlugin(),
  )
  cas_register_camera_component_key(app.world(), cas_test_camera_key)
  let camera_entity = cas_test_spawn_camera(app.world())
  let non_camera_entity = app.world().spawn_empty()
  try! app
  .world()
  .set_by_key(
    camera_entity,
    ContrastAdaptiveSharpening::component(),
    ContrastAdaptiveSharpening(),
  )
  try! app
  .world()
  .set_by_key(
    non_camera_entity,
    ContrastAdaptiveSharpening::component(),
    ContrastAdaptiveSharpening(),
  )
  let app = app.update()
  let runtime = app.world().get_resource(ecs_key_cas_runtime_state).unwrap()
  debug_inspect(runtime.enabled_camera_count, content="1")
  debug_inspect(runtime.active_camera_count, content="1")
  debug_inspect(runtime.denoise_camera_count, content="0")
  debug_inspect(
    cas_node_enabled_for_entity(app.world(), camera_entity),
    content="true",
  )
  debug_inspect(
    cas_node_enabled_for_entity(app.world(), non_camera_entity),
    content="false",
  )
}

///|
test "anti_alias/cas: RenderWorld owns GPU state and common pipeline ids" {
  let lifecycle_world = @ecs.World::new()
  defer lifecycle_world.close()
  let app = @app.App::new(lifecycle_world)
    .add_plugins(@render.RenderPlugin::RenderPlugin())
    .add_plugins(CasPlugin::CasPlugin())
  let render_world = app.sub_app(RenderApp).world()
  let resources = render_world
    .get_resource(cas_gpu_resources_resource_key)
    .unwrap()
  let pipeline_cache = @render_resource.PipelineCache::new()
  let plain = cas_pipeline_id(
    resources,
    pipeline_cache,
    @wgpu.TEXTURE_FORMAT_RGBA8_UNORM,
    false,
  )
  let plain_again = cas_pipeline_id(
    resources,
    pipeline_cache,
    @wgpu.TEXTURE_FORMAT_RGBA8_UNORM,
    false,
  )
  let denoise = cas_pipeline_id(
    resources,
    pipeline_cache,
    @wgpu.TEXTURE_FORMAT_RGBA8_UNORM,
    true,
  )

  inspect(plain.id() == plain_again.id(), content="true")
  inspect(plain.id() != denoise.id(), content="true")
  inspect(pipeline_cache.queued_pipeline_count(), content="2")
}
