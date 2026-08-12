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
pub fn RenderContext::is_shutdown(self : RenderContext) -> Bool {
  self.shutdown_complete
}

///|
fn GpuFrameState::release(self : GpuFrameState) -> Unit {
  if self.pass is Some(pass) {
    pass.release()
  }
  for bind_group in self.transient_bind_groups {
    bind_group.release()
  }
  for buffer in self.transient_buffers {
    buffer.release()
  }
  for view in self.transient_texture_views {
    view.release()
  }
  self.encoder.release()
  if self.present_view is Some(view) {
    view.release()
  }
  self.surface_view.release()
  if self.screenshot_capture_texture is Some(texture) {
    texture.release()
  }
  self.surface_texture.release()
  self.surface_tex.release()
}

///|
fn GpuSurfaceState::release(self : GpuSurfaceState) -> Unit {
  if self.frame is Some(frame) {
    frame.release()
  }
  if self.msaa_view is Some(view) {
    view.release()
  }
  if self.msaa_texture is Some(texture) {
    texture.release()
  }
  for entry in self.depth_attachments.iter() {
    let (_, attachment) = entry
    attachment.view.release()
    attachment.texture.release()
  }
  self.surface.release()
}

///|
fn Mesh2dMaterialBindGroupCacheEntry::release(
  self : Mesh2dMaterialBindGroupCacheEntry,
) -> Unit {
  self.bind_group.release()
  for buffer in self.uniform_buffers {
    buffer.release()
  }
}

///|
fn GpuQueuedLineGizmoDraw::release(self : GpuQueuedLineGizmoDraw) -> Unit {
  self.list_position_buffer.release()
  self.list_color_buffer.release()
  self.strip_position_buffer.release()
  self.strip_color_buffer.release()
}

///|
fn Mesh3dMaterialPipelineLayoutCacheEntry::release(
  self : Mesh3dMaterialPipelineLayoutCacheEntry,
) -> Unit {
  self.pipeline_layout.release()
  self.material_bind_group_layout.release()
  self.draw_bind_group_layout.release()
  self.binding_arrays_bind_group_layout.release()
  self.view_bind_group_layout.release()
}

///|
fn GpuStorageSlot::release(self : GpuStorageSlot) -> Unit {
  self.bind_group.release()
  self.buffer.release()
}

///|
fn RenderContext::shutdown(self : RenderContext) -> Unit {
  if self.shutdown_complete {
    return
  }
  self.shutdown_complete = true
  ignore(self.device.poll(wait=true))
  self.surface_resources.release()
  self.texture_resources.release()
  self.mesh_resources.release()
  self.queue.release()
  self.device.release()
  self.adapter.release()
  self.instance.release()
}
