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
// Bevy source: `bevy/crates/bevy_render/src/render_resource/pipeline_cache.rs`.

///|
fn create_bind_group_layout_from_render_resource_descriptor(
  device : @wgpu.Device,
  descriptor : @render_resource.BindGroupLayoutDescriptor,
  label_prefix : String,
) -> @wgpu.BindGroupLayout raise RenderContextError {
  let entries = descriptor.entries()
  if entries.length() == 0 {
    return device.create_bind_group_layout_empty()
  }
  let builder = @wgpu.BindGroupLayoutBuilder::new(
    max_entries=mesh3d_bind_group_layout_descriptor_capacity(descriptor),
  )
  for entry in entries {
    if !mesh3d_add_render_resource_layout_entry(builder, entry) {
      builder.free()
      fatal(
        "wgpu: unsupported bind group layout descriptor entry in " +
        descriptor.label(),
      )
    }
  }
  builder.finish(device, label="\{label_prefix}_\{descriptor.label()}")
}

///|
fn create_pipeline_cache_compute_layout(
  device : @wgpu.Device,
  descriptor : @render_resource.ComputePipelineDescriptor,
) -> (@wgpu.PipelineLayout, Array[@wgpu.BindGroupLayout]) raise RenderContextError {
  let bind_group_layouts : Array[@wgpu.BindGroupLayout] = []
  let layout_descriptors = descriptor.layout()
  for index in 0..<layout_descriptors.length() {
    let layout_descriptor = layout_descriptors[index]
    let layout = create_bind_group_layout_from_render_resource_descriptor(
      device,
      layout_descriptor,
      "mgstudio_pipeline_cache_compute_bgl_\{index}",
    )
    bind_group_layouts.push(layout)
  }
  let layout = if descriptor.immediate_size > 0U {
    device.create_pipeline_layout_with_immediates(bind_group_layouts, [
      (ss(@wgpu.SHADER_STAGE_COMPUTE), 0U, descriptor.immediate_size),
    ])
  } else {
    device.create_pipeline_layout_many(bind_group_layouts)
  }
  match descriptor.label() {
    Some(label) => layout.set_label("\{label} layout")
    None => layout.set_label("mgstudio_pipeline_cache_compute_layout")
  }
  (layout, bind_group_layouts)
}

///|
fn create_pipeline_cache_compute_pipeline(
  render_device : RenderDevice,
  shader_source : String,
  descriptor : @render_resource.ComputePipelineDescriptor,
) -> @render_resource.ComputePipeline raise RenderContextError {
  let device = render_device.wgpu_device()
  let shader_path = match descriptor.shader() {
    Some(path) => path
    None =>
      raise ShaderNotReady("compute pipeline shader path is not configured")
  }
  let shader = device.create_shader_module_wgsl(shader_source)
  let (layout, owned_bind_group_layouts) = create_pipeline_cache_compute_layout(
    device, descriptor,
  ) catch {
    err => {
      shader.release()
      raise err
    }
  }
  let entry = descriptor.entry_point().unwrap_or("main")
  let pipeline = device.create_compute_pipeline_with_layout_entry(
    layout, shader, entry,
  ) catch {
    err => {
      shader.release()
      layout.release()
      for bind_group_layout in owned_bind_group_layouts {
        bind_group_layout.release()
      }
      fatal(
        "wgpu: failed to create pipeline-cache compute pipeline \{shader_path}:\{entry}: \{err.message()}",
      )
    }
  }
  match descriptor.label() {
    Some(label) => pipeline.set_label(label)
    None => pipeline.set_label("mgstudio_pipeline_cache_compute_pipeline")
  }
  shader.release()
  layout.release()
  for bind_group_layout in owned_bind_group_layouts {
    bind_group_layout.release()
  }
  @render_resource.ComputePipeline::from_wgpu(pipeline)
}

