#!/usr/bin/env python3
"""Inspect direct PE imports of unsigned Windows prototype; no third-party deps.

This is an allow/deny audit aid, NOT malware analysis: LoadLibrary/dynamic
resolution and network behaviour cannot be ruled out from direct imports alone.
"""
import pathlib
import struct
import sys

# PE DLL characteristic bits, verified for the final Windows EXE.
# CFG requires /guard:cf on compiler+linker, ASLR and compatible Windows.
REQUIRED_DLL_CHARACTERISTICS = {
    "high-entropy ASLR": 0x0020,
    "ASLR": 0x0040,
    "DEP/NX": 0x0100,
    "Control Flow Guard": 0x4000,
}

FORBIDDEN_DIRECT_IMPORTS = {
    "winhttp.dll", "wininet.dll", "ws2_32.dll", "mswsock.dll",
    "urlmon.dll", "libcurl.dll",
}


def imports(binary: bytes) -> list[str]:
    if binary[:2] != b"MZ" or len(binary) < 256:
        raise ValueError("Not a PE executable")
    pe_offset = struct.unpack_from("<I", binary, 0x3C)[0]
    if binary[pe_offset:pe_offset + 4] != b"PE\x00\x00":
        raise ValueError("Missing PE signature")
    coff = pe_offset + 4
    machine, sections = struct.unpack_from("<HH", binary, coff)
    optional_size = struct.unpack_from("<H", binary, coff + 16)[0]
    optional = coff + 20
    if machine != 0x8664 or struct.unpack_from("<H", binary, optional)[0] != 0x20B:
        raise ValueError("Not a 64-bit AMD64 PE image")
    if optional_size < 128:
        raise ValueError("PE optional header too short")
    import_rva = struct.unpack_from("<I", binary, optional + 120)[0]
    if not import_rva:
        return []
    section_offset = optional + optional_size
    mapping = []
    for i in range(sections):
        base = section_offset + 40 * i
        virtual_size, virtual_address, raw_size, raw_offset = struct.unpack_from("<IIII", binary, base + 8)
        mapping.append((virtual_address, max(virtual_size, raw_size), raw_offset, raw_size))

    def offset(rva):
        for va, region_size, data_at, raw_size in mapping:
            if va <= rva < va + region_size and rva - va < raw_size:
                return data_at + rva - va
        raise ValueError("Unmapped PE RVA: " + hex(rva))

    names = []
    ptr = offset(import_rva)
    for _ in range(512):
        if ptr + 20 > len(binary):
            raise ValueError("Truncated PE import descriptor")
        descriptor = struct.unpack_from("<IIIII", binary, ptr)
        if descriptor == (0, 0, 0, 0, 0):
            break
        name_at = offset(descriptor[3])
        name_end = binary.find(b"\x00", name_at, min(name_at + 260, len(binary)))
        if name_end < 0:
            raise ValueError("Unterminated PE import name")
        names.append(binary[name_at:name_end].decode("ascii").lower())
        ptr += 20
    else:
        raise ValueError("Too many PE import descriptors")
    return sorted(set(names))


def security_flags(binary: bytes) -> dict[str, bool]:
    if binary[:2] != b"MZ" or len(binary) < 256:
        raise ValueError("Not a PE executable")
    pe_offset = struct.unpack_from("<I", binary, 0x3C)[0]
    if binary[pe_offset:pe_offset + 4] != b"PE\x00\x00":
        raise ValueError("Missing PE signature")
    optional = pe_offset + 24
    if struct.unpack_from("<H", binary, optional)[0] != 0x20B:
        raise ValueError("Expected PE32+ binary")
    dll_flags = struct.unpack_from("<H", binary, optional + 70)[0]
    return {name: bool(dll_flags & bit) for name, bit in REQUIRED_DLL_CHARACTERISTICS.items()}


def main():
    if len(sys.argv) != 2:
        raise SystemExit("Usage: check_pe_imports.py <Windows executable>")
    binary = pathlib.Path(sys.argv[1]).read_bytes()
    libraries = imports(binary)
    print("Direct DLL imports:", ", ".join(libraries) or "(none)")
    bad = sorted(set(libraries) & FORBIDDEN_DIRECT_IMPORTS)
    if bad:
        raise SystemExit("Forbidden direct networking DLL imports: " + ", ".join(bad))
    print("Direct network-import check passed; dynamic calls remain outside this check.")
    mitigations = security_flags(binary)
    print("Windows PE mitigations:", mitigations)
    missing = [name for name, enabled in mitigations.items() if not enabled]
    if missing:
        raise SystemExit("Missing Windows security mitigations: " + ", ".join(missing))


if __name__ == "__main__":
    main()
