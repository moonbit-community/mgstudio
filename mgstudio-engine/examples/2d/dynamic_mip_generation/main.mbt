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
const ANIMATION_PERIOD : Float = 2.0F

///|
const MIP_SLICES_MARGIN_LEFT : Float = 64.0F

///|
const MIP_SLICES_MARGIN_RIGHT : Float = 12.0F

///|
const MIP_SLICES_WIDTH : Float = 0.16666667F

///|
const FONT_SIZE : Float = 16.0F

///|
extend SingleMipLevelMaterial with @asset.Asset::{asset_debug_name}

///|
struct SingleMipLevelMaterial {
  mip_level : UInt
  texture : @asset.Handle[@asset.Image]
}

///|
impl @asset.Asset for SingleMipLevelMaterial with fn asset_debug_name() {
  "examples.2d.dynamic_mip_generation.SingleMipLevelMaterial"
}

///|
impl @asset.Asset for SingleMipLevelMaterial with fn asset_as_image(_self) {
  None
}

///|
let single_mip_level_material_asset_keys : @asset.AssetResourceKeys[
  SingleMipLevelMaterial,
] = @asset.register_asset_resource_keys(
  SingleMipLevelMaterial::asset_debug_name(),
)

///|
impl @asset.Asset for SingleMipLevelMaterial with fn asset_resource_keys() {
  single_mip_level_material_asset_keys
}

///|
let single_mip_level_material2d_keys : @material2d.Material2dKeys[
  SingleMipLevelMaterial,
] = @material2d.register_material2d_keys(
  SingleMipLevelMaterial::asset_debug_name(),
)

///|
impl @material2d.Material2d for SingleMipLevelMaterial with fn alpha_mode(_self) {
  Blend
}

///|
impl @material2d.Material2d for SingleMipLevelMaterial with fn material2d_debug_name() {
  SingleMipLevelMaterial::asset_debug_name()
}

///|
impl @material2d.Material2d for SingleMipLevelMaterial with fn material2d_keys() {
  single_mip_level_material2d_keys
}

///|
impl @material2d.Material2d for SingleMipLevelMaterial with fn bind_group(self) {
  let words : Array[UInt] = [self.mip_level, 0U, 0U, 0U]
  let uniform = Bytes::makei(16, i => {
    let word = words[i / 4]
    ((word >> (i % 4 * 8)) & 0xFFU).reinterpret_as_int().to_byte()
  })
  @material2d.Material2dBindGroup::new([
    @material2d.Material2dBinding::uniform(0, uniform),
    @material2d.Material2dBinding::texture(1, Some(self.texture)),
    @material2d.Material2dBinding::sampler(2, Some(self.texture)),
  ])
}

///|
impl @material2d.Material2d for SingleMipLevelMaterial with fn specialize(
  descriptor,
  layout,
  key,
) {
  layout |> ignore
  key |> ignore
  descriptor
}

///|
fn single_mip_level_material_plugin() -> @material2d.Material2dPlugin[
  SingleMipLevelMaterial,
] {
  let plugin : @material2d.Material2dPlugin[
    SingleMipLevelMaterial,
  ] = @material2d.Material2dPlugin::Material2dPlugin()
    .with_asset_init(fn() {
      {
        mip_level: 0U,
        texture: @asset.Handle::new(0),
      }
    })
    .with_vertex_shader("sprite_render/mesh2d/mesh2d.wgsl")
    .with_fragment_shader("shaders/single_mip_level.wgsl")
  @material2d.material2d_plugin(plugin)
}

///|
let mip_generation_phase_id : @mip_generation.MipGenerationPhaseId = @mip_generation.MipGenerationPhaseId::new(
  value=0U,
)

///|
priv enum EnableMipGeneration {
  On
  Off
} derive(Eq)

///|
priv enum ImageSize {
  Size240
  Size480
  Size640
  Size1080
  Size1920
} derive(Eq)

///|
priv enum AppSetting {
  RegenerateTopMipLevel
  EnableMipGeneration(EnableMipGeneration)
  ImageWidth(ImageSize)
  ImageHeight(ImageSize)
}

///|
impl @widgets_lib.WidgetValue for AppSetting with fn widget_debug_name() {
  "examples.2d.dynamic_mip_generation.AppSetting"
}

