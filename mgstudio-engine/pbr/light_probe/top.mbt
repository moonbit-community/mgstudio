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
// Bevy source: `bevy/crates/bevy_pbr/src/light_probe/mod.rs`.

///|
const LIGHT_PROBE_PLUGIN_NAME : String = "mgstudio.pbr.light_probe.LightProbePlugin"

///|
pub const MAX_VIEW_LIGHT_PROBES : Int = 8

///|
pub let light_probe_extract_system_set : @app.SystemSet = @app.system_set(
  "mgstudio.pbr.light_probe.extract",
)

///|
pub const STANDARD_MATERIAL_FRAGMENT_SHADER_MIN_TEXTURE_BINDINGS : Int = 16

///|
pub const LIGHT_PROBES_UNIFORM_SIZE_BYTES : Int = 2048

///|
pub fn max_view_light_probes() -> Int {
  MAX_VIEW_LIGHT_PROBES
}

///|
pub struct LightProbePlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn LightProbePlugin::LightProbePlugin() -> LightProbePlugin {
  LightProbePlugin::{ }
}

///|
pub impl @app.Plugin for LightProbePlugin with fn name(_self) {
  LIGHT_PROBE_PLUGIN_NAME
}

///|
pub impl @app.Plugin for LightProbePlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  light_probe_plugin_with(app, self)
}

///|
pub struct LightProbePluginState {
  binding_arrays_supported : Bool
  extracted_probe_count : Int
}

///|
pub fn LightProbePluginState::LightProbePluginState() -> LightProbePluginState {
  { binding_arrays_supported: true, extracted_probe_count: 0, }
}

///|
pub fn light_probe_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  light_probe_plugin_with(app, LightProbePlugin())
}

///|
pub fn light_probe_plugin_with(
  app : @app.App[@ecs.World],
  _plugin : LightProbePlugin,
) -> @app.App[@ecs.World] {
  let app = app
    .add_plugins(
      EnvironmentMapGenerationPlugin::EnvironmentMapGenerationPlugin(),
    )
    .init_resource(fn() { LightProbePluginState::LightProbePluginState() })
  @render.try_with_render_app(app, fn(render_app) {
    render_app
    .add_systems(
      @render.render_startup_schedule_stage(),
      @app.system(init_light_probes_buffer).named(
        "mgstudio_pbr::init_light_probes_buffer",
      ),
    )
    .add_systems(
      @render.render_extract_schedule_stage(),
      @app.system(gather_environment_map_light_probes)
      .named("mgstudio_pbr::gather_environment_map_light_probes")
      .in_set(light_probe_extract_system_set),
    )
    .add_systems(
      @render.render_extract_schedule_stage(),
      @app.system(gather_irradiance_volume_light_probes)
      .named("mgstudio_pbr::gather_irradiance_volume_light_probes")
      .in_set(light_probe_extract_system_set),
    )
    .add_systems(
      @render.render_schedule_stage(),
      @app.system(upload_light_probes)
      .named("mgstudio_pbr::upload_light_probes")
      .in_set(@render.render_system_set_prepare_resources),
    )
  })
}

///|
pub fn init_light_probes_buffer(world : @ecs.World) -> Unit {
  if world.resource(ecs_key_light_probes_buffer).is_present() {
    return
  }
  world.insert_resource(ecs_key_light_probes_buffer, LightProbesBuffer())
}

///|
pub fn light_probe_plugin_state_with_extracted_probe_count(
  state : LightProbePluginState,
  extracted_probe_count : Int,
) -> LightProbePluginState {
  {
    ..state,
    extracted_probe_count: if extracted_probe_count < 0 {
      0
    } else {
      extracted_probe_count
    },
  }
}

///|
pub struct RenderLightProbe {
  light_from_world_transposed : Array[@math.Vec4]
  falloff : @math.Vec3
  bounding_sphere_radius : Float
  parallax_correction_bounds : @math.Vec3
  world_position : @math.Vec3
  texture_index : Int
  intensity : Float
  flags : Int
}

///|
pub fn RenderLightProbe::RenderLightProbe() -> RenderLightProbe {
  {
    light_from_world_transposed: [
      @math.Vec4::new(1.0F, 0.0F, 0.0F, 0.0F),
      @math.Vec4::new(0.0F, 1.0F, 0.0F, 0.0F),
      @math.Vec4::new(0.0F, 0.0F, 1.0F, 0.0F),
    ],
    falloff: @math.Vec3::new(0.0F, 0.0F, 0.0F),
    bounding_sphere_radius: 0.0F,
    parallax_correction_bounds: @math.Vec3::zero(),
    world_position: @math.Vec3::zero(),
    texture_index: -1,
    intensity: 1.0F,
    flags: 0,
  }
}

///|
pub const RENDER_LIGHT_PROBE_FLAG_AFFECTS_LIGHTMAPPED_MESH_DIFFUSE : Int = 1

///|
pub const RENDER_LIGHT_PROBE_FLAG_ENABLE_PARALLAX_CORRECTION : Int = 2

///|
pub fn render_light_probe_flags_insert(flags : Int, flag : Int) -> Int {
  flags | flag
}

///|
pub fn render_light_probe_flags_contains(flags : Int, flag : Int) -> Bool {
  (flags & flag) != 0
}

///|
pub struct LightProbeTextureId {
  diffuse : @asset.Handle[@asset.Image]?
  specular : @asset.Handle[@asset.Image]?
}

///|
pub fn LightProbeTextureId::environment_map(
  diffuse : @asset.Handle[@asset.Image],
  specular : @asset.Handle[@asset.Image],
) -> LightProbeTextureId {
  { diffuse: Some(diffuse), specular: Some(specular), }
}

///|
pub fn LightProbeTextureId::irradiance_volume(
  texture : @asset.Handle[@asset.Image],
) -> LightProbeTextureId {
  { diffuse: Some(texture), specular: Some(texture), }
}

