pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Material 3 colour roles, generated from Plasma's accent colour (kdeglobals)
// and following Plasma's light or dark scheme. Tonal palettes are built in
// OKLCH, which approximates Material's HCT closely enough for UI roles.
Singleton {
    id: root

    property color source: "#6750a4"
    property bool dark: true
    // Accent changes after start-up blend over.
    property bool ready: false
    Behavior on source { enabled: root.ready; ColorAnimation { duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.effectsSlow } }

    readonly property var p: palette(source, dark)

    // "fgX" is Material's "onX" role (content colour on X). QML reads property
    // names starting with "on" as signal handlers, so they cannot be used.
    // Only the roles the launcher draws with are built.
    readonly property color primary: p.primary
    readonly property color fgPrimary: p.onPrimary
    readonly property color secondaryContainer: p.secondaryContainer
    readonly property color fgSecondaryContainer: p.onSecondaryContainer
    readonly property color surfaceContainer: p.surfaceContainer
    readonly property color surfaceContainerHigh: p.surfaceContainerHigh
    readonly property color surfaceContainerHighest: p.surfaceContainerHighest
    readonly property color fgSurface: p.onSurface
    readonly property color fgSurfaceVariant: p.onSurfaceVariant
    readonly property color outlineVariant: p.outlineVariant

    // Type: one family and the M3 type scale. Text picks a role (Label's
    // `role`, or `font: Theme.font(role)` on other text items) instead of a
    // size and weight of its own. `emphasized` is M3 Expressive's heavier
    // variant of each role, for headings and the numbers that matter.
    // Roboto Flex, bundled (variable: weight is continuous and animatable);
    // Noto Sans until it loads.
    readonly property FontLoader textLoader: FontLoader { source: Qt.resolvedUrl("../assets/fonts/RobotoFlex.ttf") }
    readonly property bool variableFont: textLoader.status === FontLoader.Ready
    readonly property string fontFamily: variableFont ? textLoader.name : "Noto Sans"
    readonly property var type: ({
        displayLarge:   { size: 57, weight: Font.Normal, strong: Font.Black,    tracking: -0.25 },
        displayMedium:  { size: 45, weight: Font.Normal, strong: Font.Black,    tracking: 0 },
        displaySmall:   { size: 36, weight: Font.Normal, strong: Font.Black,    tracking: 0 },
        headlineLarge:  { size: 32, weight: Font.Normal, strong: Font.Bold,     tracking: 0 },
        headlineMedium: { size: 28, weight: Font.Normal, strong: Font.Bold,     tracking: 0 },
        headlineSmall:  { size: 24, weight: Font.Normal, strong: Font.Bold,     tracking: 0 },
        titleLarge:     { size: 22, weight: Font.Normal, strong: Font.Bold,     tracking: 0 },
        titleMedium:    { size: 16, weight: Font.Medium, strong: Font.Bold,     tracking: 0.15 },
        titleSmall:     { size: 14, weight: Font.Medium, strong: Font.Bold,     tracking: 0.1 },
        bodyLarge:      { size: 16, weight: Font.Normal, strong: Font.Medium,   tracking: 0.5 },
        bodyMedium:     { size: 14, weight: Font.Normal, strong: Font.Medium,   tracking: 0.25 },
        bodySmall:      { size: 12, weight: Font.Normal, strong: Font.Medium,   tracking: 0.4 },
        labelLarge:     { size: 14, weight: Font.Medium, strong: Font.Bold,     tracking: 0.1 },
        labelMedium:    { size: 12, weight: Font.Medium, strong: Font.Bold,     tracking: 0.5 },
        labelSmall:     { size: 11, weight: Font.Medium, strong: Font.Bold,     tracking: 0.5 }
    })
    function font(role, emphasized) {
        const t = type[role] || type.bodyMedium;
        const w = emphasized ? t.strong : t.weight;
        return Qt.font({ family: fontFamily, pixelSize: t.size, letterSpacing: t.tracking,
                         weight: variableFont ? Font.Normal : w, variableAxes: variableFont ? { "wght": w } : {} });
    }
    // Bundled, so the icons do not depend on a font installed on the system.
    readonly property FontLoader iconLoader: FontLoader {
        source: Qt.resolvedUrl("../assets/fonts/MaterialIconsRound-Regular.otf")
    }
    readonly property string iconFont: iconLoader.status === FontLoader.Ready ? iconLoader.name : "Material Icons Round"
    // Shader effects (masks, shadows) need the GPU scene graph; the headless
    // test renderer uses the software one, where they would hide the item.
    readonly property bool effects: Quickshell.env("QT_QUICK_BACKEND") !== "software"

    function srgbToLinear(c) { return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); }
    function linearToSrgb(c) { return c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055; }

    function toOklch(col) {
        const r = srgbToLinear(col.r), g = srgbToLinear(col.g), b = srgbToLinear(col.b);
        const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
        const m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
        const s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
        const A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
        const B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
        return { c: Math.sqrt(A * A + B * B), h: Math.atan2(B, A) };
    }

    function oklchLinear(L, C, h) {
        const a = C * Math.cos(h), b = C * Math.sin(h);
        const l = Math.pow(L + 0.3963377774 * a + 0.2158037573 * b, 3);
        const m = Math.pow(L - 0.1055613458 * a - 0.0638541728 * b, 3);
        const s = Math.pow(L - 0.0894841775 * a - 1.2914855480 * b, 3);
        return [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
                -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
                -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s];
    }

    // One colour at Material tone 0..100 with the given hue and chroma,
    // reducing chroma until it fits in sRGB.
    function tone(h, chroma, t) {
        const y = t > 8 ? Math.pow((t + 16) / 116, 3) : t / 903.3;
        const L = Math.cbrt(y);
        let c = chroma, rgb;
        for (let i = 0; i < 24; i++) {
            rgb = oklchLinear(L, c, h);
            if (rgb.every(v => v >= -0.0005 && v <= 1.0005)) break;
            c *= 0.88;
        }
        const f = v => linearToSrgb(Math.min(1, Math.max(0, v)));
        return Qt.rgba(f(rgb[0]), f(rgb[1]), f(rgb[2]), 1);
    }

    // The scheme for an accent. It is rebuilt on every frame of an accent
    // blend, so it computes only the tones the roles above use.
    function palette(src, isDark) {
        const s = toOklch(src);
        // A grey accent gives a monochrome scheme rather than an invented hue.
        const k = Math.min(1, s.c / 0.04);
        const h = s.h;
        const P = t => tone(h, 0.125 * k, t), S = t => tone(h, 0.045 * k, t);
        const N = t => tone(h, 0.012 * k, t), NV = t => tone(h, 0.022 * k, t);
        return isDark ? {
            primary: P(80), onPrimary: P(20), secondaryContainer: S(30), onSecondaryContainer: S(90),
            surfaceContainer: N(12), surfaceContainerHigh: N(17), surfaceContainerHighest: N(22),
            onSurface: N(90), onSurfaceVariant: NV(80), outlineVariant: NV(30)
        } : {
            primary: P(40), onPrimary: P(100), secondaryContainer: S(90), onSecondaryContainer: S(30),
            surfaceContainer: N(94), surfaceContainerHigh: N(92), surfaceContainerHighest: N(90),
            onSurface: N(10), onSurfaceVariant: NV(30), outlineVariant: NV(80)
        };
    }

    function rgbTriplet(text) {
        const m = /^\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)/.exec(text || "");
        return m ? Qt.rgba(m[1] / 255, m[2] / 255, m[3] / 255, 1) : null;
    }

    // Read "[Group] key=value" from a KConfig file.
    function kconfigValue(text, group, key) {
        let inGroup = false;
        for (const line of text.split("\n")) {
            if (line.startsWith("[")) inGroup = line.trim() === "[" + group + "]";
            else if (inGroup && line.startsWith(key + "=")) return line.slice(key.length + 1);
        }
        return "";
    }

    function refresh() {
        const text = kdeglobals.text();
        const cfg = Config.theme;
        const accent = rgbTriplet(kconfigValue(text, "General", "AccentColor"))
                    || rgbTriplet(kconfigValue(text, "Colors:Selection", "BackgroundNormal"));
        const windowBg = rgbTriplet(kconfigValue(text, "Colors:Window", "BackgroundNormal"));
        if (accent) source = accent;
        if (cfg.mode === "dark" || cfg.mode === "light") dark = cfg.mode === "dark";
        else if (windowBg) dark = (0.2126 * windowBg.r + 0.7152 * windowBg.g + 0.0722 * windowBg.b) < 0.5;
        if (!ready) Qt.callLater(() => root.ready = true);
    }

    Connections { target: Config; function onDataChanged() { root.refresh(); } }

    FileView {
        id: kdeglobals
        path: Quickshell.env("HOME") + "/.config/kdeglobals"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onLoaded: root.refresh()
        onFileChanged: reload()
    }
}
