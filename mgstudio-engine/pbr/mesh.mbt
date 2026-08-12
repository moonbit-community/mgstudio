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

// Core pipeline and camera settings live in `core_pipeline.mbt`.

///|
pub(open) trait IntoPbrMaterialAsset {
  fn into_pbr_material_asset(Self) -> StandardMaterial
}

///|
pub fn[S : IntoPbrMaterialAsset] add_material(
  assets : @asset.Assets[StandardMaterial],
  value : S,
) -> @asset.Handle[StandardMaterial] {
  assets.add(value.into_pbr_material_asset())
}

///|
pub impl IntoPbrMaterialAsset for StandardMaterial with fn into_pbr_material_asset(
  self,
) {
  self
}

///|
pub impl IntoPbrMaterialAsset for @color.Color with fn into_pbr_material_asset(
  self,
) {
  @material.StandardMaterial::from_color(self)
}

///|
pub impl IntoPbrMaterialAsset for @asset.Handle[@asset.Image] with fn into_pbr_material_asset(
  self,
) {
  @material.StandardMaterial::StandardMaterial().with_base_color_texture(
    Some(self),
  )
}

///|
/// Light-facing ownership lives in `Milky2018/mgstudio/light`.
pub type VolumetricLight = @light.VolumetricLight

///|
pub type VolumetricFog = @light.VolumetricFog

///|
pub type FogVolume = @light.FogVolume

///|
pub type AtmosphereMode = @light.AtmosphereMode

///|
pub type AtmosphereSettings = @light.AtmosphereSettings

///|
pub type Atmosphere = @light.Atmosphere

///|
pub type AtmosphereEnvironmentMapLight = @light.AtmosphereEnvironmentMapLight

///|
pub fn standard_material_add(
  material : StandardMaterial,
) -> @asset.Handle[StandardMaterial] {
  @material.standard_material_add(material)
}

///|
pub fn standard_material_get(
  handle : @asset.Handle[StandardMaterial],
) -> StandardMaterial? {
  @material.standard_material_get(handle)
}

///|
pub fn standard_material_set(
  handle : @asset.Handle[StandardMaterial],
  material : StandardMaterial,
) -> Bool {
  @material.standard_material_set(handle, material)
}

///|
pub fn standard_material_assets_mut_or_abort() -> @ecs.ResourceMut[
  @asset.Assets[StandardMaterial],
] {
  @asset.asset_assets_ref_mut_or_abort()
}

///|
pub fn mesh_assets_mut_or_abort() -> @ecs.ResourceMut[@asset.Assets[@mesh.Mesh]] {
  @sprite.mesh_assets_mut_or_abort()
}

///|
pub type ForwardDecal = @pbr_decal.ForwardDecal

///|
// Bevy source: `bevy_pbr/src/decal/forward.rs`
// `pub type ForwardDecalMaterial<B> = ExtendedMaterial<B, ForwardDecalMaterialExt>`.
pub type ForwardDecalMaterial = ExtendedMaterial[
  StandardMaterial,
  ForwardDecalMaterialExtension,
]

///|
pub fn forward_decal_material(
  base : StandardMaterial,
  extension : @material.ForwardDecalMaterialExt,
) -> ForwardDecalMaterial {
  ExtendedMaterial::new(base, ForwardDecalMaterialExtension::new(extension))
}

///|
pub fn forward_decal_mesh_material3d(
  handle : @asset.Handle[ForwardDecalMaterial],
) -> MeshMaterial3dTyped[ForwardDecalMaterial] {
  MeshMaterial3dTyped::new(handle)
}

///|
pub type ClusteredDecal = @pbr_decal.ClusteredDecal

///|
/// Light-facing ownership lives in `Milky2018/mgstudio/light`.
pub type PointLight = @light.PointLight

///|
pub type LightGizmoColor = @light.LightGizmoColor

///|
pub type LightGizmoConfigGroup = @light.LightGizmoConfigGroup

///|
pub type ShowLightGizmo = @light.ShowLightGizmo

///|
pub type PointLightShadowMap = @light.PointLightShadowMap

///|
pub type DirectionalLightShadowMap = @light.DirectionalLightShadowMap

///|
pub type CascadeShadowConfig = @light.CascadeShadowConfig

///|
pub type CascadeShadowConfigBuilder = @light.CascadeShadowConfigBuilder

///|
pub type DirectionalLight = @light.DirectionalLight

