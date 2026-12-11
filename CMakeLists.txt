cmake_minimum_required(VERSION 3.16)

project(rplayer VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Quick Multimedia Network)

qt_standard_project_setup(REQUIRES 6.5)
include(CTest)

include_directories(src lib/QFontIcon)

qt_add_executable(${CMAKE_PROJECT_NAME}
    src/main.cpp
)

qt_add_qml_module(${CMAKE_PROJECT_NAME}
    URI ${CMAKE_PROJECT_NAME}_ui
    VERSION ${CMAKE_PROJECT_VERSION}
    QML_FILES
        src/qml/Main.qml
        src/qml/Icon.qml
        src/qml/TitleLabel.qml
        src/qml/VideoView.qml
        src/qml/VideoPlayer.qml
        src/qml/MediaOutput.qml
        src/qml/InputView.qml
        src/qml/AboutView.qml
        src/qml/DebugView.qml
        src/qml/InfoView.qml
        src/qml/UserInfoView.qml
        src/qml/CommentView.qml
        src/qml/CommentItem.qml
        src/qml/ParticleEffect.qml
    SOURCES 
        src/rplayerdatareader.h 
        src/fonticon.h 
        lib/QFontIcon/qfonticon.cpp 
        lib/QFontIcon/qfonticon.h
    RESOURCES 
        src/qml/JsonArrays.js
        res/fontawesome-webfont-v6.6.0-brands-400.ttf 
        res/fontawesome-webfont-v6.6.0-solid-900.ttf
        res/drawer_bg.png
)

target_compile_definitions(${CMAKE_PROJECT_NAME} PRIVATE
    MAIN_UI_NAME=\"${CMAKE_PROJECT_NAME}_ui\"
)

target_link_libraries(${CMAKE_PROJECT_NAME}
    PRIVATE Qt6::Quick Qt6::Multimedia Qt6::Network
)

if(BUILD_TESTING)
    find_package(Qt6 6.5 COMPONENTS Test QUIET)
    if(Qt6Test_FOUND)
        qt_add_executable(tst_rplayerdatareader
            tests/tst_rplayerdatareader.cpp
            src/rplayerdatareader.h
        )
        target_include_directories(tst_rplayerdatareader PRIVATE src)
        target_link_libraries(tst_rplayerdatareader PRIVATE Qt6::Core Qt6::Network Qt6::Test)
        if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
            target_link_libraries(tst_rplayerdatareader PRIVATE Qt6::Gui)
        endif()
        add_test(NAME rplayerdatareader COMMAND tst_rplayerdatareader)

        qt_add_executable(tst_gestures
            tests/tst_gestures.cpp
            src/rplayerdatareader.h
        )
        target_include_directories(tst_gestures PRIVATE src)
        target_compile_definitions(tst_gestures PRIVATE
            RPLAYER_QML_DIR="${CMAKE_CURRENT_SOURCE_DIR}/src/qml"
        )
        target_link_libraries(tst_gestures PRIVATE Qt6::Quick Qt6::Network Qt6::Test)
        add_test(NAME gestures COMMAND tst_gestures)
        set_tests_properties(gestures PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
    endif()

    find_package(Python3 COMPONENTS Interpreter QUIET)
    if(Python3_Interpreter_FOUND)
        add_test(
            NAME data_json_generators
            COMMAND "${Python3_EXECUTABLE}" -m unittest discover
                    -s "${CMAKE_CURRENT_SOURCE_DIR}/tests"
                    -p "test_*.py"
        )
    endif()
endif()

## Android
if (CMAKE_SYSTEM_NAME STREQUAL "Android")
    set_target_properties(${CMAKE_PROJECT_NAME} PROPERTIES
        #QT_ANDROID_ABIS "armeabi-v7a;arm64-v8a;x86;x86_64"
        #QT_ANDROID_BUILD_ALL_ABIS TRUE
        QT_ANDROID_MIN_SDK_VERSION 23
        QT_ANDROID_TARGET_SDK_VERSION 35
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/platform/android/"
    )

    # Patched QtConnectivity
    #target_compile_definitions(${CMAKE_PROJECT_NAME} PRIVATE QT_CONNECTIVITY_PATCHED)

    # Android background service
    target_link_libraries(${CMAKE_PROJECT_NAME} PRIVATE Qt::CorePrivate)
endif()

if(APPLE)
    set(CMAKE_XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER "com.example.rplayer.ios")
    set(CMAKE_XCODE_ATTRIBUTE_MARKETING_VERSION "${PROJECT_VERSION}")

    set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED "NO")
    set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "")
    set(CMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM "")
    set(CMAKE_XCODE_ATTRIBUTE_PROVISIONING_PROFILE "")