///|
fn create_pipeline_cache_render_layout(
  device : @wgpu.Device,
  descriptor : @render_resource.RenderPipelineDescriptor,
) -> (@wgpu.PipelineLayout?, Array[@wgpu.BindGroupLayout]) raise RenderContextError {
  let layout_descriptors = descriptor.layout()
  let (bind_group_layouts, owned_bind_group_layouts) = match
    descriptor.native_layout() {
    Some(layouts) => (layouts, [])
    None => {
      let layouts : Array[@wgpu.BindGroupLayout] = []
      for index in 0..<layout_descriptors.length() {
        let layout_descriptor = layout_descriptors[index]
        let layout = create_bind_group_layout_from_render_resource_descriptor(
          device,
          layout_descriptor,
          "mgstudio_pipeline_cache_render_bgl_\{index}",
        )
        layouts.push(layout)
      }
      (layouts, layouts)
    }
  }
  if bind_group_layouts.length() == 0 && descriptor.immediate_size == 0U {
    return (None, owned_bind_group_layouts)
  }
  let layout = if descriptor.immediate_size > 0U {
    device.create_pipeline_layout_with_immediates(bind_group_layouts, [
      (
        ss(@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT),
        0U,
        descriptor.immediate_size,
      ),
    ])
  } else {
    device.create_pipeline_layout_many(bind_group_layouts)
  }
  match descriptor.label() {
    Some(label) => layout.set_label("\{label} layout")
    None => layout.set_label("mgstudio_pipeline_cache_render_layout")
  }
  (Some(layout), owned_bind_group_layouts)
}

///|
fn pipeline_cache_apply_vertex_buffer_layout(
  builder : @wgpu.RenderPipelineDescBuilder,
  vertex_buffer_layout : @mesh.VertexBufferLayout,
  first : Bool,
) -> Unit raise @wgpu.RenderPipelineDescError {
  if first {
    builder.set_vertex_buffer_layout(
      vertex_buffer_layout.array_stride.to_uint64(),
      mesh_vertex_step_mode_to_wgpu(vertex_buffer_layout.step_mode),
    )
  } else {
    ignore(
      builder.add_vertex_buffer_layout(
        vertex_buffer_layout.array_stride.to_uint64(),
        mesh_vertex_step_mode_to_wgpu(vertex_buffer_layout.step_mode),
      ),
    )
  }
  for attribute in vertex_buffer_layout.attributes {
    builder.add_vertex_attribute(
      mesh_vertex_format_to_wgpu(attribute.format),
      attribute.offset.to_uint64(),
      attribute.shader_location.reinterpret_as_uint(),
    )
  }
}

///|
fn pipeline_cache_apply_vertex_buffer_layouts(
  builder : @wgpu.RenderPipelineDescBuilder,
  vertex_buffer_layouts : Array[@mesh.VertexBufferLayout],
) -> Unit raise @wgpu.RenderPipelineDescError {
  for index in 0..<vertex_buffer_layouts.length() {
    pipeline_cache_apply_vertex_buffer_layout(
      builder,
      vertex_buffer_layouts[index],
      index == 0,
    )
  }
}

///|
fn pipeline_cache_apply_fragment_targets(
  builder : @wgpu.RenderPipelineDescBuilder,
  fragment : @render_resource.FragmentState?,
) -> Unit raise @wgpu.RenderPipelineDescError {
  match fragment {
    None => builder.clear_fragment()
    Some(fragment_state) => {
      let targets = fragment_state.targets()
      builder.set_color_target_count(targets.length().reinterpret_as_uint())
      for index in 0..<targets.length() {
        let index_u = index.reinterpret_as_uint()
        match targets[index] {
          Some(target) => {
            builder.set_color_target_format_at(index_u, tf(target.format()))
            builder.set_color_target_write_mask_at(index_u, target.write_mask())
          }
          None => builder.set_color_target_unused_at(index_u)
        }
      }
    }
  }
}

///|
fn pipeline_cache_apply_blend_state(
  builder : @wgpu.RenderPipelineDescBuilder,
  fragment : @render_resource.FragmentState?,
) -> Unit raise @wgpu.RenderPipelineDescError {
  let blend = match fragment {
    Some(fragment_state) => {
      let targets = fragment_state.targets()
      if targets.length() > 0 {
        match targets[0] {
          Some(target) => target.blend()
          None => None
        }
      } else {
        None
      }
    }
    None => None
  }
  match blend {
    Some(state) => {
      let color = state.color()
      let alpha = state.alpha()
      builder.set_blend_components(
        color.src_factor(),
        color.dst_factor(),
        color.operation(),
        alpha.src_factor(),
        alpha.dst_factor(),
        alpha.operation(),
      )
    }
    None => builder.disable_blend()
  }
}

