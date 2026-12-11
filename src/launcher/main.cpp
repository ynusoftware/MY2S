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
int launch(const std::filesystem::path& exe,const std::vector<std::wstring>& args,const std::filesystem::path& runtimeBin){
 if(!std::filesystem::exists(exe)){std::wcerr<<L"my2s: integrated tool missing: "<<exe.wstring()<<L"\n";return 127;}
 std::wstring command=quote(exe.wstring());for(const auto& arg:args)command+=L" "+quote(arg);
 std::vector<wchar_t> mutableCommand(command.begin(),command.end());mutableCommand.push_back(L'\0');
 STARTUPINFOW startup{};startup.cb=sizeof(startup);PROCESS_INFORMATION process{};
 DWORD oldSize=GetEnvironmentVariableW(L"PATH",nullptr,0);std::vector<wchar_t> oldPath(oldSize?oldSize:1);
 if(oldSize)GetEnvironmentVariableW(L"PATH",oldPath.data(),oldSize);
 std::wstring newPath=runtimeBin.wstring()+L";"+(oldSize?std::wstring(oldPath.data()):L"");
 SetEnvironmentVariableW(L"PATH",newPath.c_str());
 BOOL started=CreateProcessW(exe.c_str(),mutableCommand.data(),nullptr,nullptr,TRUE,0,nullptr,nullptr,&startup,&process);
 DWORD error=started?0:GetLastError();SetEnvironmentVariableW(L"PATH",oldSize?oldPath.data():nullptr);
 if(!started){std::wcerr<<L"my2s: CreateProcessW failed ("<<error<<L")\n";return 126;}
 WaitForSingleObject(process.hProcess,INFINITE);DWORD code=1;GetExitCodeProcess(process.hProcess,&code);
 CloseHandle(process.hThread);CloseHandle(process.hProcess);return static_cast<int>(code);
}
}
int main(){
 int argc=0;wchar_t** argv=CommandLineToArgvW(GetCommandLineW(),&argc);if(!argv)return 2;
 const auto bin=std::filesystem::path(argv[0]).parent_path();int first=1;std::wstring command=L"shell";if(argc>1){command=argv[1];first=2;}
 if(command==L"help"||command==L"--help"||command==L"-h"){usage();LocalFree(argv);return 0;}
 std::wstring tool;int result=0;
 if(command==L"shell"){
  std::wstring which=argc>first?argv[first++]:L"mysh";
  if(which==L"mysh")tool=L"mysh.exe";
  else if(which==L"bash"){
   DWORD n=SearchPathW(nullptr,L"bash.exe",nullptr,0,nullptr,nullptr);
   if(!n){std::wcerr<<L"my2s: bash.exe was not found on PATH. Install Bash or select mysh.\n";LocalFree(argv);return 127;}
   std::vector<wchar_t> bashPath(n+1);SearchPathW(nullptr,L"bash.exe",nullptr,static_cast<DWORD>(bashPath.size()),bashPath.data(),nullptr);
   result=launch(bashPath.data(),{L"--login"},bin);LocalFree(argv);return result;
  }else{std::wcerr<<L"my2s: shell must be mysh or bash\n";LocalFree(argv);return 2;}
 }else if(command==L"edit")tool=L"ysedit.exe";
 else if(command==L"build")tool=L"ycomp.exe";
 else if(command==L"ypp")tool=L"gy++.exe";
 else if(command==L"y")tool=L"gyy.exe";
 else if(command==L"shay")tool=L"shlang.exe";
 else if(command==L"ishai")tool=L"ishai.exe";
 else{std::wcerr<<L"my2s: unknown command "<<command<<L"\n";usage();LocalFree(argv);return 2;}
 if(command==L"edit")my2s::prepare_editor_configuration();
 std::vector<std::wstring> args;for(int i=first;i<argc;++i)args.emplace_back(argv[i]);
 result=launch(bin/tool,args,bin);LocalFree(argv);return result;
}
