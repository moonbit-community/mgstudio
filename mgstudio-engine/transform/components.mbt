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
/// Bevy-like transform propagation.
///
/// This package provides:
/// - `GlobalTransform` component (computed world-space transform)
/// - systems to maintain `Children` from `Parent` and propagate transforms

///|
pub struct Affine2 {
  a : Float
  b : Float
  c : Float
  d : Float
  tx : Float
  ty : Float
}

///|
pub fn Affine2::identity() -> Affine2 {
  { a: 1.0F, b: 0.0F, c: 0.0F, d: 1.0F, tx: 0.0F, ty: 0.0F, }
}

///|
pub fn Affine2::from_scale(scale : @math.Vec2) -> Affine2 {
  { a: scale.x, b: 0.0F, c: 0.0F, d: scale.y, tx: 0.0F, ty: 0.0F, }
}

///|
pub fn Affine2::from_translation(translation : @math.Vec2) -> Affine2 {
  { a: 1.0F, b: 0.0F, c: 0.0F, d: 1.0F, tx: translation.x, ty: translation.y, }
}

///|
pub fn Affine2::from_cols(
  x_axis : @math.Vec2,
  y_axis : @math.Vec2,
  translation : @math.Vec2,
) -> Affine2 {
  {
    a: x_axis.x,
    b: x_axis.y,
    c: y_axis.x,
    d: y_axis.y,
    tx: translation.x,
    ty: translation.y,
  }
}

///|
pub fn Affine2::from_scale_translation(
  scale : @math.Vec2,
  translation : @math.Vec2,
) -> Affine2 {
  {
    a: scale.x,
    b: 0.0F,
    c: 0.0F,
    d: scale.y,
    tx: translation.x,
    ty: translation.y,
  }
}

///|
pub fn Affine2::mul(self : Affine2, other : Affine2) -> Affine2 {
  // (A, t) * (B, u) = (A*B, A*u + t)
  let a = self.a * other.a + self.c * other.b
  let b = self.b * other.a + self.d * other.b
  let c = self.a * other.c + self.c * other.d
  let d = self.b * other.c + self.d * other.d
  let tx = self.a * other.tx + self.c * other.ty + self.tx
  let ty = self.b * other.tx + self.d * other.ty + self.ty
  { a, b, c, d, tx, ty, }
}

///|
pub fn Affine2::transform_point2(
  self : Affine2,
  point : @math.Vec2,
) -> @math.Vec2 {
  @math.Vec2::new(
    self.a * point.x + self.c * point.y + self.tx,
    self.b * point.x + self.d * point.y + self.ty,
  )
}

///|
pub struct GlobalTransform {
  mut affine : @math.Affine3
}

///|
pub fn GlobalTransform::identity() -> GlobalTransform {
  { affine: @math.Affine3::identity(), }
}

///|
pub fn GlobalTransform::is_identity(self : GlobalTransform) -> Bool {
  let affine = self.affine
  affine.matrix3.x_axis.x == 1.0F &&
  affine.matrix3.x_axis.y == 0.0F &&
  affine.matrix3.x_axis.z == 0.0F &&
  affine.matrix3.y_axis.x == 0.0F &&
  affine.matrix3.y_axis.y == 1.0F &&
  affine.matrix3.y_axis.z == 0.0F &&
  affine.matrix3.z_axis.x == 0.0F &&
  affine.matrix3.z_axis.y == 0.0F &&
  affine.matrix3.z_axis.z == 1.0F &&
  affine.translation.x == 0.0F &&
  affine.translation.y == 0.0F &&
  affine.translation.z == 0.0F
}

///|
pub fn GlobalTransform::GlobalTransform() -> GlobalTransform {
  GlobalTransform::identity()
}

///|
pub impl Default for GlobalTransform with fn default() {
  GlobalTransform()
}