///|
pub fn LightProbeTextureId::missing() -> LightProbeTextureId {
  { diffuse: None, specular: None, }
}

///|
fn light_probe_texture_key(texture : LightProbeTextureId) -> (Int, Int) {
  let diffuse_id = match texture.diffuse {
    Some(handle) => handle.id()
    None => -1
  }
  let specular_id = match texture.specular {
    Some(handle) => handle.id()
    None => -1
  }
  (diffuse_id, specular_id)
}

///|
pub struct RenderViewLightProbes {
  binding_index_to_textures : Array[LightProbeTextureId]
  cubemap_to_binding_index : @hashmap.HashMap[(Int, Int), Int]
  render_light_probes : Array[RenderLightProbe]
  main_entity_to_render_light_probe_index : Map[UInt64, UInt]
  mut view_light_probe_info : EnvironmentMapViewLightProbeInfo?
}

///|
pub struct LightProbeInfo {
  main_entity : @render.MainEntity
  world_from_light : @math.Affine3
  light_from_world : Array[@math.Vec4]
  falloff : @math.Vec3
  parallax_correction_bounds : @math.Vec3
  world_position : @math.Vec3
  bounding_sphere_radius : Float
  texture : LightProbeTextureId
  intensity : Float
  flags : Int
}

///|
pub fn LightProbeInfo::new(
  main_entity : @render.MainEntity,
  texture : @asset.Handle[@asset.Image]?,
) -> LightProbeInfo {
  let texture_id = match texture {
    Some(handle) => LightProbeTextureId::irradiance_volume(handle)
    None => LightProbeTextureId::missing()
  }
  {
    main_entity,
    world_from_light: @math.Affine3::identity(),
    light_from_world: [
      @math.Vec4::new(1.0F, 0.0F, 0.0F, 0.0F),
      @math.Vec4::new(0.0F, 1.0F, 0.0F, 0.0F),
      @math.Vec4::new(0.0F, 0.0F, 1.0F, 0.0F),
    ],
    falloff: @math.Vec3::zero(),
    parallax_correction_bounds: @math.Vec3::zero(),
    world_position: @math.Vec3::zero(),
    bounding_sphere_radius: 0.0F,
    texture: texture_id,
    intensity: 1.0F,
    flags: 0,
  }
}

///|
fn light_probe_image_is_loaded(
  image_assets : @render.RenderAssets[@render_texture.GpuImage],
  image : @asset.Handle[@asset.Image]?,
) -> Bool {
  match image {
    Some(handle) =>
      match image_assets.get(handle.id()) {
        Some(_) => true
        None => false
      }
    None => false
  }
}

///|
fn light_probe_entity_affine(
  world : @ecs.World,
  entity : @core.Entity,
) -> @math.Affine3 {
  match (try! world.get_by_key(entity, @transform.ecs_key_global_transform)) {
    Some(global_transform) => global_transform.affine()
    None =>
      match (try! world.get_by_key(entity, @transform.ecs_key_transform)) {
        Some(transform) =>
          @math.Affine3::from_scale_rotation_translation(
            transform.scale,
            transform.rotation,
            transform.translation,
          )
        None => @math.Affine3::identity()
      }
  }
}

///|
fn light_probe_parallax_bounds(
  parallax_correction : @light.ParallaxCorrection?,
) -> @math.Vec3 {
  match parallax_correction {
    Some(Auto) => @math.Vec3::splat(0.5F)
    Some(Custom(bounds)) => bounds
    Some(None) | None => @math.Vec3::zero()
  }
}

///|
fn environment_map_light_probe_flags(
  environment_map_light : @light.EnvironmentMapLight,
  parallax_correction : @light.ParallaxCorrection?,
) -> Int {
  let mut flags = 0
  if environment_map_light.affects_lightmapped_mesh_diffuse {
    flags = render_light_probe_flags_insert(
      flags,
      RENDER_LIGHT_PROBE_FLAG_AFFECTS_LIGHTMAPPED_MESH_DIFFUSE,
    )
  }
  match parallax_correction {
    Some(Auto) | Some(Custom(_)) =>
      flags = render_light_probe_flags_insert(
        flags,
        RENDER_LIGHT_PROBE_FLAG_ENABLE_PARALLAX_CORRECTION,
      )
    Some(None) | None => ()
  }
  flags
}

///|
fn irradiance_volume_light_probe_flags(
  irradiance_volume : @light.IrradianceVolume,
) -> Int {
  if irradiance_volume.affects_lightmapped_meshes {
    render_light_probe_flags_insert(
      0,
      RENDER_LIGHT_PROBE_FLAG_AFFECTS_LIGHTMAPPED_MESH_DIFFUSE,
    )
  } else {
    0
  }
}

///|
pub fn LightProbeInfo::from_world_from_light(
  self : LightProbeInfo,
  world_from_light : @math.Affine3,
) -> LightProbeInfo {
  { ..self, world_from_light, world_position: world_from_light.translation, }
}

///|
fn light_probe_info_from_world_from_light(
  main_entity : @render.MainEntity,
  world_from_light : @math.Affine3,
  light_probe : @light.LightProbe,
  texture : LightProbeTextureId,
  parallax_correction_bounds : @math.Vec3,
  intensity : Float,
  flags : Int,
) -> LightProbeInfo {
  let light_from_world = world_from_light.inverse()
  {
    main_entity,
    world_from_light,
    light_from_world: [
      @math.Vec4::new(
        light_from_world.matrix3.x_axis.x,
        light_from_world.matrix3.y_axis.x,
        light_from_world.matrix3.z_axis.x,
        light_from_world.translation.x,
      ),
      @math.Vec4::new(
        light_from_world.matrix3.x_axis.y,
        light_from_world.matrix3.y_axis.y,
        light_from_world.matrix3.z_axis.y,
        light_from_world.translation.y,
      ),
      @math.Vec4::new(
        light_from_world.matrix3.x_axis.z,
        light_from_world.matrix3.y_axis.z,
        light_from_world.matrix3.z_axis.z,
        light_from_world.translation.z,
      ),
    ],
    falloff: light_probe.falloff,
    parallax_correction_bounds,
    world_position: world_from_light.translation,
    bounding_sphere_radius: world_from_light.matrix3
    .mul_vec3(@math.Vec3::splat(1.0F))
    .length(),
    texture,
    intensity,
    flags,
  }
}

