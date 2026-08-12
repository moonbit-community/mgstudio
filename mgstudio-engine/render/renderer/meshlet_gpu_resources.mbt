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
// Bevy source: `bevy_pbr/src/meshlet` pipeline and resource owners.
pub struct MeshletGpuResources {
  state : Ref[MeshletGpuResourcesState]
}

///|
struct MeshletGpuResourcesState {
  mut meshlet_vertex_positions_buf : @wgpu.Buffer?
  mut meshlet_vertex_positions_capacity : UInt64
  mut meshlet_vertex_normals_buf : @wgpu.Buffer?
  mut meshlet_vertex_normals_capacity : UInt64
  mut meshlet_vertex_uvs_buf : @wgpu.Buffer?
  mut meshlet_vertex_uvs_capacity : UInt64
  mut meshlet_indices_buf : @wgpu.Buffer?
  mut meshlet_indices_capacity : UInt64
  mut meshlet_bvh_nodes_buf : @wgpu.Buffer?
  mut meshlet_bvh_nodes_capacity : UInt64
  mut meshlet_meshlets_buf : @wgpu.Buffer?
  mut meshlet_meshlets_capacity : UInt64
  mut meshlet_cull_data_buf : @wgpu.Buffer?
  mut meshlet_cull_data_capacity : UInt64
  mut meshlet_instance_uniforms_buf : @wgpu.Buffer?
  mut meshlet_instance_uniforms_capacity : UInt64
  mut meshlet_instance_aabbs_buf : @wgpu.Buffer?
  mut meshlet_instance_aabbs_capacity : UInt64
  mut meshlet_instance_material_ids_buf : @wgpu.Buffer?
  mut meshlet_instance_material_ids_capacity : UInt64
  mut meshlet_instance_bvh_root_nodes_buf : @wgpu.Buffer?
  mut meshlet_instance_bvh_root_nodes_capacity : UInt64
  mut meshlet_gpu_buffer_revision : Int
  mut meshlet_visibility_buffer_raster_clusters_buf : @wgpu.Buffer?
  mut meshlet_visibility_buffer_raster_clusters_capacity : UInt64
  mut meshlet_visibility_buffer_raster_cluster_prev_counts_buf : @wgpu.Buffer?
  mut meshlet_software_raster_cluster_count_buf : @wgpu.Buffer?
  mut meshlet_bvh_traversal_queue_0_buf : @wgpu.Buffer?
  mut meshlet_bvh_traversal_queue_0_capacity : UInt64
  mut meshlet_bvh_traversal_queue_1_buf : @wgpu.Buffer?
  mut meshlet_bvh_traversal_queue_1_capacity : UInt64
  mut meshlet_cluster_cull_candidate_queue_buf : @wgpu.Buffer?
  mut meshlet_cluster_cull_candidate_queue_capacity : UInt64
  mut meshlet_second_pass_candidates_buf : @wgpu.Buffer?
  mut meshlet_second_pass_candidates_capacity : UInt64
  mut meshlet_frame_resource_revision : Int
  meshlet_view_visibility_buffers : Map[UInt64, MeshletViewVisibilityBuffer]
  mut meshlet_view_visibility_buffer_revision : Int
  mut meshlet_clear_visibility_buffer_bgl : @wgpu.BindGroupLayout?
  mut meshlet_clear_visibility_buffer_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_clear_visibility_buffer_pipeline : @wgpu.ComputePipeline?
  mut meshlet_clear_visibility_buffer_constants_buf : @wgpu.Buffer?
  mut meshlet_clear_visibility_buffer_dispatch_count : Int
  mut meshlet_first_instance_cull_bgl : @wgpu.BindGroupLayout?
  mut meshlet_first_instance_cull_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_first_instance_cull_pipeline : @wgpu.ComputePipeline?
  mut meshlet_first_instance_cull_constants_buf : @wgpu.Buffer?
  mut meshlet_first_instance_cull_dispatch_count : Int
  mut meshlet_first_bvh_cull_bgl : @wgpu.BindGroupLayout?
  mut meshlet_first_bvh_cull_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_first_bvh_cull_pipeline : @wgpu.ComputePipeline?
  mut meshlet_first_bvh_cull_constants_buf : @wgpu.Buffer?
  mut meshlet_first_bvh_cull_dispatch_count : Int
  mut meshlet_first_meshlet_cull_bgl : @wgpu.BindGroupLayout?
  mut meshlet_first_meshlet_cull_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_first_meshlet_cull_pipeline : @wgpu.ComputePipeline?
  mut meshlet_first_meshlet_cull_constants_buf : @wgpu.Buffer?
  mut meshlet_first_meshlet_cull_dispatch_count : Int
  mut meshlet_second_instance_cull_bgl : @wgpu.BindGroupLayout?
  mut meshlet_second_instance_cull_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_second_instance_cull_pipeline : @wgpu.ComputePipeline?
  mut meshlet_second_instance_cull_constants_buf : @wgpu.Buffer?
  mut meshlet_second_instance_cull_dispatch_count : Int
  mut meshlet_second_bvh_cull_bgl : @wgpu.BindGroupLayout?
  mut meshlet_second_bvh_cull_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_second_bvh_cull_pipeline : @wgpu.ComputePipeline?
  mut meshlet_second_bvh_cull_constants_buf : @wgpu.Buffer?
  mut meshlet_second_bvh_cull_dispatch_count : Int
  mut meshlet_second_meshlet_cull_bgl : @wgpu.BindGroupLayout?
  mut meshlet_second_meshlet_cull_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_second_meshlet_cull_pipeline : @wgpu.ComputePipeline?
  mut meshlet_second_meshlet_cull_constants_buf : @wgpu.Buffer?
  mut meshlet_second_meshlet_cull_dispatch_count : Int
  mut meshlet_visibility_buffer_raster_bgl : @wgpu.BindGroupLayout?
  mut meshlet_visibility_buffer_raster_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_visibility_buffer_software_raster_pipeline : @wgpu.ComputePipeline?
  mut meshlet_visibility_buffer_hardware_raster_pipeline : @wgpu.RenderPipeline?
  mut meshlet_visibility_buffer_raster_constants_buf : @wgpu.Buffer?
  mut meshlet_visibility_buffer_software_raster_dispatch_count : Int
  mut meshlet_visibility_buffer_hardware_raster_dispatch_count : Int
  mut meshlet_resolve_render_targets_bgl : @wgpu.BindGroupLayout?
  mut meshlet_resolve_render_targets_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_resolve_depth_pipeline : @wgpu.RenderPipeline?
  mut meshlet_resolve_material_depth_pipeline : @wgpu.RenderPipeline?
  mut meshlet_resolve_render_targets_constants_buf : @wgpu.Buffer?
  mut meshlet_resolve_depth_dispatch_count : Int
  mut meshlet_resolve_material_depth_dispatch_count : Int
  mut meshlet_downsample_depth_bgl : @wgpu.BindGroupLayout?
  mut meshlet_downsample_depth_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_downsample_depth_first_pipeline : @wgpu.ComputePipeline?
  mut meshlet_downsample_depth_second_pipeline : @wgpu.ComputePipeline?
  mut meshlet_downsample_depth_sampler : @wgpu.Sampler?
  mut meshlet_downsample_depth_dummy_texture : @wgpu.Texture?
  mut meshlet_downsample_depth_dummy_view : @wgpu.TextureView?
  mut meshlet_downsample_depth_dispatch_count : Int
  mut meshlet_fill_counts_bgl : @wgpu.BindGroupLayout?
  mut meshlet_fill_counts_pipeline_layout : @wgpu.PipelineLayout?
  mut meshlet_fill_counts_pipeline : @wgpu.ComputePipeline?
  mut meshlet_fill_counts_dispatch_count : Int
}