///|
pub impl ToJson for GlobalTransform with fn to_json(self) {
  (
    self.affine.matrix3.x_axis.x,
    self.affine.matrix3.x_axis.y,
    self.affine.matrix3.x_axis.z,
    self.affine.matrix3.y_axis.x,
    self.affine.matrix3.y_axis.y,
    self.affine.matrix3.y_axis.z,
    self.affine.matrix3.z_axis.x,
    self.affine.matrix3.z_axis.y,
    self.affine.matrix3.z_axis.z,
    self.affine.translation.x,
    self.affine.translation.y,
    self.affine.translation.z,
  )
  |> ToJson::to_json
}

///|
pub impl @json.FromJson for GlobalTransform with fn from_json(json, path) {
  let (
    x_axis_x,
    x_axis_y,
    x_axis_z,
    y_axis_x,
    y_axis_y,
    y_axis_z,
    z_axis_x,
    z_axis_y,
    z_axis_z,
    tx,
    ty,
    tz,
  ) : (
    Float,
    Float,
    Float,
    Float,
    Float,
    Float,
    Float,
    Float,
    Float,
    Float,
    Float,
    Float,
  ) = @json.from_json(json, path~)
  {
    affine: @math.Affine3::from_mat3_translation(
      @math.Mat3::from_cols(
        @math.Vec3::new(x_axis_x, x_axis_y, x_axis_z),
        @math.Vec3::new(y_axis_x, y_axis_y, y_axis_z),
        @math.Vec3::new(z_axis_x, z_axis_y, z_axis_z),
      ),
      @math.Vec3::new(tx, ty, tz),
    ),
  }
}

///|
pub fn GlobalTransform::from_transform(
  transform : Transform,
) -> GlobalTransform {
  if transform.scale.x == 1.0F &&
    transform.scale.y == 1.0F &&
    transform.scale.z == 1.0F {
    if transform.rotation.x == 0.0F &&
      transform.rotation.y == 0.0F &&
      transform.rotation.z == 0.0F &&
      transform.rotation.w == 1.0F {
      return { affine: @math.Affine3::from_translation(transform.translation), }
    }
    return {
      affine: @math.Affine3::from_rotation_translation(
        transform.rotation,
        transform.translation,
      ),
    }
  }
  {
    affine: @math.Affine3::from_scale_rotation_translation(
      transform.scale,
      transform.rotation,
      transform.translation,
    ),
  }
}

///|
pub fn GlobalTransform::mul(
  self : GlobalTransform,
  other : GlobalTransform,
) -> GlobalTransform {
  { affine: self.affine.mul(other.affine), }
}

///|
pub fn GlobalTransform::mul_transform(
  self : GlobalTransform,
  transform : Transform,
) -> GlobalTransform {
  if transform.scale.x == 1.0F &&
    transform.scale.y == 1.0F &&
    transform.scale.z == 1.0F {
    if transform.rotation.x == 0.0F &&
      transform.rotation.y == 0.0F &&
      transform.rotation.z == 0.0F &&
      transform.rotation.w == 1.0F {
      return { affine: self.affine.mul_translation(transform.translation), }
    }
    return {
      affine: self.affine.mul_rotation_translation(
        transform.rotation,
        transform.translation,
      ),
    }
  }
  {
    affine: self.affine.mul_transform(
      transform.scale,
      transform.rotation,
      transform.translation,
    ),
  }
}

///|
pub fn GlobalTransform::set_from(
  self : GlobalTransform,
  other : GlobalTransform,
) -> Unit {
  self.affine = other.affine
}