///|
let app_setting_widget_click_event_key : @ecs.MessageKey[
  @widgets_lib.WidgetClickEvent[AppSetting],
] = @ecs.register_message(
  debug_name="examples.helpers.widgets_lib.WidgetClickEvent<examples.2d.dynamic_mip_generation.AppSetting>",
)

///|
impl @widgets_lib.WidgetValue for AppSetting with fn widget_click_event_key() {
  app_setting_widget_click_event_key
}

///|
let app_setting_widget_click_sender_key : @ecs.ComponentKey[
  @widgets_lib.WidgetClickSender[AppSetting],
] = @ecs.register_component(
  debug_name="examples.helpers.widgets_lib.WidgetClickSender<examples.2d.dynamic_mip_generation.AppSetting>",
)

///|
impl @widgets_lib.WidgetValue for AppSetting with fn widget_click_sender_key() {
  app_setting_widget_click_sender_key
}

///|
priv struct AppStatus {
  mut enable_mip_generation : EnableMipGeneration
  mut image_width : ImageSize
  mut image_height : ImageSize
  rng : @example_rng.ChaCha8Rng
}

///|
let app_status_resource_key : @ecs.ResourceKey[AppStatus] = @ecs.register_resource(
  debug_name="examples.2d.dynamic_mip_generation.AppStatus",
)

///|
impl @app.Resource for AppStatus with fn resource() {
  app_status_resource_key
}

///|
fn AppStatus::AppStatus() -> AppStatus {
  {
    enable_mip_generation: On,
    image_width: Size640,
    image_height: Size480,
    rng: seeded_rng(),
  }
}

///|
fn AppStatus::image_size(self : AppStatus) -> @math.UVec2 {
  @math.UVec2::new(
    image_size_to_int(self.image_width),
    image_size_to_int(self.image_height),
  )
}

///|
fn AppStatus::mip_level_sizes(self : AppStatus) -> Array[@math.UVec2] {
  let sizes : Array[@math.UVec2] = []
  let mut size = self.image_size()
  while true {
    sizes.push(size)
    if size.x == 1 && size.y == 1 {
      break
    }
    size = @math.UVec2::new(max_int(size.x / 2, 1), max_int(size.y / 2, 1))
  }
  sizes
}

///|
fn AppStatus::animated_mesh_area_size(
  self : AppStatus,
  window_size : @math.Vec2,
) -> @math.Vec2 {
  @math.Vec2::new(
    self.horizontal_mip_slice_origin(window_size) * 2.0F -
    MIP_SLICES_MARGIN_LEFT * 2.0F,
    window_size.y,
  )
}

///|
fn AppStatus::animated_mesh_size(
  self : AppStatus,
  window_size : @math.Vec2,
) -> @math.Vec2 {
  let max_image_size = self.animated_mesh_area_size(window_size)
  let image_size = @math.Vec2::new(
    int_to_float(image_size_to_int(self.image_width)),
    int_to_float(image_size_to_int(self.image_height)),
  )
  let ratios = vec2_component_div(max_image_size, image_size)
  let image_scale = min_float(ratios.x, ratios.y)
  vec2_scale(image_size, image_scale)
}

///|
fn AppStatus::vertical_mip_slice_spacing(
  self : AppStatus,
  window_size : @math.Vec2,
) -> Float {
  window_size.y / int_to_float(max_int(self.mip_level_sizes().length(), 1))
}

///|
fn AppStatus::vertical_mip_slice_origin(
  self : AppStatus,
  window_size : @math.Vec2,
) -> Float {
  let spacing = self.vertical_mip_slice_spacing(window_size)
  window_size.y * 0.5F - spacing * 0.5F
}

///|
fn AppStatus::max_mip_slice_size(
  self : AppStatus,
  window_size : @math.Vec2,
) -> @math.Vec2 {
  let spacing = self.vertical_mip_slice_spacing(window_size)
  @math.Vec2::new(window_size.x * MIP_SLICES_WIDTH, spacing)
}

///|
fn AppStatus::horizontal_mip_slice_origin(
  self : AppStatus,
  window_size : @math.Vec2,
) -> Float {
  let max_slice_size = self.max_mip_slice_size(window_size)
  window_size.x * 0.5F - max_slice_size.x * 0.5F - MIP_SLICES_MARGIN_RIGHT
}

///|
priv struct AppAssets {
  rectangle : @asset.Handle[@mesh.Mesh]
  text_font : @text.TextFont
}