///|
pub fn LightProbeInfo::from_environment_map_light(
  world : @ecs.World,
  image_assets : @render.RenderAssets[@render_texture.GpuImage],
  main_entity : @render.MainEntity,
  light_probe : @light.LightProbe,
  environment_map_light : @light.EnvironmentMapLight,
) -> LightProbeInfo? {
  guard light_probe_image_is_loaded(
      image_assets,
      environment_map_light.diffuse_map,
    ) &&
    light_probe_image_is_loaded(
      image_assets,
      environment_map_light.specular_map,
    ) else {
    return None
  }
  guard environment_map_light.diffuse_map is Some(diffuse) else { return None }
  guard environment_map_light.specular_map is Some(specular) else {
    return None
  }
  let entity = main_entity.id()
  let world_from_light = light_probe_entity_affine(world, entity).mul_rotation_translation(
    environment_map_light.rotation,
    @math.Vec3::zero(),
  )
  let parallax_correction = try! world.get_by_key(
    entity, @light.ecs_key_parallax_correction,
  )
  Some(
    light_probe_info_from_world_from_light(
      main_entity,
      world_from_light,
      light_probe,
      LightProbeTextureId::environment_map(diffuse, specular),
      light_probe_parallax_bounds(parallax_correction),
      environment_map_light.intensity,
      environment_map_light_probe_flags(
        environment_map_light, parallax_correction,
      ),
    ),
  )
}

///|
pub fn LightProbeInfo::from_irradiance_volume(
  world : @ecs.World,
  image_assets : @render.RenderAssets[@render_texture.GpuImage],
  main_entity : @render.MainEntity,
  light_probe : @light.LightProbe,
  irradiance_volume : @light.IrradianceVolume,
) -> LightProbeInfo? {
  guard light_probe_image_is_loaded(image_assets, irradiance_volume.voxels) else {
    return None
  }
  guard irradiance_volume.voxels is Some(voxels) else { return None }
  Some(
    light_probe_info_from_world_from_light(
      main_entity,
      light_probe_entity_affine(world, main_entity.id()),
      light_probe,
      LightProbeTextureId::irradiance_volume(voxels),
      @math.Vec3::zero(),
      irradiance_volume.intensity,
      irradiance_volume_light_probe_flags(irradiance_volume),
    ),
  )
}

///|
pub fn LightProbeInfo::camera_distance_sort_key(
  self : LightProbeInfo,
  view_transform : @transform.GlobalTransform,
) -> Float {
  self.world_from_light.translation
  .sub(view_transform.translation())
  .length_squared()
}

///|
fn light_probe_cmp_float(left : Float, right : Float) -> Int {
  if left < right {
    -1
  } else if left > right {
    1
  } else {
    0
  }
}

///|
pub fn light_probe_infos_sort_by_camera_distance(
  light_probes : Array[LightProbeInfo],
  view_transform : @transform.GlobalTransform,
) -> Array[LightProbeInfo] {
  let sorted = light_probes.copy()
  sorted.sort_by(fn(left, right) {
    light_probe_cmp_float(
      left.camera_distance_sort_key(view_transform),
      right.camera_distance_sort_key(view_transform),
    )
  })
  sorted
}

///|
fn light_probe_source_view_transform(
  source_world : @ecs.World,
  source_view_entity : @core.Entity,
) -> @transform.GlobalTransform {
  match
    (try! source_world.get_by_key(
      source_view_entity, @transform.ecs_key_global_transform,
    )) {
    Some(global_transform) => global_transform
    None =>
      match
        (try! source_world.get_by_key(
          source_view_entity, @transform.ecs_key_transform,
        )) {
        Some(transform) => @transform.GlobalTransform::from_transform(transform)
        None => @transform.GlobalTransform::identity()
      }
  }
}

///|
fn light_probe_source_view_is_active(
  source_world : @ecs.World,
  source_view_entity : @core.Entity,
) -> Bool {
  match
    (try! source_world.get_by_key(
      source_view_entity, @camera_camera.ecs_key_camera,
    )) {
    Some(camera) => camera.is_active
    None => true
  }
}

///|
fn light_probe_source_view_is_camera3d(
  source_world : @ecs.World,
  source_view_entity : @core.Entity,
) -> Bool {
  (try! source_world.get_by_key(
    source_view_entity, @camera_components3d.ecs_key_camera3d,
  ))
  is Some(_)
}

///|
fn light_probe_render_view_entity(
  source_world : @ecs.World,
  source_view_entity : @core.Entity,
) -> @core.Entity? {
  match
    (try! source_world.get_by_key(
      source_view_entity, @render.ecs_key_render_entity,
    )) {
    Some(render_entity) => Some(render_entity.id())
    None => None
  }
}

///|
fn gather_environment_map_light_probe_infos(
  source_world : @ecs.World,
  image_assets : @render.RenderAssets[@render_texture.GpuImage],
  visible_clusterable_objects : @light_cluster.VisibleClusterableObjects,
  view_transform : @transform.GlobalTransform,
) -> Array[LightProbeInfo] {
  let light_probe_infos : Array[LightProbeInfo] = []
  for entity in visible_clusterable_objects.reflection_probe_entities() {
    guard (try! source_world.get_by_key(entity, @light.ecs_key_light_probe))
      is Some(light_probe) else {
      continue
    }
    guard (try! source_world.get_by_key(
        entity, @light.ecs_key_environment_map_light,
      ))
      is Some(environment_map_light) else {
      continue
    }
    match
      LightProbeInfo::from_environment_map_light(
        source_world,
        image_assets,
        @render.MainEntity::new(entity),
        light_probe,
        environment_map_light,
      ) {
      Some(light_probe_info) => light_probe_infos.push(light_probe_info)
      None => ()
    }
  }
  light_probe_infos_sort_by_camera_distance(light_probe_infos, view_transform)
}