///|
pub fn GlobalTransform::set_from_if_neq(
  self : GlobalTransform,
  other : GlobalTransform,
) -> Bool {
  let old_xx = self.affine.matrix3.x_axis.x
  let old_xy = self.affine.matrix3.x_axis.y
  let old_xz = self.affine.matrix3.x_axis.z
  let old_yx = self.affine.matrix3.y_axis.x
  let old_yy = self.affine.matrix3.y_axis.y
  let old_yz = self.affine.matrix3.y_axis.z
  let old_zx = self.affine.matrix3.z_axis.x
  let old_zy = self.affine.matrix3.z_axis.y
  let old_zz = self.affine.matrix3.z_axis.z
  let old_tx = self.affine.translation.x
  let old_ty = self.affine.translation.y
  let old_tz = self.affine.translation.z
  self.set_from(other)
  old_xx != self.affine.matrix3.x_axis.x ||
  old_xy != self.affine.matrix3.x_axis.y ||
  old_xz != self.affine.matrix3.x_axis.z ||
  old_yx != self.affine.matrix3.y_axis.x ||
  old_yy != self.affine.matrix3.y_axis.y ||
  old_yz != self.affine.matrix3.y_axis.z ||
  old_zx != self.affine.matrix3.z_axis.x ||
  old_zy != self.affine.matrix3.z_axis.y ||
  old_zz != self.affine.matrix3.z_axis.z ||
  old_tx != self.affine.translation.x ||
  old_ty != self.affine.translation.y ||
  old_tz != self.affine.translation.z
}

///|
fn GlobalTransform::set_affine_values(
  self : GlobalTransform,
  x_axis_x : Float,
  x_axis_y : Float,
  x_axis_z : Float,
  y_axis_x : Float,
  y_axis_y : Float,
  y_axis_z : Float,
  z_axis_x : Float,
  z_axis_y : Float,
  z_axis_z : Float,
  translation_x : Float,
  translation_y : Float,
  translation_z : Float,
) -> Unit {
  self.affine.matrix3.x_axis.x = x_axis_x
  self.affine.matrix3.x_axis.y = x_axis_y
  self.affine.matrix3.x_axis.z = x_axis_z
  self.affine.matrix3.y_axis.x = y_axis_x
  self.affine.matrix3.y_axis.y = y_axis_y
  self.affine.matrix3.y_axis.z = y_axis_z
  self.affine.matrix3.z_axis.x = z_axis_x
  self.affine.matrix3.z_axis.y = z_axis_y
  self.affine.matrix3.z_axis.z = z_axis_z
  self.affine.translation.x = translation_x
  self.affine.translation.y = translation_y
  self.affine.translation.z = translation_z
}

