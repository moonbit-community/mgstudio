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
fn mesh3d_forward_shader_defines(
  skinned : Bool,
  tonemap_in_shader : Bool,
  tonemapping_mode : Int,
  deband_dither_enabled : Bool,
  distance_fog : Bool,
  shadow_filter_method : Int,
  lightmapped? : Bool = false,
) -> @hashmap.HashMap[String, Bool] {
  let defines : @hashmap.HashMap[String, Bool] = HashMap([])
  defines.set("VERTEX_POSITIONS", true)
  defines.set("VERTEX_NORMALS", true)
  defines.set("VERTEX_UVS", true)
  defines.set("VERTEX_UVS_A", true)
  defines.set("VERTEX_COLORS", true)
  defines.set("VERTEX_OUTPUT_INSTANCE_INDEX", true)
  defines.set("MAY_DISCARD", true)
  if skinned {
    defines.set("SKINNED", true)
  }
  if lightmapped {
    defines.set("LIGHTMAP", true)
  }
  match shadow_filter_method {
    0 => defines.set("SHADOW_FILTER_METHOD_HARDWARE_2X2", true)
    2 => defines.set("SHADOW_FILTER_METHOD_TEMPORAL", true)
    _ => defines.set("SHADOW_FILTER_METHOD_GAUSSIAN", true)
  }
  if tonemap_in_shader {
    defines.set("TONEMAP_IN_SHADER", true)
    defines.set(tonemapping_method_define(tonemapping_mode), true)
    if deband_dither_enabled {
      defines.set("DEBAND_DITHER", true)
    }
  }
  if distance_fog {
    defines.set("DISTANCE_FOG", true)
  }
  defines
}

///|
fn mesh3d_forward_value_defines(
  descriptor? : @render_resource.RenderPipelineDescriptor? = None,
) -> @hashmap.HashMap[String, @wgsl_common.ShaderDefValue] {
  let value_defines = default_wgsl_value_defines()
  value_defines.set("TONEMAPPING_LUT_TEXTURE_BINDING_INDEX", wgsl_def_int(18))
  value_defines.set("TONEMAPPING_LUT_SAMPLER_BINDING_INDEX", wgsl_def_int(19))
  let apply_defs = fn(shader_defs : Array[@render_resource.ShaderDefVal]) {
    for shader_def in shader_defs {
      match shader_def {
        Int(name, value) => value_defines.set(name, Int(value))
        UInt(name, value) => value_defines.set(name, UInt(value))
        String(name, value) => value_defines.set(name, Raw(value))
        Bool(_, _) | Flag(_) => ()
      }
    }
  }
  match descriptor {
    Some(desc) => {
      apply_defs(desc.vertex.shader_defs)
      match desc.fragment {
        Some(fragment) => apply_defs(fragment.shader_defs)
        None => ()
      }
    }
    None => ()
  }
  value_defines
}

///|
fn mesh3d_shadow_depth_supports_native_unclipped_depth(
  backend : RenderContext,
  directional_light : Bool,
) -> Bool {
  directional_light &&
  backend.device.supported_features_contains_u32(
    @wgpu.FEATURE_NAME_DEPTH_CLIP_CONTROL,
  )
}

///|
fn mesh3d_shadow_depth_should_emulate_unclipped_depth(
  backend : RenderContext,
  directional_light : Bool,
) -> Bool {
  directional_light &&
  !mesh3d_shadow_depth_supports_native_unclipped_depth(
    backend, directional_light,
  )
}

///|
fn mesh3d_error_scope_message(
  result : @wgpu.ErrorScopeResult,
  fallback : String,
) -> String {
  let message = result.message.trim().to_owned()
  if message == "" {
    fallback
  } else {
    "\{fallback}: \{message}"
  }
}

