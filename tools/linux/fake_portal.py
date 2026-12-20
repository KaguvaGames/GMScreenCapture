"""A made-up desktop portal for the autotest (gsc_helper.py --portal, on a D-Bus session of its own): org.freedesktop.portal.ScreenCast
without a dialog. "pick" streams the helper's test pattern through the real PipeWire, "cancel" says no, "hangup" ends the session like a
player who clicks the desktop's own stop button. It refuses questions that aren't asked the way the portal's document says."""
import json, socket, os, subprocess, time
import cairo, dbus, dbus.service, gi
from dbus.mainloop.glib import DBusGMainLoop
gi.require_version('Gst', '1.0')
from gi.repository import GLib, Gst

CAST, PATH = 'org.freedesktop.portal.ScreenCast', '/org/freedesktop/portal/desktop'


class Child(dbus.service.Object):  # a Request or a Session
    @dbus.service.signal('org.freedesktop.portal.Request', signature='ua{sv}')
    def Response(self, code, results): pass

    @dbus.service.signal('org.freedesktop.portal.Session', signature='')
    def Closed(self): pass


class Request(Child):
    @dbus.service.method('org.freedesktop.portal.Request')
    def Close(self): self.remove_from_connection()


class Session(Child):
    portal = None

    @dbus.service.method('org.freedesktop.portal.Session')
    def Close(self):
        self.portal.stop()
        self.remove_from_connection()


class Portal(dbus.service.Object):
    def __init__(self, paint):
        DBusGMainLoop(set_as_default=True)
        Gst.init(None)
        self.bus, self.paint, self.waiting, self.pipe, self.session = dbus.SessionBus(), paint, None, None, None
        self.name = dbus.service.BusName('org.freedesktop.portal.Desktop', self.bus)
        super().__init__(self.name, PATH)

    @dbus.service.method('org.freedesktop.DBus.Properties', in_signature='ss', out_signature='v')
    def Get(self, _i, p): return dbus.UInt32({'version': 5, 'AvailableSourceTypes': 3, 'AvailableCursorModes': 7}[p])

    def request(self, sender, options, code, results, now=True):
        r = Request(self.bus, f"{PATH}/request/{sender[1:].replace('.', '_')}/{options['handle_token']}")
        answer = lambda c, v: (r.Response(dbus.UInt32(c), dbus.Dictionary(v, signature='sv')), False)[1]
        if now:
            GLib.idle_add(answer, code, results)
        else:
            self.waiting = answer
        return r._object_path

    @dbus.service.method(CAST, in_signature='a{sv}', out_signature='o', sender_keyword='sender')
    def CreateSession(self, o, sender=None):
        p = f"{PATH}/session/{sender[1:].replace('.', '_')}/{o['session_handle_token']}"
        self.session = Session(self.bus, p)
        self.session.portal = self
        return self.request(sender, o, 0, {'session_handle': p})

    @dbus.service.method(CAST, in_signature='oa{sv}', out_signature='o', sender_keyword='sender')
    def SelectSources(self, s, o, sender=None):
        good = s == self.session._object_path and o.get('types') in (1, 2, 3) and o.get('cursor_mode') in (1, 2) and not o.get('multiple')
        print('sources', {k: int(v) for k, v in o.items() if k != 'handle_token'}, flush=True)
        self.types = int(o.get('types', 0))
        return self.request(sender, o, 0 if good else 2, {})

    @dbus.service.method(CAST, in_signature='osa{sv}', out_signature='o', sender_keyword='sender')
    def Start(self, s, parent, o, sender=None):
        good = s == self.session._object_path and (parent == '' or parent.startswith('x11:'))  # '' is for programs without a window
        print('start, the parent is a window:', parent.startswith('x11:'), flush=True)
        return self.request(sender, o, 2, {}, now=not good)

    @dbus.service.method(CAST, in_signature='oa{sv}', out_signature='h')
    def OpenPipeWireRemote(self, _s, _o):
        with socket.socket(socket.AF_UNIX) as c:  # UnixFd makes its own copy; one left open here would keep the stopped stream alive
            c.connect(os.path.join(os.environ['XDG_RUNTIME_DIR'], 'pipewire-0'))
            return dbus.types.UnixFd(c)

    def pick(self, w, h, pump):
        if not self.waiting:
            return 'no question'
        self.w, self.h, self.picks = w, h, getattr(self, 'picks', 0) + 1
        node = f'gsc-pattern-{os.getpid()}-{self.picks}'  # an older stream may still be in the list
        self.pipe = Gst.parse_launch(f'appsrc name=a is-live=true do-timestamp=true format=time caps=video/x-raw,format=BGRx,width={w},height={h},framerate=60/1'
                                     f' ! pipewiresink name=s mode=provide stream-properties="p,node.name={node},media.class=Video/Source"')
        self.pipe.set_state(Gst.State.PLAYING)
        self.timer = GLib.timeout_add(16, self.push)
        for _ in range(40):
            pump(100)
            for o in json.loads(subprocess.run(['pw-dump'], capture_output=True).stdout or '[]'):
                if (o.get('info') or {}).get('props', {}).get('node.name') == node:
                    kind = dbus.UInt32(2 if self.types & 2 else 1)
                    stream = dbus.Struct((dbus.UInt32(o['id']), dbus.Dictionary({'source_type': kind}, signature='sv')), signature='ua{sv}')
                    self.waiting(0, {'streams': dbus.Array([stream], signature='(ua{sv})')})
                    self.waiting = None
                    return 'ok'
        return 'no stream'

    def push(self):
        if not self.pipe:
            return False
        s = cairo.ImageSurface(cairo.FORMAT_RGB24, self.w, self.h)
        c = cairo.Context(s)

        def box(x, y, w, h, rgb):
            c.set_source_rgb((rgb >> 16) / 255, (rgb >> 8 & 255) / 255, (rgb & 255) / 255)
            c.rectangle(x, y, w, h)
            c.fill()
        self.paint(box, self.w, self.h)
        s.flush()
        self.pipe.get_by_name('a').emit('push-buffer', Gst.Buffer.new_wrapped(bytes(s.get_data())))
        return True

    def cancel(self):
        if not self.waiting:
            return 'no question'
        self.waiting(1, {})
        self.waiting = None
        return 'ok'

    def hangup(self):
        self.session.Closed()
        self.stop()
        return 'ok'

    def stop(self):
        if self.pipe:
            self.pipe.set_state(Gst.State.NULL)
        self.pipe = None