///|
pub fn GlobalTransform::set_mul_transform(
  self : GlobalTransform,
  parent : GlobalTransform,
  transform : Transform,
) -> Unit {
  let scale = transform.scale
  let rotation = transform.rotation
  let translation = transform.translation
  let sx = parent.affine.matrix3.x_axis
  let sy = parent.affine.matrix3.y_axis
  let sz = parent.affine.matrix3.z_axis
  let tx = sx.x * translation.x +
    sy.x * translation.y +
    sz.x * translation.z +
    parent.affine.translation.x
  let ty = sx.y * translation.x +
    sy.y * translation.y +
    sz.y * translation.z +
    parent.affine.translation.y
  let tz = sx.z * translation.x +
    sy.z * translation.y +
    sz.z * translation.z +
    parent.affine.translation.z
  if scale.x == 1.0F && scale.y == 1.0F && scale.z == 1.0F {
    if rotation.x == 0.0F &&
      rotation.y == 0.0F &&
      rotation.z == 0.0F &&
      rotation.w == 1.0F {
      self.set_affine_values(
        sx.x,
        sx.y,
        sx.z,
        sy.x,
        sy.y,
        sy.z,
        sz.x,
        sz.y,
        sz.z,
        tx,
        ty,
        tz,
      )
      return
    }
    let x2 = rotation.x + rotation.x
    let y2 = rotation.y + rotation.y
    let z2 = rotation.z + rotation.z
    let xx = rotation.x * x2
    let xy = rotation.x * y2
    let xz = rotation.x * z2
    let yy = rotation.y * y2
    let yz = rotation.y * z2
    let zz = rotation.z * z2
    let wx = rotation.w * x2
    let wy = rotation.w * y2
    let wz = rotation.w * z2
    let m00 = 1.0F - (yy + zz)
    let m01 = xy + wz
    let m02 = xz - wy
    let m10 = xy - wz
    let m11 = 1.0F - (xx + zz)
    let m12 = yz + wx
    let m20 = xz + wy
    let m21 = yz - wx
    let m22 = 1.0F - (xx + yy)
    self.set_affine_values(
      sx.x * m00 + sy.x * m01 + sz.x * m02,
      sx.y * m00 + sy.y * m01 + sz.y * m02,
      sx.z * m00 + sy.z * m01 + sz.z * m02,
      sx.x * m10 + sy.x * m11 + sz.x * m12,
      sx.y * m10 + sy.y * m11 + sz.y * m12,
      sx.z * m10 + sy.z * m11 + sz.z * m12,
      sx.x * m20 + sy.x * m21 + sz.x * m22,
      sx.y * m20 + sy.y * m21 + sz.y * m22,
      sx.z * m20 + sy.z * m21 + sz.z * m22,
      tx,
      ty,
      tz,
    )
    return
  }
  let x2 = rotation.x + rotation.x
  let y2 = rotation.y + rotation.y
  let z2 = rotation.z + rotation.z
  let xx = rotation.x * x2
  let xy = rotation.x * y2
  let xz = rotation.x * z2
  let yy = rotation.y * y2
  let yz = rotation.y * z2
  let zz = rotation.z * z2
  let wx = rotation.w * x2
  let wy = rotation.w * y2
  let wz = rotation.w * z2
  let m00 = (1.0F - (yy + zz)) * scale.x
  let m01 = (xy + wz) * scale.x
  let m02 = (xz - wy) * scale.x
  let m10 = (xy - wz) * scale.y
  let m11 = (1.0F - (xx + zz)) * scale.y
  let m12 = (yz + wx) * scale.y
  let m20 = (xz + wy) * scale.z
  let m21 = (yz - wx) * scale.z
  let m22 = (1.0F - (xx + yy)) * scale.z
  self.set_affine_values(
    sx.x * m00 + sy.x * m01 + sz.x * m02,
    sx.y * m00 + sy.y * m01 + sz.y * m02,
    sx.z * m00 + sy.z * m01 + sz.z * m02,
    sx.x * m10 + sy.x * m11 + sz.x * m12,
    sx.y * m10 + sy.y * m11 + sz.y * m12,
    sx.z * m10 + sy.z * m11 + sz.z * m12,
    sx.x * m20 + sy.x * m21 + sz.x * m22,
    sx.y * m20 + sy.y * m21 + sz.y * m22,
    sx.z * m20 + sy.z * m21 + sz.z * m22,
    tx,
    ty,
    tz,
  )
}

///|
fn GlobalTransform::set_mul_transform_if_neq(
  self : GlobalTransform,
  parent : GlobalTransform,
  transform : Transform,
) -> Bool {
  let old_xx = self.affine.matrix3.x_axis.x
  let old_xy = self.affine.matrix3.x_axis.y
  let old_xz = self.affine.matrix3.x_axis.z
  let old_yx = self.affine.matrix3.y_axis.x
  let old_yy = self.affine.matrix3.y_axis.y
  let old_yz = self.affine.matrix3.y_axis.z
  let old_zx = self.affine.matrix3.z_axis.x
  let old_zy = self.affine.matrix3.z_axis.y
  let old_zz = self.affine.matrix3.z_axis.z
  let old_tx = self.affine.translation.x
  let old_ty = self.affine.translation.y
  let old_tz = self.affine.translation.z
  self.set_mul_transform(parent, transform)
  old_xx != self.affine.matrix3.x_axis.x ||
  old_xy != self.affine.matrix3.x_axis.y ||
  old_xz != self.affine.matrix3.x_axis.z ||
  old_yx != self.affine.matrix3.y_axis.x ||
  old_yy != self.affine.matrix3.y_axis.y ||
  old_yz != self.affine.matrix3.y_axis.z ||
  old_zx != self.affine.matrix3.z_axis.x ||
  old_zy != self.affine.matrix3.z_axis.y ||
  old_zz != self.affine.matrix3.z_axis.z ||
  old_tx != self.affine.translation.x ||
  old_ty != self.affine.translation.y ||
  old_tz != self.affine.translation.z
}

