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
fn taa_test_spawn_camera(world : @ecs.World) -> @core.Entity {
  let entity = world.spawn_empty()
  try! world.set_by_key(entity, @camera_camera.ecs_key_camera, Camera())
  entity
}

///|
test "anti_alias/taa: runtime state tracks camera-only and reset count" {
  let lifecycle_world_26_0 = @ecs.World::new()
  defer lifecycle_world_26_0.close()
  let app = @app.App::new(lifecycle_world_26_0).add_plugins(
    TemporalAntiAliasPlugin::TemporalAntiAliasPlugin(),
  )
  let camera_entity = taa_test_spawn_camera(app.world())
  let non_camera_entity = app.world().spawn_empty()
  try! app
  .world()
  .set_by_key(
    camera_entity,
    ecs_key_temporal_anti_aliasing,
    TemporalAntiAliasing::new(true),
  )
  try! app
  .world()
  .set_by_key(
    non_camera_entity,
    ecs_key_temporal_anti_aliasing,
    TemporalAntiAliasing::new(true),
  )
  let app = app.update()
  let runtime = app
    .world()
    .get_resource(ecs_key_temporal_anti_alias_runtime_state)
    .unwrap()
  let camera_taa = try! app
    .world()
    .get_by_key(camera_entity, ecs_key_temporal_anti_aliasing)
    .unwrap()
  debug_inspect(runtime.enabled_camera_count, content="1")
  debug_inspect(runtime.reset_requested_count, content="1")
  debug_inspect(camera_taa.reset, content="false")
}

///|
test "anti_alias/taa: plugin registers embedded wgsl source" {
  let lifecycle_world_61_0 = @ecs.World::new()
  defer lifecycle_world_61_0.close()
  let _app = @app.App::new(lifecycle_world_61_0).add_plugins(
    TemporalAntiAliasPlugin::TemporalAntiAliasPlugin(),
  )
  let source = match
    @shader_source.embedded_shader_source("anti_alias/taa/taa.wgsl") {
    Some(source) => source
    None => ""
  }
  debug_inspect(source.contains("fn taa(@location(0) uv"), content="true")
}

///|
test "anti_alias/taa: required components mirror Bevy camera prerequisites" {
  let lifecycle_world_74_0 = @ecs.World::new()
  defer lifecycle_world_74_0.close()
  let app = @app.App::new(lifecycle_world_74_0).add_plugins(
    TemporalAntiAliasPlugin::TemporalAntiAliasPlugin(),
  )
  let entity = app.world().spawn_empty()
  try! app
  .world()
  .set_by_key(entity, ecs_key_temporal_anti_aliasing, TemporalAntiAliasing())
  debug_inspect(
    try! app.world().contains_by_key(entity, ecs_key_temporal_jitter),
    content="true",
  )
  debug_inspect(
    try! app.world().contains_by_key(entity, ecs_key_mip_bias),
    content="true",
  )
  debug_inspect(
    try! app
    .world()
    .contains_by_key(entity, @core_pipeline.ecs_key_depth_prepass),
    content="true",
  )
  debug_inspect(
    try! app
    .world()
    .contains_by_key(entity, @core_pipeline.ecs_key_motion_vector_prepass),
    content="true",
  )
}

///|
test "anti_alias/taa: prepare_taa_jitter follows Bevy Halton sequence" {
  let lifecycle_world_105_0 = @ecs.World::new()
  defer lifecycle_world_105_0.close()
  let app = @app.App::new(lifecycle_world_105_0)
    .add_plugins(@frame_count.FrameCountPlugin::FrameCountPlugin())
    .add_plugins(TemporalAntiAliasPlugin::TemporalAntiAliasPlugin())
  let entity = taa_test_spawn_camera(app.world())
  try! app
  .world()
  .set_by_key(entity, @camera_components3d.ecs_key_camera3d, Camera3d())
  try! app
  .world()
  .set_by_key(entity, ecs_key_temporal_anti_aliasing, TemporalAntiAliasing())
  let app = app.update().update().update().update()
  let jitter = try! app
    .world()
    .get_by_key(entity, ecs_key_temporal_jitter)
    .unwrap()
  let expected = @math.Vec2::new(0.25F, -0.3888889F)
  let offset_after_wrap = temporal_anti_alias_halton_offset(9)
  let expected_after_wrap = @math.Vec2::new(0.0F, -0.16666666F)
  debug_inspect(
    taa_test_nearly_equal(jitter.offset.x, expected.x) &&
    taa_test_nearly_equal(jitter.offset.y, expected.y),
    content="true",
  )
  debug_inspect(
    taa_test_nearly_equal(offset_after_wrap.x, expected_after_wrap.x) &&
    taa_test_nearly_equal(offset_after_wrap.y, expected_after_wrap.y),
    content="true",
  )
}

///|
fn taa_test_abs(value : Float) -> Float {
  if value < 0.0F {
    -value
  } else {
    value
  }
}

///|
fn taa_test_nearly_equal(lhs : Float, rhs : Float) -> Bool {
  taa_test_abs(lhs - rhs) <= 1.0e-5F
}

///|
test "anti_alias/taa: RenderWorld owns history state and common pipeline ids" {
  let lifecycle_world = @ecs.World::new()
  defer lifecycle_world.close()
  let app = @app.App::new(lifecycle_world)
    .add_plugins(@render.RenderPlugin::RenderPlugin())
    .add_plugins(TemporalAntiAliasPlugin::TemporalAntiAliasPlugin())
  let render_world = app.sub_app(RenderApp).world()
  let resources = render_world
    .get_resource(taa_gpu_resources_resource_key)
    .unwrap()
  let pipeline_cache = @render_resource.PipelineCache::new()
  let base = resources.pipeline_id(
    pipeline_cache,
    @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
    false,
    false,
  )
  let base_again = resources.pipeline_id(
    pipeline_cache,
    @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
    false,
    false,
  )
  let reset = resources.pipeline_id(
    pipeline_cache,
    @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
    false,
    true,
  )

  inspect(base.id() == base_again.id(), content="true")
  inspect(base.id() != reset.id(), content="true")
  inspect(resources.histories.length(), content="0")
  inspect(pipeline_cache.queued_pipeline_count(), content="2")
}
