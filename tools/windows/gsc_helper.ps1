# The autotest's helper on Windows: another program with one window that shows the test pattern (demo_pattern in scr_gsc_demo). Runs in
# the desktop session beside the game. The game writes "<n> <command> end" into gmscreencapture_autotest_req.txt in its save folder, this
# answers "<n> ok ... end" in gmscreencapture_autotest_res.txt.
# Usage: gsc_helper.ps1 [-Save <folder>] [-Log <file>] [-Minutes 10]
param([string]$Save = (Join-Path $env:LOCALAPPDATA 'GMScreenCapture'), [string]$Log = '', [double]$Minutes = 10)
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing, UIAutomationClient, UIAutomationTypes, WindowsBase -TypeDefinition @'
using System;
using System.Drawing;
using System.IO;
using System.Text;
using System.Runtime.InteropServices;
using System.Windows.Automation;
using System.Windows.Forms;

public class GscPattern : Form
{
    [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr v);
    [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] static extern bool GetCursorPos(out Point p);
    [DllImport("user32.dll")] static extern bool GetCursorInfo(ref CURSORINFO c);
    [DllImport("user32.dll")] static extern bool SetWindowDisplayAffinity(IntPtr h, uint a);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out RECT r, int n);
    [DllImport("winmm.dll")] static extern uint timeBeginPeriod(uint ms);
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int left, top, right, bottom; }
    [StructLayout(LayoutKind.Sequential)] struct CURSORINFO { public int size, flags; public IntPtr cursor; public Point at; }

    int count; bool open = true; Point before; bool moved;
    static readonly int[] Swatches = { 0xc86432, 0x0a141e, 0xfaf0e6, 0x8000ff, 0x008080, 0xff8000, 0x404040, 0x010203 };

    public GscPattern()
    {
        Text = "GMScreenCapture pattern";
        StartPosition = FormStartPosition.Manual;
        FormBorderStyle = FormBorderStyle.None;
        AutoScaleMode = AutoScaleMode.None;
        SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
        timeBeginPeriod(1);
    }
    protected override bool ShowWithoutActivation { get { return true; } }
    public void Tick() { count++; if (Visible && WindowState != FormWindowState.Minimized) Invalidate(new Rectangle(60, 150, 192, 16)); }
    static void Box(Graphics g, int x, int y, int w, int h, int c) { using (var b = new SolidBrush(Color.FromArgb(255, (c >> 16) & 255, (c >> 8) & 255, c & 255))) g.FillRectangle(b, x, y, w, h); }
    protected override void OnPaint(PaintEventArgs e)
    {
        Graphics g = e.Graphics;
        int w = ClientSize.Width, h = ClientSize.Height;
        Box(g, 0, 0, w, h, 0x808080);
        Box(g, 0, 0, 40, 40, 0xff0000); Box(g, w - 40, 0, 40, 40, 0x00ff00); Box(g, 0, h - 40, 40, 40, 0x0000ff); Box(g, w - 40, h - 40, 40, 40, 0xffff00);
        for (int i = 0; i < 16; i++) Box(g, 60 + i * 16, 60, 16, 20, i * 17 * 0x010101);
        for (int i = 0; i < 8; i++) Box(g, 60 + i * 16, 90, 16, 20, Swatches[i]);
        for (int i = 0; i < 64; i++) Box(g, 60 + i, 120, 1, 20, i % 2 == 0 ? 0xffffff : 0);
        for (int i = 0; i < 16; i++) Box(g, 60 + i * 12, 150, 12, 16, ((count >> i) & 1) != 0 ? 0xffffff : 0);
    }
    string Place()
    {
        RECT r; DwmGetWindowAttribute(Handle, 9, out r, 16);
        Point c = PointToScreen(Point.Empty);
        return "ok " + r.left + " " + r.top + " " + (r.right - r.left) + " " + (r.bottom - r.top) + " " + c.X + " " + c.Y + " " + ClientSize.Width + " " + ClientSize.Height;
    }
    static void Pump(int ms) { var t = System.Diagnostics.Stopwatch.StartNew(); while (t.ElapsedMilliseconds < ms) { Application.DoEvents(); System.Threading.Thread.Sleep(4); } }

    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool BringWindowToTop(IntPtr h);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr pid);
    [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool on);
    [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindow(string c, string t);
    // Puts the program under test in front, as a player who clicks it does: Windows opens its picker only then
    static string Game()
    {
        IntPtr g = FindWindow("YYGameMakerYY", "GMScreenCapture");
        if (g == IntPtr.Zero) g = FindWindow(null, "GMScreenCapture library test");
        if (g == IntPtr.Zero) return "no game-window";
        uint me = GetCurrentThreadId(), other = GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero);
        AttachThreadInput(me, other, true); BringWindowToTop(g); SetForegroundWindow(g); AttachThreadInput(me, other, false);
        Pump(400);
        return GetForegroundWindow() == g ? "ok" : "no it-stays-behind";
    }

    // Windows' own capture picker: choose this helper's window in it, or close it
    static AutomationElement Wait(AutomationElement from, TreeScope scope, Condition what, int ms)
    {
        var t = System.Diagnostics.Stopwatch.StartNew();
        while (t.ElapsedMilliseconds < ms) { var e = from.FindFirst(scope, what); if (e != null) return e; Pump(100); }
        return null;
    }
    string Pick(bool yes)
    {
        // the picker is an app's window that comes to the front. Nothing is read but our own title and its buttons
        AutomationElement host = null;
        for (int n = 0; n < 50 && host == null; n++)
        {
            IntPtr top = GetForegroundWindow();
            var name = new StringBuilder(100);
            GetClassName(top, name, 100);
            if (name.ToString() == "ApplicationFrameWindow")
            {
                // other apps have such a window too: only the picker has this button. Any other window is left alone
                host = AutomationElement.FromHandle(top);
                if (host.FindFirst(TreeScope.Descendants, new PropertyCondition(AutomationElement.AutomationIdProperty, "AcceptButton")) == null) host = null;
            }
            if (host == null) Pump(100);
        }
        if (host == null) return "no picker-window";
        if (yes)
        {
            var item = Wait(host, TreeScope.Descendants, new AndCondition(new PropertyCondition(AutomationElement.NameProperty, "GMScreenCapture pattern"), new PropertyCondition(AutomationElement.IsSelectionItemPatternAvailableProperty, true)), 6000);
            if (item == null) return "no item";
            ((SelectionItemPattern)item.GetCurrentPattern(SelectionItemPattern.Pattern)).Select();
            Pump(300);
        }
        var buttons = host.FindAll(TreeScope.Descendants, new PropertyCondition(AutomationElement.ControlTypeProperty, ControlType.Button));
        string seen = "";
        foreach (AutomationElement b in buttons)
        {
            string id = b.Current.AutomationId;
            seen += id + ",";
            if (id != (yes ? "AcceptButton" : "CancelButton")) continue;
            ((InvokePattern)b.GetCurrentPattern(InvokePattern.Pattern)).Invoke();
            return "ok";
        }
        return "no button-in-" + seen;
    }
    public string Run(string[] p)
    {
        switch (p[0])
        {
            case "ping": return "ok";
            case "show": case "frame":
                FormBorderStyle = p[0] == "show" ? FormBorderStyle.None : FormBorderStyle.Sizable;
                if (!Visible) Show();
                if (WindowState != FormWindowState.Normal) WindowState = FormWindowState.Normal;
                ClientSize = new Size(int.Parse(p[3]), int.Parse(p[4]));
                Location = new Point(int.Parse(p[1]), int.Parse(p[2]));
                Pump(300);
                return Place();
            case "fill":
                FormBorderStyle = FormBorderStyle.None;
                Bounds = Screen.FromControl(this).Bounds;
                Pump(300);
                return Place();
            case "front": TopMost = true; BringToFront(); Pump(200); return "ok";
            case "minimise": WindowState = FormWindowState.Minimized; Pump(400); return "ok";
            case "restore": WindowState = FormWindowState.Normal; Pump(300); return "ok";
            case "close": open = false; Close(); return "ok";
            case "private": return SetWindowDisplayAffinity(Handle, p[1] == "1" ? 0x11u : 0u) ? "ok" : "no " + Marshal.GetLastWin32Error();
            case "pointer":
                if (p[1] == "back") { if (moved) SetCursorPos(before.X, before.Y); moved = false; TopMost = false; return "ok"; }
                TopMost = true; BringToFront();
                if (!moved) GetCursorPos(out before);
                moved = true;
                Point c = PointToScreen(new Point(int.Parse(p[1]), int.Parse(p[2])));
                SetCursorPos(c.X, c.Y); Pump(300);
                var i = new CURSORINFO(); i.size = Marshal.SizeOf(i); GetCursorInfo(ref i);
                return (i.flags & 1) != 0 ? "ok shown" : "ok hidden";
            case "where": // is the pointer still where "pointer x y" put it? A person at the machine may have moved it
                Point at, want = PointToScreen(new Point(int.Parse(p[1]), int.Parse(p[2])));
                GetCursorPos(out at);
                return at == want ? "ok there" : "ok moved";
            case "game": return Game();
            case "pick": return Pick(true);
            case "cancel": return Pick(false);
        }
        return "no";
    }
    public static void Main2(string save, string log, double minutes)
    {
        SetProcessDpiAwarenessContext(new IntPtr(-4)); // desktop pixels, like the game
        Directory.CreateDirectory(save);
        string req = Path.Combine(save, "gmscreencapture_autotest_req.txt"), res = Path.Combine(save, "gmscreencapture_autotest_res.txt"), last = "";
        var f = new GscPattern();
        var clock = System.Diagnostics.Stopwatch.StartNew();
        double next = 0;
        int look = 0;
        while (clock.Elapsed.TotalMinutes < minutes)
        {
            Application.DoEvents();
            if (clock.Elapsed.TotalMilliseconds >= next) { next = Math.Max(next + 1000 / 60.0, clock.Elapsed.TotalMilliseconds - 50); f.Tick(); } else System.Threading.Thread.Sleep(1);
            if (++look % 8 != 0 || !File.Exists(req)) continue;
            string line; // shared: the game may write the next one just now
            try { using (var r = new StreamReader(new FileStream(req, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))) line = r.ReadToEnd().Trim(); } catch { continue; }
            var p = line.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
            if (p.Length < 3 || p[p.Length - 1] != "end" || p[0] == last) continue;
            last = p[0];
            if (p[1] == "quit") break;
            var c = new string[p.Length - 2]; Array.Copy(p, 1, c, 0, c.Length);
            if (!f.open && c[0] != "ping") f = new GscPattern();
            string a; try { a = f.Run(c); } catch (Exception e) { a = "no " + e.GetType().Name + "-" + e.Message.Replace(' ', '-'); }
            if (log != "") File.AppendAllText(log, line + " -> " + a + "\r\n");
            File.WriteAllText(res + ".tmp", last + " " + a + " end");
            for (int n = 0; n < 500; n++) // the game may be reading the old answer just now
                try { File.Delete(res); File.Move(res + ".tmp", res); break; } catch (IOException) { System.Threading.Thread.Sleep(5); } catch (UnauthorizedAccessException) { System.Threading.Thread.Sleep(5); }
        }
        f.Run(new[] { "pointer", "back" });
    }
}
'@
[GscPattern]::Main2($Save, $Log, $Minutes)
