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
fn load_render_texture_test_image(
  app : @app.App[@ecs.World],
  path : String,
) -> (@app.App[@ecs.World], @asset.Handle[@asset.Image]) {
  let world = app.world()
  let handle : @asset.Handle[@asset.Image] = @asset.asset_with_world(world, fn() {
    world.get_resource(@asset.AssetServer::resource()).unwrap().load(path)
  })
  let app = app.update().update()
  (app, handle)
}

///|
test "render/texture: Bevy tonemapping KTX2 stays CPU-owned as a 3D image" {
  let world = @ecs.World::new()
  let app = @app.App::new(world)
    .add_plugins(@asset.AssetPlugin::AssetPlugin())
    .finish()
  let (app, handle) = load_render_texture_test_image(
    app, "textures/tonemapping/AgX-default_contrast.ktx2",
  )
  defer app.shutdown() |> ignore
  let images_key : @ecs.ResourceKey[@asset.Assets[@asset.Image]] = @asset.assets_resource_key()
  let image = app.world().get_resource(images_key).unwrap().get(handle).unwrap()
  inspect(
    image.texture_dimension_raw() == @wgpu.TEXTURE_DIMENSION_3D,
    content="true",
  )
  inspect(image.depth_or_array_layers() > 1, content="true")
  inspect(image.mip_data() is Some(_), content="true")
  inspect(
    @renderer.render_context_for_world(app.world()) is None,
    content="true",
  )
}

///|
test "render/texture: Bevy fog volume KTX2 preserves its GPU descriptor" {
  let world = @ecs.World::new()
  let app = @app.App::new(world)
    .add_plugins(@asset.AssetPlugin::AssetPlugin())
    .finish()
  let (app, handle) = load_render_texture_test_image(app, "volumes/bunny.ktx2")
  defer app.shutdown() |> ignore
  let images_key : @ecs.ResourceKey[@asset.Assets[@asset.Image]] = @asset.assets_resource_key()
  let image = app.world().get_resource(images_key).unwrap().get(handle).unwrap()
  inspect(image.width(), content="64")
  inspect(image.height(), content="64")
  inspect(
    image.texture_format_raw() == @wgpu.TEXTURE_FORMAT_R32_FLOAT,
    content="true",
  )
  inspect(
    image.texture_dimension_raw() == @wgpu.TEXTURE_DIMENSION_3D,
    content="true",
  )
  inspect(image.depth_or_array_layers(), content="64")
  inspect(image.mip_data() is Some(_), content="true")
  inspect(
    @renderer.render_context_for_world(app.world()) is None,
    content="true",
  )
}
