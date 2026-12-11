#include "my2s/parser.hpp"
#include <cassert>
int main(){
 my2s::ParsedCommand c;std::wstring e;
 assert(my2s::parse_command_line(L"echo hello",c,e));assert(c.name==L"echo");assert(c.arguments.size()==1&&c.arguments[0]==L"hello");
 assert(my2s::parse_command_line(L"echo \"hello world\"",c,e));assert(c.arguments.size()==1&&c.arguments[0]==L"hello world");
 assert(my2s::parse_command_line(L"echo C:\\Users\\Test",c,e));assert(c.arguments[0]==L"C:\\Users\\Test");
 assert(!my2s::parse_command_line(L"echo \"unfinished",c,e));
 return 0;
}