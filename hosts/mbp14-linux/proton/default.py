"""Every game"""

import os
from importlib import import_module

from protonfixes import util

DRIVER = os.path.expanduser('~/.local/share/aurora-proton/driver/aurora_icd.json')


def main() -> None:
    """Use the driver from proton.star. Steam's container already sets this, so user_settings.py can't"""
    if os.path.exists(DRIVER):
        util.set_environment('VK_DRIVER_FILES', DRIVER)
    # Proton skips its own default when there is a local one.
    import_module('protonfixes.gamefixes-steam.default').main()
