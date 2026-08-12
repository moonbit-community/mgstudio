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
fn load_fullscreen_vertex_wgsl_required(
  backend : RenderContext,
) -> String raise RenderContextError {
  ignore(backend)
  load_wgsl_from_assets_required(
    "core_pipeline/fullscreen_vertex_shader/fullscreen.wgsl",
  )
}

///|
fn create_postprocess_shader_module(
  backend : RenderContext,
  source : String,
  label : String,
) -> @wgpu.ShaderModule raise RenderContextError {
  backend.device.push_error_scope(@wgpu.ERROR_FILTER_VALIDATION)
  let shader = backend.device.create_shader_module_wgsl(source)
  let shader_result = backend.device.pop_error_scope_sync_result(
    backend.instance,
  )
  if shader_result.error_type != @wgpu.ERROR_TYPE_NO_ERROR {
    let message = mesh3d_error_scope_message(
      shader_result,
      "wgpu: failed to create \{label} shader module",
    )
    shader.release()
    fatal(message)
  }
  shader
}
