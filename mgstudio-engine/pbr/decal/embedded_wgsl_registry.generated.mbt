// Auto-generated. Do not edit manually.

///|
fn register_embedded_wgsl_sources_generated() -> Unit {
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/decal/clustered.wgsl", clustered_wgsl_source, "bevy_pbr::decal::clustered",
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/decal/forward_decal.wgsl", forward_decal_wgsl_source, "bevy_pbr::decal::forward",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/decal/forward_decal.wgsl",
    @asset.asset_text_to_bytes(forward_decal_wgsl_source),
  )
}
