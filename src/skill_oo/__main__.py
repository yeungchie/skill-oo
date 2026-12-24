import os


def _load_path():
    package_dir = os.path.dirname(os.path.abspath(__file__))
    candidate = os.path.join(package_dir, "load.il")
    if os.path.isfile(candidate):
        return candidate
    return os.path.join(os.path.dirname(os.path.dirname(package_dir)), "load.il")


def main():
    path = _load_path().replace("\\", "/").replace('"', '\\"')
    print('load("' + path + '")')


if __name__ == "__main__":
    main()
