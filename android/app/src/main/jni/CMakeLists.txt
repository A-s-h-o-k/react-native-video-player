cmake_minimum_required(VERSION 3.13)
project(appmodules)

# Get the path to shared cpp directory
get_filename_component(PLAYER_CPP_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../../../../cpp" ABSOLUTE)

# Include React Native application setup
include(${REACT_ANDROID_DIR}/cmake-utils/ReactNative-application.cmake)

# Add shared PlayerStateCoordinator C++ sources to appmodules target
target_sources(${CMAKE_PROJECT_NAME} PRIVATE
    ${PLAYER_CPP_DIR}/PlayerStateCoordinator.cpp
)

set_source_files_properties(
    ${PLAYER_CPP_DIR}/PlayerStateCoordinator.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/PlayerStateCoordinatorJni.cpp
    PROPERTIES COMPILE_OPTIONS "-fvisibility=hidden;$<$<NOT:$<CONFIG:Debug>>:-Os>"
)

target_compile_options(${CMAKE_PROJECT_NAME} PRIVATE
    -Wall
    -Wextra
    -Wno-unused-parameter
    -Wunused-variable
    -Wunused-function
    -ffunction-sections
    -fdata-sections
)

target_include_directories(${CMAKE_PROJECT_NAME} PRIVATE
    ${PLAYER_CPP_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}
)

target_link_libraries(${CMAKE_PROJECT_NAME}
    log
)
