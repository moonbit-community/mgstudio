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
fn render3d_execute_camera_postprocess(
  world : @ecs.World,
  camera_entity : @core.Entity,
  camera_render_entity : @core.Entity,
  camera : Camera3dViewPayload,
  scene_target_id : Int,
  velocity_target_id : Int,
  prepass_depth_texture_id : Int,
  prepass_motion_vector_texture_id : Int,
  motion_blur_active : Bool,
  temporal_aa_enabled : Bool,
  bloom_enabled : Bool,
  tonemap_postprocess_enabled : Bool,
  auto_exposure_enabled : Bool,
  effect_stack_postprocess_enabled : Bool,
  custom_post_process_enabled : Bool,
  tonemapping_stage_enabled : Bool,
  fxaa_postprocess_enabled : Bool,
  cas_postprocess_enabled : Bool,
  effective_exposure : Exposure?,
  view_width : Int,
  view_height : Int,
  view_width_logical : Int,
  view_height_logical : Int,
  clear_color : @color.Color,
  viewport_x : Int,
  viewport_y : Int,
  viewport_width : Int,
  viewport_height : Int,
  viewport_depth_min : Float,
  viewport_depth_max : Float,
  clear_enabled : Bool,
  cleared_targets_this_frame : Array[Int],
) -> Unit {
  fn pass_viewport(target_id : Int) -> (Int, Int, Int, Int) {
    @pbr_render.render3d_pass_viewport_for_target(
      target_id,
      camera.target_id,
      viewport_x,
      viewport_y,
      viewport_width,
      viewport_height,
    )
  }
  let mut final_source_texture_id = -1
  if motion_blur_active &&
    camera.motion_blur is Some(_) &&
    velocity_target_id >= 0 &&
    @post_process_motion_blur.motion_blur_render_resources_for_view(
      world, camera_render_entity,
    )
    is Some(_) {
    if bloom_enabled || tonemap_postprocess_enabled {
      let post_motion_blur_target_id = render3d_transmission_source_target_get_or_create(
        world, camera_entity, view_width, view_height,
      )
      let (
        post_motion_blur_viewport_x,
        post_motion_blur_viewport_y,
        post_motion_blur_viewport_width,
        post_motion_blur_viewport_height,
      ) = pass_viewport(post_motion_blur_target_id)
      @render.begin_pass_for_world(
        world,
        target_id=post_motion_blur_target_id,
        width=view_width_logical,
        height=view_height_logical,
        clear_r=clear_color.r,
        clear_g=clear_color.g,
        clear_b=clear_color.b,
        clear_a=clear_color.a,
        camera_x=0.0F,
        camera_y=0.0F,
        camera_rotation=0.0F,
        camera_scale=1.0F,
        viewport_x=post_motion_blur_viewport_x,
        viewport_y=post_motion_blur_viewport_y,
        viewport_width=post_motion_blur_viewport_width,
        viewport_height=post_motion_blur_viewport_height,
        viewport_depth_min~,
        viewport_depth_max~,
        clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
          cleared_targets_this_frame, post_motion_blur_target_id, clear_enabled,
        ),
      )
      ignore(
        @post_process_motion_blur.draw_motion_blur_for_view(
          world, camera_render_entity, scene_target_id, velocity_target_id,
        ),
      )
      @render.end_pass_for_world(world)
      final_source_texture_id = post_motion_blur_target_id
    } else {
      let (
        motion_blur_present_viewport_x,
        motion_blur_present_viewport_y,
        motion_blur_present_viewport_width,
        motion_blur_present_viewport_height,
      ) = pass_viewport(camera.target_id)
      @render.begin_pass_for_world(
        world,
        target_id=camera.target_id,
        width=view_width_logical,
        height=view_height_logical,
        clear_r=clear_color.r,
        clear_g=clear_color.g,
        clear_b=clear_color.b,
        clear_a=clear_color.a,
        camera_x=0.0F,
        camera_y=0.0F,
        camera_rotation=0.0F,
        camera_scale=1.0F,
        viewport_x=motion_blur_present_viewport_x,
        viewport_y=motion_blur_present_viewport_y,
        viewport_width=motion_blur_present_viewport_width,
        viewport_height=motion_blur_present_viewport_height,
        viewport_depth_min~,
        viewport_depth_max~,
        clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
          cleared_targets_this_frame,
          camera.target_id,
          clear_enabled,
        ),
      )
      ignore(
        @post_process_motion_blur.draw_motion_blur_for_view(
          world, camera_render_entity, scene_target_id, velocity_target_id,
        ),
      )
      @render.end_pass_for_world(world)
    }
  } else if scene_target_id != camera.target_id {
    final_source_texture_id = scene_target_id
  }
  let temporal_aa_active = temporal_aa_enabled &&
    prepass_depth_texture_id >= 0 &&
    prepass_motion_vector_texture_id >= 0 &&
    render3d_camera_msaa_samples(camera) == 1
  if temporal_aa_active {
    let taa_source_texture_id = if final_source_texture_id >= 0 {
      final_source_texture_id
    } else {
      scene_target_id
    }
    if taa_source_texture_id >= 0 {
      let taa_has_later_postprocess = bloom_enabled ||
        tonemap_postprocess_enabled ||
        auto_exposure_enabled
      let taa_target_id = if taa_has_later_postprocess {
        render3d_postprocess_ping_target_get_or_create(
          world, camera_entity, view_width, view_height,
        )
      } else {
        camera.target_id
      }
      let (
        taa_viewport_x,
        taa_viewport_y,
        taa_viewport_width,
        taa_viewport_height,
      ) = pass_viewport(taa_target_id)
      @render.begin_pass_for_world(
        world,
        target_id=taa_target_id,
        width=view_width_logical,
        height=view_height_logical,
        clear_r=clear_color.r,
        clear_g=clear_color.g,
        clear_b=clear_color.b,
        clear_a=clear_color.a,
        camera_x=0.0F,
        camera_y=0.0F,
        camera_rotation=0.0F,
        camera_scale=1.0F,
        viewport_x=taa_viewport_x,
        viewport_y=taa_viewport_y,
        viewport_width=taa_viewport_width,
        viewport_height=taa_viewport_height,
        viewport_depth_min~,
        viewport_depth_max~,
        clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
          cleared_targets_this_frame, taa_target_id, clear_enabled,
        ),
      )
      ignore(
        @taa.draw_temporal_anti_aliasing(
          world,
          camera_entity.id,
          camera_entity.generation,
          taa_source_texture_id,
          prepass_motion_vector_texture_id,
          prepass_depth_texture_id,
          match camera.temporal_anti_aliasing {
            Some(taa) => taa.reset
            None => false
          },
          camera.hdr_enabled,
          view_width,
          view_height,
        ),
      )
      @render.end_pass_for_world(world)
      final_source_texture_id = if taa_has_later_postprocess {
        taa_target_id
      } else {
        -1
      }
    }
  }
  if bloom_enabled || tonemap_postprocess_enabled || auto_exposure_enabled {
    let postprocess_source_texture_id = if final_source_texture_id >= 0 {
      final_source_texture_id
    } else {
      scene_target_id
    }
    @app.timeline_trace_emit_counter_int(
      "render_3d_camera_postprocess_source_texture_id", postprocess_source_texture_id,
    )
    if postprocess_source_texture_id >= 0 {
      if camera.auto_exposure is Some(auto_exposure_settings) {
        let (
          auto_exposure_viewport_x,
          auto_exposure_viewport_y,
          auto_exposure_viewport_width,
          auto_exposure_viewport_height,
        ) = pass_viewport(camera.target_id)
        @render.begin_pass_for_world(
          world,
          target_id=camera.target_id,
          width=view_width_logical,
          height=view_height_logical,
          clear_r=clear_color.r,
          clear_g=clear_color.g,
          clear_b=clear_color.b,
          clear_a=clear_color.a,
          camera_x=0.0F,
          camera_y=0.0F,
          camera_rotation=0.0F,
          camera_scale=1.0F,
          viewport_x=auto_exposure_viewport_x,
          viewport_y=auto_exposure_viewport_y,
          viewport_width=auto_exposure_viewport_width,
          viewport_height=auto_exposure_viewport_height,
          viewport_depth_min~,
          viewport_depth_max~,
          clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
            cleared_targets_this_frame,
            camera.target_id,
            clear_enabled,
          ),
        )
        render3d_apply_camera_auto_exposure(
          world, camera_render_entity, auto_exposure_settings, postprocess_source_texture_id,
          view_width_logical, view_height_logical,
        )
        @render.end_pass_for_world(world)
      }
      if bloom_enabled && camera.bloom is Some(bloom) {
        @app.timeline_trace_emit_counter_int(
          "render_3d_camera_postprocess_bloom_stage", 1,
        )
        let (
          bloom_viewport_x,
          bloom_viewport_y,
          bloom_viewport_width,
          bloom_viewport_height,
        ) = pass_viewport(camera.target_id)
        @render.begin_pass_for_world(
          world,
          target_id=postprocess_source_texture_id,
          width=view_width_logical,
          height=view_height_logical,
          clear_r=clear_color.r,
          clear_g=clear_color.g,
          clear_b=clear_color.b,
          clear_a=clear_color.a,
          camera_x=0.0F,
          camera_y=0.0F,
          camera_rotation=0.0F,
          camera_scale=1.0F,
          viewport_x=bloom_viewport_x,
          viewport_y=bloom_viewport_y,
          viewport_width=bloom_viewport_width,
          viewport_height=bloom_viewport_height,
          viewport_depth_min~,
          viewport_depth_max~,
          clear_enabled=0,
        )
        render3d_draw_camera_bloom_stage(
          world, camera_entity, postprocess_source_texture_id, bloom, view_width_logical,
          view_height_logical,
        )
        @render.end_pass_for_world(world)
      }
      let postprocess_stage_count = (if effect_stack_postprocess_enabled {
          1
        } else {
          0
        }) +
        (if custom_post_process_enabled { 1 } else { 0 }) +
        (if tonemapping_stage_enabled { 1 } else { 0 }) +
        (if fxaa_postprocess_enabled { 1 } else { 0 }) +
        (if cas_postprocess_enabled { 1 } else { 0 })
      @app.timeline_trace_emit_counter_int(
        "render_3d_camera_postprocess_stage_count", postprocess_stage_count,
      )
      if postprocess_stage_count > 0 {
        let stage_ping_target_id = render3d_transmission_source_target_get_or_create(
          world, camera_entity, view_width, view_height,
        )
        let mut current_source_texture_id = postprocess_source_texture_id
        let mut stage_index = 0
        if effect_stack_postprocess_enabled {
          let stage_target_id = render3d_postprocess_stage_target(
            current_source_texture_id,
            scene_target_id,
            stage_ping_target_id,
            camera.target_id,
            stage_index,
            postprocess_stage_count,
          )
          let (
            effect_stack_viewport_x,
            effect_stack_viewport_y,
            effect_stack_viewport_width,
            effect_stack_viewport_height,
          ) = pass_viewport(stage_target_id)
          @render.begin_pass_for_world(
            world,
            target_id=stage_target_id,
            width=view_width_logical,
            height=view_height_logical,
            clear_r=clear_color.r,
            clear_g=clear_color.g,
            clear_b=clear_color.b,
            clear_a=clear_color.a,
            camera_x=0.0F,
            camera_y=0.0F,
            camera_rotation=0.0F,
            camera_scale=1.0F,
            viewport_x=effect_stack_viewport_x,
            viewport_y=effect_stack_viewport_y,
            viewport_width=effect_stack_viewport_width,
            viewport_height=effect_stack_viewport_height,
            viewport_depth_min~,
            viewport_depth_max~,
            clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
              cleared_targets_this_frame, stage_target_id, clear_enabled,
            ),
          )
          render3d_draw_camera_effect_stack_stage(
            world,
            camera_render_entity,
            current_source_texture_id,
            camera.chromatic_aberration,
            camera.vignette,
          )
          @render.end_pass_for_world(world)
          current_source_texture_id = stage_target_id
          stage_index = stage_index + 1
        }
        if custom_post_process_enabled {
          let stage_target_id = render3d_postprocess_stage_target(
            current_source_texture_id,
            scene_target_id,
            stage_ping_target_id,
            camera.target_id,
            stage_index,
            postprocess_stage_count,
          )
          let (
            custom_postprocess_viewport_x,
            custom_postprocess_viewport_y,
            custom_postprocess_viewport_width,
            custom_postprocess_viewport_height,
          ) = pass_viewport(stage_target_id)
          @render.begin_pass_for_world(
            world,
            target_id=stage_target_id,
            width=view_width_logical,
            height=view_height_logical,
            clear_r=clear_color.r,
            clear_g=clear_color.g,
            clear_b=clear_color.b,
            clear_a=clear_color.a,
            camera_x=0.0F,
            camera_y=0.0F,
            camera_rotation=0.0F,
            camera_scale=1.0F,
            viewport_x=custom_postprocess_viewport_x,
            viewport_y=custom_postprocess_viewport_y,
            viewport_width=custom_postprocess_viewport_width,
            viewport_height=custom_postprocess_viewport_height,
            viewport_depth_min~,
            viewport_depth_max~,
            clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
              cleared_targets_this_frame, stage_target_id, clear_enabled,
            ),
          )
          render3d_draw_camera_custom_post_process_stage(
            world,
            camera_render_entity,
            current_source_texture_id,
            camera.custom_post_process3d,
          )
          @render.end_pass_for_world(world)
          current_source_texture_id = stage_target_id
          stage_index = stage_index + 1
        }
        if tonemapping_stage_enabled {
          let stage_target_id = render3d_postprocess_stage_target(
            current_source_texture_id,
            scene_target_id,
            stage_ping_target_id,
            camera.target_id,
            stage_index,
            postprocess_stage_count,
          )
          let tonemapping_exposure_value = match effective_exposure {
            Some(value) => value.exposure()
            None => Exposure::Exposure().exposure()
          }
          @app.timeline_trace_emit_counter_int(
            "render_3d_camera_postprocess_tonemapping_stage", 1,
          )
          @app.timeline_trace_emit_counter_int(
            "render_3d_camera_postprocess_tonemapping_source_id", current_source_texture_id,
          )
          @app.timeline_trace_emit_counter_int(
            "render_3d_camera_postprocess_tonemapping_target_is_camera_target",
            if stage_target_id == camera.target_id {
              1
            } else {
              0
            },
          )
          @app.timeline_trace_emit_counter_int(
            "render_3d_camera_postprocess_tonemapping_mode",
            match camera.tonemapping {
              Some(mode) => render3d_tonemapping_mode_to_int(mode)
              None => 0
            },
          )
          @app.timeline_trace_emit_counter_int(
            "render_3d_camera_postprocess_tonemapping_hdr_enabled",
            if camera.hdr_enabled {
              1
            } else {
              0
            },
          )
          @app.timeline_trace_emit_counter(
            "render_3d_camera_postprocess_tonemapping_exposure_value", tonemapping_exposure_value,
          )
          let (
            tonemapping_viewport_x,
            tonemapping_viewport_y,
            tonemapping_viewport_width,
            tonemapping_viewport_height,
          ) = pass_viewport(stage_target_id)
          @render.begin_pass_for_world(
            world,
            target_id=stage_target_id,
            width=view_width_logical,
            height=view_height_logical,
            clear_r=clear_color.r,
            clear_g=clear_color.g,
            clear_b=clear_color.b,
            clear_a=clear_color.a,
            camera_x=0.0F,
            camera_y=0.0F,
            camera_rotation=0.0F,
            camera_scale=1.0F,
            viewport_x=tonemapping_viewport_x,
            viewport_y=tonemapping_viewport_y,
            viewport_width=tonemapping_viewport_width,
            viewport_height=tonemapping_viewport_height,
            viewport_depth_min~,
            viewport_depth_max~,
            clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
              cleared_targets_this_frame, stage_target_id, clear_enabled,
            ),
          )
          render3d_draw_camera_tonemapping_stage(
            world,
            camera_render_entity,
            current_source_texture_id,
            effective_exposure,
            camera.tonemapping,
            camera.deband_dither,
            camera.color_grading,
            camera.hdr_enabled,
            view_width_logical,
            view_height_logical,
          )
          @render.end_pass_for_world(world)
          current_source_texture_id = stage_target_id
          stage_index = stage_index + 1
        }
        if fxaa_postprocess_enabled {
          let stage_target_id = render3d_postprocess_stage_target(
            current_source_texture_id,
            scene_target_id,
            stage_ping_target_id,
            camera.target_id,
            stage_index,
            postprocess_stage_count,
          )
          let (
            fxaa_viewport_x,
            fxaa_viewport_y,
            fxaa_viewport_width,
            fxaa_viewport_height,
          ) = pass_viewport(stage_target_id)
          @render.begin_pass_for_world(
            world,
            target_id=stage_target_id,
            width=view_width_logical,
            height=view_height_logical,
            clear_r=clear_color.r,
            clear_g=clear_color.g,
            clear_b=clear_color.b,
            clear_a=clear_color.a,
            camera_x=0.0F,
            camera_y=0.0F,
            camera_rotation=0.0F,
            camera_scale=1.0F,
            viewport_x=fxaa_viewport_x,
            viewport_y=fxaa_viewport_y,
            viewport_width=fxaa_viewport_width,
            viewport_height=fxaa_viewport_height,
            viewport_depth_min~,
            viewport_depth_max~,
            clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
              cleared_targets_this_frame, stage_target_id, clear_enabled,
            ),
          )
          render3d_draw_camera_fxaa_stage(
            world,
            current_source_texture_id,
            camera.fxaa,
            view_width_logical,
            view_height_logical,
          )
          @render.end_pass_for_world(world)
          current_source_texture_id = stage_target_id
          stage_index = stage_index + 1
        }
        if cas_postprocess_enabled {
          let stage_target_id = render3d_postprocess_stage_target(
            current_source_texture_id,
            scene_target_id,
            stage_ping_target_id,
            camera.target_id,
            stage_index,
            postprocess_stage_count,
          )
          let (
            cas_viewport_x,
            cas_viewport_y,
            cas_viewport_width,
            cas_viewport_height,
          ) = pass_viewport(stage_target_id)
          @render.begin_pass_for_world(
            world,
            target_id=stage_target_id,
            width=view_width_logical,
            height=view_height_logical,
            clear_r=clear_color.r,
            clear_g=clear_color.g,
            clear_b=clear_color.b,
            clear_a=clear_color.a,
            camera_x=0.0F,
            camera_y=0.0F,
            camera_rotation=0.0F,
            camera_scale=1.0F,
            viewport_x=cas_viewport_x,
            viewport_y=cas_viewport_y,
            viewport_width=cas_viewport_width,
            viewport_height=cas_viewport_height,
            viewport_depth_min~,
            viewport_depth_max~,
            clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
              cleared_targets_this_frame, stage_target_id, clear_enabled,
            ),
          )
          render3d_draw_camera_cas_stage(
            world,
            current_source_texture_id,
            camera.contrast_adaptive_sharpening,
            view_width_logical,
            view_height_logical,
          )
          @render.end_pass_for_world(world)
          current_source_texture_id = stage_target_id
          stage_index = stage_index + 1
        }
        if current_source_texture_id != camera.target_id {
          let (
            upscaling_viewport_x,
            upscaling_viewport_y,
            upscaling_viewport_width,
            upscaling_viewport_height,
          ) = pass_viewport(camera.target_id)
          @render.begin_pass_for_world(
            world,
            target_id=camera.target_id,
            width=view_width_logical,
            height=view_height_logical,
            clear_r=clear_color.r,
            clear_g=clear_color.g,
            clear_b=clear_color.b,
            clear_a=clear_color.a,
            camera_x=0.0F,
            camera_y=0.0F,
            camera_rotation=0.0F,
            camera_scale=1.0F,
            viewport_x=upscaling_viewport_x,
            viewport_y=upscaling_viewport_y,
            viewport_width=upscaling_viewport_width,
            viewport_height=upscaling_viewport_height,
            viewport_depth_min~,
            viewport_depth_max~,
            clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
              cleared_targets_this_frame,
              camera.target_id,
              clear_enabled,
            ),
          )
          ignore(@blit.blit_draw(world, current_source_texture_id))
          @render.end_pass_for_world(world)
        }
      } else if postprocess_source_texture_id != camera.target_id {
        let (
          postprocess_present_viewport_x,
          postprocess_present_viewport_y,
          postprocess_present_viewport_width,
          postprocess_present_viewport_height,
        ) = pass_viewport(camera.target_id)
        @render.begin_pass_for_world(
          world,
          target_id=camera.target_id,
          width=view_width_logical,
          height=view_height_logical,
          clear_r=clear_color.r,
          clear_g=clear_color.g,
          clear_b=clear_color.b,
          clear_a=clear_color.a,
          camera_x=0.0F,
          camera_y=0.0F,
          camera_rotation=0.0F,
          camera_scale=1.0F,
          viewport_x=postprocess_present_viewport_x,
          viewport_y=postprocess_present_viewport_y,
          viewport_width=postprocess_present_viewport_width,
          viewport_height=postprocess_present_viewport_height,
          viewport_depth_min~,
          viewport_depth_max~,
          clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
            cleared_targets_this_frame,
            camera.target_id,
            clear_enabled,
          ),
        )
        if bloom_enabled {
          @app.timeline_trace_emit_counter_int(
            "render_3d_camera_postprocess_final_copy_tonemapping_resolve", 1,
          )
          // Bloom can render through an fp16 intermediate even when camera
          // HDR is disabled. Resolve through the postprocess fullscreen
          // shader to avoid dark fp16->surface blits on this path.
          render3d_draw_camera_tonemapping_stage(
            world,
            camera_render_entity,
            postprocess_source_texture_id,
            Some(Exposure::new(0.0F)),
            None,
            None,
            None,
            true,
            view_width_logical,
            view_height_logical,
          )
        } else {
          @app.timeline_trace_emit_counter_int(
            "render_3d_camera_postprocess_final_copy_sprite_uv", 1,
          )
          ignore(@blit.blit_draw(world, postprocess_source_texture_id))
        }
        @render.end_pass_for_world(world)
      }
    }
  } else if final_source_texture_id >= 0 {
    @app.timeline_trace_emit_counter_int(
      "render_3d_camera_postprocess_final_source_present", 1,
    )
    let (
      final_present_viewport_x,
      final_present_viewport_y,
      final_present_viewport_width,
      final_present_viewport_height,
    ) = pass_viewport(camera.target_id)
    @render.begin_pass_for_world(
      world,
      target_id=camera.target_id,
      width=view_width_logical,
      height=view_height_logical,
      clear_r=clear_color.r,
      clear_g=clear_color.g,
      clear_b=clear_color.b,
      clear_a=clear_color.a,
      camera_x=0.0F,
      camera_y=0.0F,
      camera_rotation=0.0F,
      camera_scale=1.0F,
      viewport_x=final_present_viewport_x,
      viewport_y=final_present_viewport_y,
      viewport_width=final_present_viewport_width,
      viewport_height=final_present_viewport_height,
      viewport_depth_min~,
      viewport_depth_max~,
      clear_enabled=@pbr_render.render3d_pass_clear_enabled_for_target(
        cleared_targets_this_frame,
        camera.target_id,
        clear_enabled,
      ),
    )
    ignore(@blit.blit_draw(world, final_source_texture_id))
    @render.end_pass_for_world(world)
  }
}

