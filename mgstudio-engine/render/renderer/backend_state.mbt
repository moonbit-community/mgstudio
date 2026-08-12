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
pub struct RenderContext {
  mut shutdown_complete : Bool
  instance : @wgpu.Instance
  adapter : @wgpu.Adapter
  device : @wgpu.Device
  queue : @wgpu.Queue
  diagnostics : RenderDiagnosticsRuntimeState
  mut gpu_image_lookup : GpuImageLookup?
  texture_resources : TextureGpuResources
  mesh_resources : @render_mesh.MeshGpuResources
  surface_resources : SurfaceGpuResources
}