///|
fn ensure_mesh3d_pipeline_layout_resources(
  backend : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
) -> Unit raise RenderContextError {
  ensure_sprite_texture_layout(backend)
  if mesh3d_resources.state.val.mesh3d_pipeline_layout is None {
    let view_stage = ss(@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT)
    let mesh_view_layout = mesh3d_default_mesh_view_layout(
      backend=Some(backend),
    )
    let view_builder = @wgpu.BindGroupLayoutBuilder::new(
      max_entries=mesh_view_layout.main_entries.length().to_uint64(),
    )
    let view_ok = mesh3d_add_mesh_view_layout_entries(
      view_builder,
      mesh_view_layout.main_entries,
    )
    if !view_ok {
      view_builder.free()
      fatal("wgpu: failed to build mesh3d view bind group layout")
    }
    let view_bgl = view_builder.finish(
      backend.device,
      label="mgstudio_mesh3d_view_bgl",
    )
    let frag = ss(@wgpu.SHADER_STAGE_FRAGMENT)
    let material_uniform_stage = ss(
      @wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT,
    )
    let material_builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=13UL)
    let material_ok = material_builder.add_buffer(
        0U,
        material_uniform_stage,
        @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
        min_binding_size=MESH3D_STANDARD_MATERIAL_UNIFORM_SIZE,
      ) &&
      material_builder.add_texture(
        1U,
        frag,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
      ) &&
      material_builder.add_sampler(
        2U,
        frag,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
      ) &&
      material_builder.add_texture(
        3U,
        frag,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
      ) &&
      material_builder.add_sampler(
        4U,
        frag,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
      ) &&
      material_builder.add_texture(
        5U,
        frag,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
      ) &&
      material_builder.add_sampler(
        6U,
        frag,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
      ) &&
      material_builder.add_texture(
        7U,
        frag,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
      ) &&
      material_builder.add_sampler(
        8U,
        frag,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
      ) &&
      material_builder.add_texture(
        9U,
        frag,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
      ) &&
      material_builder.add_sampler(
        10U,
        frag,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
      ) &&
      material_builder.add_texture(
        11U,
        frag,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
      ) &&
      material_builder.add_sampler(
        12U,
        frag,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
      )
    if !material_ok {
      material_builder.free()
      fatal("wgpu: failed to build mesh3d material bind group layout")
    }
    let material_bgl = material_builder.finish(
      backend.device,
      label="mgstudio_mesh3d_material_bgl",
    )
    let binding_arrays_builder = @wgpu.BindGroupLayoutBuilder::new(
      max_entries=mesh_view_layout.binding_array_entries.length().to_uint64(),
    )
    let binding_arrays_ok = mesh3d_add_mesh_view_layout_entries(
      binding_arrays_builder,
      mesh_view_layout.binding_array_entries,
    )
    if !binding_arrays_ok {
      binding_arrays_builder.free()
      fatal("wgpu: failed to build mesh3d binding-array bind group layout")
    }
    let binding_arrays_bgl = binding_arrays_builder.finish(
      backend.device,
      label="mgstudio_mesh3d_binding_arrays_bgl",
    )
    let mesh_builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=2UL)
    let mesh_ok = mesh_builder.add_buffer(
        0U,
        view_stage,
        @wgpu.BUFFER_BINDING_TYPE_READ_ONLY_STORAGE,
        min_binding_size=MESH3D_DRAW_STORAGE_STRIDE_BYTES,
      ) &&
      mesh_builder.add_buffer(
        1U,
        ss(@wgpu.SHADER_STAGE_VERTEX),
        @wgpu.BUFFER_BINDING_TYPE_READ_ONLY_STORAGE,
        min_binding_size=64UL,
      )
    if !mesh_ok {
      mesh_builder.free()
      fatal("wgpu: failed to build mesh3d draw bind group layout")
    }
    let mesh_bgl = mesh_builder.finish(
      backend.device,
      label="mgstudio_mesh3d_draw_bgl",
    )
    let pl = create_pipeline_layout_4(
      backend.device,
      view_bgl,
      binding_arrays_bgl,
      mesh_bgl,
      material_bgl,
    )
    mesh3d_resources.state.val.mesh3d_bgl_view = Some(view_bgl)
    mesh3d_resources.state.val.mesh3d_bgl_binding_arrays = Some(
      binding_arrays_bgl,
    )
    mesh3d_resources.state.val.mesh3d_bgl_draw = Some(mesh_bgl)
    mesh3d_resources.state.val.mesh3d_bgl_material = Some(material_bgl)
    mesh3d_resources.state.val.mesh3d_pipeline_layout = Some(pl)
    mesh3d_material_cache_clear(backend, mesh3d_resources)
  }
}

