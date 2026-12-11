#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include "my2s/process.hpp"
namespace my2s {
std::wstring quote_windows_argument(const std::wstring& value) {
 if(value.find_first_of(L" \t\n\v\"")==std::wstring::npos)return value;
 std::wstring out=L"\"";size_t slashes=0;
 for(wchar_t c:value){if(c==L'\\'){++slashes;continue;}if(c==L'\"'){out.append(slashes*2+1,L'\\');out+=c;}else{out.append(slashes,L'\\');out+=c;}slashes=0;}
 out.append(slashes*2,L'\\');out+=L'\"';return out;
}
ProcessResult ProcessManager::execute(const std::wstring& exe,const std::vector<std::wstring>& args,bool inherit)const{
 std::wstring cmd=quote_windows_argument(exe);for(const auto& a:args)cmd+=L" "+quote_windows_argument(a);
 std::vector<wchar_t> mutable_cmd(cmd.begin(),cmd.end());mutable_cmd.push_back(L'\0');
 STARTUPINFOW si{};si.cb=sizeof(si);
 if(inherit){HANDLE input=GetStdHandle(STD_INPUT_HANDLE),output=GetStdHandle(STD_OUTPUT_HANDLE),error=GetStdHandle(STD_ERROR_HANDLE);if(input&&output&&error&&input!=INVALID_HANDLE_VALUE&&output!=INVALID_HANDLE_VALUE&&error!=INVALID_HANDLE_VALUE){si.dwFlags|=STARTF_USESTDHANDLES;si.hStdInput=input;si.hStdOutput=output;si.hStdError=error;}}
 PROCESS_INFORMATION pi{};
 if(!CreateProcessW(exe.c_str(),mutable_cmd.data(),nullptr,nullptr,inherit,0,nullptr,nullptr,&si,&pi))return {1,GetLastError()};
 WaitForSingleObject(pi.hProcess,INFINITE);DWORD code=1;GetExitCodeProcess(pi.hProcess,&code);
 CloseHandle(pi.hThread);CloseHandle(pi.hProcess);return {code,0};
}
}