///|
fn pipeline_cache_apply_primitive_state(
  builder : @wgpu.RenderPipelineDescBuilder,
  primitive : @render_resource.PrimitiveState,
) -> Unit raise RenderContextError {
  if primitive.front_face != @wgpu.FRONT_FACE_CCW {
    fatal("wgpu: render pipeline cache cannot yet express non-CCW front_face")
  }
  try {
    builder.set_topology_u32(primitive.topology)
    match primitive.strip_index_format {
      Some(format) => builder.set_strip_index_format_u32(format)
      None => ()
    }
    match primitive.cull_mode {
      Some(cull_mode) => builder.set_cull_mode_u32(cull_mode)
      None => builder.set_cull_mode_u32(@wgpu.CULL_MODE_NONE)
    }
    match primitive.polygon_mode {
      Some(polygon_mode) => builder.set_polygon_mode_u32(polygon_mode)
      None => ()
    }
    if primitive.unclipped_depth {
      builder.set_unclipped_depth(true)
    }
  } catch {
    err =>
      fatal("wgpu: failed to apply render primitive state: \{err.message()}")
  }
}

///|
fn pipeline_cache_apply_depth_stencil_state(
  builder : @wgpu.RenderPipelineDescBuilder,
  depth_stencil : @render_resource.DepthStencilState?,
) -> Unit raise RenderContextError {
  match depth_stencil {
    None => ()
    Some(depth) =>
      builder.set_depth_stencil(
        tf(depth.format),
        depth_write_enabled=depth.depth_write_enabled,
        depth_compare_u32=depth.depth_compare,
        depth_bias=depth.bias_constant,
        depth_bias_slope_scale=depth.bias_slope_scale,
        depth_bias_clamp=depth.bias_clamp,
      ) catch {
        err =>
          fatal("wgpu: failed to apply render depth state: \{err.message()}")
      }
  }
}

///|
fn pipeline_cache_apply_multisample_state(
  builder : @wgpu.RenderPipelineDescBuilder,
  multisample : @render_resource.MultisampleState,
) -> Unit raise RenderContextError {
  let mask = if multisample.mask == 0xffffffffffffffffUL {
    0xffffffffU
  } else if multisample.mask > 0xffffffffUL {
    fatal("wgpu: render pipeline cache cannot express 64-bit MSAA mask")
  } else {
    multisample.mask.to_uint()
  }
  builder.set_multisample(
    multisample.count,
    mask_u32=mask,
    alpha_to_coverage_enabled=multisample.alpha_to_coverage_enabled,
  ) catch {
    err =>
      fatal("wgpu: failed to apply render multisample state: \{err.message()}")
  }
}

