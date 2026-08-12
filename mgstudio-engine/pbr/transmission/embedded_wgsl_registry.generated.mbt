// Auto-generated. Do not edit manually.

///|
fn register_embedded_wgsl_sources_generated() -> Unit {
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/transmission/transmission.wgsl", transmission_wgsl_source, "bevy_pbr::transmission",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/transmission/transmission.wgsl",
    @asset.asset_text_to_bytes(transmission_wgsl_source),
  )
}
