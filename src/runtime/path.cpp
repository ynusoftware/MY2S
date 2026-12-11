#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include "my2s/path.hpp"
namespace my2s {
std::filesystem::path PathManager::current_directory()const{return std::filesystem::current_path();}
bool PathManager::change_directory(const std::filesystem::path& p){std::error_code ec;auto target=p.empty()?std::filesystem::path{}:p; if(target.empty())return false;std::filesystem::current_path(target,ec);return !ec;}
std::optional<std::filesystem::path> PathManager::resolve(const std::wstring& name)const{
 std::wstring buffer(32768,L'\0');DWORD n=SearchPathW(nullptr,name.c_str(),nullptr,static_cast<DWORD>(buffer.size()),buffer.data(),nullptr);
 if(!n||n>=buffer.size())return std::nullopt;buffer.resize(n);return std::filesystem::path(buffer);
}
}