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
fn render3d_test_world_with_asset_server() -> @ecs.World {
  let world = @ecs.World::new()
  let image_assets_key : @ecs.ResourceKey[@asset.Assets[@asset.Image]] = @asset.assets_resource_key()
  world.insert_resource(image_assets_key, @asset.Assets::new())
  let asset_server = @asset.asset_with_world(world, fn() {
    @asset.AssetServer::new()
  })
  world.insert_resource(@asset.asset_server_resource_key, asset_server)
  world
}

///|
test "render3d: tonemapping LUT handles are stored per world resource" {
  let world_a = render3d_test_world_with_asset_server()
  defer world_a.close()
  let world_b = render3d_test_world_with_asset_server()
  defer world_b.close()

  init_mesh_render_resources(world_a)
  init_mesh_render_resources(world_b)
  debug_inspect(
    world_a.get_resource(@core_pipeline.ecs_key_tonemapping_luts) is None,
    content="true",
  )
  debug_inspect(
    world_b.get_resource(@core_pipeline.ecs_key_tonemapping_luts) is None,
    content="true",
  )

  render3d_tonemapping_lut_handles(world_a) |> ignore

  debug_inspect(
    world_a.get_resource(@core_pipeline.ecs_key_tonemapping_luts) is Some(_),
    content="true",
  )
  debug_inspect(
    world_b.get_resource(@core_pipeline.ecs_key_tonemapping_luts) is None,
    content="true",
  )
}

///|
test "render3d: light plugin inserts default directional shadow map resource" {
  let app = @app.App::new(render3d_test_world_with_asset_server()).add_plugins(
    @light.LightPlugin::LightPlugin(),
  )
  defer app.shutdown() |> ignore
  let world = app.world()
  init_mesh_render_resources(world)
  let directional_shadow_map = world
    .get_resource(@light.ecs_key_directional_light_shadow_map)
    .unwrap()
  debug_inspect(directional_shadow_map.size, content="2048")
}
