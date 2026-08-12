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
test "render asset: GpuImage preparation and unload use render-world resources" {
  let backend = @renderer.RenderContext::new()
  let resources = RenderResources::from_backend(backend)
  let main_world = @ecs.World::new()
  defer main_world.close()
  let render_world = @ecs.World::new()
  defer render_world.close()
  resources.unpack_into(main_world, render_world)
  @render_sync_world.render_set_source_world(render_world, main_world)

  let images : @asset.Assets[@asset.Image] = @asset.Assets::new()
  let image_handle : @asset.Handle[@asset.Image] = @asset.Handle::new(17)
  ignore(
    images.insert(
      image_handle,
      @asset.Image::new(2, 2, Bytes::make(16, (255).to_byte())),
    ),
  )
  let images_key : @ecs.ResourceKey[@asset.Assets[@asset.Image]] = @asset.assets_resource_key()
  main_world.insert_resource(images_key, images)

  prepare_gpu_image_render_assets_system(render_world)
  let render_images_key : @ecs.ResourceKey[
    RenderAssets[@render_texture.GpuImage],
  ] = RenderAssets::resource()
  let render_images = render_world.get_resource(render_images_key).unwrap()
  let gpu_image = render_images.get(image_handle.id()).unwrap()
  inspect(gpu_image.width(), content="2")
  inspect(gpu_image.height(), content="2")
  inspect(gpu_image.texture() is Some(_), content="true")
  inspect(gpu_image.view() is Some(_), content="true")
  inspect(gpu_image.sampler() is Some(_), content="true")
  inspect(
    @renderer.render_context_for_world(render_world) is Some(_),
    content="true",
  )

  ignore(images.remove(image_handle))
  prepare_gpu_image_render_assets_system(render_world)
  inspect(render_images.contains(image_handle.id()), content="false")
}

///|
test "render asset: 3d texture views do not reinterpret depth as array layers" {
  inspect(
    gpu_image_view_array_layer_count(@wgpu.TEXTURE_VIEW_DIMENSION_3D, 64),
    content="1",
  )
  inspect(
    gpu_image_view_array_layer_count(@wgpu.TEXTURE_VIEW_DIMENSION_2D_ARRAY, 64),
    content="64",
  )
}