///|
let app_assets_resource_key : @ecs.ResourceKey[AppAssets] = @ecs.register_resource(
  debug_name="examples.2d.dynamic_mip_generation.AppAssets",
)

///|
impl @app.Resource for AppAssets with fn resource() {
  app_assets_resource_key
}

///|
fn AppAssets::new(
  asset_server : @asset.AssetServer,
  meshes : @asset.Assets[@mesh.Mesh],
) -> AppAssets {
  let font = asset_server.load_font("fonts/FiraSans-Bold.ttf")
  {
    rectangle: @mesh_primitives.add_mesh(
      meshes,
      @math.Rectangle::Rectangle(),
    ),
    text_font: @text.TextFont::TextFont()
    .with_font(font)
    .with_font_size(FONT_SIZE),
  }
}

///|
struct AnimatedImage {}

///|
let animated_image_key : @ecs.ComponentKey[AnimatedImage] = @ecs.register_component(
  debug_name="examples.2d.dynamic_mip_generation.AnimatedImage",
)

///|
pub impl @ecs.Component for AnimatedImage with fn component() {
  animated_image_key
}

///|
struct ImageView {}

///|
let image_view_key : @ecs.ComponentKey[ImageView] = @ecs.register_component(
  debug_name="examples.2d.dynamic_mip_generation.ImageView",
)

///|
pub impl @ecs.Component for ImageView with fn component() {
  image_view_key
}

///|
struct RegenerateImage {}

///|
let regenerate_image_key : @ecs.MessageKey[RegenerateImage] = @ecs.register_message(
  debug_name="examples.2d.dynamic_mip_generation.RegenerateImage",
)

///|
pub impl @ecs.Message for RegenerateImage with fn message() {
  regenerate_image_key
}

///|
priv struct MipmapSourceImage {
  handle : @asset.Handle[@asset.Image]
}

///|
let mipmap_source_image_resource_key : @ecs.ResourceKey[MipmapSourceImage] = @ecs.register_resource(
  debug_name="examples.2d.dynamic_mip_generation.MipmapSourceImage",
)

///|
impl @app.Resource for MipmapSourceImage with fn resource() {
  mipmap_source_image_resource_key
}

///|
fn MipmapSourceImage::new(
  handle : @asset.Handle[@asset.Image],
) -> MipmapSourceImage {
  { handle, }
}

///|
fn main {
  let widget_click_message_key : @ecs.MessageKey[
    @widgets_lib.WidgetClickEvent[AppSetting],
  ] = @widgets_lib.widget_click_event_key()
  let setup_system : @app.SystemConfig[@ecs.World] = @app.system_config_param4(
    setup,
  )
  let handle_widget_interactions_system : @app.SystemConfig[@ecs.World] = @app.system_config_param2(
    handle_widget_interactions,
  )
  let handle_app_setting_change_system : @app.SystemConfig[@ecs.World] = @app.system_config_param3(
    handle_app_setting_change,
  )
  let update_radio_buttons_system : @app.SystemConfig[@ecs.World] = @app.system_config_param3(
    update_radio_buttons,
  )
  let handle_resize_system : @app.SystemConfig[@ecs.World] = @app.system_config_param2(
    handle_window_resize_events,
  )
  let regenerate_system : @app.SystemConfig[@ecs.World] = @app.system_config_param8(
    regenerate_image_when_requested,
  )
  let animate_system : @app.SystemConfig[@ecs.World] = @app.system_config_param4(
    animate_image_scale,
  )

  let app = @app.App::new(@ecs.World::new())
    .add_plugins(@mgstudio.DefaultPlugins::DefaultPlugins())
    .add_plugins(single_mip_level_material_plugin())
    .init_resource(fn() { AppStatus::AppStatus() })
    .add_message(regenerate_image_key)
    .add_message(widget_click_message_key)
    .add_systems(Startup, setup_system)
    .add_systems(
      Update,
      (
        handle_widget_interactions_system, handle_app_setting_change_system, update_radio_buttons_system,
      )
      |> @app.chain(),
    )
    .add_systems(
      Update,
      (handle_resize_system, regenerate_system) |> @app.chain(),
    )
    .add_systems(Update, animate_system)
  let app = @render.with_render_app(app, fn(render_app) {
    render_app
    .add_systems(
      @render.render_schedule_stage(),
      @app.system_config_world(extract_mipmap_source_image).in_set(
        @render.render_system_set_extract_commands,
      ),
    )
    .add_systems(
      @render.RenderGraph::schedule(),
      @app.system_config_world(generate_mips_for_example).in_set(
        @render.render_graph_system_set_render,
      ),
    )
  })
  app.run()
}

