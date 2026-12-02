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
    const HRSRC water = FindResourceW(binary, MAKEINTRESOURCEW(IDI_WELLNESS_WATER), RT_GROUP_ICON);
    const HRSRC movement = FindResourceW(binary, MAKEINTRESOURCEW(IDI_WELLNESS_MOVEMENT), RT_GROUP_ICON);
    const HRSRC version = FindResourceW(binary, MAKEINTRESOURCEW(1), RT_VERSION);
    const HRSRC manifest = FindResourceW(binary, MAKEINTRESOURCEW(1), MAKEINTRESOURCEW(24));
    if (!icon || !water || !movement || !version || !manifest) {
        std::cerr << "Missing icon, version or manifest resource.\n";
        FreeLibrary(binary);
        return 1;
    }
    // The artwork is compiled INTO the EXE, not loaded from external files.
    // Confirm that both reminder groups provide a 32px balloon-title icon.
    const auto has32pxIcon = [binary](HRSRC group) {
        const auto length = SizeofResource(binary, group);
        const HGLOBAL handle = LoadResource(binary, group);
        const auto* bytes = handle
            ? static_cast<const unsigned char*>(LockResource(handle)) : nullptr;
        if (!bytes || length < 6 || bytes[0] || bytes[1] || bytes[2] != 1 || bytes[3])
            return false;
        const unsigned count = static_cast<unsigned>(bytes[4]) |
                               (static_cast<unsigned>(bytes[5]) << 8);
        if (count < 3 || length < 6U + 14U * count) return false;
        for (unsigned i = 0; i < count; ++i) {
            const unsigned char* entry = bytes + 6U + i * 14U;
            if (entry[0] == 32 && entry[1] == 32) return true;
        }
        return false;
    };
    if (!has32pxIcon(water) || !has32pxIcon(movement)) {
        std::cerr << "Missing 32px water or movement resource icon.\n";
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
    std::cout << "Application, water and movement icon resources, VERSIONINFO and asInvoker manifest verified.\n";
    return 0;
}
