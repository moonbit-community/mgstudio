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
pub fn render3d_default_time_or_default(world : @ecs.World) -> @time.Time[Unit] {
  match world.get_resource(@time.default_time_resource_key) {
    Some(time) => time
    None => abort("Missing Time<Unit> resource in render3d systems")
  }
}

///|
pub fn render3d_gpu_preprocess_forced_disabled() -> Bool {
  match @env.get_env_var("MGSTUDIO_RENDER3D_DISABLE_GPU_PREPROCESS") {
    Some(flag) => flag == "1"
    None => false
  }
}

///|
pub fn render3d_use_gpu_instance_buffer_builder(
  use_gpu_instance_buffer_builder : Bool,
) -> Bool {
  use_gpu_instance_buffer_builder && !render3d_gpu_preprocess_forced_disabled()
}

///|
pub fn render3d_gpu_culling_supported(world : @ecs.World) -> Bool {
  match world.get_resource(@render_gpu.render_device_resource_key) {
    Some(render_device) => render_device.supports_mesh_gpu_culling()
    None => false
  }
}

///|
pub fn render3d_camera_indirect_enabled(
  use_gpu_instance_buffer_builder : Bool,
  gpu_culling_supported : Bool,
  no_indirect_drawing : Bool,
) -> Bool {
  use_gpu_instance_buffer_builder &&
  gpu_culling_supported &&
  !no_indirect_drawing
}

///|
pub fn render3d_point_light_shadow_map_size(world : @ecs.World) -> Int {
  if world.get_resource(@light.ecs_key_point_light_shadow_map)
    is Some(shadow_map) {
    if shadow_map.size <= 0 {
      1
    } else {
      shadow_map.size
    }
  } else {
    @light.PointLightShadowMap::PointLightShadowMap().size
  }
}
