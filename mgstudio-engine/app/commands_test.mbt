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
struct CommandsPosition {
  x : Int
  y : Int
} derive(Eq, Debug)

///|
struct CommandsVelocity {
  dx : Int
  dy : Int
} derive(Eq, Debug)

///|
struct CommandsMarker {} derive(Eq, Debug)

///|
struct CommandsTagA {} derive(Eq, Debug)

///|
struct CommandsTagB {} derive(Eq, Debug)

///|
struct CommandsTagC {} derive(Eq, Debug)

///|
struct CommandsTagD {} derive(Eq, Debug)

///|
struct CommandsTagE {} derive(Eq, Debug)

///|
struct CommandsHookComponent {
  value : Int
} derive(Eq, Debug)

///|
struct CommandsCounterResource {
  value : Int
} derive(Eq, Debug)

///|
let commands_position_key : @ecs.ComponentKey[CommandsPosition] = @ecs.register_component(
  debug_name="tests.app.commands_position",
)

///|
let commands_velocity_key : @ecs.ComponentKey[CommandsVelocity] = @ecs.register_component(
  debug_name="tests.app.commands_velocity",
)

///|
let commands_marker_key : @ecs.ComponentKey[CommandsMarker] = @ecs.register_component(
  debug_name="tests.app.commands_marker",
)

///|
let commands_tag_a_key : @ecs.ComponentKey[CommandsTagA] = @ecs.register_component(
  debug_name="tests.app.commands_tag_a",
)

///|
let commands_tag_b_key : @ecs.ComponentKey[CommandsTagB] = @ecs.register_component(
  debug_name="tests.app.commands_tag_b",
)

///|
let commands_tag_c_key : @ecs.ComponentKey[CommandsTagC] = @ecs.register_component(
  debug_name="tests.app.commands_tag_c",
)

///|
let commands_tag_d_key : @ecs.ComponentKey[CommandsTagD] = @ecs.register_component(
  debug_name="tests.app.commands_tag_d",
)

///|
let commands_tag_e_key : @ecs.ComponentKey[CommandsTagE] = @ecs.register_component(
  debug_name="tests.app.commands_tag_e",
)

///|
let commands_hook_component_key : @ecs.ComponentKey[CommandsHookComponent] = @ecs.register_component(
  debug_name="tests.app.commands_hook_component",
)

///|
let commands_counter_resource_key : @ecs.ResourceKey[CommandsCounterResource] = @ecs.register_resource(
  debug_name="tests.app.commands_counter_resource",
)

///|
pub impl @ecs.Component for CommandsPosition with fn component() {
  commands_position_key
}

///|
pub impl @ecs.Component for CommandsVelocity with fn component() {
  commands_velocity_key
}

///|
pub impl @ecs.Component for CommandsMarker with fn component() {
  commands_marker_key
}

///|
pub impl @ecs.Component for CommandsTagA with fn component() {
  commands_tag_a_key
}

///|
pub impl @ecs.Component for CommandsTagB with fn component() {
  commands_tag_b_key
}

///|
pub impl @ecs.Component for CommandsTagC with fn component() {
  commands_tag_c_key
}

///|
pub impl @ecs.Component for CommandsTagD with fn component() {
  commands_tag_d_key
}

///|
pub impl @ecs.Component for CommandsTagE with fn component() {
  commands_tag_e_key
}

///|
pub impl @ecs.Component for CommandsHookComponent with fn component() {
  commands_hook_component_key
}

///|
pub impl Resource for CommandsCounterResource with fn resource() {
  commands_counter_resource_key
}

///|
suberror CommandsTestError {
  HandledCommandFailure
}

///|
let commands_hook_callers : Array[String] = []

///|
fn commands_hook_test_reset() -> Unit {
  commands_hook_callers.clear()
}

///|
fn commands_install_hook_test_hooks(world : @ecs.World) -> Unit {
  let hooks = world.register_component_hooks_for_key(
    commands_hook_component_key,
  )
  ignore(
    try! hooks
    .on_add(fn(_world, context) {
      if context.caller() is Some(caller) {
        commands_hook_callers.push("add:\{caller}")
      } else {
        commands_hook_callers.push("add:none")
      }
    })
    .on_remove(fn(_world, context) {
      if context.caller() is Some(caller) {
        commands_hook_callers.push("remove:\{caller}")
      } else {
        commands_hook_callers.push("remove:none")
      }
    }),
  )
}

