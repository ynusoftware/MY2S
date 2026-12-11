#include "my2s/environment.hpp"
#include <cassert>
int main(){my2s::Environment env;env.set(L"MY2S_TEST_VALUE",L"one");assert(env.contains(L"my2s_test_value"));assert(env.get(L"MY2S_TEST_VALUE")==L"one");env.set(L"my2s_test_value",L"two");assert(env.get(L"MY2S_TEST_VALUE")==L"two");assert(env.unset(L"MY2S_TEST_VALUE"));assert(!env.contains(L"MY2S_TEST_VALUE"));return 0;}