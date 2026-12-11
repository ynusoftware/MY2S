#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include "my2s/editor.hpp"
#include <filesystem>
#include <iostream>
#include <string>
#include <vector>
namespace {
std::wstring quote(const std::wstring& value){if(value.find_first_of(L" \t\n\v\"")==std::wstring::npos)return value;std::wstring out=L"\"";size_t slashes=0;for(wchar_t c:value){if(c==L'\\'){++slashes;continue;}if(c==L'\"'){out.append(slashes*2+1,L'\\');out+=c;}else{out.append(slashes,L'\\');out+=c;}slashes=0;}out.append(slashes*2,L'\\');out+=L'\"';return out;}
void usage(){std::wcout<<L"MY2S 0.1.0 - native Windows development environment\n\nUsage: my2s [shell mysh|bash|edit|build|ypp|y|shay|ishai] [arguments...]\n\n  shell [mysh|bash]  Start a shell (default: mysh)\n  edit [files...]   Open YSEdit\n  build [args...]   Run YComp\n  ypp [args...]      Run Y++\n  y [args...]        Run Y_\n  shay [args...]     Run Shay compiler\n  ishai [args...]    Run Shay interpreter\n  help               Show help\n";}
int launch(const std::filesystem::path& exe,const std::vector<std::wstring>& args){if(!std::filesystem::exists(exe)){std::wcerr<<L"my2s: integrated tool missing: "<<exe.wstring()<<L"\n";return 127;}std::wstring cmd=quote(exe.wstring());for(const auto& a:args)cmd+=L" "+quote(a);std::vector<wchar_t> mutableCmd(cmd.begin(),cmd.end());mutableCmd.push_back(L'\0');STARTUPINFOW si{};si.cb=sizeof(si);PROCESS_INFORMATION pi{};if(!CreateProcessW(exe.c_str(),mutableCmd.data(),nullptr,nullptr,TRUE,0,nullptr,nullptr,&si,&pi)){std::wcerr<<L"my2s: CreateProcessW failed ("<<GetLastError()<<L")\n";return 126;}WaitForSingleObject(pi.hProcess,INFINITE);DWORD code=1;GetExitCodeProcess(pi.hProcess,&code);CloseHandle(pi.hThread);CloseHandle(pi.hProcess);return static_cast<int>(code);}
}
int main(){
 int argc=0;wchar_t** argv=CommandLineToArgvW(GetCommandLineW(),&argc);if(!argv)return 2;
 const auto bin=std::filesystem::path(argv[0]).parent_path();int first=1;std::wstring cmd=L"shell";if(argc>1){cmd=argv[1];first=2;}
 if(cmd==L"help"||cmd==L"--help"||cmd==L"-h"){usage();LocalFree(argv);return 0;}
 std::wstring tool;int result=0;
 if(cmd==L"shell"){std::wstring which=argc>first?argv[first++]:L"mysh";if(which==L"mysh")tool=L"mysh.exe";else if(which==L"bash"){DWORD n=SearchPathW(nullptr,L"bash.exe",nullptr,0,nullptr,nullptr);if(!n){std::wcerr<<L"my2s: bash.exe was not found on PATH. Install Bash or select mysh.\n";LocalFree(argv);return 127;}std::vector<wchar_t>b(n+1);SearchPathW(nullptr,L"bash.exe",nullptr,static_cast<DWORD>(b.size()),b.data(),nullptr);result=launch(b.data(),{L"--login"});LocalFree(argv);return result;}else{std::wcerr<<L"my2s: shell must be mysh or bash\n";LocalFree(argv);return 2;}}
 else if(cmd==L"edit")tool=L"ysedit.exe";else if(cmd==L"build")tool=L"ycomp.exe";else if(cmd==L"ypp")tool=L"gy++.exe";else if(cmd==L"y")tool=L"gyy.exe";else if(cmd==L"shay")tool=L"shlang.exe";else if(cmd==L"ishai")tool=L"ishai.exe";else{std::wcerr<<L"my2s: unknown command "<<cmd<<L"\n";usage();LocalFree(argv);return 2;}
 if(cmd==L"edit")my2s::prepare_editor_configuration();
 std::vector<std::wstring> args;for(int i=first;i<argc;++i)args.emplace_back(argv[i]);result=launch(bin/tool,args);LocalFree(argv);return result;
}