///|
test "app: Commands spawn defers component tuple insertion until after system" {
  let counts : Array[Int] = []
  let spawned : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_192_0 = @ecs.World::new()
  defer lifecycle_world_192_0.close()
  let mut app = App::new(lifecycle_world_192_0).add_system_param2(fn(
    commands : Commands,
    query : @ecs.Query[@ecs.Read[CommandsPosition], @ecs.All],
  ) {
    counts.push(query.count())
    spawned.val = Some(
      commands.spawn(
        (
          CommandsPosition::{ x: 3, y: 4, },
          CommandsVelocity::{ dx: 5, dy: 6, },
          CommandsMarker::{ },
        ),
      ),
    )
    counts.push(query.count())
  })

  app = app.run_once()

  debug_inspect(counts, content="[0, 0]")
  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn to return an entity")
  }
  debug_inspect(
    try! app.world().get_by_key(entity, commands_position_key),
    content="Some({ x: 3, y: 4 })",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_velocity_key),
    content="Some({ dx: 5, dy: 6 })",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_marker_key),
    content="Some({})",
  )
}

///|
test "app: Commands spawn_empty reserves an entity without queued components" {
  let spawned : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_233_0 = @ecs.World::new()
  defer lifecycle_world_233_0.close()
  let mut app = App::new(lifecycle_world_233_0).add_system_param(fn(
    commands : Commands,
  ) {
    spawned.val = Some(commands.spawn_empty())
  })

  app = app.run_once()

  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn_empty to return an entity")
  }
  debug_inspect(app.world().is_alive(entity), content="true")
  debug_inspect(
    try! app.world().get_by_key(entity, commands_position_key),
    content="None",
  )
}

///|
test "app: Commands spawn reserves an entity until deferred flush" {
  let spawned : Ref[@core.Entity?] = Ref(None)
  let counts : Array[Int] = []
  let alive : Array[Bool] = []
  let lifecycle_world_254_0 = @ecs.World::new()
  defer lifecycle_world_254_0.close()
  let mut app = App::new(lifecycle_world_254_0).add_system_param2(fn(
    commands : Commands,
    entities : @ecs.Query[@core.Entity, @ecs.All],
  ) {
    counts.push(entities.count())
    let entity = commands.spawn(
      (CommandsPosition::{ x: 3, y: 4, }, CommandsMarker::{ }),
    )
    spawned.val = Some(entity)
    counts.push(entities.count())
    let query_visible = try (entities.get(entity) is Some(_)) catch {
      EntityNotAlive(_) => false
      _ => abort("expected reserved entity lookup to report EntityNotAlive")
    }
    alive.push(query_visible)
  })

  app = app.run_once()

  debug_inspect(counts, content="[0, 0]")
  debug_inspect(alive, content="[false]")
  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn to return an entity")
  }
  debug_inspect(app.world().entity_count(), content="1")
  debug_inspect(app.world().is_alive(entity), content="true")
  debug_inspect(
    try! app.world().get_by_key(entity, commands_position_key),
    content="Some({ x: 3, y: 4 })",
  )
}

///|
test "app: Commands insert_resource defers resource writes until after the system" {
  let lifecycle_world_287_0 = @ecs.World::new()
  defer lifecycle_world_287_0.close()
  let mut app = App::new(lifecycle_world_287_0).add_system_param(fn(
    commands : Commands,
  ) {
    commands.insert_resource(CommandsCounterResource::{ value: 7, })
  })

  app = app.run_once()

  debug_inspect(
    app.world().get_resource(commands_counter_resource_key),
    content="Some({ value: 7 })",
  )
}

