"""Calls the exports of any native library built with Bridge.cs: Bridge(path).name(*args)."""

import ctypes

_NUMBERS = {"Void": None, "Int32": ctypes.c_int32, "Int64": ctypes.c_int64, "Single": ctypes.c_float, "Double": ctypes.c_double}
_ITEMS = {"Byte*": ("Bbc", 1), "Int32*": ("il", 4), "Single*": ("f", 4), "Double*": ("d", 8)}   # formats and size


class BridgeError(Exception):
    """A C# exception."""


class Bridge:
    def __init__(self, path):
        self._library = ctypes.CDLL(str(path))
        self._library.bridge_free.argtypes = [ctypes.c_void_p]
        self._library.bridge_error.restype = self._library.bridge_signatures.restype = ctypes.c_int64
        for line in self._take(self._library.bridge_signatures()).splitlines():
            name, result, *parameters = line.split()
            setattr(self, name, self._export(name, result, parameters))

    def _take(self, address):
        """Owned text, an int length and its bytes -> str."""
        length = ctypes.c_int32.from_address(address).value
        text = ctypes.string_at(address + 4, length).decode()
        self._library.bridge_free(address)
        return text

    def _export(self, name, result, parameters):
        function = self._library[name]
        function.restype = _NUMBERS[result]
        function.argtypes = [ctypes.c_void_p if p.endswith("*") else _NUMBERS[p] for p in parameters]

        def call(*args):
            flat = []
            for arg in args:
                parameter = parameters[len(flat)] if len(flat) < len(parameters) else ""
                flat += _buffer(arg, parameter) if parameter.endswith("*") else [arg]
            if len(flat) != len(parameters):
                raise TypeError(f"{name} takes ({', '.join(parameters)})")
            value = function(*flat)
            if error := self._library.bridge_error():
                raise BridgeError(self._take(error))
            return self._take(value) if result == "Int64" else value

        return call


def _buffer(arg, pointer):
    """What C# sees as (T* data, int length), without copying: text, bytes, an array or a NumPy array."""
    if isinstance(arg, str):
        arg = arg.encode()
    view, (formats, size) = memoryview(arg), _ITEMS[pointer]
    if view.format not in formats or view.itemsize != size:
        raise TypeError(f"{pointer} needs items of {size} bytes and type {formats[0]!r}, not {view.itemsize} and {view.format!r}")
    data = arg if isinstance(arg, bytes) else ctypes.byref((ctypes.c_char * view.nbytes).from_buffer(arg))
    return data, view.nbytes // size