///|
fn MeshletGpuResources::new() -> MeshletGpuResources {
  {
    state: Ref({
      meshlet_vertex_positions_buf: None,
      meshlet_vertex_positions_capacity: 0UL,
      meshlet_vertex_normals_buf: None,
      meshlet_vertex_normals_capacity: 0UL,
      meshlet_vertex_uvs_buf: None,
      meshlet_vertex_uvs_capacity: 0UL,
      meshlet_indices_buf: None,
      meshlet_indices_capacity: 0UL,
      meshlet_bvh_nodes_buf: None,
      meshlet_bvh_nodes_capacity: 0UL,
      meshlet_meshlets_buf: None,
      meshlet_meshlets_capacity: 0UL,
      meshlet_cull_data_buf: None,
      meshlet_cull_data_capacity: 0UL,
      meshlet_instance_uniforms_buf: None,
      meshlet_instance_uniforms_capacity: 0UL,
      meshlet_instance_aabbs_buf: None,
      meshlet_instance_aabbs_capacity: 0UL,
      meshlet_instance_material_ids_buf: None,
      meshlet_instance_material_ids_capacity: 0UL,
      meshlet_instance_bvh_root_nodes_buf: None,
      meshlet_instance_bvh_root_nodes_capacity: 0UL,
      meshlet_gpu_buffer_revision: 0,
      meshlet_visibility_buffer_raster_clusters_buf: None,
      meshlet_visibility_buffer_raster_clusters_capacity: 0UL,
      meshlet_visibility_buffer_raster_cluster_prev_counts_buf: None,
      meshlet_software_raster_cluster_count_buf: None,
      meshlet_bvh_traversal_queue_0_buf: None,
      meshlet_bvh_traversal_queue_0_capacity: 0UL,
      meshlet_bvh_traversal_queue_1_buf: None,
      meshlet_bvh_traversal_queue_1_capacity: 0UL,
      meshlet_cluster_cull_candidate_queue_buf: None,
      meshlet_cluster_cull_candidate_queue_capacity: 0UL,
      meshlet_second_pass_candidates_buf: None,
      meshlet_second_pass_candidates_capacity: 0UL,
      meshlet_frame_resource_revision: 0,
      meshlet_view_visibility_buffers: Map([]),
      meshlet_view_visibility_buffer_revision: 0,
      meshlet_clear_visibility_buffer_bgl: None,
      meshlet_clear_visibility_buffer_pipeline_layout: None,
      meshlet_clear_visibility_buffer_pipeline: None,
      meshlet_clear_visibility_buffer_constants_buf: None,
      meshlet_clear_visibility_buffer_dispatch_count: 0,
      meshlet_first_instance_cull_bgl: None,
      meshlet_first_instance_cull_pipeline_layout: None,
      meshlet_first_instance_cull_pipeline: None,
      meshlet_first_instance_cull_constants_buf: None,
      meshlet_first_instance_cull_dispatch_count: 0,
      meshlet_first_bvh_cull_bgl: None,
      meshlet_first_bvh_cull_pipeline_layout: None,
      meshlet_first_bvh_cull_pipeline: None,
      meshlet_first_bvh_cull_constants_buf: None,
      meshlet_first_bvh_cull_dispatch_count: 0,
      meshlet_first_meshlet_cull_bgl: None,
      meshlet_first_meshlet_cull_pipeline_layout: None,
      meshlet_first_meshlet_cull_pipeline: None,
      meshlet_first_meshlet_cull_constants_buf: None,
      meshlet_first_meshlet_cull_dispatch_count: 0,
      meshlet_second_instance_cull_bgl: None,
      meshlet_second_instance_cull_pipeline_layout: None,
      meshlet_second_instance_cull_pipeline: None,
      meshlet_second_instance_cull_constants_buf: None,
      meshlet_second_instance_cull_dispatch_count: 0,
      meshlet_second_bvh_cull_bgl: None,
      meshlet_second_bvh_cull_pipeline_layout: None,
      meshlet_second_bvh_cull_pipeline: None,
      meshlet_second_bvh_cull_constants_buf: None,
      meshlet_second_bvh_cull_dispatch_count: 0,
      meshlet_second_meshlet_cull_bgl: None,
      meshlet_second_meshlet_cull_pipeline_layout: None,
      meshlet_second_meshlet_cull_pipeline: None,
      meshlet_second_meshlet_cull_constants_buf: None,
      meshlet_second_meshlet_cull_dispatch_count: 0,
      meshlet_visibility_buffer_raster_bgl: None,
      meshlet_visibility_buffer_raster_pipeline_layout: None,
      meshlet_visibility_buffer_software_raster_pipeline: None,
      meshlet_visibility_buffer_hardware_raster_pipeline: None,
      meshlet_visibility_buffer_raster_constants_buf: None,
      meshlet_visibility_buffer_software_raster_dispatch_count: 0,
      meshlet_visibility_buffer_hardware_raster_dispatch_count: 0,
      meshlet_resolve_render_targets_bgl: None,
      meshlet_resolve_render_targets_pipeline_layout: None,
      meshlet_resolve_depth_pipeline: None,
      meshlet_resolve_material_depth_pipeline: None,
      meshlet_resolve_render_targets_constants_buf: None,
      meshlet_resolve_depth_dispatch_count: 0,
      meshlet_resolve_material_depth_dispatch_count: 0,
      meshlet_downsample_depth_bgl: None,
      meshlet_downsample_depth_pipeline_layout: None,
      meshlet_downsample_depth_first_pipeline: None,
      meshlet_downsample_depth_second_pipeline: None,
      meshlet_downsample_depth_sampler: None,
      meshlet_downsample_depth_dummy_texture: None,
      meshlet_downsample_depth_dummy_view: None,
      meshlet_downsample_depth_dispatch_count: 0,
      meshlet_fill_counts_bgl: None,
      meshlet_fill_counts_pipeline_layout: None,
      meshlet_fill_counts_pipeline: None,
      meshlet_fill_counts_dispatch_count: 0,
    }),
  }
}