///|
fn gather_irradiance_volume_light_probe_infos(
  source_world : @ecs.World,
  image_assets : @render.RenderAssets[@render_texture.GpuImage],
  visible_clusterable_objects : @light_cluster.VisibleClusterableObjects,
  view_transform : @transform.GlobalTransform,
) -> Array[LightProbeInfo] {
  let light_probe_infos : Array[LightProbeInfo] = []
  for entity in visible_clusterable_objects.irradiance_volume_entities() {
    guard (try! source_world.get_by_key(entity, @light.ecs_key_light_probe))
      is Some(light_probe) else {
      continue
    }
    guard (try! source_world.get_by_key(
        entity, @light.ecs_key_irradiance_volume,
      ))
      is Some(irradiance_volume) else {
      continue
    }
    match
      LightProbeInfo::from_irradiance_volume(
        source_world,
        image_assets,
        @render.MainEntity::new(entity),
        light_probe,
        irradiance_volume,
      ) {
      Some(light_probe_info) => light_probe_infos.push(light_probe_info)
      None => ()
    }
  }
  light_probe_infos_sort_by_camera_distance(light_probe_infos, view_transform)
}

///|
fn gather_light_probe_view_entities(
  source_world : @ecs.World,
) -> Array[(@core.Entity, @light_cluster.VisibleClusterableObjects)] {
  let views : Array[(@core.Entity, @light_cluster.VisibleClusterableObjects)] = []
  source_world.for_each_component(
    @light_cluster.VisibleClusterableObjects::component(),
    fn(entity, visible_clusterable_objects) {
      guard light_probe_source_view_is_camera3d(source_world, entity) else {
        return
      }
      views.push((entity, visible_clusterable_objects))
    },
  )
  source_world.for_each_component(@light.ecs_key_environment_map_light, fn(
    entity,
    _environment_map_light,
  ) {
    guard light_probe_source_view_is_camera3d(source_world, entity) else {
      return
    }
    guard light_probe_render_view_entity(source_world, entity) is Some(_) else {
      return
    }
    let mut already_present = false
    for view in views {
      if view.0.to_bits() == entity.to_bits() {
        already_present = true
      }
    }
    if !already_present {
      views.push((entity, @light_cluster.VisibleClusterableObjects::new()))
    }
  })
  views
}

///|
pub fn gather_environment_map_light_probes(render_world : @ecs.World) -> Unit {
  let source_world = @render.render_source_world(render_world)
  let image_assets_key : @ecs.ResourceKey[
    @render.RenderAssets[@render_texture.GpuImage],
  ] = @render.RenderAssets::resource()
  guard render_world.get_resource(image_assets_key) is Some(image_assets) else {
    return
  }
  render_world
  .components_registrator()
  .register_component_by_key(RenderViewEnvironmentMapLightProbes::component())
  |> ignore
  for source_view_entry in gather_light_probe_view_entities(source_world) {
    let source_view_entity = source_view_entry.0
    let visible_clusterable_objects = source_view_entry.1
    guard light_probe_render_view_entity(source_world, source_view_entity)
      is Some(render_view_entity) else {
      continue
    }
    if !light_probe_source_view_is_active(source_world, source_view_entity) {
      ignore(
        render_world.remove_by_key(
          render_view_entity,
          RenderViewEnvironmentMapLightProbes::component(),
        ) catch {
          _ => false
        },
      )
      continue
    }
    let render_view_light_probes = environment_map_light_create_render_view_light_probes(
      try! source_world.get_by_key(
        source_view_entity, @light.ecs_key_environment_map_light,
      ),
      image_assets,
    )
    render_view_light_probes.maybe_gather_light_probes(
      gather_environment_map_light_probe_infos(
        source_world,
        image_assets,
        visible_clusterable_objects,
        light_probe_source_view_transform(source_world, source_view_entity),
      ),
    )
    if render_view_light_probes.is_empty() {
      ignore(
        render_world.remove_by_key(
          render_view_entity,
          RenderViewEnvironmentMapLightProbes::component(),
        ) catch {
          _ => false
        },
      )
    } else {
      render_world.set_by_key(
        render_view_entity,
        RenderViewEnvironmentMapLightProbes::component(),
        RenderViewEnvironmentMapLightProbes::new(render_view_light_probes),
      ) catch {
        _ =>
          abort(
            "gather_environment_map_light_probes: failed to insert render view light probes",
          )
      }
    }
  }
}

///|
pub fn gather_irradiance_volume_light_probes(render_world : @ecs.World) -> Unit {
  let source_world = @render.render_source_world(render_world)
  let image_assets_key : @ecs.ResourceKey[
    @render.RenderAssets[@render_texture.GpuImage],
  ] = @render.RenderAssets::resource()
  guard render_world.get_resource(image_assets_key) is Some(image_assets) else {
    return
  }
  render_world
  .components_registrator()
  .register_component_by_key(RenderViewIrradianceVolumeLightProbes::component())
  |> ignore
  for source_view_entry in gather_light_probe_view_entities(source_world) {
    let source_view_entity = source_view_entry.0
    let visible_clusterable_objects = source_view_entry.1
    guard light_probe_render_view_entity(source_world, source_view_entity)
      is Some(render_view_entity) else {
      continue
    }
    if !light_probe_source_view_is_active(source_world, source_view_entity) {
      ignore(
        render_world.remove_by_key(
          render_view_entity,
          RenderViewIrradianceVolumeLightProbes::component(),
        ) catch {
          _ => false
        },
      )
      continue
    }
    let render_view_light_probes = RenderViewLightProbes::RenderViewLightProbes()
    render_view_light_probes.maybe_gather_light_probes(
      gather_irradiance_volume_light_probe_infos(
        source_world,
        image_assets,
        visible_clusterable_objects,
        light_probe_source_view_transform(source_world, source_view_entity),
      ),
    )
    if render_view_light_probes.is_empty() {
      ignore(
        render_world.remove_by_key(
          render_view_entity,
          RenderViewIrradianceVolumeLightProbes::component(),
        ) catch {
          _ => false
        },
      )
    } else {
      render_world.set_by_key(
        render_view_entity,
        RenderViewIrradianceVolumeLightProbes::component(),
        RenderViewIrradianceVolumeLightProbes::new(render_view_light_probes),
      ) catch {
        _ =>
          abort(
            "gather_irradiance_volume_light_probes: failed to insert render view light probes",
          )
      }
    }
  }
}