///|
test "app: Commands spawn_component defers single component insertion until after system" {
  let counts : Array[Int] = []
  let spawned : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_303_0 = @ecs.World::new()
  defer lifecycle_world_303_0.close()
  let mut app = App::new(lifecycle_world_303_0).add_system_param2(fn(
    commands : Commands,
    query : @ecs.Query[@ecs.Read[CommandsPosition], @ecs.All],
  ) {
    counts.push(query.count())
    spawned.val = Some(
      commands.spawn_component(CommandsPosition::{ x: 8, y: 13, }),
    )
    counts.push(query.count())
  })

  app = app.run_once()

  debug_inspect(counts, content="[0, 0]")
  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn_component to return an entity")
  }
  debug_inspect(
    try! app.world().get_by_key(entity, commands_position_key),
    content="Some({ x: 8, y: 13 })",
  )
}

///|
test "app: Commands spawn supports eight-component tuples" {
  let spawned : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_330_0 = @ecs.World::new()
  defer lifecycle_world_330_0.close()
  let mut app = App::new(lifecycle_world_330_0).add_system_param(fn(
    commands : Commands,
  ) {
    spawned.val = Some(
      commands.spawn(
        (
          CommandsPosition::{ x: 1, y: 2, },
          CommandsVelocity::{ dx: 3, dy: 4, },
          CommandsMarker::{ },
          CommandsTagA::{ },
          CommandsTagB::{ },
          CommandsTagC::{ },
          CommandsTagD::{ },
          CommandsTagE::{ },
        ),
      ),
    )
  })

  app = app.run_once()

  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn to return an entity")
  }
  debug_inspect(
    try! app.world().get_by_key(entity, commands_position_key),
    content="Some({ x: 1, y: 2 })",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_velocity_key),
    content="Some({ dx: 3, dy: 4 })",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_marker_key),
    content="Some({})",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_tag_a_key),
    content="Some({})",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_tag_b_key),
    content="Some({})",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_tag_c_key),
    content="Some({})",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_tag_d_key),
    content="Some({})",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_tag_e_key),
    content="Some({})",
  )
}

///|
test "app: Commands spawn accepts ecs bundle tuples and unit bundles" {
  let nested_spawned : Ref[@core.Entity?] = Ref(None)
  let empty_spawned : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_391_0 = @ecs.World::new()
  defer lifecycle_world_391_0.close()
  let mut app = App::new(lifecycle_world_391_0).add_system_param(fn(
    commands : Commands,
  ) {
    nested_spawned.val = Some(
      commands.spawn(
        (
          CommandsPosition::{ x: 5, y: 6, },
          CommandsVelocity::{ dx: 7, dy: 8, },
          CommandsMarker::{ },
        ),
      ),
    )
    empty_spawned.val = Some(commands.spawn(()))
  })

  app = app.run_once()

  guard nested_spawned.val is Some(nested_entity) else {
    abort("expected nested Commands::spawn to return an entity")
  }
  guard empty_spawned.val is Some(empty_entity) else {
    abort("expected empty Commands::spawn to return an entity")
  }
  debug_inspect(
    try! app.world().get_by_key(nested_entity, commands_position_key),
    content="Some({ x: 5, y: 6 })",
  )
  debug_inspect(
    try! app.world().get_by_key(nested_entity, commands_velocity_key),
    content="Some({ dx: 7, dy: 8 })",
  )
  debug_inspect(
    try! app.world().get_by_key(nested_entity, commands_marker_key),
    content="Some({})",
  )
  debug_inspect(app.world().is_alive(empty_entity), content="true")
  debug_inspect(
    try! app.world().get_by_key(empty_entity, commands_position_key),
    content="None",
  )
}

///|
#warnings("-unnecessary_annotation")
test "app: Commands spawn_batch defers all batch insertions until flush" {
  let counts : Array[Int] = []
  let spawned : Ref[Array[@core.Entity]] = Ref([])
  let lifecycle_world_437_0 = @ecs.World::new()
  defer lifecycle_world_437_0.close()
  let mut app = App::new(lifecycle_world_437_0).add_system_param2(fn(
    commands : Commands,
    query : @ecs.Query[@ecs.Read[CommandsPosition], @ecs.All],
  ) {
    counts.push(query.count())
    spawned.val = commands.spawn_batch([
      (
        CommandsPosition::{ x: 21, y: 22, },
        CommandsVelocity::{ dx: 23, dy: 24, },
        CommandsMarker::{ },
      ),
      ({ x: 31, y: 32, }, { dx: 33, dy: 34, }, CommandsMarker::{ }),
      ({ x: 41, y: 42, }, { dx: 43, dy: 44, }, CommandsMarker::{ }),
    ])
    counts.push(query.count())
  })

  app = app.run_once()

  debug_inspect(counts, content="[0, 0]")
  debug_inspect(spawned.val.length(), content="3")
  debug_inspect(
    try! app.world().get_by_key(spawned.val[0], commands_position_key),
    content="Some({ x: 21, y: 22 })",
  )
  debug_inspect(
    try! app.world().get_by_key(spawned.val[1], commands_position_key),
    content="Some({ x: 31, y: 32 })",
  )
  debug_inspect(
    try! app.world().get_by_key(spawned.val[2], commands_position_key),
    content="Some({ x: 41, y: 42 })",
  )
}