///|
pub type SunDisk = @light.SunDisk

///|
pub type SpotLight = @light.SpotLight

///|
pub type CubemapLayout3d = @light.CubemapLayout3d

///|
pub type DirectionalLightTexture = @light.DirectionalLightTexture

///|
pub type SpotLightTexture = @light.SpotLightTexture

///|
pub type PointLightTexture = @light.PointLightTexture

///|
pub type LightProbe = @light.LightProbe

///|
pub type EnvironmentMapLight = @light.EnvironmentMapLight

///|
pub type GeneratedEnvironmentMapLight = @light.GeneratedEnvironmentMapLight

///|
pub type ParallaxCorrection = @light.ParallaxCorrection

///|
pub type IrradianceVolume = @light.IrradianceVolume

///|
pub type AmbientLight = @light.AmbientLight

///|
pub type GlobalAmbientLight = @light.GlobalAmbientLight

///|
let ecs_key_projection_runtime3d : @ecs.ComponentKey[ProjectionRuntime3d] = @pbr_render.ecs_key_projection_runtime3d

///|
type Render3dLightingState = @pbr_render.Render3dLightingState

///|
type ExtractedDirectionalLight3d = @pbr_render.ExtractedDirectionalLight3d

///|
type GpuPreprocessIndirectParametersCpuMetadata3d = @pbr_render.GpuPreprocessIndirectParametersCpuMetadata3d

///|
type GpuPreprocessIndirectParametersGpuMetadata3d = @pbr_render.GpuPreprocessIndirectParametersGpuMetadata3d

///|
type GpuPreprocessIndirectBatchSet3d = @pbr_render.GpuPreprocessIndirectBatchSet3d

///|
type GpuPreprocessIndirectMeshClassMetadata3d = @pbr_render.GpuPreprocessIndirectMeshClassMetadata3d

///|
type GpuPreprocessIndirectMetadata3d = @pbr_render.GpuPreprocessIndirectMetadata3d

///|
type GpuPreprocessShaderWorkItem3d = @pbr_render.GpuPreprocessShaderWorkItem3d

///|
type GpuOcclusionCullingWorkItemBuffers3d = @pbr_render.GpuOcclusionCullingWorkItemBuffers3d

///|
type GpuPreprocessWorkItemBuffers3d = @pbr_render.GpuPreprocessWorkItemBuffers3d

///|
const RENDER3D_GPU_PREPROCESS_WORKGROUP_SIZE : Int = @pbr_render.RENDER3D_GPU_PREPROCESS_WORKGROUP_SIZE

///|
type GpuPreprocessDispatchMetadata3d = @pbr_render.GpuPreprocessDispatchMetadata3d

///|
priv struct GpuPreprocessResolvedCameraQueueEntry3d {
  draw_items : Array[MeshPhaseItem3d]
  output_count : Int
  indirect_metadata : GpuPreprocessIndirectMetadata3d
  dispatch_metadata : GpuPreprocessDispatchMetadata3d
  work_item_buffers : GpuPreprocessWorkItemBuffers3d
  mesh_culling_data : Array[@render.HostMesh3dPreprocessMeshCullingData]
  mesh_inputs : Array[@render.HostMesh3dPreprocessMeshInput]
}