///|
fn mesh3d_volumetric_fog_color_format_for_target(
  backend : RenderContext,
  target_id : Int,
) -> UInt? {
  if target_id < 0 {
    match surface_target_format(backend, target_id) {
      Some(format) => Some(format.to_u32())
      None => None
    }
  } else {
    match find_texture(backend, target_id) {
      Some(texture) => Some(texture.format.to_u32())
      None => None
    }
  }
}

///|
pub fn RenderContext::mesh3d_volumetric_fog_pipeline_key_inputs(
  self : RenderContext,
  target_id : Int,
  hull_mesh_id : Int,
) -> (UInt, @mesh.VertexBufferLayout)? {
  guard mesh3d_volumetric_fog_color_format_for_target(self, target_id)
    is Some(color_format) else {
    return None
  }
  guard find_mesh(self, hull_mesh_id) is Some(hull_mesh) else { return None }
  guard hull_mesh.mesh_vertex_layout is Some(mesh_vertex_layout) else {
    return None
  }
  let position = @mesh.MeshVertexAttribute::position()
  let vertex_buffer_layout = mesh_vertex_layout.get_layout([
    @mesh.VertexAttributeDescriptor::new(
      shader_location=0,
      id=position.id(),
      name=position.name(),
    ),
  ]) catch {
    _ => return None
  }
  Some((color_format, vertex_buffer_layout))
}

///|
fn mesh3d_create_empty_bind_group_layout(
  backend : RenderContext,
  label : String,
) -> @wgpu.BindGroupLayout {
  let layout = backend.device.create_bind_group_layout_empty()
  layout.set_label(label)
  layout
}

///|
fn mesh3d_create_empty_bind_group(
  backend : RenderContext,
  layout : @wgpu.BindGroupLayout,
  label : String,
) -> @wgpu.BindGroup {
  let builder = @wgpu.BindGroupBuilder::new(max_entries=0UL)
  builder.finish(backend.device, layout, label~)
}

///|
fn mesh3d_default_draw_bind_group_layout_descriptor(
  lightmapped? : Bool = false,
) -> @render_resource.BindGroupLayoutDescriptor {
  let view_stage = (@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT).to_uint()
  let entries = [
    @render_resource.BindGroupLayoutEntry::new(
      0,
      view_stage,
      BufferBinding(Storage(true), false, MESH3D_DRAW_STORAGE_STRIDE_BYTES),
    ),
    @render_resource.BindGroupLayoutEntry::new(
      1,
      @wgpu.SHADER_STAGE_VERTEX.to_uint(),
      BufferBinding(Storage(true), false, MESH3D_SKINNING_STORAGE_STRIDE_BYTES),
    ),
  ]
  if lightmapped {
    entries.push(
      @render_resource.BindGroupLayoutEntry::new(
        4,
        @wgpu.SHADER_STAGE_FRAGMENT.to_uint(),
        TextureBinding(Float(true), D2, false),
      ),
    )
    entries.push(
      @render_resource.BindGroupLayoutEntry::new(
        5,
        @wgpu.SHADER_STAGE_FRAGMENT.to_uint(),
        SamplerBinding(Filtering),
      ),
    )
  }
  @render_resource.BindGroupLayoutDescriptor::new(
    if lightmapped {
      "lightmapped_mesh_layout"
    } else {
      "mesh_layout"
    },
    entries,
  )
}

///|
fn mesh3d_buffer_binding_type_to_wgpu(
  kind : @render_resource.BufferBindingType,
) -> UInt {
  match kind {
    Uniform => @wgpu.BUFFER_BINDING_TYPE_UNIFORM
    Storage(read_only) =>
      if read_only {
        @wgpu.BUFFER_BINDING_TYPE_READ_ONLY_STORAGE
      } else {
        @wgpu.BUFFER_BINDING_TYPE_STORAGE
      }
  }
}

///|
fn mesh3d_texture_sample_type_to_wgpu(
  kind : @render_resource.TextureSampleType,
) -> UInt {
  match kind {
    Float(filterable) =>
      if filterable {
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT
      } else {
        @wgpu.TEXTURE_SAMPLE_TYPE_UNFILTERABLE_FLOAT
      }
    Depth => @wgpu.TEXTURE_SAMPLE_TYPE_DEPTH
    SInt => @wgpu.TEXTURE_SAMPLE_TYPE_SINT
    UInt => @wgpu.TEXTURE_SAMPLE_TYPE_UINT
  }
}

