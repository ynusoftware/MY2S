#pragma once
#include "my2s/environment.hpp"
#include "my2s/path.hpp"
#include "my2s/process.hpp"
namespace my2s {
class Shell {
public: int run();
private:
 bool running_=true;int last_exit_code_=0;
 Environment environment_;PathManager paths_;ProcessManager processes_;
 void execute_line(const std::wstring& line);
 std::wstring expand(const std::wstring& value) const;
};
}