#pragma once
#include <map>
#include <string>
namespace my2s {
struct CaseInsensitiveLess {
 bool operator()(const std::wstring& a,const std::wstring& b) const noexcept;
};
class Environment {
public:
 Environment();
 void set(const std::wstring& name,const std::wstring& value);
 bool unset(const std::wstring& name);
 bool contains(const std::wstring& name) const;
 std::wstring get(const std::wstring& name) const;
 std::map<std::wstring,std::wstring,CaseInsensitiveLess> all() const;
private:
 std::map<std::wstring,std::wstring,CaseInsensitiveLess> values_;
};
}