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
// Bevy source: `bevy_pbr/src/render/gpu_preprocess.rs`.
pub struct Mesh3dPreprocessGpuResources {
  state : Ref[Mesh3dPreprocessGpuResourcesState]
}

///|
struct Mesh3dPreprocessGpuResourcesState {
  mesh3d_preprocess_camera_upload_states : Array[
    GpuMesh3dPreprocessCameraUploadState,
  ]
  mesh3d_preprocess_camera_upload_state_indices : Map[String, Int]
  mut mesh3d_preprocess_reset_batch_sets_bgl : @wgpu.BindGroupLayout?
  mut mesh3d_preprocess_reset_batch_sets_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_preprocess_reset_batch_sets_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_direct_bgl : @wgpu.BindGroupLayout?
  mut mesh3d_preprocess_direct_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_preprocess_direct_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_indirect_bgl : @wgpu.BindGroupLayout?
  mut mesh3d_preprocess_indirect_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_preprocess_indirect_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_indirect_early_occlusion_bgl : @wgpu.BindGroupLayout?
  mut mesh3d_preprocess_indirect_early_occlusion_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_preprocess_indirect_early_occlusion_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_indirect_late_occlusion_bgl : @wgpu.BindGroupLayout?
  mut mesh3d_preprocess_indirect_late_occlusion_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_preprocess_indirect_late_occlusion_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_build_indexed_indirect_bgl : @wgpu.BindGroupLayout?
  mut mesh3d_preprocess_build_indexed_indirect_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_preprocess_build_indexed_indirect_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_build_indexed_indirect_early_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_build_indexed_indirect_late_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_build_indexed_indirect_main_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_build_non_indexed_indirect_bgl : @wgpu.BindGroupLayout?
  mut mesh3d_preprocess_build_non_indexed_indirect_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_preprocess_build_non_indexed_indirect_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_build_non_indexed_indirect_early_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_build_non_indexed_indirect_late_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_build_non_indexed_indirect_main_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_depth_pyramid_dummy_texture : @wgpu.Texture?
  mut mesh3d_preprocess_depth_pyramid_dummy_view : @wgpu.TextureView?
  mut mesh3d_preprocess_downsample_depth_bgl : @wgpu.BindGroupLayout?
  mut mesh3d_preprocess_downsample_depth_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_preprocess_downsample_depth_first_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_downsample_depth_second_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_downsample_depth_multisample_bgl : @wgpu.BindGroupLayout?
  mut mesh3d_preprocess_downsample_depth_multisample_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_preprocess_downsample_depth_first_multisample_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_downsample_depth_second_multisample_pipeline : @wgpu.ComputePipeline?
  mut mesh3d_preprocess_depth_pyramid_sampler : @wgpu.Sampler?
}

///|
fn Mesh3dPreprocessGpuResources::new() -> Mesh3dPreprocessGpuResources {
  {
    state: Ref({
      mesh3d_preprocess_camera_upload_states: [],
      mesh3d_preprocess_camera_upload_state_indices: Map([]),
      mesh3d_preprocess_reset_batch_sets_bgl: None,
      mesh3d_preprocess_reset_batch_sets_pipeline_layout: None,
      mesh3d_preprocess_reset_batch_sets_pipeline: None,
      mesh3d_preprocess_direct_bgl: None,
      mesh3d_preprocess_direct_pipeline_layout: None,
      mesh3d_preprocess_direct_pipeline: None,
      mesh3d_preprocess_indirect_bgl: None,
      mesh3d_preprocess_indirect_pipeline_layout: None,
      mesh3d_preprocess_indirect_pipeline: None,
      mesh3d_preprocess_indirect_early_occlusion_bgl: None,
      mesh3d_preprocess_indirect_early_occlusion_pipeline_layout: None,
      mesh3d_preprocess_indirect_early_occlusion_pipeline: None,
      mesh3d_preprocess_indirect_late_occlusion_bgl: None,
      mesh3d_preprocess_indirect_late_occlusion_pipeline_layout: None,
      mesh3d_preprocess_indirect_late_occlusion_pipeline: None,
      mesh3d_preprocess_build_indexed_indirect_bgl: None,
      mesh3d_preprocess_build_indexed_indirect_pipeline_layout: None,
      mesh3d_preprocess_build_indexed_indirect_pipeline: None,
      mesh3d_preprocess_build_indexed_indirect_early_pipeline: None,
      mesh3d_preprocess_build_indexed_indirect_late_pipeline: None,
      mesh3d_preprocess_build_indexed_indirect_main_pipeline: None,
      mesh3d_preprocess_build_non_indexed_indirect_bgl: None,
      mesh3d_preprocess_build_non_indexed_indirect_pipeline_layout: None,
      mesh3d_preprocess_build_non_indexed_indirect_pipeline: None,
      mesh3d_preprocess_build_non_indexed_indirect_early_pipeline: None,
      mesh3d_preprocess_build_non_indexed_indirect_late_pipeline: None,
      mesh3d_preprocess_build_non_indexed_indirect_main_pipeline: None,
      mesh3d_preprocess_depth_pyramid_dummy_texture: None,
      mesh3d_preprocess_depth_pyramid_dummy_view: None,
      mesh3d_preprocess_downsample_depth_bgl: None,
      mesh3d_preprocess_downsample_depth_pipeline_layout: None,
      mesh3d_preprocess_downsample_depth_first_pipeline: None,
      mesh3d_preprocess_downsample_depth_second_pipeline: None,
      mesh3d_preprocess_downsample_depth_multisample_bgl: None,
      mesh3d_preprocess_downsample_depth_multisample_pipeline_layout: None,
      mesh3d_preprocess_downsample_depth_first_multisample_pipeline: None,
      mesh3d_preprocess_downsample_depth_second_multisample_pipeline: None,
      mesh3d_preprocess_depth_pyramid_sampler: None,
    }),
  }
}