///|
fn mesh3d_texture_view_dimension_to_wgpu(
  dimension : @render_resource.TextureViewDimension,
) -> UInt {
  match dimension {
    D1 => @wgpu.TEXTURE_VIEW_DIMENSION_1D
    D2 => @wgpu.TEXTURE_VIEW_DIMENSION_2D
    D2Array => @wgpu.TEXTURE_VIEW_DIMENSION_2D_ARRAY
    Cube => @wgpu.TEXTURE_VIEW_DIMENSION_CUBE
    CubeArray => @wgpu.TEXTURE_VIEW_DIMENSION_CUBE_ARRAY
    D3 => @wgpu.TEXTURE_VIEW_DIMENSION_3D
  }
}

///|
fn mesh3d_sampler_binding_type_to_wgpu(
  kind : @render_resource.SamplerBindingType,
) -> UInt {
  match kind {
    Filtering => @wgpu.SAMPLER_BINDING_TYPE_FILTERING
    NonFiltering => @wgpu.SAMPLER_BINDING_TYPE_NON_FILTERING
    Comparison => @wgpu.SAMPLER_BINDING_TYPE_COMPARISON
  }
}

///|
fn mesh3d_storage_texture_access_to_wgpu(
  access : @render_resource.StorageTextureAccess,
) -> UInt {
  match access {
    WriteOnly => @wgpu.STORAGE_TEXTURE_ACCESS_WRITE_ONLY
    ReadOnly => @wgpu.STORAGE_TEXTURE_ACCESS_READ_ONLY
    ReadWrite => @wgpu.STORAGE_TEXTURE_ACCESS_READ_WRITE
  }
}

///|
fn mesh3d_add_render_resource_layout_entry(
  builder : @wgpu.BindGroupLayoutBuilder,
  entry : @render_resource.BindGroupLayoutEntry,
) -> Bool {
  if entry.binding() < 0 {
    return false
  }
  let binding = entry.binding().reinterpret_as_uint()
  let visibility = ss(entry.visibility().to_uint64())
  let count = if entry.count() > 1 {
    entry.count().reinterpret_as_uint()
  } else {
    1U
  }
  match entry.kind() {
    Buffer =>
      builder.add_buffer(
        binding,
        visibility,
        @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
        min_binding_size=0UL,
      )
    Texture =>
      builder.add_texture(
        binding,
        visibility,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
        count~,
      )
    Sampler =>
      builder.add_sampler(
        binding,
        visibility,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
        count~,
      )
    StorageTexture =>
      builder.add_storage_texture(
        binding,
        visibility,
        @wgpu.STORAGE_TEXTURE_ACCESS_WRITE_ONLY,
        tf(@wgpu.TEXTURE_FORMAT_RGBA8_UNORM),
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
      )
    External => false
    BufferBinding(buffer_kind, has_dynamic_offset, min_binding_size) =>
      builder.add_buffer(
        binding,
        visibility,
        mesh3d_buffer_binding_type_to_wgpu(buffer_kind),
        has_dynamic_offset~,
        min_binding_size~,
      )
    TextureBinding(sample_type, view_dimension, multisampled) =>
      builder.add_texture(
        binding,
        visibility,
        mesh3d_texture_sample_type_to_wgpu(sample_type),
        mesh3d_texture_view_dimension_to_wgpu(view_dimension),
        multisampled~,
        count~,
      )
    SamplerBinding(sampler_type) =>
      builder.add_sampler(
        binding,
        visibility,
        mesh3d_sampler_binding_type_to_wgpu(sampler_type),
        count~,
      )
    StorageTextureBinding(access, format, view_dimension) =>
      builder.add_storage_texture(
        binding,
        visibility,
        mesh3d_storage_texture_access_to_wgpu(access),
        tf(format),
        mesh3d_texture_view_dimension_to_wgpu(view_dimension),
      )
  }
}

