cmake_minimum_required(VERSION 3.20)

project(HK3DRacingEngine
    VERSION 0.1.0
    DESCRIPTION "A performance-focused C++ 3D racing engine"
    LANGUAGES CXX
)

option(HK_BUILD_TESTS "Build engine tests" ON)
option(HK_ENABLE_SANITIZERS "Enable supported address and undefined-behavior sanitizers" OFF)

add_library(hk_engine
    src/core/engine.cpp
)

add_library(HK::Engine ALIAS hk_engine)

target_include_directories(hk_engine
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
)

target_compile_features(hk_engine PUBLIC cxx_std_20)

if(MSVC)
    target_compile_options(hk_engine PRIVATE /W4 /WX /permissive- /sdl /EHsc)
else()
    target_compile_options(hk_engine PRIVATE
        -Wall -Wextra -Wpedantic -Wconversion -Wsign-conversion -Wshadow -Werror
    )
endif()

add_executable(hk_racing
    src/main.cpp
)

target_link_libraries(hk_racing PRIVATE HK::Engine)

if(MSVC)
    target_compile_options(hk_racing PRIVATE /W4 /WX /permissive- /sdl /EHsc)
else()
    target_compile_options(hk_racing PRIVATE
        -Wall -Wextra -Wpedantic -Wconversion -Wsign-conversion -Wshadow -Werror
    )
endif()

if(HK_ENABLE_SANITIZERS AND NOT MSVC)
    target_compile_options(hk_engine PRIVATE -fsanitize=address,undefined -fno-omit-frame-pointer)
    target_link_options(hk_engine PRIVATE -fsanitize=address,undefined)
    target_compile_options(hk_racing PRIVATE -fsanitize=address,undefined -fno-omit-frame-pointer)
    target_link_options(hk_racing PRIVATE -fsanitize=address,undefined)
endif()

if(HK_BUILD_TESTS)
    enable_testing()

    add_executable(hk_engine_tests
        tests/core_tests.cpp
    )

    target_link_libraries(hk_engine_tests PRIVATE HK::Engine)

    if(MSVC)
        target_compile_options(hk_engine_tests PRIVATE /W4 /WX /permissive- /sdl /EHsc)
    else()
        target_compile_options(hk_engine_tests PRIVATE
            -Wall -Wextra -Wpedantic -Wconversion -Wsign-conversion -Wshadow -Werror
        )
    endif()

    if(HK_ENABLE_SANITIZERS AND NOT MSVC)
        target_compile_options(hk_engine_tests PRIVATE -fsanitize=address,undefined -fno-omit-frame-pointer)
        target_link_options(hk_engine_tests PRIVATE -fsanitize=address,undefined)
    endif()

    add_test(NAME hk_engine_tests COMMAND hk_engine_tests)
endif()