///|
fn Mesh3dPreprocessGpuResources::release(
  self : Mesh3dPreprocessGpuResources,
) -> Unit {
  let state = self.state.val
  for upload in state.mesh3d_preprocess_camera_upload_states {
    upload.release()
  }
  let pipelines = [
    state.mesh3d_preprocess_reset_batch_sets_pipeline,
    state.mesh3d_preprocess_direct_pipeline,
    state.mesh3d_preprocess_indirect_pipeline,
    state.mesh3d_preprocess_indirect_early_occlusion_pipeline,
    state.mesh3d_preprocess_indirect_late_occlusion_pipeline,
    state.mesh3d_preprocess_build_indexed_indirect_pipeline,
    state.mesh3d_preprocess_build_indexed_indirect_early_pipeline,
    state.mesh3d_preprocess_build_indexed_indirect_late_pipeline,
    state.mesh3d_preprocess_build_indexed_indirect_main_pipeline,
    state.mesh3d_preprocess_build_non_indexed_indirect_pipeline,
    state.mesh3d_preprocess_build_non_indexed_indirect_early_pipeline,
    state.mesh3d_preprocess_build_non_indexed_indirect_late_pipeline,
    state.mesh3d_preprocess_build_non_indexed_indirect_main_pipeline,
    state.mesh3d_preprocess_downsample_depth_first_pipeline,
    state.mesh3d_preprocess_downsample_depth_second_pipeline,
    state.mesh3d_preprocess_downsample_depth_first_multisample_pipeline,
    state.mesh3d_preprocess_downsample_depth_second_multisample_pipeline,
  ]
  for pipeline in pipelines {
    if pipeline is Some(value) {
      value.release()
    }
  }
  let pipeline_layouts = [
    state.mesh3d_preprocess_reset_batch_sets_pipeline_layout,
    state.mesh3d_preprocess_direct_pipeline_layout,
    state.mesh3d_preprocess_indirect_pipeline_layout,
    state.mesh3d_preprocess_indirect_early_occlusion_pipeline_layout,
    state.mesh3d_preprocess_indirect_late_occlusion_pipeline_layout,
    state.mesh3d_preprocess_build_indexed_indirect_pipeline_layout,
    state.mesh3d_preprocess_build_non_indexed_indirect_pipeline_layout,
    state.mesh3d_preprocess_downsample_depth_pipeline_layout,
    state.mesh3d_preprocess_downsample_depth_multisample_pipeline_layout,
  ]
  for layout in pipeline_layouts {
    if layout is Some(value) {
      value.release()
    }
  }
  let bind_group_layouts = [
    state.mesh3d_preprocess_reset_batch_sets_bgl,
    state.mesh3d_preprocess_direct_bgl,
    state.mesh3d_preprocess_indirect_bgl,
    state.mesh3d_preprocess_indirect_early_occlusion_bgl,
    state.mesh3d_preprocess_indirect_late_occlusion_bgl,
    state.mesh3d_preprocess_build_indexed_indirect_bgl,
    state.mesh3d_preprocess_build_non_indexed_indirect_bgl,
    state.mesh3d_preprocess_downsample_depth_bgl,
    state.mesh3d_preprocess_downsample_depth_multisample_bgl,
  ]
  for layout in bind_group_layouts {
    if layout is Some(value) {
      value.release()
    }
  }
  if state.mesh3d_preprocess_depth_pyramid_dummy_view is Some(value) {
    value.release()
  }
  if state.mesh3d_preprocess_depth_pyramid_dummy_texture is Some(value) {
    value.release()
  }
  if state.mesh3d_preprocess_depth_pyramid_sampler is Some(value) {
    value.release()
  }
}

///|
let mesh3d_preprocess_gpu_resources_key : @ecs.ResourceKey[
  Mesh3dPreprocessGpuResources,
] = @ecs.register_resource(
  debug_name="mgstudio_pbr::Mesh3dPreprocessGpuResources",
  finalizer=fn(resources : Mesh3dPreprocessGpuResources) { resources.release() },
)

///|
pub fn init_mesh3d_preprocess_gpu_resources(world : @ecs.World) -> Unit {
  if world.get_resource(mesh3d_preprocess_gpu_resources_key) is None {
    world.insert_resource(
      mesh3d_preprocess_gpu_resources_key,
      Mesh3dPreprocessGpuResources::new(),
    )
  }
}

///|
pub fn mesh3d_preprocess_gpu_resources(
  world : @ecs.World,
) -> Mesh3dPreprocessGpuResources? {
  world.get_resource(mesh3d_preprocess_gpu_resources_key)
}