///|
pub fn GlobalTransform::affine(self : GlobalTransform) -> @math.Affine3 {
  self.affine
}

///|
pub fn GlobalTransform::to_scale_rotation_translation(
  self : GlobalTransform,
) -> (@math.Vec3, @math.Quat, @math.Vec3) {
  self.affine.to_scale_rotation_translation()
}

///|
pub fn GlobalTransform::translation(self : GlobalTransform) -> @math.Vec3 {
  self.affine.translation
}

///|
pub fn GlobalTransform::to_transform_approx(
  self : GlobalTransform,
) -> Transform {
  let (scale, rotation, translation) = self.to_scale_rotation_translation()
  Transform::new(translation, rotation, scale)
}

///|
pub fn GlobalTransform::inverse(self : GlobalTransform) -> GlobalTransform {
  { affine: self.affine.inverse(), }
}

///|
pub fn GlobalTransform::reparented_to(
  self : GlobalTransform,
  parent : GlobalTransform,
) -> Transform {
  let (scale, rotation, translation) = parent
    .inverse()
    .mul(self)
    .to_scale_rotation_translation()
  Transform::new(translation, rotation, scale)
}

///|
pub fn GlobalTransform::compute_transform(self : GlobalTransform) -> Transform {
  self.to_transform_approx()
}

///|
pub struct TransformTreeChanged {} derive(Eq, Debug, ToJson, FromJson)

///|
#warnings("-unnecessary_annotation")
pub fn TransformTreeChanged::TransformTreeChanged() -> TransformTreeChanged {
  TransformTreeChanged::{ }
}

///|
pub impl Default for TransformTreeChanged with fn default() {
  TransformTreeChanged()
}

///|
pub enum StaticTransformOptimizations {
  Enabled
  Disabled
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn StaticTransformOptimizations::disabled() -> StaticTransformOptimizations {
  Disabled
}

///|
pub fn StaticTransformOptimizations::enabled() -> StaticTransformOptimizations {
  Enabled
}

///|
pub fn StaticTransformOptimizations::StaticTransformOptimizations() -> StaticTransformOptimizations {
  Enabled
}

///|
pub fn StaticTransformOptimizations::is_enabled(
  self : StaticTransformOptimizations,
) -> Bool {
  self == Enabled
}

///|
pub impl Default for StaticTransformOptimizations with fn default() {
  StaticTransformOptimizations()
}

///|
pub let static_transform_optimizations_resource_key : @ecs.ResourceKey[
  StaticTransformOptimizations,
] = @ecs.register_resource(
  debug_name="mgstudio_transform::StaticTransformOptimizations",
)

///|
pub impl @app.Resource for StaticTransformOptimizations with fn resource() {
  static_transform_optimizations_resource_key
}

///|
pub extend GlobalTransform with @json.FromJson::{from_json}

///|
pub extend GlobalTransform with Default::{default}

///|
pub extend GlobalTransform with ToJson::{to_json}

///|
pub extend StaticTransformOptimizations with @Milky2018/mgstudio/app.Resource::{
  resource,
}

///|
pub extend StaticTransformOptimizations with @json.FromJson::{from_json}

///|
pub extend StaticTransformOptimizations with Debug::{to_repr}

///|
pub extend StaticTransformOptimizations with Default::{default}

///|
pub extend StaticTransformOptimizations with Eq::{not_equal, equal}

///|
pub extend StaticTransformOptimizations with ToJson::{to_json}

///|
pub extend TransformTreeChanged with @json.FromJson::{from_json}

///|
pub extend TransformTreeChanged with Debug::{to_repr}

///|
pub extend TransformTreeChanged with Default::{default}

///|
pub extend TransformTreeChanged with Eq::{not_equal, equal}

///|
pub extend TransformTreeChanged with ToJson::{to_json}