///|
fn mesh3d_create_bind_group_layout_from_descriptor(
  backend : RenderContext,
  descriptor : @render_resource.BindGroupLayoutDescriptor,
  label_suffix : String,
) -> @wgpu.BindGroupLayout raise RenderContextError {
  let entries = descriptor.entries()
  let builder = @wgpu.BindGroupLayoutBuilder::new(
    max_entries=mesh3d_bind_group_layout_descriptor_capacity(descriptor),
  )
  for entry in entries {
    if !mesh3d_add_render_resource_layout_entry(builder, entry) {
      builder.free()
      fatal(
        "wgpu: unsupported mesh3d bind group layout descriptor entry in " +
        descriptor.label(),
      )
    }
  }
  backend.device.push_error_scope(@wgpu.ERROR_FILTER_VALIDATION)
  let layout = builder.finish(
    backend.device,
    label="mgstudio_mesh3d_descriptor_bgl_" +
      label_suffix +
      "_" +
      descriptor.label(),
  )
  let result = backend.device.pop_error_scope_sync_result(backend.instance)
  if result.error_type != @wgpu.ERROR_TYPE_NO_ERROR {
    let message = mesh3d_error_scope_message(
      result,
      "wgpu: failed to create mesh3d bind group layout " + descriptor.label(),
    )
    layout.release()
    fatal(message)
  }
  layout
}

///|
fn mesh3d_bind_group_layout_descriptor_capacity(
  descriptor : @render_resource.BindGroupLayoutDescriptor,
) -> UInt64 {
  let mut max_binding = -1
  for entry in descriptor.entries() {
    if entry.binding() > max_binding {
      max_binding = entry.binding()
    }
  }
  if max_binding < 0 {
    0UL
  } else {
    (max_binding + 1).to_uint64()
  }
}

///|
fn mesh3d_descriptor_material_layout(
  descriptor : @render_resource.RenderPipelineDescriptor?,
) -> @render_resource.BindGroupLayoutDescriptor? {
  mesh3d_descriptor_bind_group_layout(descriptor, 3)
}

///|
fn mesh3d_descriptor_bind_group_layout_exact(
  descriptor : @render_resource.RenderPipelineDescriptor?,
  index : Int,
) -> @render_resource.BindGroupLayoutDescriptor? {
  guard descriptor is Some(descriptor0) else { return None }
  if index < 0 || descriptor0.layout.length() <= index {
    return None
  }
  Some(descriptor0.layout[index])
}

///|
fn mesh3d_descriptor_bind_group_layout(
  descriptor : @render_resource.RenderPipelineDescriptor?,
  index : Int,
) -> @render_resource.BindGroupLayoutDescriptor? {
  guard descriptor is Some(descriptor0) else { return None }
  if index < 0 || descriptor0.layout.length() <= index {
    return None
  }
  let layout = descriptor0.layout[index]
  if layout.entries().length() == 0 {
    return None
  }
  Some(layout)
}

///|
fn mesh3d_bind_group_layout_descriptor_view_dynamic_offsets(
  layout : @render_resource.BindGroupLayoutDescriptor,
  light_probes_uniform_offset~ : UInt,
  fog_uniform_offset? : UInt = 0U,
  contact_shadows_uniform_offset? : UInt = 0U,
) -> Array[UInt] {
  let offsets : Array[UInt] = []
  for entry in layout.entries() {
    match entry.kind() {
      BufferBinding(_, has_dynamic_offset, _) =>
        if has_dynamic_offset {
          if entry.binding() == 12 {
            offsets.push(light_probes_uniform_offset)
          } else if entry.binding() == 13 {
            offsets.push(fog_uniform_offset)
          } else if entry.binding() == 16 {
            offsets.push(contact_shadows_uniform_offset)
          } else {
            offsets.push(0U)
          }
        }
      _ => ()
    }
  }
  offsets
}

///|
fn mesh3d_descriptor_view_bind_group_dynamic_offsets(
  backend : RenderContext,
  descriptor : @render_resource.RenderPipelineDescriptor?,
  index : Int,
  light_probes_uniform_offset~ : UInt,
) -> Array[UInt] {
  guard mesh3d_descriptor_bind_group_layout(descriptor, index) is Some(layout) else {
    if descriptor is None && index == 0 {
      return mesh3d_bind_group_layout_descriptor_view_dynamic_offsets(
        mesh3d_default_mesh_view_layout(backend=Some(backend)).main_bind_group_layout_descriptor(),
        light_probes_uniform_offset~,
      )
    }
    return []
  }
  mesh3d_bind_group_layout_descriptor_view_dynamic_offsets(
    layout,
    light_probes_uniform_offset~,
  )
}

