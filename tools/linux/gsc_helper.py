"""The autotest's helper on Linux: another program with one window that shows the test pattern (demo_pattern in scr_gsc_demo). The game
writes "<n> <command> end" into gmscreencapture_autotest_req.txt in its save folder, this answers "<n> ok ... end" in ..._res.txt.
Needs python3-gi and GTK 3.   GDK_BACKEND=x11 python3 gsc_helper.py [--save folder] [--minutes 10]"""
import argparse, ctypes, os, time
import gi
gi.require_version('Gtk', '3.0')
gi.require_version('Gdk', '3.0')
gi.require_version('GdkX11', '3.0')
from gi.repository import Gdk, GdkX11, GLib, Gtk

A = argparse.ArgumentParser()
A.add_argument('--save', default=os.path.expanduser('~/.config/GMScreenCapture'))
A.add_argument('--minutes', type=float, default=10)
A.add_argument('--show', nargs=2, type=int, metavar=('W', 'H'), help='only show the window in this size')
A.add_argument('--portal', action='store_true', help='also be a made-up desktop portal (fake_portal.py)')
A = A.parse_args()
REQ, RES = (os.path.join(A.save, f'gmscreencapture_autotest_{n}.txt') for n in ('req', 'res'))
SWATCHES = [0xc86432, 0x0a141e, 0xfaf0e6, 0x8000ff, 0x008080, 0xff8000, 0x404040, 0x010203]


class Screen:
    """Draws with Xlib itself: GTK's own way needs python3-gi-cairo, which many systems don't have"""
    def __init__(self):
        self.x, p, u, i = ctypes.CDLL('libX11.so.6'), ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int
        for name, back, args in (('XOpenDisplay', p, [p]), ('XCreatePixmap', u, [p, u, i, i, i]), ('XCreateGC', p, [p, u, u, p]), ('XFreeGC', i, [p, p]),
                                 ('XFreePixmap', i, [p, u]), ('XSetForeground', i, [p, p, u]), ('XFillRectangle', i, [p, u, p, i, i, i, i]),
                                 ('XCopyArea', i, [p, u, u, p, i, i, i, i, i, i]), ('XSync', i, [p, i])):
            f = getattr(self.x, name)
            f.restype, f.argtypes = back, args
        self.d = self.x.XOpenDisplay(None)

    def show(self, window, w, h, paint):  # whole pictures only: nobody sees a half-drawn one
        x, d, to = self.x, self.d, window.get_xid()
        pix = x.XCreatePixmap(d, to, w, h, window.get_visual().get_depth())
        gc = x.XCreateGC(d, pix, 0, None)

        def box(bx, by, bw, bh, rgb):
            x.XSetForeground(d, gc, 0xff000000 | rgb)
            x.XFillRectangle(d, pix, gc, bx, by, bw, bh)
        paint(box, w, h)
        x.XCopyArea(d, pix, to, gc, 0, 0, w, h, 0, 0)
        x.XFreeGC(d, gc)
        x.XFreePixmap(d, pix)
        x.XSync(d, 0)


