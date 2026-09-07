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
// Bevy source: `bevy_render/src/texture`, `bevy_render/src/render_asset.rs`.
// Bevy's typed handles keep render assets and internal GPU targets disjoint.
// Reserve a separate numeric range while mgstudio's adapter still uses `Int`.
const INTERNAL_GPU_ID_BASE : Int = 1_000_000_000

///|
pub(all) struct TextureGpuResources {
  state : Ref[TextureGpuResourcesState]
}

///|
pub(all) struct TextureGpuResourcesState {
  mut released : Bool
  mut sprite_texture_bgl : @wgpu.BindGroupLayout?
  mut tonemapping_fallback_lut_texture_id : Int
  mut next_id : Int
  mut normal_map_fallback_texture_id : Int
  mut point_shadow_fallback_texture_id : Int
  mut directional_shadow_fallback_texture_id : Int
  mut transmission_source_fallback_texture_id : Int
  mut environment_map_fallback_texture_id : Int
  mut irradiance_volume_fallback_texture_id : Int
  textures : Array[GpuTextureInfo]
  prepass_depth_textures : Array[GpuPrepassDepthTextureInfo]
}

///|
fn TextureGpuResources::new() -> TextureGpuResources {
  {
    state: Ref({
      released: false,
      sprite_texture_bgl: None,
      tonemapping_fallback_lut_texture_id: -1,
      next_id: INTERNAL_GPU_ID_BASE,
      normal_map_fallback_texture_id: -1,
      point_shadow_fallback_texture_id: -1,
      directional_shadow_fallback_texture_id: -1,
      transmission_source_fallback_texture_id: -1,
      environment_map_fallback_texture_id: -1,
      irradiance_volume_fallback_texture_id: -1,
      textures: [],
      prepass_depth_textures: [],
    }),
  }
}

///|
fn TextureGpuResources::release(self : TextureGpuResources) -> Unit {
  let state = self.state.val
  if state.released {
    return
  }
  state.released = true
  for texture in state.textures {
    texture.release_owned()
  }
  for texture in state.prepass_depth_textures {
    texture.view.release()
    texture.texture.release()
  }
  if state.sprite_texture_bgl is Some(layout) {
    layout.release()
  }
}

///|
// Bevy source: `bevy_render/src/view/window` and renderer surface ownership.
pub(all) struct SurfaceGpuResources {
  state : Ref[SurfaceGpuResourcesState]
}

///|
pub(all) struct SurfaceGpuResourcesState {
  mut released : Bool
  surfaces : Array[GpuSurfaceState]
}

///|
fn SurfaceGpuResources::new() -> SurfaceGpuResources {
  { state: Ref({ released: false, surfaces: [], }), }
}

///|
fn SurfaceGpuResources::release(self : SurfaceGpuResources) -> Unit {
  let state = self.state.val
  if state.released {
    return
  }
  state.released = true
  for surface in state.surfaces {
    surface.release()
  }
}

///|
let texture_gpu_resources_key : @ecs.ResourceKey[TextureGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_render::TextureGpuResources",
  finalizer=fn(resources : TextureGpuResources) { resources.release() },
)

///|
let surface_gpu_resources_key : @ecs.ResourceKey[SurfaceGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_render::SurfaceGpuResources",
  finalizer=fn(resources : SurfaceGpuResources) { resources.release() },
)