///|
fn mesh3d_material_pipeline_layout_cache_get(
  backend : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  material_pipeline_id : UInt64,
  view_layout_key_bits : UInt,
  draw_layout_lightmapped : Bool,
) -> Mesh3dMaterialPipelineLayoutCacheEntry? {
  backend |> ignore
  for entry in mesh3d_resources.state.val.mesh3d_material_pipeline_layout_cache {
    if entry.material_pipeline_id == material_pipeline_id &&
      entry.view_layout_key_bits == view_layout_key_bits &&
      entry.draw_layout_lightmapped == draw_layout_lightmapped {
      return Some(entry)
    }
  }
  None
}

///|
fn mesh3d_material_pipeline_layout_get_or_create(
  backend : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  material_pipeline_id : UInt64,
  material_descriptor : @render_resource.RenderPipelineDescriptor?,
  default_view_layout_key? : @mesh_view_layout.MeshPipelineViewLayoutKey = MeshPipelineViewLayoutKey(),
  default_lightmapped? : Bool = false,
) -> Mesh3dMaterialPipelineLayoutCacheEntry raise RenderContextError {
  ensure_mesh3d_pipeline_layout_resources(backend, mesh3d_resources)
  let view_layout_key_bits = default_view_layout_key.bits()
  if material_pipeline_id == MESH3D_DEFAULT_MATERIAL_PIPELINE_ID {
    if view_layout_key_bits != 0U || default_lightmapped {
      if mesh3d_material_pipeline_layout_cache_get(
          backend, mesh3d_resources, material_pipeline_id, view_layout_key_bits,
          default_lightmapped,
        )
        is Some(entry) {
        return entry
      }
      let draw_layout_descriptor = mesh3d_default_draw_bind_group_layout_descriptor(
        lightmapped=default_lightmapped,
      )
      let draw_bgl = if default_lightmapped {
        mesh3d_create_bind_group_layout_from_descriptor(
          backend, draw_layout_descriptor, "default_draw_lightmapped",
        )
      } else {
        guard mesh3d_resources.state.val.mesh3d_bgl_draw is Some(base_draw_bgl) else {
          fatal("wgpu: missing mesh3d draw bind group layout")
        }
        base_draw_bgl
      }
      guard mesh3d_resources.state.val.mesh3d_bgl_material is Some(material_bgl) else {
        fatal("wgpu: missing mesh3d material bind group layout")
      }
      let mesh_view_layout = @mesh_view_layout.render3d_mesh_pipeline_view_layout(
        true,
        true,
        default_view_layout_key,
        multiple_light_probes_in_array=mesh3d_light_probe_binding_arrays_are_usable(
          backend,
        ),
        clustered_decals_usable=mesh3d_clustered_decals_are_usable(backend),
        irradiance_volumes_usable=false,
        oit_supported=false,
      )
      let view_bgl = mesh3d_create_bind_group_layout_from_descriptor(
        backend,
        mesh_view_layout.main_bind_group_layout_descriptor(),
        "default_view_" + view_layout_key_bits.to_string(),
      )
      let binding_arrays_bgl = mesh3d_create_bind_group_layout_from_descriptor(
        backend,
        mesh_view_layout.binding_array_bind_group_layout_descriptor(),
        "default_binding_arrays_" + view_layout_key_bits.to_string(),
      )
      let pipeline_layout = create_pipeline_layout_4(
        backend.device,
        view_bgl,
        binding_arrays_bgl,
        draw_bgl,
        material_bgl,
      )
      draw_bgl.add_ref_raw()
      material_bgl.add_ref_raw()
      let entry = {
        material_pipeline_id,
        view_layout_key_bits,
        draw_layout_lightmapped: default_lightmapped,
        view_bind_group_layout_descriptor: mesh_view_layout.main_bind_group_layout_descriptor(),
        view_bind_group_layout: view_bgl,
        binding_arrays_bind_group_layout_descriptor: mesh_view_layout.binding_array_bind_group_layout_descriptor(),
        binding_arrays_bind_group_layout: binding_arrays_bgl,
        draw_bind_group_layout_descriptor: draw_layout_descriptor,
        draw_bind_group_layout: draw_bgl,
        material_bind_group_layout: material_bgl,
        pipeline_layout,
      }
      mesh3d_resources.state.val.mesh3d_material_pipeline_layout_cache.push(
        entry,
      )
      return entry
    }
    guard mesh3d_resources.state.val.mesh3d_bgl_view is Some(view_bgl) else {
      fatal("wgpu: missing mesh3d view bind group layout")
    }
    guard mesh3d_resources.state.val.mesh3d_bgl_binding_arrays
      is Some(binding_arrays_bgl) else {
      fatal("wgpu: missing mesh3d binding-array bind group layout")
    }
    guard mesh3d_resources.state.val.mesh3d_bgl_draw is Some(draw_bgl) else {
      fatal("wgpu: missing mesh3d draw bind group layout")
    }
    guard mesh3d_resources.state.val.mesh3d_bgl_material is Some(material_bgl) else {
      fatal("wgpu: missing mesh3d material bind group layout")
    }
    guard mesh3d_resources.state.val.mesh3d_pipeline_layout
      is Some(pipeline_layout) else {
      fatal("wgpu: missing mesh3d pipeline layout")
    }
    let mesh_view_layout = mesh3d_default_mesh_view_layout(
      backend=Some(backend),
    )
    return {
      material_pipeline_id,
      view_layout_key_bits,
      draw_layout_lightmapped: false,
      view_bind_group_layout_descriptor: mesh_view_layout.main_bind_group_layout_descriptor(),
      view_bind_group_layout: view_bgl,
      binding_arrays_bind_group_layout_descriptor: mesh_view_layout.binding_array_bind_group_layout_descriptor(),
      binding_arrays_bind_group_layout: binding_arrays_bgl,
      draw_bind_group_layout_descriptor: mesh3d_default_draw_bind_group_layout_descriptor(),
      draw_bind_group_layout: draw_bgl,
      material_bind_group_layout: material_bgl,
      pipeline_layout,
    }
  }
  if mesh3d_material_pipeline_layout_cache_get(
      backend, mesh3d_resources, material_pipeline_id, 0U, false,
    )
    is Some(entry) {
    return entry
  }
  guard mesh3d_descriptor_bind_group_layout(material_descriptor, 0)
    is Some(view_layout_descriptor) else {
    fatal("wgpu: material pipeline descriptor is missing group 0 view layout")
  }
  guard mesh3d_descriptor_bind_group_layout_exact(material_descriptor, 1)
    is Some(binding_arrays_layout_descriptor) else {
    fatal(
      "wgpu: material pipeline descriptor is missing group 1 binding-array layout",
    )
  }
  guard mesh3d_descriptor_bind_group_layout(material_descriptor, 2)
    is Some(draw_layout_descriptor) else {
    fatal("wgpu: material pipeline descriptor is missing group 2 draw layout")
  }
  let label_suffix = material_pipeline_id.to_string()
  let view_bgl = mesh3d_create_bind_group_layout_from_descriptor(
    backend,
    view_layout_descriptor,
    label_suffix + "_view",
  )
  let binding_arrays_bgl = mesh3d_create_bind_group_layout_from_descriptor(
    backend,
    binding_arrays_layout_descriptor,
    label_suffix + "_binding_arrays",
  )
  let draw_bgl = mesh3d_create_bind_group_layout_from_descriptor(
    backend,
    draw_layout_descriptor,
    label_suffix + "_draw",
  )
  let material_bgl = match
    mesh3d_descriptor_material_layout(material_descriptor) {
    Some(material_layout_descriptor) =>
      mesh3d_create_bind_group_layout_from_descriptor(
        backend,
        material_layout_descriptor,
        label_suffix + "_material",
      )
    None =>
      mesh3d_create_empty_bind_group_layout(
        backend,
        "mgstudio_mesh3d_empty_material_bgl_" + label_suffix,
      )
  }
  backend.device.push_error_scope(@wgpu.ERROR_FILTER_VALIDATION)
  let pipeline_layout = create_pipeline_layout_4(
    backend.device,
    view_bgl,
    binding_arrays_bgl,
    draw_bgl,
    material_bgl,
  )
  let pipeline_layout_result = backend.device.pop_error_scope_sync_result(
    backend.instance,
  )
  if pipeline_layout_result.error_type != @wgpu.ERROR_TYPE_NO_ERROR {
    let message = mesh3d_error_scope_message(
      pipeline_layout_result,
      "wgpu: failed to create mesh3d material pipeline layout " + label_suffix,
    )
    pipeline_layout.release()
    fatal(message)
  }
  let entry = {
    material_pipeline_id,
    view_layout_key_bits: 0U,
    draw_layout_lightmapped: false,
    view_bind_group_layout_descriptor: view_layout_descriptor,
    view_bind_group_layout: view_bgl,
    binding_arrays_bind_group_layout_descriptor: binding_arrays_layout_descriptor,
    binding_arrays_bind_group_layout: binding_arrays_bgl,
    draw_bind_group_layout_descriptor: draw_layout_descriptor,
    draw_bind_group_layout: draw_bgl,
    material_bind_group_layout: material_bgl,
    pipeline_layout,
  }
  mesh3d_resources.state.val.mesh3d_material_pipeline_layout_cache.push(entry)
  entry
}