class Pattern(Gtk.Window):
    def __init__(self):
        super().__init__(title='GMScreenCapture pattern')
        self.set_accept_focus(False)
        self.set_app_paintable(True)
        self.count, self.before = 0, None

    def paint(self, box, w, h):
        box(0, 0, w, h, 0x808080)
        for x, y, rgb in ((0, 0, 0xff0000), (w - 40, 0, 0x00ff00), (0, h - 40, 0x0000ff), (w - 40, h - 40, 0xffff00)):
            box(x, y, 40, 40, rgb)
        for i in range(16):
            box(60 + i * 16, 60, 16, 20, i * 17 * 0x010101)
        for i, rgb in enumerate(SWATCHES):
            box(60 + i * 16, 90, 16, 20, rgb)
        for i in range(64):
            box(60 + i, 120, 1, 20, 0 if i % 2 else 0xffffff)
        for i in range(16):
            box(60 + i * 12, 150, 12, 16, 0xffffff if self.count >> i & 1 else 0)

    def tick(self):
        self.count += 1
        if self.get_visible():
            screen.show(self.get_window(), self.get_allocated_width(), self.get_allocated_height(), self.paint)

    def back(self):  # from the taskbar, like a person does it: deiconify() alone does nothing on some desktops
        if self.get_window().get_state() & Gdk.WindowState.ICONIFIED:
            self.set_accept_focus(True)
            self.present_with_time(GdkX11.x11_get_server_time(self.get_window()))

    def place(self):
        _, x, y = self.get_window().get_origin()
        at = f'{x} {y} {self.get_allocated_width()} {self.get_allocated_height()}'
        return f'ok {at} {at}'  # the extension's picture has no title bar here

    def run(self, p):
        pointer = Gdk.Display.get_default().get_default_seat().get_pointer()
        if p[0] == 'ping':
            return 'ok'
        if p[0] in ('show', 'frame'):
            self.unfullscreen()
            self.set_decorated(p[0] == 'frame')
            self.show_all()
            self.back()
            self.resize(int(p[3]), int(p[4]))
            self.move(int(p[1]), int(p[2]))
            pump(700)
            return self.place()
        if p[0] == 'fill':
            self.fullscreen()
            pump(900)
            return self.place()
        if p[0] == 'front':
            self.set_keep_above(True)
            self.get_window().raise_()
            pump(300)
        elif p[0] == 'minimise':
            self.iconify()
            pump(600)
        elif p[0] == 'restore':
            self.back()
            pump(600)
        elif p[0] == 'close':
            self.destroy()
            pump(200)
        elif p[0] == 'pointer':
            if p[1] == 'back':
                if self.before:
                    pointer.warp(*self.before)
                self.before = None
                self.set_keep_above(False)
                pump(100)
                return 'ok'
            self.set_keep_above(True)
            self.before = self.before or pointer.get_position()
            _, x, y = self.get_window().get_origin()
            pointer.warp(self.before[0], x + int(p[1]), y + int(p[2]))
            pump(400)
            return 'ok shown'
        elif portal and p[0] == 'pick':
            return portal.pick(self.get_allocated_width(), self.get_allocated_height(), pump)
        elif portal and p[0] in ('cancel', 'hangup'):
            return getattr(portal, p[0])()
        else:
            return 'no'
        return 'ok'


def pump(ms):
    end = time.monotonic() + ms / 1000
    while time.monotonic() < end:
        if win.get_window() and win.get_visible():
            win.tick()
        while Gtk.events_pending():
            Gtk.main_iteration()
        time.sleep(0.014)


os.makedirs(A.save, exist_ok=True)
screen = Screen()
portal = None
if A.portal:
    from fake_portal import Portal
    portal = Portal(lambda box, w, h: win.paint(box, w, h))
win, last, start, n = Pattern(), '', time.monotonic(), 0
open_ = True
if A.show:
    print(win.run(['show', '60', '60', *map(str, A.show)]), flush=True)
while time.monotonic() - start < A.minutes * 60:
    due = start + n / 60
    if time.monotonic() >= due:
        n = max(n + 1, int((time.monotonic() - start) * 60))
        if open_:
            win.tick()
    while Gtk.events_pending():
        Gtk.main_iteration()
    time.sleep(0.002)
    try:
        p = open(REQ).read().split()
    except OSError:
        continue
    if len(p) < 3 or p[-1] != 'end' or p[0] == last:
        continue
    last = p[0]
    if p[1] == 'quit':
        break
    if not open_ and p[1] != 'ping':
        win, open_ = Pattern(), True
    try:
        a = win.run(p[1:-1])
    except Exception as e:  # the game should hear about it
        a = 'no ' + repr(e).replace(' ', '-')
    if p[1] == 'close':
        open_ = False
    print(' '.join(p), '->', a, flush=True)
    with open(RES + '.tmp', 'w') as f:
        f.write(f'{last} {a} end')
    os.replace(RES + '.tmp', RES)
if open_:
    win.run(['pointer', 'back'])