///|
fn render3d_fxaa_enabled(fxaa : Fxaa?) -> Bool {
  match fxaa {
    Some(value) => value.enabled
    None => false
  }
}

///|
fn render3d_cas_enabled(cas : @cas.ContrastAdaptiveSharpening?) -> Bool {
  match cas {
    Some(value) => value.enabled && value.sharpening_strength > 0.0F
    None => false
  }
}

///|
// The renderer resolves every camera's Rgba16Float scene texture to the
// surface through this stage (it doubles as the fp16 -> sRGB resolve), so it
// runs for SDR cameras too — unlike Bevy's tonemapping node, which only
// processes HDR view targets. The tonemap method must therefore apply HERE
// and nowhere else: `render3d_main_pass_tonemap_in_shader` keys off this
// same predicate to keep the curve from running twice. Adopting Bevy's
// SDR topology (render straight into the sRGB target, tonemap in-shader,
// no resolve) is recorded Bevy-shape debt in ISS-483.
fn render3d_tonemapping_stage_enabled(
  tonemapping : Tonemapping?,
  deband_dither : DebandDither?,
  hdr_enabled : Bool,
  color_grading : ColorGrading?,
) -> Bool {
  deband_dither |> ignore
  let color_grading_enabled = color_grading is Some(_)
  if color_grading_enabled {
    return true
  }
  if !hdr_enabled {
    return false
  }
  match tonemapping {
    Some(None) => false
    Some(_) => true
    None => Tonemapping::default() != None
  }
}