///|
#warnings("-unnecessary_annotation")
fn setup(
  commands : @app.Commands,
  asset_server : @app.Res[@asset.AssetServer],
  meshes : @app.ResMut[@asset.Assets[@mesh.Mesh]],
  regenerate_writer : @ecs.MessageWriter[RegenerateImage],
) -> Unit {
  ignore(commands.spawn_component(@camera_components2d.Camera2d::Camera2d()))
  commands.insert_resource(AppAssets::new(asset_server.get(), meshes.peek()))
  spawn_ui(commands)
  ignore(regenerate_writer.write(RegenerateImage::{  }))
}

///|
fn spawn_ui(commands : @app.Commands) -> Unit {
  let root = commands.spawn((@ui.UiRoot::UiRoot(), @widgets_lib.main_ui_node()))

  ignore(
    @widgets_lib.spawn_action_button(
      commands,
      root,
      AppSetting::RegenerateTopMipLevel,
      "Regenerate Top Mip Level",
    ),
  )
  ignore(
    @widgets_lib.spawn_option_buttons(commands, root, "Mip Generation", [
      (AppSetting::EnableMipGeneration(On), "On"),
      (EnableMipGeneration(Off), "Off"),
    ]),
  )
  ignore(
    @widgets_lib.spawn_option_buttons(commands, root, "Image Width", [
      (AppSetting::ImageWidth(Size240), "240"),
      (ImageWidth(Size480), "480"),
      (ImageWidth(Size640), "640"),
      (ImageWidth(Size1080), "1080"),
      (ImageWidth(Size1920), "1920"),
    ]),
  )
  ignore(
    @widgets_lib.spawn_option_buttons(commands, root, "Image Height", [
      (AppSetting::ImageHeight(Size240), "240"),
      (ImageHeight(Size480), "480"),
      (ImageHeight(Size640), "640"),
      (ImageHeight(Size1080), "1080"),
      (ImageHeight(Size1920), "1920"),
    ]),
  )
}

///|
fn handle_widget_interactions(
  interactions : @ecs.Query[
    (
      @ecs.Read[@ui.Interaction],
      @ecs.Read[@widgets_lib.WidgetClickSender[AppSetting]],
    ),
    @ecs.With[@ui.Button],
  ],
  widget_click_events : @ecs.MessageWriter[
    @widgets_lib.WidgetClickEvent[AppSetting],
  ],
) -> Unit {
  @widgets_lib.handle_ui_interactions(interactions, widget_click_events)
}

///|
fn update_radio_buttons(
  radio_buttons : @ecs.Query[
    (
      @ecs.Read[@widgets_lib.WidgetClickSender[AppSetting]],
      @ecs.Write[@ui.BackgroundColor],
    ),
    @ecs.With[@widgets_lib.RadioButton],
  ],
  radio_button_texts : @ecs.Query[
    (
      @ecs.Read[@widgets_lib.WidgetClickSender[AppSetting]],
      @ecs.Write[@text.TextColor],
    ),
    @ecs.With[@widgets_lib.RadioButtonText],
  ],
  app_status : @app.Res[AppStatus],
) -> Unit {
  let status = app_status.get()

  try! radio_buttons.view(fn(_entity, data) {
    let (sender, background_color) = data
    @widgets_lib.update_ui_radio_button(
      background_color,
      app_setting_selected(sender.value().get(), status),
    )
  })

  try! radio_button_texts.view(fn(_entity, data) {
    let (sender, text_color) = data
    @widgets_lib.update_ui_radio_button_text(
      text_color,
      app_setting_selected(sender.value().get(), status),
    )
  })
}

///|
fn app_setting_selected(setting : AppSetting, app_status : AppStatus) -> Bool {
  match setting {
    RegenerateTopMipLevel => false
    EnableMipGeneration(enable_mip_generation) =>
      enable_mip_generation == app_status.enable_mip_generation
    ImageWidth(image_width) => image_width == app_status.image_width
    ImageHeight(image_height) => image_height == app_status.image_height
  }
}

