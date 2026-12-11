#pragma once
#include <string>
#include <vector>
namespace my2s {
struct ProcessResult { unsigned long exit_code=1; unsigned long error=0; };
class ProcessManager {
public:
 ProcessResult execute(const std::wstring& executable,const std::vector<std::wstring>& arguments,bool inherit_console=true) const;
};
std::wstring quote_windows_argument(const std::wstring& value);
}