///|
fn render3d_effect_stack_enabled(
  chromatic_aberration : ChromaticAberration?,
  vignette : Vignette?,
) -> Bool {
  render3d_chromatic_aberration_enabled(chromatic_aberration) ||
  render3d_vignette_enabled(vignette)
}

///|
fn render3d_custom_post_process_enabled(
  custom_post_process3d : CustomPostProcess3d?,
) -> Bool {
  match custom_post_process3d {
    Some(value) => value.enabled && value.shader_path.trim() != ""
    None => false
  }
}

///|
fn render3d_chromatic_aberration_enabled(
  chromatic_aberration : ChromaticAberration?,
) -> Bool {
  match chromatic_aberration {
    Some(value) => value.intensity > 0.0F && value.max_samples > 0
    None => false
  }
}

///|
fn render3d_vignette_enabled(vignette : Vignette?) -> Bool {
  match vignette {
    Some(value) => value.intensity > 0.0F
    None => false
  }
}

///|
fn render3d_tonemapping_lut_handles(
  world : @ecs.World,
) -> @core_pipeline.TonemappingLuts {
  @core_pipeline.tonemapping_luts_from_world_or_init(world)
}

///|
fn render3d_apply_camera_auto_exposure(
  world : @ecs.World,
  camera_render_entity : @core.Entity,
  auto_exposure : AutoExposure,
  scene_texture_id : Int,
  view_width_logical : Int,
  view_height_logical : Int,
) -> Unit {
  if scene_texture_id < 0 || view_width_logical <= 0 || view_height_logical <= 0 {
    return
  }
  ignore(
    @post_process_auto_exposure.draw_auto_exposure(
      world, camera_render_entity, scene_texture_id, auto_exposure, view_width_logical,
      view_height_logical,
    ),
  )
}

