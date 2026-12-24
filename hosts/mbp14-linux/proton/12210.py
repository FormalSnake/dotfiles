"""Grand Theft Auto IV: The Complete Edition"""

import ctypes

from protonfixes import util


class Monitor(ctypes.Structure):
    """XRRMonitorInfo"""

    _fields_ = [('name', ctypes.c_ulong)] + [
        (name, ctypes.c_int)
        for name in ('primary', 'automatic', 'noutput', 'x', 'y', 'width', 'height', 'mwidth', 'mheight')
    ] + [('outputs', ctypes.c_void_p)]


def primary_size() -> tuple[int, int]:
    """Size of the primary screen. util.get_resolution() needs xrandr, which the container doesn't have"""
    x11, xrandr = ctypes.CDLL('libX11.so.6'), ctypes.CDLL('libXrandr.so.2')
    x11.XOpenDisplay.restype = ctypes.c_void_p
    x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
    x11.XDefaultRootWindow.restype = ctypes.c_ulong
    x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
    xrandr.XRRGetMonitors.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.POINTER(ctypes.c_int)]
    xrandr.XRRGetMonitors.restype = ctypes.POINTER(Monitor)
    display = x11.XOpenDisplay(None)
    if not display:
        return 0, 0
    count = ctypes.c_int()
    monitors = xrandr.XRRGetMonitors(display, x11.XDefaultRootWindow(display), 1, ctypes.byref(count))
    sizes = [(monitors[i].width, monitors[i].height) for i in range(count.value) if monitors[i].primary]
    x11.XCloseDisplay(display)
    return sizes[0] if sizes else (0, 0)


def main() -> None:
    """Start in the shape of the screen

    Without a saved setting the game takes a 16:10 mode on a 16:9 screen. The mouse then stops at the
    black bars. Next to a scaled screen, Xwayland reports an unscaled one at twice its size.
    """
    width, height = primary_size()
    while height > 2000:
        width, height = width // 2, height // 2
    if height:
        util.append_argument('-width')
        util.append_argument(str(width))
        util.append_argument('-height')
        util.append_argument(str(height))

    # With more than one screen, Wine leaves the pointer free to move off a full-screen game.
    util.regedit_add('HKCU\\Software\\Wine\\X11 Driver', 'GrabFullscreen', 'REG_SZ', 'Y')