///|
#warnings("-unnecessary_annotation")
fn handle_app_setting_change(
  events : @ecs.MessageReader[@widgets_lib.WidgetClickEvent[AppSetting]],
  app_status : @app.ResMut[AppStatus],
  regenerate_writer : @ecs.MessageWriter[RegenerateImage],
) -> Unit {
  let should_regenerate = app_status.modify(fn(value) {
    let mut should_regenerate = false
    for event in events.read() {
      match event.get() {
        RegenerateTopMipLevel => should_regenerate = true
        EnableMipGeneration(enable_mip_generation) =>
          if value.enable_mip_generation != enable_mip_generation {
            value.enable_mip_generation = enable_mip_generation
          }
        ImageWidth(image_size) =>
          if value.image_width != image_size {
            value.image_width = image_size
            should_regenerate = true
          }
        ImageHeight(image_size) =>
          if value.image_height != image_size {
            value.image_height = image_size
            should_regenerate = true
          }
      }
    }
    should_regenerate
  })

  if should_regenerate {
    ignore(regenerate_writer.write(RegenerateImage::{  }))
  }
}

///|
#warnings("-unnecessary_annotation")
fn handle_window_resize_events(
  resized_events : @ecs.MessageReader[@window.WindowResized],
  regenerate_writer : @ecs.MessageWriter[RegenerateImage],
) -> Unit {
  for _event in resized_events.read() {
    ignore(regenerate_writer.write(RegenerateImage::{  }))
  }
}

///|
fn regenerate_image_when_requested(
  commands : @app.Commands,
  image_views : @ecs.Query[@ecs.Read[ImageView], @ecs.All],
  windows : @ecs.Query[
    @ecs.Read[@window.Window],
    @ecs.With[@window.PrimaryWindow],
  ],
  app_status : @app.ResMut[AppStatus],
  app_assets : @app.Res[AppAssets],
  materials : @app.ResMut[@asset.Assets[SingleMipLevelMaterial]],
  images : @app.ResMut[@asset.Assets[@asset.Image]],
  regenerate_reader : @ecs.MessageReader[RegenerateImage],
) -> Unit {
  if regenerate_reader.read().length() == 0 {
    return
  }

  try! image_views.for_each(fn(entity, _view) {
    commands.entity(entity).despawn()
  })

  let status = app_status.peek()
  let levels = generate_image_levels(status)

  if levels.length() == 0 {
    return
  }

  let source_texture = regenerate_mipmap_source_image(levels, images.peek())
  commands.insert_resource(MipmapSourceImage::new(source_texture))

  let window_size = primary_window_size(windows)
  spawn_animated_mesh(commands, status, window_size, source_texture)
  spawn_mip_level_views(
    commands,
    status,
    app_assets.get(),
    window_size,
    source_texture,
    materials.peek(),
  )
}

///|
fn animate_image_scale(
  animated_images : @ecs.Query[
    @ecs.Write[@transform.Transform],
    @ecs.With[AnimatedImage],
  ],
  windows : @ecs.Query[
    @ecs.Read[@window.Window],
    @ecs.With[@window.PrimaryWindow],
  ],
  app_status : @app.Res[AppStatus],
  time : @app.Res[@time.Time[Unit]],
) -> Unit {
  let next_scale = vec2_scale(
    app_status.get().animated_mesh_size(primary_window_size(windows)),
    triangle_wave(time.get().elapsed_seconds(), ANIMATION_PERIOD),
  )

  try! animated_images.view(fn(_entity, transform) {
    transform.modify(fn(value) {
      value.scale = @math.Vec3::new(next_scale.x, next_scale.y, 1.0F)
    })
  })
}

///|
fn spawn_animated_mesh(
  commands : @app.Commands,
  app_status : AppStatus,
  window_size : @math.Vec2,
  source_texture : @asset.Handle[@asset.Image],
) -> Unit {
  let area_size = app_status.animated_mesh_area_size(window_size)
  let image_size = app_status.animated_mesh_size(window_size)
  let entity = commands.spawn(
    (
      @sprite.Sprite::from_image(source_texture).with_custom_size(
        Some(@math.Vec2::new(1.0F, 1.0F)),
      ),
      @transform.Transform::from_xy_rotation_scale(
        vec2_sub(vec2_scale(area_size, 0.5F), vec2_scale(window_size, 0.5F)),
        0.0F,
        image_size,
      ),
    ),
  )
  commands.entity(entity).insert((AnimatedImage::{  }, ImageView::{  }))
}

