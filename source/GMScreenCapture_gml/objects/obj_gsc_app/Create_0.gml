/// The demo's controller: shows one page at a time, and runs the autotest
names = ["Live view", "Magnifier", "Television wall", "Tests"];
TESTS = 3;
page = -1;
works = screen_capture_is_supported();
why = screen_capture_last_error();
scene = undefined;
count = 0;
draw_set_font(-1);
draw_set_circle_precision(48);
display_set_gui_size(DEMO_W, DEMO_H);
if (os_browser == browser_not_a_browser && os_type != os_android && os_type != os_ios) window_set_size(DEMO_W, DEMO_H);

// Unattended run: GMSCREENCAPTURE_AUTOTEST=1, the argument -autotest, or ?autotest=1 in a browser. Tests, then pictures of every page,
// then the log file, and the game ends
autotest = DEMO_AUTOTEST || (os_browser == browser_not_a_browser && environment_get_variable("GMSCREENCAPTURE_AUTOTEST") != "");
for (var _i = 0; _i <= parameter_count(); _i++) if (string_pos("autotest", parameter_string(_i)) > 0) autotest = true;
global.demo_auto = autotest;
order = [TESTS, 0, 1, 2];
turn = -1;
frames = 0;
shot = "";

open_page = function(_page)
{
    if (scene != undefined) scene.clean();
    scene = undefined;
    page = _page;
    switch (_page)
    {
        case 0: scene = new DemoLive(); break;
        case 1: scene = new DemoLens(); break;
        case 2: scene = new DemoWall(); break;
        default: gt_start(); break;
    }
};

write_log = function(_text)
{
    if (os_browser != browser_not_a_browser) return;
    var _f = file_text_open_write("gmscreencapture_autotest_log.txt");
    file_text_write_string(_f, _text);
    file_text_close(_f);
};
if (autotest) exception_unhandled_handler(function(_e)
{
    show_debug_message($"GSC: exception {_e.longMessage}");
    var _text = "";
    if (variable_global_exists("gt_state")) for (var _i = 0; _i < array_length(global.gt_state.lines); _i++) _text += global.gt_state.lines[_i] + "\n";
    write_log($"{_text}{_e.longMessage}\nRESULT=FAIL\n");
    return 1;
});
else open_page(0);
