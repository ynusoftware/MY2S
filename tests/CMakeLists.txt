file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/smoke")

add_executable(my2s_parser_tests unit/parser_tests.cpp ../src/shell/parser.cpp)
target_include_directories(my2s_parser_tests PRIVATE ../include)
add_test(NAME my2s_parser_tests COMMAND my2s_parser_tests)

add_executable(my2s_environment_tests unit/environment_tests.cpp ../src/runtime/environment.cpp)
target_include_directories(my2s_environment_tests PRIVATE ../include)
target_compile_features(my2s_environment_tests PRIVATE cxx_std_20)
add_test(NAME my2s_environment_tests COMMAND my2s_environment_tests)

if(TARGET gypp)
 add_test(NAME ypp_smoke_compile COMMAND $<TARGET_FILE:gypp> "${CMAKE_CURRENT_SOURCE_DIR}/smoke/ypp.ysrpp" -o "${CMAKE_CURRENT_BINARY_DIR}/smoke/ypp_smoke.exe")
 add_test(NAME ypp_smoke_run COMMAND "${CMAKE_CURRENT_BINARY_DIR}/smoke/ypp_smoke.exe")
 set_tests_properties(ypp_smoke_run PROPERTIES DEPENDS ypp_smoke_compile)
endif()

if(TARGET gyy)
 add_test(NAME y_smoke_compile COMMAND $<TARGET_FILE:gyy> "${CMAKE_CURRENT_SOURCE_DIR}/smoke/y.ysrc" -o "${CMAKE_CURRENT_BINARY_DIR}/smoke/y_smoke.exe")
 add_test(NAME y_smoke_run COMMAND "${CMAKE_CURRENT_BINARY_DIR}/smoke/y_smoke.exe")
 set_tests_properties(y_smoke_run PROPERTIES DEPENDS y_smoke_compile)
endif()

if(TARGET shlang)
 add_test(NAME shay_smoke_compile COMMAND $<TARGET_FILE:shlang> -o "${CMAKE_CURRENT_BINARY_DIR}/smoke/shay_smoke.exe" "${CMAKE_CURRENT_SOURCE_DIR}/smoke/shay.shay")
 add_test(NAME shay_smoke_run COMMAND "${CMAKE_CURRENT_BINARY_DIR}/smoke/shay_smoke.exe")
 set_tests_properties(shay_smoke_run PROPERTIES DEPENDS shay_smoke_compile)
endif()