///|
fn spawn_mip_level_views(
  commands : @app.Commands,
  app_status : AppStatus,
  app_assets : AppAssets,
  window_size : @math.Vec2,
  texture : @asset.Handle[@asset.Image],
  materials : @asset.Assets[SingleMipLevelMaterial],
) -> Unit {
  let sizes = app_status.mip_level_sizes()
  if sizes.length() == 0 {
    return
  }

  let max_slice_size = app_status.max_mip_slice_size(window_size)
  let y_origin = app_status.vertical_mip_slice_origin(window_size)
  let y_spacing = app_status.vertical_mip_slice_spacing(window_size)
  let x_origin = app_status.horizontal_mip_slice_origin(window_size)
  let label_x = x_origin - max_slice_size.x * 0.5F - 64.0F

  for i in 0..<sizes.length() {
    let mip_size = sizes[i]
    let mip_size_f32 = @math.Vec2::new(
      int_to_float(mip_size.x),
      int_to_float(mip_size.y),
    )
    let ratios = vec2_component_div(max_slice_size, mip_size_f32)
    let slice_scale = min_float(min_float(ratios.x, ratios.y), 1.0F)
    let final_size = vec2_scale(mip_size_f32, slice_scale)
    let y_center = y_origin - y_spacing * int_to_float(i)

    let sprite_entity = commands.spawn(
      (
        @mesh.Mesh2d::new(app_assets.rectangle),
        @material2d.MeshMaterial2d::new(materials.add({
          mip_level: i.reinterpret_as_uint(),
          texture,
        })),
        @transform.Transform::from_xy_rotation_scale(
          @math.Vec2::new(x_origin, y_center),
          0.0F,
          final_size,
        ),
      ),
    )
    commands.entity(sprite_entity).insert_component(ImageView::{  })

    ignore(
      commands.spawn(
        (
          @sprite.Text2d::new(mip_level_label(i, mip_size)),
          app_assets.text_font,
          @text.TextLayout::new_with_justify(Center),
          @sprite.Text2dShadow::Text2dShadow(),
          @transform.Transform::from_xy_rotation_scale(
            @math.Vec2::new(label_x, y_center),
            0.0F,
            @math.Vec2::new(1.0F, 1.0F),
          ),
          ImageView::{  },
        ),
      ),
    )
  }
}

///|
fn mip_level_label(level : Int, size : @math.UVec2) -> String {
  "Level \{level.to_string()}\n\{size.x.to_string()}x\{size.y.to_string()}"
}

///|
fn generate_image_levels(app_status : AppStatus) -> Array[(Int, Int, Bytes)] {
  let image_size = app_status.image_size()
  let image_data = generate_image_data(app_status, image_size.x, image_size.y)
  @asset.asset_generate_mip_chain_rgba8(image_size.x, image_size.y, image_data)
}

///|
fn regenerate_mipmap_source_image(
  levels : Array[(Int, Int, Bytes)],
  images : @asset.Assets[@asset.Image],
) -> @asset.Handle[@asset.Image] {
  let base_level = levels[0]
  let mip_data : Array[Bytes] = []
  for i in 0..<levels.length() {
    let level = levels[i]
    if i == 0 {
      mip_data.push(level.2)
    } else {
      mip_data.push(Bytes::new(level.0 * level.1 * 4))
    }
  }
  images.add(
    @asset.Image::new(base_level.0, base_level.1, base_level.2)
    .with_sampler(@asset.ImageSampler::linear())
    .with_texture_usage_bits(
      @asset.IMAGE_USAGE_TEXTURE_BINDING |
      @asset.IMAGE_USAGE_COPY_DST |
      @asset.IMAGE_USAGE_COPY_SRC |
      @asset.IMAGE_USAGE_STORAGE_BINDING,
    )
    .with_gpu_texture_data(
      @wgpu.TEXTURE_FORMAT_RGBA8_UNORM,
      @wgpu.TEXTURE_DIMENSION_2D,
      1,
      mip_data,
    ),
  )
}

///|
fn extract_mipmap_source_image(render_world : @ecs.World) -> Unit {
  let main_world = @render.render_source_world(render_world)
  let source_image = match
    main_world.get_resource(mipmap_source_image_resource_key) {
    Some(value) => value
    None => return
  }
  let status = match main_world.get_resource(app_status_resource_key) {
    Some(value) => value
    None => return
  }
  if status.enable_mip_generation != On {
    return
  }
  ignore(
    render_world
    .resource(@mip_generation.ecs_key_mip_generation_jobs)
    .update(fn(jobs) {
      jobs.add_handle(mip_generation_phase_id, source_image.handle)
    }),
  )
}

