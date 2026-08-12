// Auto-generated. Do not edit manually.

///|
fn register_embedded_wgsl_sources_generated() -> Unit {
  @shader_source.load_embedded_shader_source(
    "pbr/atmosphere/aerial_view_lut.wgsl", aerial_view_lut_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/atmosphere/aerial_view_lut.wgsl",
    @asset.asset_text_to_bytes(aerial_view_lut_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/atmosphere/bindings.wgsl", bindings_wgsl_source, "bevy_pbr::atmosphere::bindings",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/atmosphere/bindings.wgsl",
    @asset.asset_text_to_bytes(bindings_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/atmosphere/bruneton_functions.wgsl", bruneton_functions_wgsl_source, "bevy_pbr::atmosphere::bruneton_functions",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/atmosphere/bruneton_functions.wgsl",
    @asset.asset_text_to_bytes(bruneton_functions_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/atmosphere/environment.wgsl", environment_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/atmosphere/environment.wgsl",
    @asset.asset_text_to_bytes(environment_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/atmosphere/functions.wgsl", functions_wgsl_source, "bevy_pbr::atmosphere::functions",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/atmosphere/functions.wgsl",
    @asset.asset_text_to_bytes(functions_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/atmosphere/multiscattering_lut.wgsl", multiscattering_lut_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/atmosphere/multiscattering_lut.wgsl",
    @asset.asset_text_to_bytes(multiscattering_lut_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/atmosphere/render_sky.wgsl", render_sky_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/atmosphere/render_sky.wgsl",
    @asset.asset_text_to_bytes(render_sky_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/atmosphere/sky_view_lut.wgsl", sky_view_lut_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/atmosphere/sky_view_lut.wgsl",
    @asset.asset_text_to_bytes(sky_view_lut_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/atmosphere/transmittance_lut.wgsl", transmittance_lut_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/atmosphere/transmittance_lut.wgsl",
    @asset.asset_text_to_bytes(transmittance_lut_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/atmosphere/types.wgsl", types_wgsl_source, "bevy_pbr::atmosphere::types",
  )
}
