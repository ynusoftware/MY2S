#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include "my2s/environment.hpp"
#include <algorithm>
#include <cwctype>
namespace my2s {
bool CaseInsensitiveLess::operator()(const std::wstring& a,const std::wstring& b) const noexcept {
 return std::lexicographical_compare(a.begin(),a.end(),b.begin(),b.end(),[](wchar_t x,wchar_t y){return std::towlower(x)<std::towlower(y);});
}
Environment::Environment() {
 LPWCH block=GetEnvironmentStringsW();if(!block)return;
 for(const wchar_t* p=block;*p;){std::wstring item(p);p+=item.size()+1;auto pos=item.find(L'=');if(pos!=std::wstring::npos&&pos>0)values_[item.substr(0,pos)]=item.substr(pos+1);}
 FreeEnvironmentStringsW(block);
}
void Environment::set(const std::wstring& n,const std::wstring& v){if(!n.empty()){values_[n]=v;SetEnvironmentVariableW(n.c_str(),v.c_str());}}
bool Environment::unset(const std::wstring& n){SetEnvironmentVariableW(n.c_str(),nullptr);return values_.erase(n)>0;}
bool Environment::contains(const std::wstring& n)const{return values_.find(n)!=values_.end();}
std::wstring Environment::get(const std::wstring& n)const{auto i=values_.find(n);return i==values_.end()?L"":i->second;}
std::map<std::wstring,std::wstring,CaseInsensitiveLess> Environment::all()const{return values_;}
}