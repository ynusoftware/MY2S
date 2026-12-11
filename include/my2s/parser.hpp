#pragma once
#include <string>
#include <vector>
namespace my2s {
struct ParsedCommand { std::wstring name; std::vector<std::wstring> arguments; };
bool parse_command_line(const std::wstring& line,ParsedCommand& out,std::wstring& error);
}