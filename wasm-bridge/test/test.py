import json
import threading
from array import array

import numpy as np

from bridge import Bridge, BridgeError, _buffer

lib = Bridge("./MyLib.so")


def invoice(*orders):
    return json.loads(lib.invoice(json.dumps(orders, ensure_ascii=False)))


def raises(kind, message, call, *args):
    try:
        call(*args)
    except kind as error:
        assert message in str(error), error
    else:
        raise AssertionError(f"{message!r} was not raised")


# arrays, used in place
values, average = np.array([10.0, 12, 11, 15, 14]), np.zeros(5)
assert lib.moving_average(values, average, 2) is None
assert average.tolist() == [10, 11, 11.5, 13, 14.5]
plain = array("d", bytes(40))
lib.moving_average(array("d", values), plain, 2)
assert plain.tolist() == average.tolist()
heat = np.array([0, 0, 16, 0, 0], np.float32)
lib.diffuse(heat, 1)
assert heat.tolist() == [0, 4, 8, 4, 0]

# a returned number: rock salt has 6 neighbours at a/2, 12 at a/√2, 8 at a√3/2 and 6 at a
edge, bins = 5.64, np.zeros(12)
halves = np.array([[0, 0, 0], [0, 1, 1], [1, 0, 1], [1, 1, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1], [1, 1, 1]])
assert lib.pair_histogram(halves * edge / 2, np.eye(3) * edge, bins, 6) == edge / 2
assert (bins / 8).tolist() == [0, 0, 0, 0, 0, 6, 0, 12, 0, 8, 0, 6]

# text, and errors, which do not stick
bolt = {"item": "bolt", "quantity": 3, "price": 0.1}
assert invoice(bolt, {"item": "drill", "quantity": 1, "price": 49.99}) == {"lines": 2, "net": 50.29, "tax": 9.56, "total": 59.85}
raises(BridgeError, "ArgumentException: Zoë 🚀: quantity must be at least 1", invoice, bolt | {"item": "Zoë 🚀", "quantity": 0})
raises(BridgeError, "JsonException", lib.invoice, "")
assert invoice(bolt)["lines"] == 1

# what C# would misread is refused
raises(TypeError, "Double* needs items of 8 bytes", lib.moving_average, np.arange(5), average, 2)
raises(TypeError, "Double* needs items of 8 bytes", lib.moving_average, "text", average, 2)
raises(TypeError, "Int32* needs items of 4 bytes", _buffer, np.arange(5, dtype=np.int64), "Int32*")
raises(TypeError, "not C contiguous", lib.moving_average, np.zeros(10)[::2], average, 2)
raises(TypeError, "moving_average takes", lib.moving_average, values, average)
raises(AttributeError, "missing", lambda: lib.missing)
assert _buffer(np.arange(5, dtype=np.int32), "Int32*")[1] == 5


# memory: every text is freed
def resident():
    with open("/proc/self/statm") as file:
        return int(file.read().split()[1]) * 4096


long = bolt | {"item": "x" * 1_000_000, "quantity": 0}
for count in 20, 300:
    before = resident()
    for _ in range(count):
        raises(BridgeError, "quantity", invoice, long)
assert resident() - before < 100e6, f"{resident() - before} bytes leaked"

# threads: each sees its own results and its own errors
wrong = []


def work(n):
    for i in range(2000):
        quantity = n if i % 2 else 0
        try:
            right = invoice({"item": str(n), "quantity": quantity, "price": 1})["net"] == quantity > 0
        except BridgeError as error:
            right = quantity == 0 and f": {n}: " in str(error)
        if not right:
            wrong.append((n, i))


threads = [threading.Thread(target=work, args=[n]) for n in range(1, 9)]
for thread in threads:
    thread.start()
for thread in threads:
    thread.join()
assert not wrong, wrong[:5]
print("ok")
