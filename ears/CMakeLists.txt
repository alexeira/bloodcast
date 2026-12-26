cmake_minimum_required(VERSION 3.21)
project(bloodcast-ears LANGUAGES C CXX ASM)

set(CMAKE_CXX_STANDARD 17)
# whisper.cpp asks for an older CMake, under which its option() would overwrite these.
set(CMAKE_POLICY_DEFAULT_CMP0077 NEW)
set(CMAKE_POLICY_DEFAULT_CMP0091 NEW)
set(CMAKE_MSVC_RUNTIME_LIBRARY MultiThreaded)
set(BUILD_SHARED_LIBS OFF)
set(WHISPER_BUILD_EXAMPLES OFF)
set(WHISPER_BUILD_TESTS OFF)
set(WHISPER_BUILD_SERVER OFF)
set(GGML_NATIVE OFF)
set(GGML_OPENMP OFF)
set(GGML_CCACHE OFF)

add_subdirectory("${WHISPER_SOURCE}" whisper EXCLUDE_FROM_ALL)

add_executable(bloodcast-ears ears.cpp)
target_link_libraries(bloodcast-ears PRIVATE whisper parakeet)
if(MSVC)
  # No console of its own: the app has none to lend and must not open one.
  target_link_options(bloodcast-ears PRIVATE /SUBSYSTEM:WINDOWS /ENTRY:wmainCRTStartup /Brepro)
endif()

file(READ "${SILERO}" silero HEX)
string(REGEX REPLACE "([0-9a-f][0-9a-f])" "0x\\1," silero ${silero})
file(CONFIGURE OUTPUT silero.h CONTENT "static const unsigned char SILERO[] = {@silero@};\n" @ONLY)
target_include_directories(bloodcast-ears PRIVATE ${CMAKE_CURRENT_BINARY_DIR})