///|
pub struct RenderViewEnvironmentMapLightProbes {
  probes : RenderViewLightProbes
}

///|
pub struct RenderViewIrradianceVolumeLightProbes {
  probes : RenderViewLightProbes
}

///|
pub fn RenderViewLightProbes::RenderViewLightProbes() -> RenderViewLightProbes {
  {
    binding_index_to_textures: [],
    cubemap_to_binding_index: HashMap([]),
    render_light_probes: [],
    main_entity_to_render_light_probe_index: Map([]),
    view_light_probe_info: None,
  }
}

///|
pub fn RenderViewLightProbes::get_or_insert_texture(
  self : RenderViewLightProbes,
  texture : LightProbeTextureId,
) -> Int {
  let texture_key = light_probe_texture_key(texture)
  match self.cubemap_to_binding_index.get(texture_key) {
    Some(index) => return index
    None => ()
  }
  let index = self.binding_index_to_textures.length()
  self.binding_index_to_textures.push(texture)
  self.cubemap_to_binding_index.set(texture_key, index)
  index
}

///|
pub fn RenderViewLightProbes::push_probe(
  self : RenderViewLightProbes,
  probe : RenderLightProbe,
) -> Unit {
  if self.render_light_probes.length() >= MAX_VIEW_LIGHT_PROBES {
    return
  }
  self.render_light_probes.push(probe)
}

///|
pub fn RenderViewLightProbes::set_view_light_probe_info(
  self : RenderViewLightProbes,
  info : EnvironmentMapViewLightProbeInfo,
) -> Unit {
  self.view_light_probe_info = Some(info)
}

///|
pub fn RenderViewLightProbes::view_light_probe_info(
  self : RenderViewLightProbes,
) -> EnvironmentMapViewLightProbeInfo? {
  self.view_light_probe_info
}

///|
fn render_light_probe_from_info(
  info : LightProbeInfo,
  texture_index : Int,
) -> RenderLightProbe {
  {
    light_from_world_transposed: info.light_from_world,
    falloff: info.falloff,
    bounding_sphere_radius: info.bounding_sphere_radius,
    parallax_correction_bounds: info.parallax_correction_bounds,
    world_position: info.world_position,
    texture_index,
    intensity: info.intensity,
    flags: info.flags,
  }
}

///|
pub fn RenderViewLightProbes::maybe_gather_light_probes(
  self : RenderViewLightProbes,
  light_probes : Array[LightProbeInfo],
) -> Unit {
  for light_probe in light_probes {
    if self.render_light_probes.length() >= MAX_VIEW_LIGHT_PROBES {
      break
    }
    let texture_index = self.get_or_insert_texture(light_probe.texture)
    let render_light_probe_index = self.render_light_probes
      .length()
      .reinterpret_as_uint()
    self.main_entity_to_render_light_probe_index.set(
      light_probe.main_entity.id().to_bits(),
      render_light_probe_index,
    )
    self.render_light_probes.push(
      render_light_probe_from_info(light_probe, texture_index),
    )
  }
}

///|
pub fn RenderViewLightProbes::push_probe_for_main_entity(
  self : RenderViewLightProbes,
  main_entity : @render.MainEntity,
  probe : RenderLightProbe,
) -> Unit {
  if self.render_light_probes.length() >= MAX_VIEW_LIGHT_PROBES {
    return
  }
  let index = self.render_light_probes.length().reinterpret_as_uint()
  self.render_light_probes.push(probe)
  self.main_entity_to_render_light_probe_index.set(
    main_entity.id().to_bits(),
    index,
  )
}

///|
pub fn RenderViewLightProbes::add_to_uniform_reflection_probes(
  self : RenderViewLightProbes,
  uniform : LightProbesUniform,
) -> Unit {
  let count = if self.render_light_probes.length() < MAX_VIEW_LIGHT_PROBES {
    self.render_light_probes.length()
  } else {
    MAX_VIEW_LIGHT_PROBES
  }
  for index in 0..<count {
    uniform.reflection_probes[index] = self.render_light_probes[index]
  }
  uniform.reflection_probe_count = count
}

///|
pub fn RenderViewLightProbes::add_to_uniform_irradiance_volumes(
  self : RenderViewLightProbes,
  uniform : LightProbesUniform,
) -> Unit {
  let count = if self.render_light_probes.length() < MAX_VIEW_LIGHT_PROBES {
    self.render_light_probes.length()
  } else {
    MAX_VIEW_LIGHT_PROBES
  }
  for index in 0..<count {
    uniform.irradiance_volumes[index] = self.render_light_probes[index]
  }
  uniform.irradiance_volume_count = count
}

///|
pub fn RenderViewLightProbes::is_empty(self : RenderViewLightProbes) -> Bool {
  self.render_light_probes.length() == 0 && self.view_light_probe_info is None
}

///|
pub fn RenderViewLightProbes::render_light_probe_index(
  self : RenderViewLightProbes,
  main_entity : @render.MainEntity,
) -> UInt? {
  self.main_entity_to_render_light_probe_index.get(main_entity.id().to_bits())
}