///|
fn generate_mips_for_example(render_world : @ecs.World) -> Unit {
  @mip_generation.generate_mips_for_phase(mip_generation_phase_id, render_world)
}

///|
fn generate_image_data(
  app_status : AppStatus,
  width : Int,
  height : Int,
) -> Bytes {
  let outer_color = random_rgb_color(app_status.rng)
  let inner_color = random_rgb_color(app_status.rng)

  let center = vec2_scale(
    @math.Vec2::new(int_to_float(width), int_to_float(height)),
    0.5F,
  )
  let inner_radii = vec2_scale(center, 0.5F)
  let outer_radii = center

  let pixels : Array[Byte] = []
  for y in 0..<height {
    for x in 0..<width {
      let point = @math.Vec2::new(int_to_float(x), int_to_float(y))
      let in_inner = point_in_ellipse(point, center, inner_radii)
      let in_outer = point_in_ellipse(point, center, outer_radii)

      if in_inner {
        pixels.push(inner_color.0)
        pixels.push(inner_color.1)
        pixels.push(inner_color.2)
        pixels.push((255).to_byte())
      } else if in_outer {
        pixels.push(outer_color.0)
        pixels.push(outer_color.1)
        pixels.push(outer_color.2)
        pixels.push((255).to_byte())
      } else {
        pixels.push((0).to_byte())
        pixels.push((0).to_byte())
        pixels.push((0).to_byte())
        pixels.push((0).to_byte())
      }
    }
  }

  Bytes::from_array(pixels)
}

///|
fn point_in_ellipse(
  point : @math.Vec2,
  center : @math.Vec2,
  radii : @math.Vec2,
) -> Bool {
  let dx = (point.x - center.x) / radii.x
  let dy = (point.y - center.y) / radii.y
  dx * dx + dy * dy < 1.0F
}

///|
fn triangle_wave(time : Float, wavelength : Float) -> Float {
  let normalized = time / wavelength
  let whole_cycles = normalized.to_int()
  let phase = normalized - int_to_float(whole_cycles)
  if phase < 0.5F {
    phase * 2.0F
  } else {
    (1.0F - phase) * 2.0F
  }
}

///|
fn image_size_to_int(size : ImageSize) -> Int {
  match size {
    Size240 => 240
    Size480 => 480
    Size640 => 640
    Size1080 => 1080
    Size1920 => 1920
  }
}

///|
fn primary_window_size(
  windows : @ecs.Query[
    @ecs.Read[@window.Window],
    @ecs.With[@window.PrimaryWindow],
  ],
) -> @math.Vec2 {
  if (windows.single() catch { _ => None }) is Some(window_comp) {
    let window = window_comp.value()
    @math.Vec2::new(
      max_float(window.width(), 1.0F),
      max_float(window.height(), 1.0F),
    )
  } else {
    @math.Vec2::new(1.0F, 1.0F)
  }
}

///|
fn random_rgb_color(rng : @example_rng.ChaCha8Rng) -> (Byte, Byte, Byte) {
  (rng.random_u8(), rng.random_u8(), rng.random_u8())
}

///|
fn seeded_rng() -> @example_rng.ChaCha8Rng {
  @example_rng.ChaCha8Rng::seed_from_u64(19878367467713UL)
}

///|
fn int_to_float(value : Int) -> Float {
  Float::from_double(value.to_double())
}

///|
fn min_float(a : Float, b : Float) -> Float {
  if a < b {
    a
  } else {
    b
  }
}

///|
fn max_float(a : Float, b : Float) -> Float {
  if a > b {
    a
  } else {
    b
  }
}

///|
fn max_int(a : Int, b : Int) -> Int {
  if a > b {
    a
  } else {
    b
  }
}

///|
fn vec2_scale(v : @math.Vec2, s : Float) -> @math.Vec2 {
  @math.Vec2::new(v.x * s, v.y * s)
}

///|
fn vec2_sub(a : @math.Vec2, b : @math.Vec2) -> @math.Vec2 {
  @math.Vec2::new(a.x - b.x, a.y - b.y)
}

///|
fn vec2_component_div(a : @math.Vec2, b : @math.Vec2) -> @math.Vec2 {
  @math.Vec2::new(a.x / b.x, a.y / b.y)
}
