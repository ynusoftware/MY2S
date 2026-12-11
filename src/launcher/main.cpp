#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include "my2s/editor.hpp"
#include <filesystem>
#include <iostream>
#include <string>
#include <vector>
#include <utility>
namespace {
std::wstring quote(const std::wstring& value){if(value.find_first_of(L" \t\n\v\"")==std::wstring::npos)return value;std::wstring out=L"\"";size_t slashes=0;for(wchar_t c:value){if(c==L'\\'){++slashes;continue;}if(c==L'\"'){out.append(slashes*2+1,L'\\');out+=c;}else{out.append(slashes,L'\\');out+=c;}slashes=0;}out.append(slashes*2,L'\\');out+=L'\"';return out;}
void usage(){MessageBoxW(nullptr,L"MY2S 0.1.0 - native Windows development environment\n\nUsage: my2s [shell mysh|bash|edit|build|ypp|y|shay|ishai] [arguments...]\n\n  shell [mysh|bash]  Start a shell (default: mysh)\n  edit [files...]   Open YSEdit\n  build [args...]   Run YComp\n  ypp [args...]      Run Y++\n  y [args...]        Run Y_\n  shay [args...]     Run Shay compiler\n  ishai [args...]    Run Shay interpreter\n  help               Show help",L"MY2S Help",MB_OK|MB_ICONINFORMATION);}
int launch(const std::filesystem::path& exe,const std::vector<std::wstring>& args,const std::filesystem::path& runtimeBin){
 if(!std::filesystem::exists(exe)){std::wcerr<<L"my2s: integrated tool missing: "<<exe.wstring()<<L"\n";return 127;}
 std::wstring command=quote(exe.wstring());for(const auto& arg:args)command+=L" "+quote(arg);
 std::vector<wchar_t> mutableCommand(command.begin(),command.end());mutableCommand.push_back(L'\0');
 STARTUPINFOW startup{};startup.cb=sizeof(startup);PROCESS_INFORMATION process{};
 auto prefix=runtimeBin.filename()==L"bin"?runtimeBin.parent_path():runtimeBin.parent_path().parent_path();
 auto getEnv=[](const wchar_t* name){DWORD n=GetEnvironmentVariableW(name,nullptr,0);std::vector<wchar_t> value(n?n:1);if(n)GetEnvironmentVariableW(name,value.data(),n);return std::pair<std::wstring,bool>{n?std::wstring(value.data()):L"",n!=0};};
 auto oldPath=getEnv(L"PATH"),oldShay=getEnv(L"SHAY_STDLIB"),oldYArchive=getEnv(L"Y_RUNTIME_ARCHIVE"),oldYInclude=getEnv(L"Y_RUNTIME_INCLUDE_DIR"),oldYpp=getEnv(L"GYPP_RUNTIME_LIBRARY"),oldMsystem=getEnv(L"MSYSTEM"),oldChere=getEnv(L"CHERE_INVOKING"),oldPathType=getEnv(L"MSYS2_PATH_TYPE");
 auto toolchainBin=prefix/L"toolchain"/L"bin";
 auto msysBin=prefix/L"runtime"/L"msys2"/L"usr"/L"bin";
 std::wstring combinedPath=runtimeBin.wstring()+L";";
 if(std::filesystem::exists(toolchainBin))combinedPath+=toolchainBin.wstring()+L";";
 if(std::filesystem::exists(msysBin))combinedPath+=msysBin.wstring()+L";";
 combinedPath+=oldPath.first;
 SetEnvironmentVariableW(L"PATH",combinedPath.c_str());
 SetEnvironmentVariableW(L"MSYSTEM",L"MSYS");SetEnvironmentVariableW(L"CHERE_INVOKING",L"1");SetEnvironmentVariableW(L"MSYS2_PATH_TYPE",L"inherit");
 auto shayLib=prefix/L"share"/L"shay"/L"siil";if(std::filesystem::exists(shayLib))SetEnvironmentVariableW(L"SHAY_STDLIB",shayLib.c_str());
 auto yArchive=prefix/L"ylib"/L"runtime"/L"libyruntime.a";if(std::filesystem::exists(yArchive))SetEnvironmentVariableW(L"Y_RUNTIME_ARCHIVE",yArchive.c_str());
 auto yInclude=prefix/L"include"/L"y_";if(std::filesystem::exists(yInclude))SetEnvironmentVariableW(L"Y_RUNTIME_INCLUDE_DIR",yInclude.c_str());
 auto yppArchive=prefix/L"ylib"/L"runtime"/L"libypp_runtime.a";if(std::filesystem::exists(yppArchive))SetEnvironmentVariableW(L"GYPP_RUNTIME_LIBRARY",yppArchive.c_str());
 BOOL started=CreateProcessW(exe.c_str(),mutableCommand.data(),nullptr,nullptr,TRUE,0,nullptr,nullptr,&startup,&process);
 DWORD error=started?0:GetLastError();
 auto restore=[](const wchar_t* name,const std::pair<std::wstring,bool>& value){SetEnvironmentVariableW(name,value.second?value.first.c_str():nullptr);};
 restore(L"PATH",oldPath);restore(L"SHAY_STDLIB",oldShay);restore(L"Y_RUNTIME_ARCHIVE",oldYArchive);restore(L"Y_RUNTIME_INCLUDE_DIR",oldYInclude);restore(L"GYPP_RUNTIME_LIBRARY",oldYpp);restore(L"MSYSTEM",oldMsystem);restore(L"CHERE_INVOKING",oldChere);restore(L"MSYS2_PATH_TYPE",oldPathType);
 if(!started){std::wcerr<<L"my2s: CreateProcessW failed ("<<error<<L")\n";return 126;}
 WaitForSingleObject(process.hProcess,INFINITE);DWORD code=1;GetExitCodeProcess(process.hProcess,&code);
 CloseHandle(process.hThread);CloseHandle(process.hProcess);return static_cast<int>(code);
}
}
int main(){
 int argc=0;wchar_t** argv=CommandLineToArgvW(GetCommandLineW(),&argc);if(!argv)return 2;
 const auto executableDir=std::filesystem::path(argv[0]).parent_path();
 const auto bin=std::filesystem::exists(executableDir/L"bin"/L"mysh.exe")?executableDir/L"bin":executableDir;
 int first=1;std::wstring command=L"shell";if(argc>1){command=argv[1];first=2;}
 if(command==L"help"||command==L"--help"||command==L"-h"){usage();LocalFree(argv);return 0;}
 std::wstring tool;int result=0;
 if(command==L"shell"){
  std::wstring which=argc>first?argv[first++]:L"mysh";
  if(which==L"mysh"||which==L"bash"){
   auto prefix=bin.parent_path();
   auto terminal=prefix/L"runtime"/L"msys2"/L"usr"/L"bin"/L"mintty.exe";
   auto shellExe=which==L"bash"?(prefix/L"runtime"/L"msys2"/L"usr"/L"bin"/L"bash.exe"):(bin/L"mysh.exe");
      wchar_t userName[256]{};DWORD userNameSize=static_cast<DWORD>(std::size(userName));
   if(!GetUserNameW(userName,&userNameSize)||userName[0]==L'\0')wcscpy_s(userName,L"default");
   auto home=prefix/L"home"/userName;std::error_code homeError;std::filesystem::create_directories(home,homeError);
   if(homeError){std::wcerr<<L"my2s: cannot create home directory: "<<home.wstring()<<L"\n";LocalFree(argv);return 1;}
   SetEnvironmentVariableW(L"HOME",home.c_str());SetEnvironmentVariableW(L"USERPROFILE",home.c_str());SetEnvironmentVariableW(L"MY2S_HOME",home.c_str());
   auto mingwBin=prefix/L"runtime"/L"mingw64"/L"bin";
   if(std::filesystem::exists(mingwBin)){DWORD n=GetEnvironmentVariableW(L"PATH",nullptr,0);std::vector<wchar_t> old(n?n:1);if(n)GetEnvironmentVariableW(L"PATH",old.data(),n);std::wstring p=mingwBin.wstring()+L";"+(n?std::wstring(old.data()):L"");SetEnvironmentVariableW(L"PATH",p.c_str());}
   if(!std::filesystem::exists(terminal)){MessageBoxW(nullptr,L"MY2S could not find its bundled Mintty terminal. Please rebuild or reinstall the complete MY2S package.",L"MY2S - Missing terminal",MB_OK|MB_ICONERROR);LocalFree(argv);return 127;}
   if(!std::filesystem::exists(shellExe)){std::wcerr<<L"my2s: requested shell is missing: "<<shellExe.wstring()<<L"\n";LocalFree(argv);return 127;}
   std::vector<std::wstring> terminalArgs{L"--title",L"MY2S",L"--dir",home.wstring(),L"-o",L"Font=Consolas",L"-o",L"FontSize=11",L"-o",L"BackgroundColour=16,16,16",L"-o",L"ForegroundColour=216,216,216",L"-e",shellExe.wstring()};
   if(which==L"bash"){terminalArgs.push_back(L"--login");terminalArgs.push_back(L"-i");}
   result=launch(terminal,terminalArgs,bin);
   LocalFree(argv);return result;
  }else{std::wcerr<<L"my2s: shell must be mysh or bash\\n";LocalFree(argv);return 2;}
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