///|
fn render3d_bloom_clamp_unit(value : Float) -> Float {
  if value < 0.0F {
    0.0F
  } else if value > 1.0F {
    1.0F
  } else {
    value
  }
}

///|
fn render3d_bloom_clamp_non_negative(value : Float) -> Float {
  if value < 0.0F {
    0.0F
  } else {
    value
  }
}

///|
fn render3d_bloom_safe_max_mip_dimension(value : Int) -> Int {
  if value < 4 {
    4
  } else {
    value
  }
}

///|
fn render3d_bloom_safe_scale_axis(value : Float) -> Float {
  if value < 0.0F {
    0.0F
  } else {
    value
  }
}

///|
fn render3d_bloom_sanitize(bloom : Bloom) -> Bloom {
  let prefilter = BloomPrefilter::new(
    render3d_bloom_clamp_non_negative(bloom.prefilter.threshold),
    render3d_bloom_clamp_unit(bloom.prefilter.threshold_softness),
  )
  Bloom::new(render3d_bloom_clamp_non_negative(bloom.intensity))
  .with_low_frequency_boost(
    render3d_bloom_clamp_unit(bloom.low_frequency_boost),
  )
  .with_low_frequency_boost_curvature(
    render3d_bloom_clamp_unit(bloom.low_frequency_boost_curvature),
  )
  .with_high_pass_frequency(
    render3d_bloom_clamp_unit(bloom.high_pass_frequency),
  )
  .with_prefilter_settings(prefilter)
  .with_composite_mode(bloom.composite_mode)
  .with_max_mip_dimension(
    render3d_bloom_safe_max_mip_dimension(bloom.max_mip_dimension),
  )
  .with_scale(
    @math.Vec2::new(
      render3d_bloom_safe_scale_axis(bloom.scale.x),
      render3d_bloom_safe_scale_axis(bloom.scale.y),
    ),
  )
}

