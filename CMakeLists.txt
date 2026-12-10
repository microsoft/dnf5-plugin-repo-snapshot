# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

cmake_minimum_required(VERSION 3.18)
set(SNAPSHOT_VERSION_FILE "${CMAKE_CURRENT_SOURCE_DIR}/VERSION")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
             "${SNAPSHOT_VERSION_FILE}")
file(READ "${SNAPSHOT_VERSION_FILE}" SNAPSHOT_VERSION)
string(STRIP "${SNAPSHOT_VERSION}" SNAPSHOT_VERSION)
project(dnf5_plugin_repo_snapshot VERSION "${SNAPSHOT_VERSION}" LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
include(CTest)
include(GNUInstallDirs)
find_package(PkgConfig REQUIRED)
pkg_check_modules(LIBDNF5 REQUIRED IMPORTED_TARGET libdnf5)
add_library(snapshot_core STATIC src/snapshot.cpp src/config.cpp)
target_link_libraries(snapshot_core PUBLIC PkgConfig::LIBDNF5)
target_include_directories(snapshot_core PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/src")
target_compile_definitions(snapshot_core PUBLIC
    SNAPSHOT_VERSION_MAJOR=${PROJECT_VERSION_MAJOR}
    SNAPSHOT_VERSION_MINOR=${PROJECT_VERSION_MINOR}
    SNAPSHOT_VERSION_PATCH=${PROJECT_VERSION_PATCH})
set_target_properties(snapshot_core PROPERTIES POSITION_INDEPENDENT_CODE ON)
add_library(repo_snapshot_plugin MODULE src/hook.cpp)
target_link_libraries(repo_snapshot_plugin PRIVATE snapshot_core)
set_target_properties(repo_snapshot_plugin PROPERTIES PREFIX "" OUTPUT_NAME "repo_snapshot")
install(TARGETS repo_snapshot_plugin LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}/libdnf5/plugins")
install(FILES repo_snapshot.conf DESTINATION "${CMAKE_INSTALL_SYSCONFDIR}/dnf/libdnf5-plugins")
if(BUILD_TESTING)
    add_executable(snapshot_tests tests/snapshot_tests.cpp)
    target_link_libraries(snapshot_tests PRIVATE snapshot_core)
    add_test(NAME snapshot_tests COMMAND snapshot_tests)
    set_tests_properties(snapshot_tests PROPERTIES LABELS core)
    add_executable(snapshot_config_tests tests/config_tests.cpp)
    target_link_libraries(snapshot_config_tests PRIVATE snapshot_core)
    add_test(NAME snapshot_config_tests COMMAND snapshot_config_tests)
    set_tests_properties(snapshot_config_tests PROPERTIES LABELS sdk)
endif()