///|
fn ensure_mesh3d_shadow_pipeline_layout_resources(
  backend : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
) -> Unit raise RenderContextError {
  ensure_mesh3d_pipeline_layout_resources(backend, mesh3d_resources)
  if mesh3d_resources.state.val.mesh3d_shadow_pipeline_layout_depth_only is None ||
    mesh3d_resources.state.val.mesh3d_shadow_pipeline_layout_material is None {
    let view_stage = ss(@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT)
    let view_builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=3UL)
    let view_ok = view_builder.add_buffer(
        0U,
        view_stage,
        @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
        min_binding_size=MESH3D_VIEW_BUFFER_SIZE,
      ) &&
      view_builder.add_buffer(
        1U,
        view_stage,
        @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
        min_binding_size=MESH3D_GLOBALS_BUFFER_SIZE,
      ) &&
      view_builder.add_buffer(
        14U,
        ss(@wgpu.SHADER_STAGE_VERTEX),
        @wgpu.BUFFER_BINDING_TYPE_READ_ONLY_STORAGE,
        min_binding_size=MESH3D_VISIBILITY_RANGES_BUFFER_SIZE,
      )
    if !view_ok {
      view_builder.free()
      fatal("wgpu: failed to build mesh3d shadow view bind group layout")
    }
    let view_bgl = view_builder.finish(
      backend.device,
      label="mgstudio_mesh3d_shadow_view_bgl",
    )
    let empty_bgl = mesh3d_create_empty_bind_group_layout(
      backend, "mgstudio_mesh3d_shadow_empty_bgl",
    )
    guard mesh3d_resources.state.val.mesh3d_bgl_draw is Some(mesh_bgl) else {
      fatal("wgpu: missing mesh3d draw bind group layout for shadows")
    }
    guard mesh3d_resources.state.val.mesh3d_bgl_material is Some(material_bgl) else {
      fatal("wgpu: missing mesh3d material bind group layout for shadows")
    }
    let depth_only_layout = create_pipeline_layout_4(
      backend.device,
      view_bgl,
      empty_bgl,
      mesh_bgl,
      empty_bgl,
    )
    let material_layout = create_pipeline_layout_4(
      backend.device,
      view_bgl,
      empty_bgl,
      mesh_bgl,
      material_bgl,
    )
    mesh3d_resources.state.val.mesh3d_shadow_bgl_view = Some(view_bgl)
    mesh3d_resources.state.val.mesh3d_shadow_bgl_empty = Some(empty_bgl)
    mesh3d_resources.state.val.mesh3d_shadow_pipeline_layout_depth_only = Some(
      depth_only_layout,
    )
    mesh3d_resources.state.val.mesh3d_shadow_pipeline_layout_material = Some(
      material_layout,
    )
    mesh3d_resources.state.val.mesh3d_shadow_empty_bg = None
  }
  if mesh3d_resources.state.val.mesh3d_shadow_empty_bg is None {
    guard mesh3d_resources.state.val.mesh3d_shadow_bgl_empty is Some(empty_bgl) else {
      return
    }
    mesh3d_resources.state.val.mesh3d_shadow_empty_bg = Some(
      mesh3d_create_empty_bind_group(
        backend, empty_bgl, "mgstudio_mesh3d_shadow_empty_bg",
      ),
    )
  }
}

///|
