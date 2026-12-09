"""Run Pregnancy's Lua tests with the installed inZOI ModKit runtime."""

import argparse
import ctypes
import json
from pathlib import Path
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]
WORKSPACE = ROOT / "workspace" / "lua"


def bind(lua):
    lua.luaL_newstate.restype = ctypes.c_void_p
    lua.luaL_openlibs.argtypes = [ctypes.c_void_p]
    lua.luaL_loadstring.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
    lua.lua_pcallk.argtypes = [
        ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int,
        ctypes.c_longlong, ctypes.c_void_p,
    ]
    lua.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
    lua.lua_tolstring.restype = ctypes.c_char_p
    lua.lua_close.argtypes = [ctypes.c_void_p]


def run_test(lua, path):
    source_pattern = json.dumps((WORKSPACE / "B2" / "?.lua").as_posix(), ensure_ascii=False)
    script_path = json.dumps(path.as_posix(), ensure_ascii=False)
    code = f"package.path = {source_pattern} .. ';' .. package.path\ndofile({script_path})"
    state = lua.luaL_newstate()
    if not state:
        raise RuntimeError("Could not create a Lua state")
    try:
        lua.luaL_openlibs(state)
        status = lua.luaL_loadstring(state, code.encode("utf-8"))
        if status == 0:
            status = lua.lua_pcallk(state, 0, 0, 0, 0, None)
        if status:
            error = lua.lua_tolstring(state, -1, None)
            raise RuntimeError(f"{path.name}: {(error or b'Lua test failed').decode('utf-8')}")
    finally:
        lua.lua_close(state)
    print(f"PASS {path.relative_to(ROOT).as_posix()}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--modkit-root", type=Path, required=True)
    options = parser.parse_args()
    subprocess.run([sys.executable, str(ROOT / "tools/sync_speech_timing.py"), "--check"], check=True)
    dll = options.modkit_root.resolve() / "inZOIModKit" / "Binaries" / "Win64" / "Lua.dll"
    if not dll.is_file():
        parser.error(f"ModKit Lua runtime does not exist at {dll}")
    lua = ctypes.CDLL(str(dll))
    bind(lua)
    for path in sorted((ROOT / "tests").glob("*.lua")):
        run_test(lua, path)


if __name__ == "__main__":
    main()
