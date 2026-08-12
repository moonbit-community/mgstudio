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
fn mesh_vertex_format_to_wgpu(format : @mesh.MeshVertexFormat) -> UInt {
  match format {
    Float32 => @wgpu.VERTEX_FORMAT_FLOAT32
    Sint32 => @wgpu.VERTEX_FORMAT_SINT32
    Uint32 => @wgpu.VERTEX_FORMAT_UINT32
    Float32x2 => @wgpu.VERTEX_FORMAT_FLOAT32X2
    Sint32x2 => @wgpu.VERTEX_FORMAT_SINT32X2
    Uint32x2 => @wgpu.VERTEX_FORMAT_UINT32X2
    Float32x3 => @wgpu.VERTEX_FORMAT_FLOAT32X3
    Sint32x3 => @wgpu.VERTEX_FORMAT_SINT32X3
    Uint32x3 => @wgpu.VERTEX_FORMAT_UINT32X3
    Float32x4 => @wgpu.VERTEX_FORMAT_FLOAT32X4
    Sint32x4 => @wgpu.VERTEX_FORMAT_SINT32X4
    Uint32x4 => @wgpu.VERTEX_FORMAT_UINT32X4
    Uint16x4 => @wgpu.VERTEX_FORMAT_UINT16X4
  }
}

///|
fn mesh_vertex_step_mode_to_wgpu(step_mode : @mesh.MeshVertexStepMode) -> UInt {
  match step_mode {
    Vertex => @wgpu.VERTEX_STEP_MODE_VERTEX
    Instance => @wgpu.VERTEX_STEP_MODE_INSTANCE
  }
}

///|
