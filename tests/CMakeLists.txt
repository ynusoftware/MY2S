add_executable(my2s_parser_tests unit/parser_tests.cpp ../src/shell/parser.cpp)
target_include_directories(my2s_parser_tests PRIVATE ../include)
add_test(NAME my2s_parser_tests COMMAND my2s_parser_tests)

add_executable(my2s_environment_tests unit/environment_tests.cpp ../src/runtime/environment.cpp)
target_include_directories(my2s_environment_tests PRIVATE ../include)
add_test(NAME my2s_environment_tests COMMAND my2s_environment_tests)
target_compile_features(my2s_environment_tests PRIVATE cxx_std_20)
