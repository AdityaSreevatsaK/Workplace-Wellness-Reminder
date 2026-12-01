#include <windows.h>
#include <string>
#include <iostream>
#include "resource.h"

int wmain(int argc, wchar_t* argv[]) {
    if (argc != 2) return 2;
    const HMODULE binary = LoadLibraryExW(argv[1], nullptr, LOAD_LIBRARY_AS_DATAFILE);
    if (!binary) {
        std::wcerr << L"Unable to load executable resources: " << GetLastError() << L"\n";
        return 1;
    }
    const HRSRC icon = FindResourceW(binary, MAKEINTRESOURCEW(IDI_WELLNESS_APP), RT_GROUP_ICON);
    const HRSRC version = FindResourceW(binary, MAKEINTRESOURCEW(1), RT_VERSION);
    const HRSRC manifest = FindResourceW(binary, MAKEINTRESOURCEW(1), MAKEINTRESOURCEW(24));
    if (!icon || !version || !manifest) {
        std::cerr << "Missing icon, version or manifest resource.\n";
        FreeLibrary(binary);
        return 1;
    }
    const DWORD length = SizeofResource(binary, manifest);
    const HGLOBAL loaded = LoadResource(binary, manifest);
    const auto* start = loaded ? static_cast<const char*>(LockResource(loaded)) : nullptr;
    bool valid = false;
    if (start && length) {
        const std::string xml(start, start + length);
        valid = xml.find("requestedExecutionLevel") != std::string::npos &&
                xml.find("level=\"asInvoker\"") != std::string::npos &&
                xml.find("uiAccess=\"false\"") != std::string::npos;
    }
    FreeLibrary(binary);
    if (!valid) {
        std::cerr << "Missing asInvoker standard-user manifest.\n";
        return 1;
    }
    std::cout << "Executable icon, VERSIONINFO and asInvoker manifest verified.\n";
    return 0;
}