///|
test "app: Commands entity insert defers component insertion until flush" {
  let spawned : Ref[@core.Entity?] = Ref(None)
  let counts : Array[Int] = []
  let lifecycle_world_484_0 = @ecs.World::new()
  defer lifecycle_world_484_0.close()
  let mut app = App::new(lifecycle_world_484_0).add_system_param2(fn(
    commands : Commands,
    query : @ecs.Query[@ecs.Read[CommandsVelocity], @ecs.All],
  ) {
    let entity = commands.spawn(
      (CommandsPosition::{ x: 7, y: 8, }, CommandsMarker::{ }),
    )
    spawned.val = Some(entity)
    counts.push(query.count())
    commands
    .entity(entity)
    .insert((CommandsVelocity::{ dx: 9, dy: 10, }, CommandsTagA::{ }))
    counts.push(query.count())
  })

  app = app.run_once()

  debug_inspect(counts, content="[0, 0]")
  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn to return an entity")
  }
  debug_inspect(
    try! app.world().get_by_key(entity, commands_velocity_key),
    content="Some({ dx: 9, dy: 10 })",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_tag_a_key),
    content="Some({})",
  )
}

///|
test "app: Commands entity insert_component queues a single component" {
  let spawned : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_519_0 = @ecs.World::new()
  defer lifecycle_world_519_0.close()
  let mut app = App::new(lifecycle_world_519_0).add_system_param(fn(
    commands : Commands,
  ) {
    let entity = commands.spawn(
      (CommandsPosition::{ x: 13, y: 14, }, CommandsMarker::{ }),
    )
    spawned.val = Some(entity)
    commands
    .entity(entity)
    .insert_component(CommandsVelocity::{ dx: 15, dy: 16, })
  })

  app = app.run_once()

  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn to return an entity")
  }
  debug_inspect(
    try! app.world().get_by_key(entity, commands_velocity_key),
    content="Some({ dx: 15, dy: 16 })",
  )
}

///|
test "app: Commands entity despawn defers entity removal until flush" {
  let spawned : Ref[@core.Entity?] = Ref(None)
  let alive_counts : Array[Int] = []
  let lifecycle_world_545_0 = @ecs.World::new()
  defer lifecycle_world_545_0.close()
  let mut app = App::new(lifecycle_world_545_0)
    .add_system_param2(fn(
      commands : Commands,
      entities : @ecs.Query[@core.Entity, @ecs.All],
    ) {
      let entity = commands.spawn(
        (CommandsPosition::{ x: 11, y: 12, }, CommandsMarker::{ }),
      )
      spawned.val = Some(entity)
      let visible_before_despawn = try (entities.get(entity) is Some(_)) catch {
        EntityNotAlive(_) => false
        _ => abort("expected reserved entity lookup to report EntityNotAlive")
      }
      alive_counts.push(if visible_before_despawn { 1 } else { 0 })
      commands.entity(entity).despawn()
      let visible_after_despawn = try (entities.get(entity) is Some(_)) catch {
        EntityNotAlive(_) => false
        _ => abort("expected reserved entity lookup to report EntityNotAlive")
      }
      alive_counts.push(if visible_after_despawn { 1 } else { 0 })
    })
    .add_system(fn(world : @ecs.World) {
      guard spawned.val is Some(entity) else {
        alive_counts.push(-1)
        return
      }
      alive_counts.push(if world.is_alive(entity) { 1 } else { 0 })
    })

  app = app.run_once()

  debug_inspect(alive_counts, content="[0, 0, 0]")
  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn to return an entity")
  }
  debug_inspect(app.world().is_alive(entity), content="false")
}

