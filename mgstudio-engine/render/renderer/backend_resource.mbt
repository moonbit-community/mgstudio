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
// Transitional render-world owner for the native runtime while feature state
// moves into its Bevy source owners. The owner is installed only in RenderApp.
priv struct RenderContextOwner {
  backend : RenderContext
}

///|
// Non-owning main-world access used by window/event integration during the
// source-owner migration. RenderApp remains responsible for native teardown.
priv struct RenderContextRef {
  backend : RenderContext
}

///|
let render_context_owner_resource_key : @ecs.ResourceKey[RenderContextOwner] = @ecs.register_resource(
  debug_name="mgstudio_render::renderer::RenderContextOwner",
  finalizer=fn(owner) { owner.backend.shutdown() },
)

///|
let render_context_ref_resource_key : @ecs.ResourceKey[RenderContextRef] = @ecs.register_resource(
  debug_name="mgstudio_render::renderer::RenderContextRef",
)

///|
pub fn install_render_context_resources(
  main_world : @ecs.World,
  render_world : @ecs.World,
  backend : RenderContext,
) -> Unit {
  main_world.insert_resource(render_context_ref_resource_key, { backend, })
  render_world.insert_resource(render_context_owner_resource_key, { backend, })
  render_world.insert_resource(
    texture_gpu_resources_key,
    backend.texture_resources,
  )
  render_world.insert_resource(
    @render_mesh.MeshGpuResources::resource(),
    backend.mesh_resources,
  )
  render_world.insert_resource(
    surface_gpu_resources_key,
    backend.surface_resources,
  )
  install_window_surface_runtime_resources(main_world, render_world)
}

///|
pub fn render_context_for_world(world : @ecs.World) -> RenderContext? {
  match world.get_resource(render_context_owner_resource_key) {
    Some(owner) => Some(owner.backend)
    None =>
      match world.get_resource(render_context_ref_resource_key) {
        Some(reference) => Some(reference.backend)
        None => None
      }
  }
}

///|
pub fn install_gpu_image_lookup_for_world(
  world : @ecs.World,
  lookup : GpuImageLookup,
) -> Unit {
  if render_context_for_world(world) is Some(context) {
    context.gpu_image_lookup = Some(lookup)
  }
}

///|
pub fn shutdown_render_context_world(world : @ecs.World) -> Unit {
  if world.get_resource(render_context_owner_resource_key) is Some(owner) {
    owner.backend.shutdown()
  }
}

///|
pub fn remove_render_context_ref(world : @ecs.World) -> Unit {
  world.remove_resource(render_context_ref_resource_key) |> ignore
}

///|
pub fn shutdown_render_context(backend : RenderContext) -> Unit {
  backend.shutdown()
}
