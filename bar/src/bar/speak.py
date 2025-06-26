from foo.speak import hello as foo_hello
from rich.pretty import pprint
from cv2 import FAST_FEATURE_DETECTOR_THRESHOLD


def hello() -> None:
    _ = FAST_FEATURE_DETECTOR_THRESHOLD
    foo_hello()
    pprint(["Hello from bar!", 456, False])
