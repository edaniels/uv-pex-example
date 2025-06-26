"""Bar."""


def main():
    # Only import when we are called so as to not have a duplicate import elsewhere.
    # e.g. running foo.speak as a module.
    from .speak import hello

    hello()


if __name__ == "__main__":
    main()
