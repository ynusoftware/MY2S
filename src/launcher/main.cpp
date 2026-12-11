#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <filesystem>
#include <iostream>
#include <string>
#include <vector>
namespace {
std::wstring quote(const std::wstring& value) {
 if (value.find_first_of(L" \t\n\v\"") == std::wstring::npos) return value;
 std::wstring out=L"\""; unsigned slashes=0;
 for (wchar_t ch:value) {
  if(ch==L'\\'){++slashes;continue;}
  if(ch==L'\"'){out.append(slashes*2+1,L'\\');out+=ch;}
  else {out.append(slashes,L'\\');out+=ch;}
  slashes=0;
 }
 out.append(slashes*2,L'\\'); out+=L'\"'; return out;
}
void usage() {
 std::wcout << L"MY2S 0.1.0 - native Windows development environment\n\n"
 << L"Usage: my2s <command> [arguments...]\n\n"
 << L"  edit [files...]  Open YSEdit\n  build [args...]  Run YComp\n"
 << L"  ypp [args...]    Run the Y++ compiler\n  y [args...]      Run the Y_ compiler\n"
 << L"  shay [args...]   Run the Shay compiler\n  ishai [args...]  Run the Shay interpreter\n";
}
int launch(const std::filesystem::path& exe,const std::vector<std::wstring>& args) {
 if(!std::filesystem::exists(exe)){std::wcerr<<L"my2s: integrated tool missing: "<<exe.wstring()<<L"\n";return 127;}
 std::wstring cmd=quote(exe.wstring()); for(const auto& a:args)cmd+=L" "+quote(a);
 std::vector<wchar_t> mutableCmd(cmd.begin(),cmd.end());mutableCmd.push_back(L'\0');
 STARTUPINFOW si{};si.cb=sizeof(si);PROCESS_INFORMATION pi{};
 if(!CreateProcessW(exe.c_str(),mutableCmd.data(),nullptr,nullptr,TRUE,0,nullptr,nullptr,&si,&pi)){
  std::wcerr<<L"my2s: CreateProcessW failed ("<<GetLastError()<<L")\n";return 126;
 }
 WaitForSingleObject(pi.hProcess,INFINITE);DWORD code=1;GetExitCodeProcess(pi.hProcess,&code);
 CloseHandle(pi.hThread);CloseHandle(pi.hProcess);return static_cast<int>(code);
}
}
int wmain(int argc,wchar_t** argv) {
 if(argc<2||std::wstring(argv[1])==L"help"||std::wstring(argv[1])==L"--help"){usage();return 0;}
 const auto bin=std::filesystem::path(argv[0]).parent_path();const std::wstring cmd=argv[1];
 std::wstring tool;
 if(cmd==L"edit")tool=L"ysedit.exe";else if(cmd==L"build")tool=L"ycomp.exe";
 else if(cmd==L"ypp")tool=L"gy++.exe";else if(cmd==L"y")tool=L"gyy.exe";
 else if(cmd==L"shay")tool=L"shlang.exe";else if(cmd==L"ishai")tool=L"ishai.exe";
 else {std::wcerr<<L"my2s: unknown command "<<cmd<<L"\n";usage();return 2;}
 std::vector<std::wstring> args;for(int i=2;i<argc;++i)args.emplace_back(argv[i]);
 return launch(bin/tool,args);
}