///|
pub fn RenderViewLightProbes::texture_count(
  self : RenderViewLightProbes,
) -> Int {
  self.binding_index_to_textures.length()
}

///|
pub fn RenderViewLightProbes::probe_count(self : RenderViewLightProbes) -> Int {
  self.render_light_probes.length()
}

///|
pub fn RenderViewEnvironmentMapLightProbes::new(
  probes : RenderViewLightProbes,
) -> RenderViewEnvironmentMapLightProbes {
  { probes, }
}

///|
pub fn RenderViewEnvironmentMapLightProbes::probe_count(
  self : RenderViewEnvironmentMapLightProbes,
) -> Int {
  self.probes.probe_count()
}

///|
pub fn RenderViewEnvironmentMapLightProbes::probes(
  self : RenderViewEnvironmentMapLightProbes,
) -> RenderViewLightProbes {
  self.probes
}

///|
pub fn RenderViewIrradianceVolumeLightProbes::new(
  probes : RenderViewLightProbes,
) -> RenderViewIrradianceVolumeLightProbes {
  { probes, }
}

///|
pub fn RenderViewIrradianceVolumeLightProbes::probe_count(
  self : RenderViewIrradianceVolumeLightProbes,
) -> Int {
  self.probes.probe_count()
}

///|
pub fn RenderViewIrradianceVolumeLightProbes::probes(
  self : RenderViewIrradianceVolumeLightProbes,
) -> RenderViewLightProbes {
  self.probes
}

///|
pub let ecs_key_light_probe_plugin_state : @ecs.ResourceKey[
  LightProbePluginState,
] = @ecs.register_resource(debug_name="mgstudio.pbr.light_probe.plugin_state")

///|
pub let ecs_key_render_view_light_probes : @ecs.ComponentKey[
  RenderViewLightProbes,
] = @ecs.register_component(
  debug_name="mgstudio.pbr.light_probe.render_view_light_probes",
)

///|
pub let ecs_key_render_view_environment_map_light_probes : @ecs.ComponentKey[
  RenderViewEnvironmentMapLightProbes,
] = @ecs.register_component(
  debug_name="mgstudio.pbr.light_probe.render_view_environment_map_light_probes",
)

///|
pub let ecs_key_render_view_irradiance_volume_light_probes : @ecs.ComponentKey[
  RenderViewIrradianceVolumeLightProbes,
] = @ecs.register_component(
  debug_name="mgstudio.pbr.light_probe.render_view_irradiance_volume_light_probes",
)

///|
pub struct LightProbesUniform {
  reflection_probes : Array[RenderLightProbe]
  irradiance_volumes : Array[RenderLightProbe]
  mut reflection_probe_count : Int
  mut irradiance_volume_count : Int
  mut view_cubemap_index : Int
  mut smallest_specular_mip_level_for_view : Int
  mut view_rotation : @math.Quat
  mut intensity_for_view : Float
  mut view_environment_map_affects_lightmapped_mesh_diffuse : Bool
}

///|
pub fn LightProbesUniform::LightProbesUniform() -> LightProbesUniform {
  {
    reflection_probes: Array::make(MAX_VIEW_LIGHT_PROBES, RenderLightProbe()),
    irradiance_volumes: Array::make(MAX_VIEW_LIGHT_PROBES, RenderLightProbe()),
    reflection_probe_count: 0,
    irradiance_volume_count: 0,
    view_cubemap_index: -1,
    smallest_specular_mip_level_for_view: 0,
    view_rotation: @math.Quat::identity(),
    intensity_for_view: 1.0F,
    view_environment_map_affects_lightmapped_mesh_diffuse: true,
  }
}

///|
pub fn LightProbesUniform::reflection_probe_capacity(
  self : LightProbesUniform,
) -> Int {
  self.reflection_probes.length()
}

///|
pub fn LightProbesUniform::irradiance_volume_capacity(
  self : LightProbesUniform,
) -> Int {
  self.irradiance_volumes.length()
}

///|
pub fn LightProbesUniform::view_cubemap_index(self : LightProbesUniform) -> Int {
  self.view_cubemap_index
}

///|
fn light_probe_push_f32(words : Array[UInt], value : Float) -> Unit {
  words.push(value.reinterpret_as_uint())
}

///|
fn light_probe_push_i32(words : Array[UInt], value : Int) -> Unit {
  words.push(value.reinterpret_as_uint())
}

///|
fn light_probe_push_render_light_probe(
  words : Array[UInt],
  probe : RenderLightProbe,
) -> Unit {
  let first = probe.light_from_world_transposed[0]
  let second = probe.light_from_world_transposed[1]
  let third = probe.light_from_world_transposed[2]
  light_probe_push_f32(words, first.x)
  light_probe_push_f32(words, first.y)
  light_probe_push_f32(words, first.z)
  light_probe_push_f32(words, first.w)
  light_probe_push_f32(words, second.x)
  light_probe_push_f32(words, second.y)
  light_probe_push_f32(words, second.z)
  light_probe_push_f32(words, second.w)
  light_probe_push_f32(words, third.x)
  light_probe_push_f32(words, third.y)
  light_probe_push_f32(words, third.z)
  light_probe_push_f32(words, third.w)
  light_probe_push_f32(words, probe.falloff.x)
  light_probe_push_f32(words, probe.falloff.y)
  light_probe_push_f32(words, probe.falloff.z)
  light_probe_push_f32(words, probe.bounding_sphere_radius)
  light_probe_push_f32(words, probe.parallax_correction_bounds.x)
  light_probe_push_f32(words, probe.parallax_correction_bounds.y)
  light_probe_push_f32(words, probe.parallax_correction_bounds.z)
  light_probe_push_f32(words, probe.intensity)
  light_probe_push_f32(words, probe.world_position.x)
  light_probe_push_f32(words, probe.world_position.y)
  light_probe_push_f32(words, probe.world_position.z)
  light_probe_push_i32(words, probe.texture_index)
  words.push(probe.flags.reinterpret_as_uint())
  words.push(0U)
  words.push(0U)
  words.push(0U)
}

