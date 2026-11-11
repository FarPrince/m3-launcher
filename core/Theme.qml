pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Material 3 colour roles, generated from an accent colour and following
// Plasma's light or dark scheme. Config.theme.accent picks the accent:
// "auto" (Plasma's, from kdeglobals), "wallpaper" or "album" (the strongest
// colour of that image, from scripts/accent.py; "album" falls back to Plasma's
// when nothing is playing), or a fixed "#rrggbb". Tonal palettes are built in
// OKLCH, which approximates Material's HCT closely enough for UI roles.
Singleton {
    id: root

    property color source: "#6750a4"
    property bool dark: true
    // Accent changes after start-up (a new track, a new wallpaper) blend over.
    property bool ready: false
    Behavior on source { enabled: root.ready; ColorAnimation { duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.effectsSlow } }

    // "album": the cover of the track that is playing right now; with nothing
    // playing (or no cover) the accent is Plasma's, as with "auto".
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || null
    readonly property string artUrl: player && player.trackArtUrl ? player.trackArtUrl : ""
    readonly property string accentImage: Config.theme.accent === "album" ? artUrl
        : Config.theme.accent === "wallpaper" ? Blur.source : ""
    // The colour accent.py found in accentImage; empty for a grey image or none.
    property string imageAccent: ""
    onAccentImageChanged: accentDelay.restart()
    onImageAccentChanged: refresh()

    readonly property var p: palette(source, dark)

    // "fgX" is Material's "onX" role (content colour on X). QML reads property
    // names starting with "on" as signal handlers, so they cannot be used.
    readonly property color primary: p.primary
    readonly property color fgPrimary: p.onPrimary
    readonly property color primaryContainer: p.primaryContainer
    readonly property color fgPrimaryContainer: p.onPrimaryContainer
    readonly property color secondary: p.secondary
    readonly property color fgSecondary: p.onSecondary
    readonly property color secondaryContainer: p.secondaryContainer
    readonly property color fgSecondaryContainer: p.onSecondaryContainer
    readonly property color tertiary: p.tertiary
    readonly property color fgTertiary: p.onTertiary
    readonly property color tertiaryContainer: p.tertiaryContainer
    readonly property color fgTertiaryContainer: p.onTertiaryContainer
    readonly property color error: p.error
    readonly property color fgError: p.onError
    readonly property color errorContainer: p.errorContainer
    readonly property color fgErrorContainer: p.onErrorContainer
    readonly property color surface: p.surface
    readonly property color surfaceContainerLow: p.surfaceContainerLow
    readonly property color surfaceContainer: p.surfaceContainer
    readonly property color surfaceContainerHigh: p.surfaceContainerHigh
    readonly property color surfaceContainerHighest: p.surfaceContainerHighest
    readonly property color fgSurface: p.onSurface
    readonly property color fgSurfaceVariant: p.onSurfaceVariant
    readonly property color outline: p.outline
    readonly property color outlineVariant: p.outlineVariant
    // "Connected / healthy / charging" green; Material has no role for it, so it is
    // built like the error role, with its hue pulled slightly toward the accent.
    readonly property color okContainer: p.okContainer
    readonly property color fgOkContainer: p.onOkContainer
    // Neutral "idle" container, e.g. plugged in but not charging.
    readonly property color idleContainer: p.idleContainer
    readonly property color fgIdleContainer: p.onIdleContainer

    // Type: one family and the M3 type scale. Text picks a role (Label's
    // `role`, or `font: Theme.font(role)` on other text items) instead of a
    // size and weight of its own. `emphasized` is M3 Expressive's heavier
    // variant of each role, for headings and the numbers that matter.
    // Roboto Flex, bundled (variable: weight is continuous, so the heavy
    // numbers can match the clock's stroke digits); Noto Sans until it loads.
    readonly property FontLoader textLoader: FontLoader { source: Qt.resolvedUrl("../assets/fonts/RobotoFlex.ttf") }
    readonly property bool variableFont: textLoader.status === FontLoader.Ready
    readonly property string fontFamily: variableFont ? textLoader.name : "Noto Sans"
    // Weight whose stems match MorphDigit's default stroke (15.5% of the digit height).
    readonly property int digitWeight: 820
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
    readonly property int radiusSmall: 12
    readonly property int radiusMedium: 20
    // Card corner radius. With Better Blur DX force blur, set its Corner Radius to the same value.
    readonly property int radiusLarge: Math.max(0, Config.theme.radius)
    readonly property int radiusFull: 999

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

    // Material's "harmonize": turn a fixed hue up to 15 degrees toward the accent's.
    function harmonize(hue, toward) {
        let d = Math.atan2(Math.sin(toward - hue), Math.cos(toward - hue));
        return hue + Math.max(-Math.PI / 12, Math.min(Math.PI / 12, d * 0.5));
    }

    function palette(src, isDark) {
        const s = toOklch(src);
        // A grey accent gives a monochrome scheme rather than an invented hue.
        const k = Math.min(1, s.c / 0.04);
        const h = s.h, h3 = s.h + Math.PI / 3;
        const P = t => tone(h, 0.125 * k, t), S = t => tone(h, 0.045 * k, t), T = t => tone(h3, 0.085 * k, t);
        const N = t => tone(h, 0.012 * k, t), NV = t => tone(h, 0.022 * k, t), E = t => tone(harmonize(0.44, h), 0.17, t);
        const G = t => tone(harmonize(2.55, h), 0.14, t);
        return isDark ? {
            primary: P(80), onPrimary: P(20), primaryContainer: P(30), onPrimaryContainer: P(90),
            secondary: S(80), onSecondary: S(20), secondaryContainer: S(30), onSecondaryContainer: S(90),
            tertiary: T(80), onTertiary: T(20), tertiaryContainer: T(30), onTertiaryContainer: T(90),
            error: E(80), onError: E(20), errorContainer: E(30), onErrorContainer: E(90),
            okContainer: G(30), onOkContainer: G(90), idleContainer: NV(40), onIdleContainer: N(95),
            surface: N(6), surfaceContainerLow: N(10), surfaceContainer: N(12), surfaceContainerHigh: N(17), surfaceContainerHighest: N(22),
            onSurface: N(90), onSurfaceVariant: NV(80), outline: NV(60), outlineVariant: NV(30)
        } : {
            primary: P(40), onPrimary: P(100), primaryContainer: P(90), onPrimaryContainer: P(30),
            secondary: S(40), onSecondary: S(100), secondaryContainer: S(90), onSecondaryContainer: S(30),
            tertiary: T(40), onTertiary: T(100), tertiaryContainer: T(90), onTertiaryContainer: T(30),
            error: E(40), onError: E(100), errorContainer: E(90), onErrorContainer: E(30),
            okContainer: G(90), onOkContainer: G(30), idleContainer: NV(80), onIdleContainer: N(10),
            surface: N(98), surfaceContainerLow: N(96), surfaceContainer: N(94), surfaceContainerHigh: N(92), surfaceContainerHighest: N(90),
            onSurface: N(10), onSurfaceVariant: NV(30), outline: NV(50), outlineVariant: NV(80)
        };
    }

    // Readable text colour for an arbitrary background, e.g. a calendar's own colour.
    function contentOn(bg) {
        return (0.2126 * bg.r + 0.7152 * bg.g + 0.0722 * bg.b) > 0.55 ? Qt.color("#1b1b1f") : Qt.color("white");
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
        if (/^#[0-9a-fA-F]{6}$/.test(cfg.accent)) source = cfg.accent;
        else if ((cfg.accent === "wallpaper" || cfg.accent === "album") && imageAccent) source = imageAccent;
        else if (accent) source = accent;
        if (cfg.mode === "dark" || cfg.mode === "light") dark = cfg.mode === "dark";
        else if (windowBg) dark = (0.2126 * windowBg.r + 0.7152 * windowBg.g + 0.0722 * windowBg.b) < 0.5;
        if (!ready) Qt.callLater(() => root.ready = true);
    }

    // Track changes come in bursts (title, then art); wait for the art to settle.
    Timer {
        id: accentDelay
        interval: 300
        onTriggered: {
            if (!root.accentImage) { root.imageAccent = ""; return; }
            if (accentProbe.running) { accentProbe.again = true; return; }
            accentProbe.image = root.accentImage;
            accentProbe.running = true;
        }
    }
    Process {
        id: accentProbe
        property string image: ""
        property bool again: false
        command: ["python3", Qt.resolvedUrl("../scripts/accent.py").toString().replace("file://", ""), image]
        stdout: StdioCollector {
            onStreamFinished: if (accentProbe.image === root.accentImage) root.imageAccent = text.trim()
        }
        onExited: if (again) { again = false; accentDelay.restart(); }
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