///|
test "app: Commands entity remove and remove_component defer component removal until flush" {
  let spawned : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_591_0 = @ecs.World::new()
  defer lifecycle_world_591_0.close()
  let mut app = App::new(lifecycle_world_591_0).add_system_param(fn(
    commands : Commands,
  ) {
    let entity = commands.spawn(
      (
        CommandsPosition::{ x: 21, y: 22, },
        CommandsVelocity::{ dx: 23, dy: 24, },
        CommandsMarker::{ },
      ),
    )
    spawned.val = Some(entity)
    commands.entity(entity).remove_component(commands_velocity_key)
    commands.entity(entity).remove(commands_marker_key)
  })

  app = app.run_once()

  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn to return an entity")
  }
  debug_inspect(
    try! app.world().get_by_key(entity, commands_position_key),
    content="Some({ x: 21, y: 22 })",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_velocity_key),
    content="None",
  )
  debug_inspect(
    try! app.world().get_by_key(entity, commands_marker_key),
    content="None",
  )
}

///|
test "app: Commands preserve hook caller provenance across deferred spawn and remove" {
  commands_hook_test_reset()
  let spawned : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_628_0 = @ecs.World::new(track_change_locations=true)
  defer lifecycle_world_628_0.close()
  let mut app = App::new(lifecycle_world_628_0)
  commands_install_hook_test_hooks(app.world())
  app = app.add_system_param(fn(commands : Commands) {
    let entity = commands.spawn(
      (CommandsHookComponent::{ value: 1, }, CommandsMarker::{ }),
    )
    spawned.val = Some(entity)
    commands.entity(entity).remove_component(commands_hook_component_key)
  })

  app = app.run_once()

  guard spawned.val is Some(entity) else {
    abort("expected Commands::spawn to return an entity")
  }
  debug_inspect(app.world().is_alive(entity), content="true")
  debug_inspect(
    try! app.world().get_by_key(entity, commands_hook_component_key),
    content="None",
  )
  debug_inspect(commands_hook_callers.length(), content="2")
  debug_inspect(
    commands_hook_callers[0].contains("commands_test.mbt"),
    content="true",
  )
  debug_inspect(
    commands_hook_callers[1].contains("commands_test.mbt"),
    content="true",
  )
}

///|
test "app: failing built-in queued commands route through the default error handler" {
  let kinds : Array[ErrorContextKind] = []
  let sources : Array[String] = []
  let lifecycle_world_663_0 = @ecs.World::new()
  defer lifecycle_world_663_0.close()
  let mut app = App::new(lifecycle_world_663_0)
    .set_error_handler(fn(_error, context) {
      kinds.push(context.kind())
      sources.push(context.source())
    })
    .add_system_param(fn(commands : Commands) {
      commands
      .entity(@core.Entity::new(9999, 1))
      .insert_component(CommandsPosition::{ x: 1, y: 2, })
    })

  app = app.run_once()

  debug_inspect(kinds.length(), content="1")
  debug_inspect(kinds[0] == Command, content="true")
  debug_inspect(sources[0], content="\"EntityCommands::insert_component\"")
}

///|
test "app: Commands::queue_handled uses the command-local handler" {
  let default_count = Ref(0)
  let local_count = Ref(0)
  let local_sources : Array[String] = []
  let lifecycle_world_685_0 = @ecs.World::new()
  defer lifecycle_world_685_0.close()
  let mut app = App::new(lifecycle_world_685_0)
    .set_error_handler(fn(_error, _context) {
      default_count.val = default_count.val + 1
    })
    .add_system_param(fn(commands : Commands) {
      commands.queue_handled(
        fn(_world : @ecs.World) raise { raise HandledCommandFailure },
        fn(_error, context) {
          local_count.val = local_count.val + 1
          local_sources.push(context.source())
        },
      )
    })

  app = app.run_once()

  debug_inspect(default_count.val, content="0")
  debug_inspect(local_count.val, content="1")
  debug_inspect(local_sources, content="[\"Commands::queue_handled\"]")
}

