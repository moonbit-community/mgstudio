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
fn image_asset_usage_bits(image : Image) -> Int {
  image.texture_usage_bits()
}

///|
fn image_asset_is_srgb(image : Image) -> Bool {
  match image.view_format {
    Some(Rgba8UnormSrgb) => true
    Some(Bgra8UnormSrgb) => true
    _ => image.format == Rgba8UnormSrgb || image.format == Bgra8UnormSrgb
  }
}

///|
fn image_asset_sync_metadata(handle : Handle[Image], image : Image) -> Unit {
  let asset_server = asset_server_or_abort()
  asset_server.set_image_usage_bits(handle, image_asset_usage_bits(image))
  asset_server.set_image_is_srgb(handle, image_asset_is_srgb(image))
}

///|
fn[T : Asset] image_asset_try_cast(value : T) -> Image? {
  value.asset_as_image()
}

///|
fn[T : Asset] image_asset_sync_on_set(
  handle : Handle[T],
  previous : T,
  value : T,
) -> Bool? {
  guard image_asset_try_cast(previous) is Some(_) else {
    return None
  }
  guard image_asset_try_cast(value) is Some(next_image) else {
    return Some(false)
  }
  let image_handle : Handle[Image] = Handle::new(handle.id())
  image_asset_sync_metadata(image_handle, next_image)
  Some(true)
}

///|
fn[T] assets_store_insert(
  assets : Assets[T],
  handle : Handle[T],
  value : T,
  existed : Bool,
) -> Bool {
  let id = handle.id()
  if id < 0 {
    return false
  }
  while assets.items.length() <= id {
    assets.items.push(None)
    assets.revisions.push(0)
  }
  assets.items[id] = Some(value)
  assets.revisions[id] = assets.revisions[id] + 1
  if existed {
    assets.events.push(Modified(handle))
  } else {
    assets.alive = assets.alive + 1
    assets.events.push(Added(handle))
  }
  true
}
