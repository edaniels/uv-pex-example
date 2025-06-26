from rich.pretty import pprint


def hello() -> None:
    pprint(["Hello from foo!", 123, True])