///|
fn render3d_tonemapping_mode_to_int(mode : Tonemapping) -> Int {
  match mode {
    None => 0
    Reinhard => 1
    ReinhardLuminance => 2
    AcesFitted => 3
    AgX => 4
    SomewhatBoringDisplayTransform => 5
    TonyMcMapface => 6
    BlenderFilmic => 7
    PbrNeutral => 8
  }
}

///|
fn render3d_postprocess_stage_target(
  source_texture_id : Int,
  scene_texture_id : Int,
  ping_texture_id : Int,
  camera_target_id : Int,
  stage_index : Int,
  stage_count : Int,
) -> Int {
  camera_target_id |> ignore
  stage_index |> ignore
  stage_count |> ignore
  if source_texture_id == ping_texture_id {
    scene_texture_id
  } else {
    ping_texture_id
  }
}

///|
fn render3d_draw_camera_effect_stack_stage(
  world : @ecs.World,
  camera_render_entity : @core.Entity,
  scene_texture_id : Int,
  chromatic_aberration : ChromaticAberration?,
  vignette : Vignette?,
) -> Unit {
  if !render3d_effect_stack_enabled(chromatic_aberration, vignette) {
    return
  }
  ignore(
    @post_process_effect_stack.draw_effect_stack(
      world, camera_render_entity, scene_texture_id, chromatic_aberration, vignette,
    ),
  )
}

