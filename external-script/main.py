from bar.speak import hello


def main() -> None:
    print("Hello from external-script!")
    hello()


if __name__ == "__main__":
    main()