///|
test "app: EntityCommands::observe_pointer scopes pointer observers to the target entity and supports chaining" {
  let hits : Array[String] = []
  let target_ref : Ref[@core.Entity?] = Ref(None)
  let other_ref : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_711_0 = @ecs.World::new()
  defer lifecycle_world_711_0.close()
  let mut app = App::new(lifecycle_world_711_0).add_system_param(fn(
    commands : Commands,
  ) {
    let target = commands.spawn(
      (CommandsPosition::{ x: 7, y: 8, }, CommandsMarker::{ }),
    )
    let other = commands.spawn(
      (CommandsPosition::{ x: 17, y: 18, }, CommandsTagA::{ }),
    )
    target_ref.val = Some(target)
    other_ref.val = Some(other)
    ignore(
      commands
      .entity(target)
      .observe_pointer2(fn(
        pointer : OnPointer[PointerEnter],
        query : @ecs.Query[@ecs.Read[CommandsPosition], @ecs.All],
      ) {
        guard pointer.target() is Some(entity) else { return }
        if (try! query.get(entity)) is Some(position) {
          hits.push("enter:\{position.value().x.to_string()}")
        }
      })
      .observe_pointer(fn(_pointer : OnPointer[PointerEnter]) {
        hits.push("chained")
      }),
    )
  })

  app = app.run_once()

  guard target_ref.val is Some(target) else { abort("expected target entity") }
  guard other_ref.val is Some(other) else { abort("expected other entity") }

  let first_events = @app.PickingEvents::PickingEvents()
  PickingEvents::push(
    first_events,
    @pointer_events.PointerEvent::new(
      1,
      Enter,
      @math.Vec2::new(8.0F, 13.0F),
      target=Some(target),
    ),
  )
  get_picking_events_resource(app.world()).insert(first_events)
  dispatch_pointer_observers_system(app.world())

  let second_events = @app.PickingEvents::PickingEvents()
  PickingEvents::push(
    second_events,
    @pointer_events.PointerEvent::new(
      1,
      Enter,
      @math.Vec2::new(8.0F, 13.0F),
      target=Some(other),
    ),
  )
  get_picking_events_resource(app.world()).insert(second_events)
  dispatch_pointer_observers_system(app.world())

  debug_inspect(hits, content="[\"enter:7\", \"chained\"]")
}

///|
test "app: EntityCommands::observe_pointer4 accepts normal system params" {
  let hits : Array[String] = []
  let target_ref : Ref[@core.Entity?] = Ref(None)
  let lifecycle_world_779_0 = @ecs.World::new()
  defer lifecycle_world_779_0.close()
  let mut app = App::new(lifecycle_world_779_0).add_system_param(fn(
    commands : Commands,
  ) {
    commands.insert_resource(CommandsCounterResource::{ value: 42, })
    let target = commands.spawn(
      (CommandsPosition::{ x: 5, y: 6, }, CommandsMarker::{ }),
    )
    target_ref.val = Some(target)
    ignore(
      commands
      .entity(target)
      .observe_pointer4(fn(
        _pointer : OnPointer[PointerClick],
        resource : Res[CommandsCounterResource],
        positions : @ecs.Query[@ecs.Read[CommandsPosition], @ecs.All],
        markers : @ecs.Query[@ecs.Read[CommandsMarker], @ecs.All],
      ) {
        if (try! positions.get(target)) is Some(position) {
          hits.push(
            "\{resource.get().value.to_string()}:\{position.value().x.to_string()}:\{markers.count().to_string()}",
          )
        }
      }),
    )
  })

  app = app.run_once()

  guard target_ref.val is Some(target) else { abort("expected target entity") }
  let click_events = @app.PickingEvents::PickingEvents()
  PickingEvents::push(
    click_events,
    @pointer_events.PointerEvent::new(
      2,
      Click,
      @math.Vec2::new(21.0F, 34.0F),
      target=Some(target),
    ),
  )
  get_picking_events_resource(app.world()).insert(click_events)

  dispatch_pointer_observers_system(app.world())

  debug_inspect(hits, content="[\"42:5:1\"]")
}
