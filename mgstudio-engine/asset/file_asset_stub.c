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

#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#if defined(__APPLE__)
#include <mach-o/dyld.h>
#include <unistd.h>
#elif defined(__linux__)
#include <limits.h>
#include <unistd.h>
#elif defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#endif

static moonbit_bytes_t mgstudio_asset_path_bytes(const char *path) {
  if (path == NULL) {
    return moonbit_make_bytes(0, 0);
  }
  size_t len = strlen(path);
  moonbit_bytes_t output = moonbit_make_bytes((int32_t)len, 0);
  if (len > 0) {
    memcpy(output, path, len);
  }
  return output;
}

MOONBIT_FFI_EXPORT moonbit_bytes_t mgstudio_asset_executable_path(void) {
#if defined(__APPLE__)
  uint32_t size = 0;
  (void)_NSGetExecutablePath(NULL, &size);
  if (size == 0) {
    return moonbit_make_bytes(0, 0);
  }
  char *raw_path = (char *)malloc(size);
  if (raw_path == NULL || _NSGetExecutablePath(raw_path, &size) != 0) {
    free(raw_path);
    return moonbit_make_bytes(0, 0);
  }
  char *resolved_path = realpath(raw_path, NULL);
  moonbit_bytes_t output =
      mgstudio_asset_path_bytes(resolved_path == NULL ? raw_path : resolved_path);
  free(resolved_path);
  free(raw_path);
  return output;
#elif defined(__linux__)
  char path[PATH_MAX + 1];
  ssize_t len = readlink("/proc/self/exe", path, PATH_MAX);
  if (len <= 0) {
    return moonbit_make_bytes(0, 0);
  }
  path[len] = '\0';
  return mgstudio_asset_path_bytes(path);
#elif defined(_WIN32)
  wchar_t wide_path[32768];
  DWORD wide_len = GetModuleFileNameW(NULL, wide_path, 32768);
  if (wide_len == 0 || wide_len >= 32768) {
    return moonbit_make_bytes(0, 0);
  }
  int utf8_len = WideCharToMultiByte(CP_UTF8, 0, wide_path, (int)wide_len,
                                     NULL, 0, NULL, NULL);
  if (utf8_len <= 0) {
    return moonbit_make_bytes(0, 0);
  }
  moonbit_bytes_t output = moonbit_make_bytes(utf8_len, 0);
  if (WideCharToMultiByte(CP_UTF8, 0, wide_path, (int)wide_len,
                          (char *)output, utf8_len, NULL, NULL) != utf8_len) {
    return moonbit_make_bytes(0, 0);
  }
  return output;
#else
  return moonbit_make_bytes(0, 0);
#endif
}
