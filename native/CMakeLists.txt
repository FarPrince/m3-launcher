cmake_minimum_required(VERSION 3.21)
project(m3blur LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml Quick)
qt_standard_project_setup(REQUIRES 6.8)

# QML module "M3Blur": keeps the launcher running, and blurs behind parts of a
# window. Loaded only by the launcher process, never by plasmashell.
qt_add_qml_module(m3blur
    URI M3Blur
    VERSION 1.0
    PLUGIN_TARGET m3blur
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/M3Blur
    SOURCES blurbehind.cpp blurbehind.h keeprunning.h
)

# Use KWindowSystem's headers when the -devel package is installed; otherwise
# link the runtime library directly and declare the one function we call.
find_package(KF6WindowSystem QUIET)
if(KF6WindowSystem_FOUND)
    target_link_libraries(m3blur PRIVATE KF6::WindowSystem)
    target_compile_definitions(m3blur PRIVATE M3BLUR_HAVE_KWINDOWSYSTEM_HEADERS)
else()
    find_library(KWINDOWSYSTEM_RUNTIME NAMES libKF6WindowSystem.so.6 KF6WindowSystem REQUIRED)
    target_link_libraries(m3blur PRIVATE ${KWINDOWSYSTEM_RUNTIME})
endif()

target_link_libraries(m3blur PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick)
