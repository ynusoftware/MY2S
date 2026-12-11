#include "my2s/parser.hpp"
namespace my2s {
bool parse_command_line(const std::wstring& line,ParsedCommand& out,std::wstring& error){
 out={};error.clear();std::wstring token;wchar_t quote=0;bool active=false;
 for(size_t i=0;i<line.size();++i){wchar_t c=line[i];
  if(quote){if(c==quote){quote=0;active=true;continue;}if(c==L'\\'&&i+1<line.size()&&(line[i+1]==quote||line[i+1]==L'\\')){token+=line[++i];active=true;continue;}token+=c;active=true;continue;}
  if(c==L'\"'||c==L'\''){quote=c;active=true;continue;}
  if(c==L' '||c==L'\t'){if(active){out.arguments.push_back(token);token.clear();active=false;}continue;}
  token+=c;active=true;
 }
 if(quote){error=L"unclosed quote";return false;}
 if(active)out.arguments.push_back(token);
 if(out.arguments.empty())return true;
 out.name=out.arguments.front();out.arguments.erase(out.arguments.begin());return true;
}
}