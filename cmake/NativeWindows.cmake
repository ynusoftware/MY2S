# Apply narrowly scoped host-linker fixes to the pinned compiler sources.
# Windows' UCRT supplies math functions; there is no separate libm to link.
function(my2s_replace_once_or_more file_path old_text new_text label)
 file(READ "${file_path}" source_text)
 string(FIND "${source_text}" "${old_text}" match_position)
 if(match_position EQUAL -1)
  message(FATAL_ERROR "MY2S expected Windows patch site not found in ${label}: ${file_path}")
 endif()
 string(REPLACE "${old_text}" "${new_text}" patched_text "${source_text}")
 file(WRITE "${file_path}" "${patched_text}")
endfunction()

if(WIN32 AND TARGET gypp)
 set(gypp_source "${ypp_source_SOURCE_DIR}/tools/gypp.cpp")
 my2s_replace_once_or_more("${gypp_source}"
  "args.push_back(runtime_archive); args.push_back(\"-lm\");"
  "args.push_back(runtime_archive);"
  "Y++ runtime link")
 my2s_replace_once_or_more("${gypp_source}"
  "if(!compileOnly) args.push_back(\"-lm\");"
  ""
  "Y++ native link")
endif()

if(WIN32 AND TARGET gyy)
 set(gyy_source "${y_source_SOURCE_DIR}/compiler/gyy.c")
 my2s_replace_once_or_more("${gyy_source}"
  "args[a++]=(char*)runtime_archive;args[a++]=\"-lm\";"
  "args[a++]=(char*)runtime_archive;"
  "Y_ runtime link")
endif()
