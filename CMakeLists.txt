cmake_minimum_required(VERSION 3.20)
if(POLICY CMP0091)
    cmake_policy(SET CMP0091 NEW)
endif()
project(WorkplaceWellnessReminder VERSION 0.3.7 LANGUAGES CXX)

# Static MSVC runtime avoids a separately deployed VC++ redistributable for the pilot.
# Security fixes in that runtime require rebuilding and redistributing the executable.
if(MSVC)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

add_library(wellness_core STATIC src/ReminderScheduler.cpp src/ClockAlignedSchedule.cpp)
target_include_directories(wellness_core PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/src")
if(MSVC)
    target_compile_options(wellness_core PRIVATE /W4 /WX /guard:cf)
else()
    target_compile_options(wellness_core PRIVATE -Wall -Wextra -Wpedantic -Werror)
endif()

include(CTest)
if(BUILD_TESTING)
    add_executable(scheduler_tests tests/scheduler_tests.cpp)
    target_link_libraries(scheduler_tests PRIVATE wellness_core)
    add_test(NAME reminder_scheduler COMMAND scheduler_tests)
    add_executable(clock_schedule_tests tests/clock_schedule_tests.cpp)
    target_link_libraries(clock_schedule_tests PRIVATE wellness_core)
    add_test(NAME clock_aligned_reminders COMMAND clock_schedule_tests)
endif()

if(WIN32)
    # Only a build-time Python dependency; the executable stays fully native.
    find_package(Python3 REQUIRED COMPONENTS Interpreter)
    set(WELLNESS_ICON "${CMAKE_CURRENT_BINARY_DIR}/generated/wellness.ico")
    set(WELLNESS_WATER_ICON "${CMAKE_CURRENT_BINARY_DIR}/generated/reminder-water.ico")
    set(WELLNESS_MOVEMENT_ICON "${CMAKE_CURRENT_BINARY_DIR}/generated/reminder-movement.ico")
    set(WELLNESS_RESOURCE "${CMAKE_CURRENT_BINARY_DIR}/generated/wellness.rc")
    file(TO_CMAKE_PATH "${WELLNESS_ICON}" WELLNESS_ICON_RESOURCE_PATH)
    file(TO_CMAKE_PATH "${WELLNESS_WATER_ICON}" WELLNESS_WATER_ICON_RESOURCE_PATH)
    file(TO_CMAKE_PATH "${WELLNESS_MOVEMENT_ICON}" WELLNESS_MOVEMENT_ICON_RESOURCE_PATH)
    file(TO_CMAKE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/assets/app.manifest" WELLNESS_MANIFEST_RESOURCE_PATH)
    configure_file(src/wellness.rc.in "${WELLNESS_RESOURCE}" @ONLY)
    add_custom_command(
        OUTPUT "${WELLNESS_ICON}"
        COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/generate_icon.py" "${WELLNESS_ICON}"
        DEPENDS
            "${CMAKE_CURRENT_SOURCE_DIR}/tools/generate_icon.py"
            "${CMAKE_CURRENT_SOURCE_DIR}/assets/pixel-runners.palette.b64"
        COMMENT "Generating four-size wellness application icon"
        VERBATIM
    )
    add_custom_target(wellness_app_icon DEPENDS "${WELLNESS_ICON}")
    add_custom_command(
        OUTPUT "${WELLNESS_WATER_ICON}" "${WELLNESS_MOVEMENT_ICON}"
        COMMAND "${Python3_EXECUTABLE}"
                "${CMAKE_CURRENT_SOURCE_DIR}/tools/generate_reminder_icons.py"
                "${CMAKE_CURRENT_SOURCE_DIR}/assets/pixel-water.palette.b64"
                "${WELLNESS_WATER_ICON}"
        COMMAND "${Python3_EXECUTABLE}"
                "${CMAKE_CURRENT_SOURCE_DIR}/tools/generate_reminder_icons.py"
                "${CMAKE_CURRENT_SOURCE_DIR}/assets/pixel-stretch.palette.b64"
                "${WELLNESS_MOVEMENT_ICON}"
        DEPENDS
            "${CMAKE_CURRENT_SOURCE_DIR}/tools/generate_reminder_icons.py"
            "${CMAKE_CURRENT_SOURCE_DIR}/tools/generate_icon.py"
            "${CMAKE_CURRENT_SOURCE_DIR}/assets/pixel-water.palette.b64"
            "${CMAKE_CURRENT_SOURCE_DIR}/assets/pixel-stretch.palette.b64"
        COMMENT "Embedding the approved water and movement reminder artwork"
        VERBATIM
    )
    add_custom_target(wellness_reminder_icons
        DEPENDS "${WELLNESS_WATER_ICON}" "${WELLNESS_MOVEMENT_ICON}")
    set_source_files_properties("${WELLNESS_RESOURCE}" PROPERTIES OBJECT_DEPENDS
        "${WELLNESS_ICON};${WELLNESS_WATER_ICON};${WELLNESS_MOVEMENT_ICON}")
    add_executable(WorkplaceWellnessReminder WIN32
        src/WindowsApp.cpp "${WELLNESS_RESOURCE}"
    )
    add_dependencies(WorkplaceWellnessReminder wellness_app_icon wellness_reminder_icons)
    target_include_directories(WorkplaceWellnessReminder PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/src")
    # RC embeds the single standard-user manifest. Avoid duplicate MSVC manifest.
    if(MSVC)
        target_link_options(WorkplaceWellnessReminder PRIVATE
            /MANIFEST:NO /GUARD:CF /DYNAMICBASE /NXCOMPAT /HIGHENTROPYVA)
    endif()
    target_link_libraries(WorkplaceWellnessReminder PRIVATE wellness_core shell32 user32 advapi32 wtsapi32 gdi32)
    if(MSVC)
        target_compile_options(WorkplaceWellnessReminder PRIVATE /W4 /WX /utf-8 /guard:cf)
    else()
        target_compile_options(WorkplaceWellnessReminder PRIVATE -Wall -Wextra -Wpedantic)
    endif()
    target_compile_definitions(WorkplaceWellnessReminder PRIVATE UNICODE _UNICODE WIN32_LEAN_AND_MEAN NOMINMAX)
endif()

if(WIN32 AND BUILD_TESTING)
    add_executable(resource_tests tests/windows_resource_tests.cpp)
    target_include_directories(resource_tests PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/src")
    target_compile_definitions(resource_tests PRIVATE UNICODE _UNICODE WIN32_LEAN_AND_MEAN NOMINMAX)
    if(MSVC)
        target_compile_options(resource_tests PRIVATE /W4 /WX /utf-8)
    endif()
    add_test(NAME windows_embedded_resources
             COMMAND resource_tests "$<TARGET_FILE:WorkplaceWellnessReminder>")
endif()
