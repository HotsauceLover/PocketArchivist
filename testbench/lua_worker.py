"""Run each test with a fresh Lua 5.1 interpreter in a subprocess."""
import sys
from lupa.lua51 import LuaRuntime

lua = LuaRuntime()
if sys.argv[1] == "syntax":
    lua.eval("function(path) assert(loadfile(path)) end")(sys.argv[2])
elif sys.argv[1] == "run":
    lua.eval("dofile")(sys.argv[2])
else:
    raise ValueError("Unknown mode")