///|
fn render3d_ray_local_aabb_hit(
  origin : @math.Vec3,
  direction : @math.Vec3,
  min_corner : @math.Vec3,
  max_corner : @math.Vec3,
  ray_epsilon : Float,
  max_distance : Float,
) -> (Float, @math.Vec3)? {
  let mut t_min = -max_distance
  let mut t_max = max_distance
  let mut enter_normal = @math.Vec3::new(1.0F, 0.0F, 0.0F)
  let mut exit_normal = @math.Vec3::new(-1.0F, 0.0F, 0.0F)

  let axes : Array[(@math.Vec3, Float, Float, Float, Float)] = [
    (
      @math.Vec3::new(1.0F, 0.0F, 0.0F),
      origin.x,
      direction.x,
      min_corner.x,
      max_corner.x,
    ),
    (
      @math.Vec3::new(0.0F, 1.0F, 0.0F),
      origin.y,
      direction.y,
      min_corner.y,
      max_corner.y,
    ),
    (
      @math.Vec3::new(0.0F, 0.0F, 1.0F),
      origin.z,
      direction.z,
      min_corner.z,
      max_corner.z,
    ),
  ]

  for axis_data in axes {
    let axis = axis_data.0
    let o = axis_data.1
    let d = axis_data.2
    let slab_min = axis_data.3
    let slab_max = axis_data.4
    if @pbr_render.absf(d) <= 1.0e-9F {
      if o < slab_min || o > slab_max {
        return None
      }
      continue
    }

    let inv_d = 1.0F / d
    let mut t1 = (slab_min - o) * inv_d
    let mut t2 = (slab_max - o) * inv_d
    let mut near_normal = axis.neg()
    let mut far_normal = axis
    if t1 > t2 {
      let t_swap = t1
      t1 = t2
      t2 = t_swap
      let normal_swap = near_normal
      near_normal = far_normal
      far_normal = normal_swap
    }
    if t1 > t_min {
      t_min = t1
      enter_normal = near_normal
    }
    if t2 < t_max {
      t_max = t2
      exit_normal = far_normal
    }
    if t_min > t_max {
      return None
    }
  }

  if t_max < ray_epsilon {
    return None
  }
  let (distance, normal) = if t_min >= ray_epsilon {
    (t_min, enter_normal)
  } else {
    (t_max, exit_normal)
  }
  if distance < ray_epsilon || distance > max_distance {
    return None
  }
  Some((distance, normal))
}

///|
fn render3d_mesh_local_aabb(mesh3d : @mesh.Mesh3d) -> (@math.Vec3, @math.Vec3)? {
  guard @sprite.render_mesh_asset_get(mesh3d.mesh()) is Some(mesh_asset) else {
    return None
  }
  guard mesh_asset.geometry is Geometry3d(geometry3d) else { return None }
  guard geometry3d.positions.length() > 0 else { return None }
  let mut min_x = geometry3d.positions[0].x
  let mut min_y = geometry3d.positions[0].y
  let mut min_z = geometry3d.positions[0].z
  let mut max_x = geometry3d.positions[0].x
  let mut max_y = geometry3d.positions[0].y
  let mut max_z = geometry3d.positions[0].z
  for i in 1..<geometry3d.positions.length() {
    let p = geometry3d.positions[i]
    min_x = @pbr_render.minf(min_x, p.x)
    min_y = @pbr_render.minf(min_y, p.y)
    min_z = @pbr_render.minf(min_z, p.z)
    max_x = @pbr_render.maxf(max_x, p.x)
    max_y = @pbr_render.maxf(max_y, p.y)
    max_z = @pbr_render.maxf(max_z, p.z)
  }
  Some(
    (@math.Vec3::new(min_x, min_y, min_z), @math.Vec3::new(max_x, max_y, max_z)),
  )
}

///|
const RENDER3D_MORPH_UNIFORM_STRIDE_WEIGHTS : Int = 64

///|
fn render3d_morph_entity_key(entity : @core.Entity) -> UInt64 {
  let hi = entity.id.reinterpret_as_uint().to_uint64()
  let lo = entity.generation.reinterpret_as_uint().to_uint64() & 0xFFFF_FFFFUL
  (hi << 32) | lo
}

///|
fn render3d_morph_is_visible(
  source_world : @ecs.World,
  entity : @core.Entity,
) -> Bool {
  if (try! source_world.get_by_key(entity, @visibility.ecs_key_view_visibility))
    is Some(view_visibility) {
    view_visibility.is_visible()
  } else {
    true
  }
}

///|
fn render3d_resolved_morph_weights(
  source_world : @ecs.World,
  entity : @core.Entity,
) -> (Array[Float], @mesh.MorphWeights?) {
  let animation_weights : @animation.AnimationWeights? = try! source_world
    .entity(entity)
    .get()
  let morph_weights_component : @mesh.MorphWeights? = try! source_world
    .entity(entity)
    .get()
  match animation_weights {
    Some(weights) => {
      let values = weights.values()
      (values, Some(@mesh.MorphWeights::new(values)))
    }
    None =>
      match morph_weights_component {
        Some(weights) => (weights.values(), None)
        None => ([], None)
      }
  }
}

///|
fn render3d_push_morph_weights_to_uniform_buffer(
  uniform_weights : Array[Float],
  weights : Array[Float],
) -> UInt {
  let start = uniform_weights.length()
  let normalized = @pbr_render.render3d_normalize_morph_weights(weights)
  let limit = if normalized.length() < RENDER3D_MORPH_UNIFORM_STRIDE_WEIGHTS {
    normalized.length()
  } else {
    RENDER3D_MORPH_UNIFORM_STRIDE_WEIGHTS
  }
  for index in 0..<limit {
    uniform_weights.push(normalized[index])
  }
  let target_len = start + RENDER3D_MORPH_UNIFORM_STRIDE_WEIGHTS
  while uniform_weights.length() < target_len {
    uniform_weights.push(0.0F)
  }
  start.reinterpret_as_uint() * 4U
}

