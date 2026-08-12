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
test "auto exposure: bind group layout matches Bevy source order" {
  let entries = auto_exposure_layout().entries()
  inspect(entries.length(), content="9")
  for index in 0..<entries.length() {
    inspect(entries[index].binding(), content=index.to_string())
  }
  match entries[0].kind() {
    BufferBinding(Uniform, false, 16UL) => ()
    _ => fail("expected Globals at binding 0")
  }
  match entries[6].kind() {
    BufferBinding(Storage(false), false, 256UL) => ()
    _ => fail("expected histogram storage buffer at binding 6")
  }
  match entries[7].kind() {
    BufferBinding(Storage(false), false, 4UL) => ()
    _ => fail("expected per-view exposure state at binding 7")
  }
  match entries[8].kind() {
    BufferBinding(Storage(false), true, _) => ()
    _ => fail("expected dynamic ViewUniform storage binding at binding 8")
  }
}

///|
test "auto exposure: WGSL IR accepts explicit atomic histogram updates" {
  let source =
    #|var<workgroup> histogram: array<atomic<u32>, 64>;
    #|@compute @workgroup_size(1)
    #|fn compute_histogram(@builtin(local_invocation_index) index: u32) {
    #|  atomicStore(&histogram[index], 0u);
    #|  let value = atomicLoad(&histogram[index]);
    #|  atomicStore(&histogram[index], value + 1u);
    #|}
    #|
  ignore(@wgsl_ir.roundtrip_wgsl_source_via_ir(source)) catch {
    err => fail(err.message())
  }
}

///|
test "auto exposure: prepare installs per-view source owners" {
  let instance = @wgpu.Instance::create()
  let adapter = instance.request_adapter_sync()
  let device = adapter.request_device_sync(instance)
  let observer = instance.add_ref()
  let render_device = @render.RenderDevice::from_wgpu(device)
  let render_queue = render_device.queue()
  let world = @ecs.World::new()
  world.insert_resource(@render.render_device_resource_key, render_device)
  world.insert_resource(@render.render_queue_resource_key, render_queue)
  world.insert_resource(
    @render.pipeline_cache_resource_key,
    @render_resource.PipelineCache::new(),
  )
  let view = world.spawn()

  prepare_view_auto_exposure(world, view, AutoExposure::AutoExposure())

  let cache = world.get_resource(@render.pipeline_cache_resource_key).unwrap()
  inspect(cache.queued_pipeline_count(), content="2")
  inspect(
    (try! world.get_by_key(view, ecs_key_view_auto_exposure_pipeline))
    is Some(_),
    content="true",
  )
  inspect(
    (try! world.get_by_key(view, ecs_key_auto_exposure_view_buffers)) is Some(_),
    content="true",
  )

  try! world.despawn(view)
  world.close()
  device.release()
  adapter.release()
  instance.release()
  observer.process_events()
  let report = observer.generate_report()
  inspect(report.hub_buffers_num_kept_from_user(), content="0")
  inspect(report.hub_textures_num_kept_from_user(), content="0")
  inspect(report.hub_texture_views_num_kept_from_user(), content="0")
  report.release()
  observer.release()
}
