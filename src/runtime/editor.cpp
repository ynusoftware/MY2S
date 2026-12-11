#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include "my2s/editor.hpp"
#include <filesystem>
#include <fstream>
#include <string>
namespace my2s {
void prepare_editor_configuration(){
 wchar_t profile[32768]{};DWORD n=GetEnvironmentVariableW(L"USERPROFILE",profile,32768);if(!n||n>=32768)return;
 std::filesystem::path home(profile),destination=home/L".ysedit"/L"syntax";
 std::wstring moduleBuffer(32768,L'\0');DWORD length=GetModuleFileNameW(nullptr,moduleBuffer.data(),static_cast<DWORD>(moduleBuffer.size()));
 if(length&&length<moduleBuffer.size()){
  moduleBuffer.resize(length);std::filesystem::path module(moduleBuffer);auto bin=module.parent_path();
  auto shared=bin.parent_path()/L"share"/L"my2s"/L"ysedit"/L"syntax";
  if(!std::filesystem::exists(shared))shared=bin.parent_path().parent_path()/L"share"/L"my2s"/L"ysedit"/L"syntax";
  std::error_code ec;if(std::filesystem::exists(shared,ec)){std::filesystem::create_directories(destination,ec);if(!ec)std::filesystem::copy(shared,destination,std::filesystem::copy_options::recursive|std::filesystem::copy_options::overwrite_existing,ec);}
 }
 std::error_code ec;std::filesystem::create_directories(destination,ec);
 auto config=home/L".yseditrc";if(!std::filesystem::exists(config,ec)){std::ofstream out(config);if(out)out<<"syntax_dir = ~/.ysedit/syntax\n\n[color]\nkeyword = #b703ff\nstring = #2f8203\nnumber = #47c20a\ncomment = #2f00ff\nspecial = #115e26\nline_number = #7F848E\nstatus_bar = bg:#0d9adb\nvariable = #bf7a0a\n";}
}
}