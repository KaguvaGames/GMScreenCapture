draw_clear(DEMO_BACK);
if (page == TESTS && global.gt_state.paint)
{
    demo_pattern(0, 0, DEMO_W, DEMO_H, count); // for the tests that capture this game's own window
    exit;
}
if (!works && page != TESTS)
{
    demo_text(DEMO_W / 2, 320, "Screens and windows can only be captured on computers.", DEMO_TEXT, 2, fa_center);
    demo_text(DEMO_W / 2, 370, why, DEMO_SOFT, 1.4, fa_center);
}
else if (scene != undefined) scene.draw();
var _n = array_length(names), _w = DEMO_W / _n;
demo_rect(0, 0, DEMO_W, 56, DEMO_BACK);
for (var _i = 0; _i < _n; _i++)
{
    demo_box(_i * _w + 3, 4, _w - 6, 46, _i == page ? #2f6f8f : #26313d);
    demo_text((_i + 0.5) * _w, 14, names[_i], c_white, 1.6, fa_center);
}
if (page == TESTS)
{
    var _t = global.gt_state, _k = array_length(_t.lines);
    demo_text(24, 70, $"{_t.passed} passed, {_t.failed} failed{_t.done ? "" : ", testing " + _t.part}", _t.failed == 0 ? DEMO_GOOD : DEMO_BAD, 1.6);
    for (var _i = max(0, _k - 26); _i < _k; _i++) demo_text(24, 110 + (_i - max(0, _k - 26)) * 22, _t.lines[_i], DEMO_TEXT, min(1, (DEMO_W - 48) / max(1, string_width(_t.lines[_i]))));
}