///|
fn MeshletGpuResources::release(self : MeshletGpuResources) -> Unit {
  let state = self.state.val
  for resources in state.meshlet_view_visibility_buffers.values() {
    meshlet_release_view_visibility_resources(resources)
  }
  let compute_pipelines = [
    state.meshlet_clear_visibility_buffer_pipeline,
    state.meshlet_first_instance_cull_pipeline,
    state.meshlet_first_bvh_cull_pipeline,
    state.meshlet_first_meshlet_cull_pipeline,
    state.meshlet_second_instance_cull_pipeline,
    state.meshlet_second_bvh_cull_pipeline,
    state.meshlet_second_meshlet_cull_pipeline,
    state.meshlet_visibility_buffer_software_raster_pipeline,
    state.meshlet_downsample_depth_first_pipeline,
    state.meshlet_downsample_depth_second_pipeline,
    state.meshlet_fill_counts_pipeline,
  ]
  for pipeline in compute_pipelines {
    if pipeline is Some(value) {
      value.release()
    }
  }
  let render_pipelines = [
    state.meshlet_visibility_buffer_hardware_raster_pipeline,
    state.meshlet_resolve_depth_pipeline,
    state.meshlet_resolve_material_depth_pipeline,
  ]
  for pipeline in render_pipelines {
    if pipeline is Some(value) {
      value.release()
    }
  }
  let pipeline_layouts = [
    state.meshlet_clear_visibility_buffer_pipeline_layout,
    state.meshlet_first_instance_cull_pipeline_layout,
    state.meshlet_first_bvh_cull_pipeline_layout,
    state.meshlet_first_meshlet_cull_pipeline_layout,
    state.meshlet_second_instance_cull_pipeline_layout,
    state.meshlet_second_bvh_cull_pipeline_layout,
    state.meshlet_second_meshlet_cull_pipeline_layout,
    state.meshlet_visibility_buffer_raster_pipeline_layout,
    state.meshlet_resolve_render_targets_pipeline_layout,
    state.meshlet_downsample_depth_pipeline_layout,
    state.meshlet_fill_counts_pipeline_layout,
  ]
  for layout in pipeline_layouts {
    if layout is Some(value) {
      value.release()
    }
  }
  let bind_group_layouts = [
    state.meshlet_clear_visibility_buffer_bgl,
    state.meshlet_first_instance_cull_bgl,
    state.meshlet_first_bvh_cull_bgl,
    state.meshlet_first_meshlet_cull_bgl,
    state.meshlet_second_instance_cull_bgl,
    state.meshlet_second_bvh_cull_bgl,
    state.meshlet_second_meshlet_cull_bgl,
    state.meshlet_visibility_buffer_raster_bgl,
    state.meshlet_resolve_render_targets_bgl,
    state.meshlet_downsample_depth_bgl,
    state.meshlet_fill_counts_bgl,
  ]
  for layout in bind_group_layouts {
    if layout is Some(value) {
      value.release()
    }
  }
  let buffers = [
    state.meshlet_vertex_positions_buf,
    state.meshlet_vertex_normals_buf,
    state.meshlet_vertex_uvs_buf,
    state.meshlet_indices_buf,
    state.meshlet_bvh_nodes_buf,
    state.meshlet_meshlets_buf,
    state.meshlet_cull_data_buf,
    state.meshlet_instance_uniforms_buf,
    state.meshlet_instance_aabbs_buf,
    state.meshlet_instance_material_ids_buf,
    state.meshlet_instance_bvh_root_nodes_buf,
    state.meshlet_visibility_buffer_raster_clusters_buf,
    state.meshlet_visibility_buffer_raster_cluster_prev_counts_buf,
    state.meshlet_software_raster_cluster_count_buf,
    state.meshlet_bvh_traversal_queue_0_buf,
    state.meshlet_bvh_traversal_queue_1_buf,
    state.meshlet_cluster_cull_candidate_queue_buf,
    state.meshlet_second_pass_candidates_buf,
    state.meshlet_clear_visibility_buffer_constants_buf,
    state.meshlet_first_instance_cull_constants_buf,
    state.meshlet_first_bvh_cull_constants_buf,
    state.meshlet_first_meshlet_cull_constants_buf,
    state.meshlet_second_instance_cull_constants_buf,
    state.meshlet_second_bvh_cull_constants_buf,
    state.meshlet_second_meshlet_cull_constants_buf,
    state.meshlet_visibility_buffer_raster_constants_buf,
    state.meshlet_resolve_render_targets_constants_buf,
  ]
  for buffer in buffers {
    if buffer is Some(value) {
      value.release()
    }
  }
  if state.meshlet_downsample_depth_dummy_view is Some(value) {
    value.release()
  }
  if state.meshlet_downsample_depth_dummy_texture is Some(value) {
    value.release()
  }
  if state.meshlet_downsample_depth_sampler is Some(value) {
    value.release()
  }
}

///|
let meshlet_gpu_resources_key : @ecs.ResourceKey[MeshletGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_pbr::MeshletGpuResources",
  finalizer=fn(resources : MeshletGpuResources) { resources.release() },
)

///|
pub fn init_meshlet_gpu_resources(world : @ecs.World) -> Unit {
  if world.get_resource(meshlet_gpu_resources_key) is None {
    world.insert_resource(meshlet_gpu_resources_key, MeshletGpuResources::new())
  }
}

///|
pub fn meshlet_gpu_resources(world : @ecs.World) -> MeshletGpuResources? {
  world.get_resource(meshlet_gpu_resources_key)
}
