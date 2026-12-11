#pragma once
#include <filesystem>
#include <optional>
#include <string>
namespace my2s {
class PathManager {
public:
 std::filesystem::path current_directory() const;
 bool change_directory(const std::filesystem::path& path);
 std::optional<std::filesystem::path> resolve(const std::wstring& executable) const;
};
}