cmake_minimum_required(VERSION 3.22.1)
project(sylphy_mpv LANGUAGES CXX)
add_library(sylphy_mpv SHARED mpv_bridge.cpp)
target_compile_features(sylphy_mpv PRIVATE cxx_std_17)
target_link_libraries(sylphy_mpv PRIVATE dl)

# Build and package the runtime for the same ABIs as the application.
add_subdirectory("${CMAKE_CURRENT_SOURCE_DIR}/../../../../../native/plugin_runtime"
  "${CMAKE_CURRENT_BINARY_DIR}/plugin_runtime")