///|
fn render3d_draw_camera_custom_post_process_stage(
  world : @ecs.World,
  camera_render_entity : @core.Entity,
  scene_texture_id : Int,
  custom_post_process3d : CustomPostProcess3d?,
) -> Unit {
  if !render3d_custom_post_process_enabled(custom_post_process3d) {
    return
  }
  guard custom_post_process3d is Some(custom_post_process) else { return }
  ignore(
    @post_process.draw_custom_post_process3d(
      world, camera_render_entity, scene_texture_id, custom_post_process,
    ),
  )
}

///|
fn render3d_draw_camera_tonemapping_stage(
  world : @ecs.World,
  view_entity : @core.Entity,
  scene_texture_id : Int,
  exposure : Exposure?,
  tonemapping : Tonemapping?,
  deband_dither : DebandDither?,
  color_grading : ColorGrading?,
  hdr_enabled : Bool,
  view_width_logical : Int,
  view_height_logical : Int,
) -> Unit {
  exposure |> ignore
  if !render3d_tonemapping_stage_enabled(
      tonemapping, deband_dither, hdr_enabled, color_grading,
    ) {
    return
  }
  exposure |> ignore
  view_width_logical |> ignore
  view_height_logical |> ignore
  ignore(
    @tonemapping.draw_tonemapping(
      world,
      view_entity,
      scene_texture_id,
      tonemapping.unwrap_or(None),
    ),
  )
}