///|
fn create_pipeline_cache_render_pipeline(
  render_device : RenderDevice,
  render_instance : RenderInstance,
  vertex_shader_source : String,
  fragment_shader_source : String?,
  descriptor : @render_resource.RenderPipelineDescriptor,
) -> @render_resource.RenderPipeline raise RenderContextError {
  let device = render_device.wgpu_device()
  let vertex = descriptor.vertex()
  let vertex_shader_path = match vertex.shader {
    Some(path) => path
    None =>
      raise ShaderNotReady(
        "render pipeline vertex shader path is not configured",
      )
  }
  device.push_error_scope(@wgpu.ERROR_FILTER_VALIDATION)
  let vertex_shader = device.create_shader_module_wgsl(vertex_shader_source)
  let vertex_shader_result = device.pop_error_scope_sync_result(
    render_instance.wgpu_instance(),
  )
  if vertex_shader_result.error_type != @wgpu.ERROR_TYPE_NO_ERROR {
    let message = mesh3d_error_scope_message(
      vertex_shader_result, "wgpu: failed to create pipeline-cache vertex shader module",
    )
    vertex_shader.release()
    raise Fatal(message)
  }
  let fragment = descriptor.fragment()
  let fragment_shader : @wgpu.ShaderModule? = match fragment {
    Some(fragment_state) =>
      match fragment_state.shader() {
        Some(fragment_shader_path) => {
          guard fragment_shader_source is Some(source) else {
            raise ShaderNotReady(
              "render pipeline fragment shader is not ready: \{fragment_shader_path}",
            )
          }
          device.push_error_scope(@wgpu.ERROR_FILTER_VALIDATION)
          let shader = device.create_shader_module_wgsl(source)
          let shader_result = device.pop_error_scope_sync_result(
            render_instance.wgpu_instance(),
          )
          if shader_result.error_type != @wgpu.ERROR_TYPE_NO_ERROR {
            let message = mesh3d_error_scope_message(
              shader_result, "wgpu: failed to create pipeline-cache fragment shader module",
            )
            shader.release()
            vertex_shader.release()
            raise Fatal(message)
          }
          Some(shader)
        }
        None =>
          raise ShaderNotReady(
            "render pipeline fragment shader path is not configured",
          )
      }
    None => None
  }
  let (layout, owned_bind_group_layouts) = create_pipeline_cache_render_layout(
    device, descriptor,
  ) catch {
    err => {
      vertex_shader.release()
      match fragment_shader {
        Some(shader) => shader.release()
        None => ()
      }
      raise err
    }
  }
  let pipeline = try {
    let builder = match layout {
      Some(pipeline_layout) =>
        @wgpu.RenderPipelineDescBuilder::new(
          vertex_shader,
          layout=pipeline_layout,
        )
      None => @wgpu.RenderPipelineDescBuilder::new(vertex_shader)
    }
    let vertex_entry = vertex.entry_point.unwrap_or("vertex")
    let fragment_entry = match fragment {
      Some(fragment_state) => fragment_state.entry_point().unwrap_or("fragment")
      None => "fragment"
    }
    builder.set_entry_points(vertex_entry, fragment_entry)
    match fragment_shader {
      Some(shader) => builder.set_fragment_module(shader)
      None => builder.clear_fragment()
    }
    pipeline_cache_apply_fragment_targets(builder, fragment)
    pipeline_cache_apply_primitive_state(builder, descriptor.primitive)
    pipeline_cache_apply_depth_stencil_state(builder, descriptor.depth_stencil)
    pipeline_cache_apply_multisample_state(builder, descriptor.multisample)
    pipeline_cache_apply_vertex_buffer_layouts(builder, vertex.buffers)
    pipeline_cache_apply_blend_state(builder, fragment)
    device.push_error_scope(@wgpu.ERROR_FILTER_VALIDATION)
    let pipeline = builder.create_pipeline(device)
    let pipeline_result = device.pop_error_scope_sync_result(
      render_instance.wgpu_instance(),
    )
    if pipeline_result.error_type != @wgpu.ERROR_TYPE_NO_ERROR {
      let message = mesh3d_error_scope_message(
        pipeline_result, "wgpu: failed to create pipeline-cache render pipeline",
      )
      pipeline.release()
      raise Fatal(message)
    }
    pipeline
  } catch {
    err => {
      vertex_shader.release()
      match fragment_shader {
        Some(shader) => shader.release()
        None => ()
      }
      match layout {
        Some(pipeline_layout) => pipeline_layout.release()
        None => ()
      }
      for bind_group_layout in owned_bind_group_layouts {
        bind_group_layout.release()
      }
      fatal(
        "wgpu: failed to create pipeline-cache render pipeline \{vertex_shader_path}: \{Repr(err).to_string()}",
      )
    }
  }
  match descriptor.label() {
    Some(label) => pipeline.set_label(label)
    None => pipeline.set_label("mgstudio_pipeline_cache_render_pipeline")
  }
  vertex_shader.release()
  match fragment_shader {
    Some(shader) => shader.release()
    None => ()
  }
  match layout {
    Some(pipeline_layout) => pipeline_layout.release()
    None => ()
  }
  for bind_group_layout in owned_bind_group_layouts {
    bind_group_layout.release()
  }
  @render_resource.RenderPipeline::from_wgpu(pipeline)
}

///|
pub fn materialize_pipeline_cache_render_pipeline_descriptor(
  render_device : RenderDevice,
  render_instance : RenderInstance,
  vertex_shader_source : String,
  fragment_shader_source : String?,
  descriptor : @render_resource.RenderPipelineDescriptor,
) -> @render_resource.RenderPipeline raise RenderContextError {
  create_pipeline_cache_render_pipeline(
    render_device, render_instance, vertex_shader_source, fragment_shader_source,
    descriptor,
  )
}

///|
pub fn materialize_pipeline_cache_compute_pipeline_descriptor(
  render_device : RenderDevice,
  shader_source : String,
  descriptor : @render_resource.ComputePipelineDescriptor,
) -> @render_resource.ComputePipeline raise RenderContextError {
  create_pipeline_cache_compute_pipeline(
    render_device, shader_source, descriptor,
  )
}