///|

///|
fn render3d_morph_target_texture_components(
  geometry : @mesh.Mesh3dGeometry,
) -> (Int, Int, Int, Array[Float])? {
  guard geometry.morph_target_positions() is Some(morph_targets) else {
    return None
  }
  if morph_targets.length() == 0 ||
    morph_targets.length() > @pbr_render.RENDER3D_MAX_MORPH_WEIGHTS {
    return None
  }
  let vertex_count = geometry.positions.length()
  let morph_target_normals = geometry.morph_target_normals()
  let morph_target_tangents = geometry.morph_target_tangents()
  let components : Array[Float] = []
  for target_index, morph_target in morph_targets {
    for vertex_index in 0..<vertex_count {
      let position = if vertex_index < morph_target.length() {
        morph_target[vertex_index]
      } else {
        @math.Vec3::zero()
      }
      let normal = match morph_target_normals {
        Some(normals) if target_index < normals.length() &&
          vertex_index < normals[target_index].length() =>
          normals[target_index][vertex_index]
        _ => @math.Vec3::zero()
      }
      let tangent = match morph_target_tangents {
        Some(tangents) if target_index < tangents.length() &&
          vertex_index < tangents[target_index].length() =>
          tangents[target_index][vertex_index]
        _ => @math.Vec3::zero()
      }
      components.push(position.x)
      components.push(position.y)
      components.push(position.z)
      components.push(0.0F)
      components.push(normal.x)
      components.push(normal.y)
      components.push(normal.z)
      components.push(0.0F)
      components.push(tangent.x)
      components.push(tangent.y)
      components.push(tangent.z)
      components.push(0.0F)
    }
  }
  Some((vertex_count, morph_targets.length(), 1, components))
}

///|
fn render3d_morph_target_texture_id(
  world : @ecs.World,
  mesh_runtime_state_value : @pbr_render.Render3dMeshRuntimeState,
  source_mesh_handle : @asset.Handle[@mesh.Mesh],
) -> Int {
  let mesh_handle_id = source_mesh_handle.id()
  if mesh_handle_id < 0 {
    return -1
  }
  match
    mesh_runtime_state_value.morph_target_texture_cache.get(mesh_handle_id) {
    Some(target) if target.id > 0 => target.id
    _ => {
      guard @sprite.render_mesh_asset_get(source_mesh_handle)
        is Some(source_mesh) else {
        return -1
      }
      guard source_mesh.as_3d_geometry() is Some(geometry) else { return -1 }
      guard render3d_morph_target_texture_components(geometry)
        is Some((width, height, depth, components)) else {
        return -1
      }
      ignore(depth)
      guard world.get_resource(@render.RenderDevice::resource())
        is Some(render_device) else {
        return -1
      }
      guard world.get_resource(@render.RenderQueue::resource())
        is Some(render_queue) else {
        return -1
      }
      let bytes : Array[Byte] = []
      for component in components {
        let word = component.reinterpret_as_uint()
        bytes.push((word & 0xFFU).to_byte())
        bytes.push(((word >> 8) & 0xFFU).to_byte())
        bytes.push(((word >> 16) & 0xFFU).to_byte())
        bytes.push(((word >> 24) & 0xFFU).to_byte())
      }
      let packed = Bytes::from_array(bytes)
      let byte_size = packed.length().to_uint64()
      let buffer = render_device
        .wgpu_device()
        .create_buffer(
          size=byte_size,
          usage=@wgpu.BufferUsage::from_u64(
            @wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST,
          ),
        )
      buffer.set_label("mesh morph targets")
      render_queue.wgpu_queue().write_buffer(buffer, 0UL, packed)
      let texture_id = mesh_runtime_state_value.allocate_morph_target_id()
      mesh_runtime_state_value.morph_target_texture_cache.set(mesh_handle_id, {
        id: texture_id,
        buffer,
        byte_size,
        vertex_count: width,
        weight_count: height,
      })
      texture_id
    }
  }
}

