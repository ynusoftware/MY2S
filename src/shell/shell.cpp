#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include "my2s/shell.hpp"
#include "my2s/parser.hpp"
#include "my2s/editor.hpp"
#include <iostream>
#include <algorithm>
#include <vector>
#include <cwctype>

namespace my2s {
std::wstring Shell::expand(const std::wstring& in) const {
    std::wstring out;
    for (size_t i = 0; i < in.size();) {
        if (in[i] == L'%') {
            auto end = in.find(L'%', i + 1);
            if (end != std::wstring::npos) {
                out += environment_.get(in.substr(i + 1, end - i - 1));
                i = end + 1;
                continue;
            }
        }
        out += in[i++];
    }
    return out;
}

void Shell::execute_line(const std::wstring& line) {
    ParsedCommand c;
    std::wstring error;
    if (!parse_command_line(line, c, error)) {
        std::wcerr << L"mysh: " << error << L"\n";
        last_exit_code_ = 2;
        return;
    }
    if (c.name.empty()) return;
    for (auto& a : c.arguments) a = expand(a);

    if (c.name == L"edit") prepare_editor_configuration();
    if (c.name == L"exit") {
        running_ = false;
        if (!c.arguments.empty()) try { last_exit_code_ = std::stoi(c.arguments[0]); } catch (...) { last_exit_code_ = 2; }
        return;
    }
    if (c.name == L"echo") {
        for (size_t i = 0; i < c.arguments.size(); ++i) std::wcout << (i ? L" " : L"") << c.arguments[i];
        std::wcout << L"\n";
        last_exit_code_ = 0;
        return;
    }
    if (c.name == L"pwd") {
        std::wcout << paths_.current_directory().wstring() << L"\n";
        last_exit_code_ = 0;
        return;
    }
    if (c.name == L"ls" || c.name == L"dir") {
        bool showHidden = false;
        std::vector<std::wstring> targets;
        for (const auto& arg : c.arguments) {
            if (arg == L"-a" || arg == L"--all") showHidden = true;
            else targets.push_back(arg);
        }
        if (targets.empty()) targets.push_back(L".");
        bool failed = false;
        for (const auto& target : targets) {
            std::error_code ec;
            std::filesystem::path path(target);
            if (!std::filesystem::exists(path, ec)) {
                std::wcerr << L"mysh: ls: cannot access " << target << L"\n";
                failed = true;
                continue;
            }
            if (!std::filesystem::is_directory(path, ec)) {
                std::wcout << path.filename().wstring() << L"\n";
                continue;
            }
            std::vector<std::filesystem::directory_entry> entries;
            for (std::filesystem::directory_iterator it(path, ec), end; !ec && it != end; it.increment(ec)) {
                const auto name = it->path().filename().wstring();
                if (!showHidden && !name.empty() && name.front() == L'.') continue;
                entries.push_back(*it);
            }
            if (ec) {
                std::wcerr << L"mysh: ls: cannot read " << target << L"\n";
                failed = true;
                continue;
            }
            std::sort(entries.begin(), entries.end(), [](const auto& a, const auto& b) {
                auto left = a.path().filename().wstring();
                auto right = b.path().filename().wstring();
                std::transform(left.begin(), left.end(), left.begin(), [](wchar_t ch) { return static_cast<wchar_t>(std::towlower(ch)); });
                std::transform(right.begin(), right.end(), right.begin(), [](wchar_t ch) { return static_cast<wchar_t>(std::towlower(ch)); });
                return left < right;
            });
            for (const auto& entry : entries) {
                const auto name = entry.path().filename().wstring();
                const bool directory = entry.is_directory(ec);
                std::wcout << name << (directory ? L"/" : L"") << L"\n";
            }
        }
        last_exit_code_ = failed ? 1 : 0;
        return;
    }
    if (c.name == L"cd") {
        std::wstring p = c.arguments.empty() ? environment_.get(L"MY2S_HOME") : c.arguments[0];
        if (!paths_.change_directory(p)) {
            std::wcerr << L"mysh: cd: cannot access " << p << L"\n";
            last_exit_code_ = 1;
        } else last_exit_code_ = 0;
        return;
    }
    if (c.name == L"set") {
        if (c.arguments.empty()) {
            for (const auto& v : environment_.all()) std::wcout << v.first << L"=" << v.second << L"\n";
        } else {
            auto s = c.arguments[0].find(L'=');
            if (s == std::wstring::npos) {
                std::wcerr << L"usage: set NAME=VALUE\n";
                last_exit_code_ = 2;
                return;
            }
            environment_.set(c.arguments[0].substr(0, s), c.arguments[0].substr(s + 1));
        }
        last_exit_code_ = 0;
        return;
    }
    if (c.name == L"unset") {
        if (c.arguments.empty()) {
            std::wcerr << L"usage: unset NAME\n";
            last_exit_code_ = 2;
        } else {
            environment_.unset(c.arguments[0]);
            last_exit_code_ = 0;
        }
        return;
    }
    if (c.name == L"clear") {
        std::wcout << L"\x1b[2J\x1b[H";
        last_exit_code_ = 0;
        return;
    }
    if (c.name == L"which") {
        if (c.arguments.empty()) {
            std::wcerr << L"usage: which COMMAND\n";
            last_exit_code_ = 2;
            return;
        }
        std::wstring n = c.arguments[0];
        if (n.find(L'.') == std::wstring::npos) n += L".exe";
        auto p = paths_.resolve(n);
        if (p) {
            std::wcout << p->wstring() << L"\n";
            last_exit_code_ = 0;
        } else {
            std::wcerr << L"mysh: command not found: " << c.arguments[0] << L"\n";
            last_exit_code_ = 1;
        }
        return;
    }
    if (c.name == L"help") {
        std::wcout << L"MYSH built-ins: cd pwd ls dir echo set unset clear which help exit\n"
                   << L"MY2S tools: edit build ypp y shay ishai\n";
        last_exit_code_ = 0;
        return;
    }

    std::wstring exe;
    if (c.name == L"edit") exe = L"ysedit.exe";
    else if (c.name == L"build") exe = L"ycomp.exe";
    else if (c.name == L"ypp") exe = L"gy++.exe";
    else if (c.name == L"y") exe = L"gyy.exe";
    else if (c.name == L"shay") exe = L"shlang.exe";
    else if (c.name == L"ishai") exe = L"ishai.exe";
    else exe = c.name;
    if (exe.find(L'.') == std::wstring::npos) exe += L".exe";

    auto resolved = paths_.resolve(exe);
    if (!resolved) {
        std::wstring module(32768, L'\0');
        DWORD len = GetModuleFileNameW(nullptr, module.data(), static_cast<DWORD>(module.size()));
        if (len && len < module.size()) {
            module.resize(len);
            auto sibling = std::filesystem::path(module).parent_path() / exe;
            if (std::filesystem::exists(sibling)) resolved = sibling;
        }
    }
    if (!resolved) {
        std::wcerr << L"mysh: command not found: " << c.name << L"\n";
        last_exit_code_ = 127;
        return;
    }
    auto result = processes_.execute(resolved->wstring(), c.arguments);
    last_exit_code_ = static_cast<int>(result.exit_code);
    if (result.error) std::wcerr << L"mysh: process launch failed (" << result.error << L")\n";
}

int Shell::run() {
    std::wstring module(32768, L'\0');
    DWORD length = GetModuleFileNameW(nullptr, module.data(), static_cast<DWORD>(module.size()));
    if (length && length < module.size()) {
        module.resize(length);
        auto bin = std::filesystem::path(module).parent_path();
        auto root = bin.parent_path();
        auto toolchainBin = root / L"toolchain" / L"bin";
        auto tools = root / L"runtime" / L"tools";
        std::wstring searchPath = bin.wstring() + L";";
        for (const auto& entry : {
            toolchainBin,
            tools / L"git" / L"cmd",
            tools / L"git" / L"bin",
            tools / L"cmake" / L"bin",
            tools / L"make" / L"bin",
            tools / L"gcc" / L"bin"
        }) {
            if (std::filesystem::exists(entry)) searchPath += entry.wstring() + L";";
        }
        searchPath += environment_.get(L"PATH");
        environment_.set(L"PATH", searchPath);
        environment_.set(L"EDITOR", (bin / L"ysedit.exe").wstring());
    }

    while (running_) {
        auto current = paths_.current_directory().wstring();
        auto home = environment_.get(L"MY2S_HOME");
        if (home.empty()) home = environment_.get(L"USERPROFILE");
        if (!home.empty() && current.compare(0, home.size(), home) == 0 &&
            (current.size() == home.size() || current[home.size()] == L'\\' || current[home.size()] == L'/')) {
            current = L"~" + current.substr(home.size());
        }
        std::replace(current.begin(), current.end(), L'\\', L'/');
        auto user = environment_.get(L"USERNAME");
        if (user.empty()) user = L"user";
        std::wcout << user << L"@MY2S " << current << L" $ ";
        std::wstring line;
        if (!std::getline(std::wcin, line)) break;
        execute_line(line);
    }
    return last_exit_code_;
}
}
