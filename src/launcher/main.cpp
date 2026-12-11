#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>
#include <utility>
#include <iterator>

namespace fs = std::filesystem;

namespace {
std::wstring quote(const std::wstring& value) {
    if (value.find_first_of(L" \t\n\v\"") == std::wstring::npos) return value;
    std::wstring out = L"\"";
    size_t slashes = 0;
    for (wchar_t c : value) {
        if (c == L'\\') { ++slashes; continue; }
        if (c == L'"') { out.append(slashes * 2 + 1, L'\\'); out += c; }
        else { out.append(slashes, L'\\'); out += c; }
        slashes = 0;
    }
    out.append(slashes * 2, L'\\');
    out += L'"';
    return out;
}

std::string utf8(const std::wstring& value) {
    if (value.empty()) return {};
    int size = WideCharToMultiByte(CP_UTF8, 0, value.data(), static_cast<int>(value.size()), nullptr, 0, nullptr, nullptr);
    std::string result(static_cast<size_t>(size), '\0');
    WideCharToMultiByte(CP_UTF8, 0, value.data(), static_cast<int>(value.size()), result.data(), size, nullptr, nullptr);
    return result;
}

std::string yamlQuote(const std::wstring& value) {
    std::string result = "'";
    for (char c : utf8(value)) {
        result += c;
        if (c == '\'') result += '\'';
    }
    result += '\'';
    return result;
}

void usage() {
    MessageBoxW(nullptr,
        L"MY2S 0.1.0 - native Windows development environment\n\n"
        L"Usage: my2s [shell|edit|build|ypp|y|shay|ishai] [arguments...]\n\n"
        L"  shell              Open portable Tabby with MYSH\n"
        L"  edit [files...]    Open YSEdit\n"
        L"  build [args...]    Run YComp\n"
        L"  ypp [args...]      Run Y++\n"
        L"  y [args...]        Run Y_\n"
        L"  shay [args...]     Run Shay compiler\n"
        L"  ishai [args...]    Run Shay interpreter\n"
        L"  help               Show help",
        L"MY2S Help", MB_OK | MB_ICONINFORMATION);
}

std::pair<std::wstring, bool> getEnv(const wchar_t* name) {
    DWORD size = GetEnvironmentVariableW(name, nullptr, 0);
    std::vector<wchar_t> value(size ? size : 1);
    if (size) GetEnvironmentVariableW(name, value.data(), size);
    return {size ? std::wstring(value.data()) : L"", size != 0};
}

void restoreEnv(const wchar_t* name, const std::pair<std::wstring, bool>& value) {
    SetEnvironmentVariableW(name, value.second ? value.first.c_str() : nullptr);
}

void configureEnvironment(const fs::path& root, const fs::path& bin, const fs::path& home) {
    auto toolchain = root / L"toolchain" / L"bin";
    auto tools = root / L"runtime" / L"tools";
    std::vector<fs::path> entries{
        bin,
        toolchain,
        tools / L"git" / L"cmd",
        tools / L"git" / L"bin",
        tools / L"cmake" / L"bin",
        tools / L"make" / L"bin",
        tools / L"gcc" / L"bin"
    };
    std::wstring path;
    for (const auto& entry : entries) {
        if (!fs::exists(entry)) continue;
        if (!path.empty()) path += L";";
        path += entry.wstring();
    }
    auto oldPath = getEnv(L"PATH").first;
    if (!oldPath.empty()) path += L";" + oldPath;
    SetEnvironmentVariableW(L"PATH", path.c_str());
    SetEnvironmentVariableW(L"HOME", home.c_str());
    SetEnvironmentVariableW(L"USERPROFILE", home.c_str());
    SetEnvironmentVariableW(L"MY2S_HOME", home.c_str());

    auto shay = root / L"share" / L"shay" / L"siil";
    auto yArchive = root / L"ylib" / L"runtime" / L"libyruntime.a";
    auto yInclude = root / L"include" / L"y_";
    auto yppArchive = root / L"ylib" / L"runtime" / L"libypp_runtime.a";
    if (fs::exists(shay)) SetEnvironmentVariableW(L"SHAY_STDLIB", shay.c_str());
    if (fs::exists(yArchive)) SetEnvironmentVariableW(L"Y_RUNTIME_ARCHIVE", yArchive.c_str());
    if (fs::exists(yInclude)) SetEnvironmentVariableW(L"Y_RUNTIME_INCLUDE_DIR", yInclude.c_str());
    if (fs::exists(yppArchive)) SetEnvironmentVariableW(L"GYPP_RUNTIME_LIBRARY", yppArchive.c_str());
}

int launch(const fs::path& exe, const std::vector<std::wstring>& args, const fs::path& root) {
    if (!fs::exists(exe)) {
        std::wcerr << L"my2s: required executable not found: " << exe.wstring() << L"\n";
        return 127;
    }
    std::wstring command = quote(exe.wstring());
    for (const auto& arg : args) command += L" " + quote(arg);
    std::vector<wchar_t> mutableCommand(command.begin(), command.end());
    mutableCommand.push_back(L'\0');

    auto oldPath = getEnv(L"PATH");
    auto oldShay = getEnv(L"SHAY_STDLIB");
    auto oldYArchive = getEnv(L"Y_RUNTIME_ARCHIVE");
    auto oldYInclude = getEnv(L"Y_RUNTIME_INCLUDE_DIR");
    auto oldYpp = getEnv(L"GYPP_RUNTIME_LIBRARY");
    auto oldHome = getEnv(L"HOME");
    auto oldUserProfile = getEnv(L"USERPROFILE");
    auto oldMy2sHome = getEnv(L"MY2S_HOME");
    auto bin = root / L"bin";
    auto home = root / L"home" / L"default";
    std::error_code ec;
    fs::create_directories(home, ec);
    configureEnvironment(root, bin, home);

    STARTUPINFOW startup{};
    startup.cb = sizeof(startup);
    PROCESS_INFORMATION process{};
    BOOL started = CreateProcessW(exe.c_str(), mutableCommand.data(), nullptr, nullptr, TRUE, 0, nullptr, nullptr, &startup, &process);
    DWORD error = started ? 0 : GetLastError();

    restoreEnv(L"PATH", oldPath);
    restoreEnv(L"SHAY_STDLIB", oldShay);
    restoreEnv(L"Y_RUNTIME_ARCHIVE", oldYArchive);
    restoreEnv(L"Y_RUNTIME_INCLUDE_DIR", oldYInclude);
    restoreEnv(L"GYPP_RUNTIME_LIBRARY", oldYpp);
    restoreEnv(L"HOME", oldHome);
    restoreEnv(L"USERPROFILE", oldUserProfile);
    restoreEnv(L"MY2S_HOME", oldMy2sHome);

    if (!started) {
        std::wcerr << L"my2s: CreateProcessW failed (" << error << L")\n";
        return 126;
    }
    WaitForSingleObject(process.hProcess, INFINITE);
    DWORD code = 1;
    GetExitCodeProcess(process.hProcess, &code);
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
    return static_cast<int>(code);
}

int openTabby(const fs::path& root) {
    const auto terminal = root / L"terminal";
    const auto tabby = terminal / L"Tabby.exe";
    const auto data = terminal / L"data";
    const auto bin = root / L"bin";
    if (!fs::exists(tabby)) {
        MessageBoxW(nullptr, L"MY2S could not find its bundled Tabby terminal. Rebuild or reinstall the complete MY2S package.",
                    L"MY2S - Missing Tabby", MB_OK | MB_ICONERROR);
        return 127;
    }

    wchar_t userName[256]{};
    DWORD userNameSize = static_cast<DWORD>(std::size(userName));
    if (!GetUserNameW(userName, &userNameSize) || userName[0] == L'\0') wcscpy_s(userName, L"default");
    const auto home = root / L"home" / userName;
    std::error_code ec;
    fs::create_directories(home, ec);
    fs::create_directories(data, ec);
    if (ec) {
        std::wcerr << L"my2s: cannot create MY2S user directories.\n";
        return 1;
    }

    const auto config = data / L"config.yaml";
    std::ofstream out(config, std::ios::binary | std::ios::trunc);
    if (!out) {
        std::wcerr << L"my2s: cannot write Tabby configuration: " << config.wstring() << L"\n";
        return 1;
    }
    out << "version: 1\n"
        << "enableWelcomeTab: false\n"
        << "recoverTabs: false\n"
        << "enableAutomaticUpdates: false\n"
        << "terminal:\n"
        << "  profile: my2s-mysh\n"
        << "  showBuiltinProfiles: false\n"
        << "profiles:\n"
        << "  - id: my2s-mysh\n"
        << "    type: local\n"
        << "    name: MYSH\n"
        << "    icon: fas fa-terminal\n"
        << "    options:\n"
        << "      command: " << yamlQuote((bin / L"mysh.exe").wstring()) << "\n"
        << "      args: []\n"
        << "      cwd: " << yamlQuote(home.wstring()) << "\n"
        << "      env:\n"
        << "        HOME: " << yamlQuote(home.wstring()) << "\n"
        << "        USERPROFILE: " << yamlQuote(home.wstring()) << "\n"
        << "        MY2S_HOME: " << yamlQuote(home.wstring()) << "\n";
    out.close();

    auto oldConfig = getEnv(L"TABBY_CONFIG_DIRECTORY");
    auto oldPath = getEnv(L"PATH");
    auto oldHome = getEnv(L"HOME");
    auto oldUserProfile = getEnv(L"USERPROFILE");
    auto oldMy2sHome = getEnv(L"MY2S_HOME");
    configureEnvironment(root, bin, home);
    SetEnvironmentVariableW(L"TABBY_CONFIG_DIRECTORY", data.c_str());

    std::wstring command = quote(tabby.wstring());
    std::vector<wchar_t> mutableCommand(command.begin(), command.end());
    mutableCommand.push_back(L'\0');
    STARTUPINFOW startup{};
    startup.cb = sizeof(startup);
    PROCESS_INFORMATION process{};
    BOOL started = CreateProcessW(tabby.c_str(), mutableCommand.data(), nullptr, nullptr, TRUE, 0, nullptr,
                                  terminal.c_str(), &startup, &process);
    DWORD error = started ? 0 : GetLastError();

    restoreEnv(L"TABBY_CONFIG_DIRECTORY", oldConfig);
    restoreEnv(L"PATH", oldPath);
    restoreEnv(L"HOME", oldHome);
    restoreEnv(L"USERPROFILE", oldUserProfile);
    restoreEnv(L"MY2S_HOME", oldMy2sHome);

    if (!started) {
        std::wcerr << L"my2s: could not start Tabby (" << error << L")\n";
        return 126;
    }
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
    return 0;
}
}

