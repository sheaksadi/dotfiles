#!/usr/bin/env python3
"""One left click at the cursor through a short-lived uinput mouse (for
hypr-recover.sh; needs write access to /dev/uinput, which the logged-in user has)."""
import fcntl
import os
import struct
import time

fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
fcntl.ioctl(fd, 0x40045564, 1)       # UI_SET_EVBIT EV_KEY
fcntl.ioctl(fd, 0x40045565, 0x110)   # UI_SET_KEYBIT BTN_LEFT
fcntl.ioctl(fd, 0x40045564, 2)       # UI_SET_EVBIT EV_REL
fcntl.ioctl(fd, 0x40045566, 0)       # REL_X
fcntl.ioctl(fd, 0x40045566, 1)       # REL_Y
os.write(fd, struct.pack("80sHHHHI", b"hypr-recover-click", 3, 1, 1, 1, 0) + b"\0" * (256 * 4))
fcntl.ioctl(fd, 0x5501)              # UI_DEV_CREATE
time.sleep(1.5)                      # libinput picks the device up


def ev(t, c, v):
    os.write(fd, struct.pack("llHHi", 0, 0, t, c, v))


ev(1, 0x110, 1); ev(0, 0, 0); time.sleep(0.08)
ev(1, 0x110, 0); ev(0, 0, 0); time.sleep(0.5)
fcntl.ioctl(fd, 0x5502)              # UI_DEV_DESTROY
os.close(fd)
