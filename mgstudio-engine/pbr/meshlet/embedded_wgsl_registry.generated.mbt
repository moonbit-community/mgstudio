// Auto-generated. Do not edit manually.

///|
fn register_embedded_wgsl_sources_generated() -> Unit {
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/clear_visibility_buffer.wgsl", clear_visibility_buffer_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/clear_visibility_buffer.wgsl",
    @asset.asset_text_to_bytes(clear_visibility_buffer_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/cull_bvh.wgsl", cull_bvh_wgsl_source,
  )
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/cull_clusters.wgsl", cull_clusters_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/cull_clusters.wgsl",
    @asset.asset_text_to_bytes(cull_clusters_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/cull_instances.wgsl", cull_instances_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/cull_instances.wgsl",
    @asset.asset_text_to_bytes(cull_instances_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/meshlet/dummy_visibility_buffer_resolve.wgsl", dummy_visibility_buffer_resolve_wgsl_source,
    "bevy_pbr::meshlet_visibility_buffer_resolve",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/dummy_visibility_buffer_resolve.wgsl",
    @asset.asset_text_to_bytes(dummy_visibility_buffer_resolve_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/fill_counts.wgsl", fill_counts_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/fill_counts.wgsl",
    @asset.asset_text_to_bytes(fill_counts_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/meshlet/meshlet_bindings.wgsl", meshlet_bindings_wgsl_source, "bevy_pbr::meshlet_bindings",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/meshlet_bindings.wgsl",
    @asset.asset_text_to_bytes(meshlet_bindings_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/meshlet/meshlet_cull_shared.wgsl", meshlet_cull_shared_wgsl_source, "bevy_pbr::meshlet_cull_shared",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/meshlet_cull_shared.wgsl",
    @asset.asset_text_to_bytes(meshlet_cull_shared_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/meshlet_mesh_material.wgsl", meshlet_mesh_material_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/meshlet_mesh_material.wgsl",
    @asset.asset_text_to_bytes(meshlet_mesh_material_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/remap_1d_to_2d_dispatch.wgsl", remap_one_d_to_two_d_dispatch_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/remap_1d_to_2d_dispatch.wgsl",
    @asset.asset_text_to_bytes(remap_one_d_to_two_d_dispatch_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/resolve_render_targets.wgsl", resolve_render_targets_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/resolve_render_targets.wgsl",
    @asset.asset_text_to_bytes(resolve_render_targets_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/visibility_buffer_hardware_raster.wgsl", visibility_buffer_hardware_raster_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/visibility_buffer_hardware_raster.wgsl",
    @asset.asset_text_to_bytes(visibility_buffer_hardware_raster_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/meshlet/visibility_buffer_resolve.wgsl", visibility_buffer_resolve_wgsl_source,
    "bevy_pbr::meshlet_visibility_buffer_resolve",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/visibility_buffer_resolve.wgsl",
    @asset.asset_text_to_bytes(visibility_buffer_resolve_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/meshlet/visibility_buffer_software_raster.wgsl", visibility_buffer_software_raster_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/meshlet/visibility_buffer_software_raster.wgsl",
    @asset.asset_text_to_bytes(visibility_buffer_software_raster_wgsl_source),
  )
}