///|
fn light_probe_push_empty_render_light_probe(words : Array[UInt]) -> Unit {
  for _ in 0..<28 {
    words.push(0U)
  }
}

///|
fn light_probe_pack_u32le(words : Array[UInt]) -> Bytes {
  Bytes::makei(words.length() * 4, index => {
    let word = words[index / 4]
    ((word >> (index % 4 * 8)) & 0xFF).to_byte()
  })
}

///|
pub fn LightProbesUniform::to_bytes(self : LightProbesUniform) -> Bytes {
  let words : Array[UInt] = []
  for index in 0..<MAX_VIEW_LIGHT_PROBES {
    if index < self.reflection_probe_count {
      light_probe_push_render_light_probe(words, self.reflection_probes[index])
    } else {
      light_probe_push_empty_render_light_probe(words)
    }
  }
  for index in 0..<MAX_VIEW_LIGHT_PROBES {
    if index < self.irradiance_volume_count {
      light_probe_push_render_light_probe(words, self.irradiance_volumes[index])
    } else {
      light_probe_push_empty_render_light_probe(words)
    }
  }
  words.push(self.reflection_probe_count.reinterpret_as_uint())
  words.push(self.irradiance_volume_count.reinterpret_as_uint())
  light_probe_push_i32(words, self.view_cubemap_index)
  words.push(self.smallest_specular_mip_level_for_view.reinterpret_as_uint())
  light_probe_push_f32(words, self.view_rotation.x)
  light_probe_push_f32(words, self.view_rotation.y)
  light_probe_push_f32(words, self.view_rotation.z)
  light_probe_push_f32(words, self.view_rotation.w)
  light_probe_push_f32(words, self.intensity_for_view)
  words.push(
    if self.view_environment_map_affects_lightmapped_mesh_diffuse {
      1U
    } else {
      0U
    },
  )
  while words.length() < LIGHT_PROBES_UNIFORM_SIZE_BYTES / 4 {
    words.push(0U)
  }
  light_probe_pack_u32le(words)
}

///|
pub fn LightProbesUniform::from_render_view_light_probes(
  render_view_environment_maps : RenderViewEnvironmentMapLightProbes?,
  render_view_irradiance_volumes : RenderViewIrradianceVolumeLightProbes?,
) -> LightProbesUniform {
  let uniform = LightProbesUniform::LightProbesUniform()
  match render_view_environment_maps {
    Some(environment_maps) => {
      match environment_maps.probes().view_light_probe_info() {
        Some(view_light_probe_info) => {
          uniform.view_cubemap_index = view_light_probe_info.cubemap_index
          uniform.smallest_specular_mip_level_for_view = view_light_probe_info.smallest_specular_mip_level
          uniform.view_rotation = view_light_probe_info.rotation
          uniform.intensity_for_view = view_light_probe_info.intensity
          uniform.view_environment_map_affects_lightmapped_mesh_diffuse = view_light_probe_info.affects_lightmapped_mesh_diffuse
        }
        None => ()
      }
      environment_maps.probes().add_to_uniform_reflection_probes(uniform)
    }
    None => ()
  }
  match render_view_irradiance_volumes {
    Some(irradiance_volumes) =>
      irradiance_volumes.probes().add_to_uniform_irradiance_volumes(uniform)
    None => ()
  }
  uniform
}

///|
pub struct LightProbesBuffer {
  uniform_bytes : Array[Bytes]
  mut gpu_buffer : @wgpu.Buffer?
  mut gpu_capacity : UInt64
}

///|
pub fn LightProbesBuffer::LightProbesBuffer() -> LightProbesBuffer {
  { uniform_bytes: [], gpu_buffer: None, gpu_capacity: 0UL, }
}

///|
fn LightProbesBuffer::release(self : LightProbesBuffer) -> Unit {
  if self.gpu_buffer is Some(buffer) {
    buffer.release()
    self.gpu_buffer = None
  }
  self.gpu_capacity = 0UL
}

///|
pub fn LightProbesBuffer::clear(self : LightProbesBuffer) -> Unit {
  self.uniform_bytes.clear()
}

///|
pub fn LightProbesBuffer::push_uniform_bytes(
  self : LightProbesBuffer,
  uniform_bytes : Bytes,
) -> UInt {
  let offset = self.uniform_bytes.length() * LIGHT_PROBES_UNIFORM_SIZE_BYTES
  self.uniform_bytes.push(uniform_bytes)
  offset.reinterpret_as_uint()
}

///|
pub fn LightProbesBuffer::uniform_count(self : LightProbesBuffer) -> Int {
  self.uniform_bytes.length()
}

///|
pub fn LightProbesBuffer::uniform_bytes_at(
  self : LightProbesBuffer,
  index : Int,
) -> Bytes? {
  if index < 0 || index >= self.uniform_bytes.length() {
    None
  } else {
    Some(self.uniform_bytes[index])
  }
}

///|
fn light_probes_buffer_non_zero_u64(value : UInt64) -> UInt64 {
  if value == 0UL {
    4UL
  } else {
    value
  }
}

///|
fn LightProbesBuffer::light_probes_buffer_bytes(
  self : LightProbesBuffer,
) -> Bytes {
  let out : Array[Byte] = []
  for uniform in self.uniform_bytes {
    for byte in uniform {
      out.push(byte)
    }
  }
  Bytes::from_array(out)
}