///|
fn render3d_draw_camera_fxaa_stage(
  world : @ecs.World,
  scene_texture_id : Int,
  fxaa : Fxaa?,
  view_width_logical : Int,
  view_height_logical : Int,
) -> Unit {
  guard fxaa is Some(value) && value.enabled else { return }
  view_width_logical |> ignore
  view_height_logical |> ignore
  ignore(@fxaa.draw_fxaa(world, scene_texture_id, value))
}

///|
fn render3d_draw_camera_cas_stage(
  world : @ecs.World,
  scene_texture_id : Int,
  cas : @cas.ContrastAdaptiveSharpening?,
  view_width_logical : Int,
  view_height_logical : Int,
) -> Unit {
  guard render3d_cas_enabled(cas) else { return }
  guard cas is Some(value) else { return }
  view_width_logical |> ignore
  view_height_logical |> ignore
  ignore(
    @cas.draw_contrast_adaptive_sharpening(
      world,
      scene_texture_id,
      value.sharpening_strength,
      value.denoise,
    ),
  )
}

///|
fn render3d_draw_camera_bloom_stage(
  world : @ecs.World,
  camera_render_entity : @core.Entity,
  scene_texture_id : Int,
  bloom : Bloom,
  view_width_logical : Int,
  view_height_logical : Int,
) -> Unit {
  if scene_texture_id < 0 || view_width_logical <= 0 || view_height_logical <= 0 {
    return
  }
  let settings = render3d_bloom_sanitize(bloom)
  ignore(
    @post_process_bloom.draw_bloom(
      world, camera_render_entity, scene_texture_id, settings,
    ),
  )
}
