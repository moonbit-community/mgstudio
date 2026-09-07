name = "Milky2018/mgstudio"

version = "0.2.1"

import {
  "Milky2018/moon_cosmic@0.3.4",
  "Milky2018/moon_rapier@0.5.1",
  "Milky2018/moon_swash@0.1.11",
  "Milky2018/moon_zeno@0.1.4",
  "Milky2018/moon_accesskit@0.4.1",
  "Milky2018/moon_skrifa@0.1.9",
  "Milky2018/gamepad@0.4.7",
  "Milky2018/moon_cpal@0.11.8",
  "Milky2018/moon_rodio@0.3.5",
  "Milky2018/moon_wesl@0.17.1",
  "Milky2018/moon_wgsl@0.17.1",
  "Milky2018/wgpu_mbt@0.16.2",
  "moonbitlang/x@0.5.1",
  "Milky2018/window@0.6.1",
  "gmlewis/image@0.17.14",
  "gmlewis/io@0.23.16",
  "Milky2018/sysinfo@0.1.3",
  "Milky2018/zstd@0.1.2",
  "gmlewis/gzip@0.34.13",
  "gmlewis/flate@0.36.13",
  "Milky2018/metis@0.1.2",
  "Milky2018/meshopt_mbt@0.1.2",
  "Milky2018/wgsl@0.17.1",
  "Milky2018/moon_wgsl_naga@0.17.1",
  "Milky2018/moon_wgsl_naga_oil@0.17.1",
  "Milky2018/windowing@0.1.1",
  "Milky2018/chicle@0.6.1",
}

readme = "README.mbt.md"

repository = "https://github.com/moonbit-community/mgstudio"

license = "Apache-2.0"

keywords = [ ]

description = ""

preferred_target = "native"

options(
  "--moonbit-unstable-prebuild": "build.js",
)