///|
pub fn LightProbesBuffer::write_buffer(
  self : LightProbesBuffer,
  device : @wgpu.Device,
  queue : @wgpu.Queue,
) -> Unit {
  let bytes = self.light_probes_buffer_bytes()
  if bytes.length() == 0 {
    return
  }
  let required_size = light_probes_buffer_non_zero_u64(
    bytes.length().to_uint64(),
  )
  let buffer = match self.gpu_buffer {
    Some(existing) if self.gpu_capacity >= required_size => existing
    Some(existing) => {
      existing.release()
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("light probes buffer")
      self.gpu_capacity = required_size
      next
    }
    None => {
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("light probes buffer")
      self.gpu_capacity = required_size
      next
    }
  }
  queue.write_buffer(buffer, 0UL, bytes)
  self.gpu_buffer = Some(buffer)
}

///|
pub fn LightProbesBuffer::binding(self : LightProbesBuffer) -> @wgpu.Buffer? {
  self.gpu_buffer
}

///|
pub fn LightProbesBuffer::gpu_capacity(self : LightProbesBuffer) -> UInt64 {
  self.gpu_capacity
}

///|
fn light_probes_buffer_or_insert(world : @ecs.World) -> LightProbesBuffer {
  match world.get_resource(ecs_key_light_probes_buffer) {
    Some(value) => value
    None => {
      let value = LightProbesBuffer::LightProbesBuffer()
      world.insert_resource(ecs_key_light_probes_buffer, value)
      value
    }
  }
}

///|
pub fn upload_light_probes(world : @ecs.World) -> Unit {
  let view_entities : Array[@core.Entity] = []
  world.for_each_component(@render_view.ExtractedView::component(), fn(
    entity,
    _view,
  ) {
    view_entities.push(entity)
  })
  if view_entities.length() == 0 {
    return
  }

  let light_probes_buffer = light_probes_buffer_or_insert(world)
  light_probes_buffer.clear()
  for view_entity in view_entities {
    let render_view_environment_maps = world.get_by_key(
      view_entity,
      RenderViewEnvironmentMapLightProbes::component(),
    ) catch {
      _ => None
    }
    let render_view_irradiance_volumes = world.get_by_key(
      view_entity,
      RenderViewIrradianceVolumeLightProbes::component(),
    ) catch {
      _ => None
    }
    let light_probes_uniform = LightProbesUniform::from_render_view_light_probes(
      render_view_environment_maps, render_view_irradiance_volumes,
    )
    let uniform_offset = light_probes_buffer.push_uniform_bytes(
      light_probes_uniform.to_bytes(),
    )
    try! world.set_by_key(
      view_entity,
      ViewLightProbesUniformOffset::component(),
      ViewLightProbesUniformOffset::new(uniform_offset),
    )
  }
  guard world.get_resource(@render.RenderDevice::resource())
    is Some(render_device) else {
    return
  }
  guard world.get_resource(@render.RenderQueue::resource())
    is Some(render_queue) else {
    return
  }
  light_probes_buffer.write_buffer(
    render_device.wgpu_device(),
    render_queue.wgpu_queue(),
  )
}

///|
pub let ecs_key_light_probes_buffer : @ecs.ResourceKey[LightProbesBuffer] = @ecs.register_resource(
  debug_name="mgstudio.pbr.light_probe.buffer",
  finalizer=fn(buffer : LightProbesBuffer) { buffer.release() },
)

///|
pub fn light_probes_gpu_binding(
  world : @ecs.World,
  uniform_offset~ : UInt,
  diffuse_texture_ids~ : Array[Int],
  specular_texture_ids~ : Array[Int],
  irradiance_volume_texture_ids~ : Array[Int],
) -> @render.GpuLightProbesBinding? {
  guard world.get_resource(ecs_key_light_probes_buffer) is Some(buffer) else {
    return None
  }
  guard buffer.binding() is Some(gpu_buffer) else { return None }
  Some(
    @render.new_gpu_light_probes_binding(
      gpu_buffer, uniform_offset, diffuse_texture_ids, specular_texture_ids, irradiance_volume_texture_ids,
    ),
  )
}

///|
pub struct ViewLightProbesUniformOffset {
  offset : UInt
}

///|
pub fn ViewLightProbesUniformOffset::ViewLightProbesUniformOffset() -> ViewLightProbesUniformOffset {
  { offset: 0U, }
}

///|
pub fn ViewLightProbesUniformOffset::new(
  offset : UInt,
) -> ViewLightProbesUniformOffset {
  { offset, }
}

///|
pub fn ViewLightProbesUniformOffset::offset(
  self : ViewLightProbesUniformOffset,
) -> UInt {
  self.offset
}

///|
pub let ecs_key_view_light_probes_uniform_offset : @ecs.ComponentKey[
  ViewLightProbesUniformOffset,
] = @ecs.register_component(
  debug_name="mgstudio.pbr.light_probe.uniform_offset",
)

///|
pub impl @app.Resource for LightProbePluginState with fn resource() {
  ecs_key_light_probe_plugin_state
}

///|
pub impl @ecs.Component for RenderViewLightProbes with fn component() {
  ecs_key_render_view_light_probes
}

///|
pub impl @ecs.Component for RenderViewEnvironmentMapLightProbes with fn component() {
  ecs_key_render_view_environment_map_light_probes
}

///|
pub impl @ecs.Component for RenderViewIrradianceVolumeLightProbes with fn component() {
  ecs_key_render_view_irradiance_volume_light_probes
}

///|
pub impl @app.Resource for LightProbesBuffer with fn resource() {
  ecs_key_light_probes_buffer
}

///|
pub impl @ecs.Component for ViewLightProbesUniformOffset with fn component() {
  ecs_key_view_light_probes_uniform_offset
}

///|
pub extend LightProbePlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend LightProbePluginState with @Milky2018/mgstudio/app.Resource::{
  resource,
}

///|
pub extend LightProbesBuffer with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend RenderViewEnvironmentMapLightProbes with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend RenderViewIrradianceVolumeLightProbes with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend RenderViewLightProbes with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend ViewLightProbesUniformOffset with @Milky2018/mgstudio/ecs.Component::{
  component,
}