///|
pub fn render3d_extract_morphs(
  source_world : @ecs.World,
  morph_indices_value : @pbr_render.MorphIndices,
  morph_uniforms_value : @pbr_render.MorphUniforms,
) -> Unit {
  @pbr_render.morph_indices_swap_and_reset(morph_indices_value)
  @pbr_render.morph_uniforms_swap_and_reset(morph_uniforms_value)
  let mesh_query : @ecs.Query[
    (@core.Entity, @ecs.Read[@mesh.Mesh3d], @ecs.Read[@mesh.MorphTargetMesh]),
    @ecs.All,
  ] = @ecs.query(source_world)
  let morph_weight_updates : Array[(@core.Entity, @mesh.MorphWeights)] = []
  try! mesh_query.view(fn(_entity, data) {
    let (entity, _mesh_component, _morph_target_mesh_component) = data
    if !render3d_morph_is_visible(source_world, entity) {
      return
    }
    let (active_morph_weights, morph_weight_update) = render3d_resolved_morph_weights(
      source_world, entity,
    )
    if morph_weight_update is Some(weights) {
      morph_weight_updates.push((entity, weights))
    }
    let uniform_offset = render3d_push_morph_weights_to_uniform_buffer(
      morph_uniforms_value.current_buffer,
      active_morph_weights,
    )
    morph_indices_value.current.set(
      render3d_morph_entity_key(entity),
      uniform_offset,
    )
    morph_indices_value.track_current_entity(entity) |> ignore
  })
  for update in morph_weight_updates {
    let (entity, morph_weights) = update
    try! source_world.set_by_key(
      entity,
      @mesh.MorphWeights::component(),
      morph_weights,
    )
  }
  morph_indices_value.sweep_descriptor_indices()
}

///|
pub fn render3d_prepare_morphs(
  render_world : @ecs.World,
  source_world : @ecs.World,
  morph_indices_value : @pbr_render.MorphIndices,
  morph_uniforms_value : @pbr_render.MorphUniforms,
) -> Unit {
  source_world |> ignore
  morph_indices_value |> ignore
  guard render_world.get_resource(@render.RenderDevice::resource())
    is Some(render_device) else {
    return
  }
  guard render_world.get_resource(@render.RenderQueue::resource())
    is Some(render_queue) else {
    return
  }
  let mesh_runtime_state = @pbr_render.render3d_mesh_runtime_state_mut_or_abort(
    render_world,
  )
  mesh_runtime_state.modify(fn(mesh_state) {
    for entity in morph_indices_value.current_entities() {
      let entity_key = render3d_morph_entity_key(entity)
      guard morph_indices_value.current.get(entity_key)
        is Some(current_byte_offset) else {
        continue
      }
      guard morph_indices_value.descriptor_index_for_key(entity_key)
        is Some(descriptor_index) else {
        continue
      }
      guard (try! source_world.get_by_key(
          entity,
          @mesh.MorphTargetMesh::component(),
        ))
        is Some(morph_target_mesh) else {
        continue
      }
      let target_id = render3d_morph_target_texture_id(
        render_world,
        mesh_state,
        morph_target_mesh.source_mesh(),
      )
      guard mesh_state.morph_target_by_id(target_id) is Some(target) else {
        continue
      }
      let previous_byte_offset = match
        morph_indices_value.prev.get(entity_key) {
        Some(offset) => offset / 4U
        None => 0xFFFF_FFFFU
      }
      morph_uniforms_value.set_descriptor(descriptor_index, {
        current_weights_offset: current_byte_offset / 4U,
        previous_weights_offset: previous_byte_offset,
        targets_offset: 0U,
        vertex_count: target.vertex_count.reinterpret_as_uint(),
        weight_count: target.weight_count.reinterpret_as_uint(),
      })
    }
  })
  morph_uniforms_value.prepare_gpu_buffers(render_device, render_queue)
}

///|
pub fn render3d_sync_and_apply_deformed_meshes(world : @ecs.World) -> Unit {
  let morph_indices = @pbr_render.morph_indices_mut_or_abort(world)
  let morph_uniforms = @pbr_render.morph_uniforms_mut_or_abort(world)
  morph_indices.modify(fn(morph_indices_value) {
    morph_uniforms.modify(fn(morph_uniforms_value) {
      render3d_extract_morphs(world, morph_indices_value, morph_uniforms_value)
      render3d_prepare_morphs(
        world, world, morph_indices_value, morph_uniforms_value,
      )
    })
  })
}
