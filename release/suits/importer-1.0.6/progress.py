"""One line that says how far a long step is, for the window of the setup that started it."""
import os


def tell(text):
    path = os.environ.get("CHARACTERSWAP_PROGRESS")
    if path:
        try:
            with open(path, "w", encoding="utf-8") as f:
                f.write(text)
        except OSError:
            pass