int WINAPI WinMain(HINSTANCE, HINSTANCE, LPSTR, int) {
    int parsedArgc = 0;
    wchar_t** parsedArgv = CommandLineToArgvW(GetCommandLineW(), &parsedArgc);
    if (!parsedArgv) return 2;
    const fs::path executable = parsedArgv[0];
    const fs::path executableDir = executable.parent_path();
    const fs::path bin = fs::exists(executableDir / L"bin" / L"mysh.exe") ? executableDir / L"bin" : executableDir;
    const fs::path root = bin.parent_path();

    std::wstring command = parsedArgc > 1 ? parsedArgv[1] : L"shell";
    int first = parsedArgc > 1 ? 2 : 1;
    if (command == L"help" || command == L"--help" || command == L"-h") {
        usage();
        LocalFree(parsedArgv);
        return 0;
    }
    if (command == L"shell") {
        int result = openTabby(root);
        LocalFree(parsedArgv);
        return result;
    }

    std::wstring tool;
    if (command == L"edit") tool = L"ysedit.exe";
    else if (command == L"build") tool = L"ycomp.exe";
    else if (command == L"ypp") tool = L"gy++.exe";
    else if (command == L"y") tool = L"gyy.exe";
    else if (command == L"shay") tool = L"shlang.exe";
    else if (command == L"ishai") tool = L"ishai.exe";
    else {
        std::wcerr << L"my2s: unknown command " << command << L"\n";
        usage();
        LocalFree(parsedArgv);
        return 2;
    }

    std::vector<std::wstring> args;
    for (int i = first; i < parsedArgc; ++i) args.emplace_back(parsedArgv[i]);
    if (command == L"edit") {
        // YSEdit initializes its user configuration on first launch.
    }
    const int result = launch(bin / tool, args, root);
    LocalFree(parsedArgv);
    return result;
}
