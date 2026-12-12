cmake_minimum_required(VERSION 3.13)
project(sylphy_plugin_runtime LANGUAGES C)

include(FetchContent)
# Fixed upstream commit for QuickJS-NG v0.16.2; no std/os module exposure.
set(CMAKE_POLICY_DEFAULT_CMP0077 NEW)
set(BUILD_SHARED_LIBS OFF)
set(QJS_ENABLE_INSTALL OFF)
set(QJS_BUILD_LIBC OFF)
set(QJS_BUILD_EXAMPLES OFF)
set(QJS_BUILD_WERROR OFF)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
FetchContent_Declare(sylphy_quickjs
  GIT_REPOSITORY https://github.com/quickjs-ng/quickjs.git
  GIT_TAG 1ab8676f4b6d6d669baeb5f21790fb9734636a20
  GIT_PROGRESS TRUE
)
FetchContent_GetProperties(sylphy_quickjs)
if(NOT sylphy_quickjs_POPULATED)
  FetchContent_Populate(sylphy_quickjs)
endif()
add_subdirectory("${sylphy_quickjs_SOURCE_DIR}" "${sylphy_quickjs_BINARY_DIR}" EXCLUDE_FROM_ALL)
set_target_properties(qjs PROPERTIES POSITION_INDEPENDENT_CODE ON)
add_library(sylphy_qjs SHARED quickjs_bridge.c)
target_link_libraries(sylphy_qjs PRIVATE qjs)
set_target_properties(sylphy_qjs PROPERTIES
  C_STANDARD 11
  C_STANDARD_REQUIRED YES
  C_VISIBILITY_PRESET hidden
)