endif()

## macOS
if (CMAKE_SYSTEM_NAME STREQUAL "Darwin")
    set(CMAKE_OSX_ARCHITECTURES "x86_64;arm64")
    set(CMAKE_OSX_DEPLOYMENT_TARGET "11.0")
endif()

## iOS
if (CMAKE_SYSTEM_NAME STREQUAL "iOS")
    #set(QT_DEFAULT_MEDIA_BACKEND "darwin")
    qt_add_ios_ffmpeg_libraries(${CMAKE_PROJECT_NAME})
    if(TARGET tst_gestures)
        qt_add_ios_ffmpeg_libraries(tst_gestures)
    endif()
    set(CMAKE_OSX_ARCHITECTURES "arm64")
    set(CMAKE_OSX_SYSROOT "iphoneos")
    set(CMAKE_OSX_DEPLOYMENT_TARGET "14.0")
    set(CMAKE_XCODE_ATTRIBUTE_IPHONEOS_DEPLOYMENT_TARGET "14.0")
    set(CMAKE_XCODE_ATTRIBUTE_TARGETED_DEVICE_FAMILY "1,2") # iPhone,iPad
    set(CMAKE_XCODE_ATTRIBUTE_INFOPLIST_FILE "${CMAKE_CURRENT_SOURCE_DIR}/platform/ios/Info.plist")
    
    set_target_properties(${CMAKE_PROJECT_NAME} PROPERTIES
        MACOSX_BUNDLE TRUE
        MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_SOURCE_DIR}/platform/ios/Info.plist"
        # New Xcode attributes (???)
        XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER           "com.example.rplayer"
        XCODE_ATTRIBUTE_PRODUCT_NAME                        ${CMAKE_PROJECT_NAME}
        XCODE_ATTRIBUTE_CURRENT_PROJECT_VERSION             ${CMAKE_PROJECT_VERSION}
        XCODE_ATTRIBUTE_MARKETING_VERSION                   ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
        XCODE_ATTRIBUTE_IPHONEOS_DEPLOYMENT_TARGET          "14.0"
        XCODE_ATTRIBUTE_TARGETED_DEVICE_FAMILY              "1,2"   # iPhone,iPad
        XCODE_ATTRIBUTE_ASSETCATALOG_COMPILER_APPICON_NAME  "AppIcon"
        XCODE_ATTRIBUTE_GCC_GENERATE_DEBUGGING_SYMBOLS      "YES"
        XCODE_ATTRIBUTE_UIRequiresFullScreen                "YES"   # Add this line
    )

    # Include iOS-specific source to control idle timer (prevent screen dimming)
    target_sources(${CMAKE_PROJECT_NAME} PRIVATE
        platform/ios/Assets.xcassets
        src/platform/ios/ios_idle_timer.mm
    )
    set_source_files_properties(platform/ios/Assets.xcassets PROPERTIES
        MACOSX_PACKAGE_LOCATION Resources
    )
endif()

## Windows
if(CMAKE_SYSTEM_NAME STREQUAL "Windows")
    set_target_properties(${CMAKE_PROJECT_NAME} PROPERTIES
        WIN32_EXECUTABLE TRUE
    )
endif()

## Release build? Set "no debug" macros
if (CMAKE_BUILD_TYPE STREQUAL Release)
    target_compile_definitions(${CMAKE_PROJECT_NAME} PRIVATE
        NDEBUG
        QT_NO_DEBUG
        QT_NO_DEBUG_OUTPUT
    )
endif()

include(GNUInstallDirs)
install(TARGETS ${CMAKE_PROJECT_NAME}
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
