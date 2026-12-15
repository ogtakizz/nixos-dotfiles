pragma Singleton
import Quickshell
import QtQuick

Singleton {
    id: theme

    property color bg: "#1e1e2e"
    property color surfaceContainer: "#262637"
    property color surfaceContainerHigh: "#313244"
    property color fg: "#cdd6f4"
    property color fgMuted: "#a6adc8"
    property color accent: "#89b4fa"
    property color accentFg: "#11111b"
    property color accentContainer: "#384c70"
    property color accentContainerFg: "#cdd6f4"
    property color pillBg: _mixHex(
        _toHex({ r: bg.r, g: bg.g, b: bg.b }),
        _toHex({ r: accent.r, g: accent.g, b: accent.b }),
        0.20,
        false
    )
    property color outline: "#585b70"
    property color error: "#f38ba8"

    onBgChanged: _updatePillBg()
    onAccentChanged: _updatePillBg()

    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int barHeight: 32

    function withOpacity(baseColor, opacity) {
        return Qt.rgba(baseColor.r, baseColor.g, baseColor.b, opacity);
    }

    function _parseHex(hex) {
        if (!hex || typeof hex !== "string")
            return null;
        const h = hex.replace("#", "").trim();
        if (h.length !== 6 && h.length !== 8)
            return null;
        return {
            r: parseInt(h.slice(0, 2), 16) / 255,
            g: parseInt(h.slice(2, 4), 16) / 255,
            b: parseInt(h.slice(4, 6), 16) / 255
        };
    }

    function _toHex(c) {
        const ch = (v) => Math.max(0, Math.min(255, Math.round(v * 255))).toString(16).padStart(2, "0");
        return "#" + ch(c.r) + ch(c.g) + ch(c.b);
    }

    function _luminance(c) {
        return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
    }

    function _mixHex(baseHex, tintHex, weight, keepTintDark) {
        const a = _parseHex(baseHex);
        const b = _parseHex(tintHex);
        if (!a)
            return tintHex || "#1e1e2e";
        if (!b)
            return baseHex;

        // Keep the tint dark enough in dark mode so foreground text remains high-contrast
        let tint = b;
        const baseLum = _luminance(a);
        const tintLum = _luminance(b);
        if (keepTintDark !== false && baseLum < 0.25 && tintLum > 0.16) {
            const scale = 0.16 / tintLum;
            tint = { r: b.r * scale, g: b.g * scale, b: b.b * scale };
        }

        const w = Math.max(0, Math.min(1, weight));
        return _toHex({
            r: a.r * (1 - w) + tint.r * w,
            g: a.g * (1 - w) + tint.g * w,
            b: a.b * (1 - w) + tint.b * w
        });
    }

    function _updatePillBg() {
        pillBg = _mixHex(
            _toHex({ r: bg.r, g: bg.g, b: bg.b }),
            _toHex({ r: accent.r, g: accent.g, b: accent.b }),
            0.20,
            false
        );
    }

    function applyPalette(palette) {
        if (!palette)
            return;

        const baseSurface = palette.surface_container || palette.surface || palette.background;
        const containerSurface = palette.surface_container_high || palette.surface_container || palette.surface_variant || baseSurface;
        const highSurface = palette.surface_container_highest || palette.surface_container_high || palette.surface_variant || containerSurface;
        const darkHighlight = palette.primary_container || palette.secondary_container || palette.primary;

        const baseParsed = _parseHex(baseSurface);
        const isDark = !baseParsed || _luminance(baseParsed) < 0.25;

        if (baseSurface)
            bg = (isDark && darkHighlight) ? _mixHex(baseSurface, darkHighlight, 0.38) : baseSurface;

        if (containerSurface)
            surfaceContainer = (isDark && darkHighlight) ? _mixHex(containerSurface, darkHighlight, 0.44) : containerSurface;

        if (highSurface)
            surfaceContainerHigh = (isDark && darkHighlight) ? _mixHex(highSurface, darkHighlight, 0.50) : highSurface;

        if (palette.on_surface)
            fg = palette.on_surface;
        else if (palette.on_background)
            fg = palette.on_background;

        if (palette.on_surface_variant)
            fgMuted = palette.on_surface_variant;

        if (palette.primary)
            accent = palette.primary;

        if (palette.on_primary)
            accentFg = palette.on_primary;

        if (palette.primary_container)
            accentContainer = palette.primary_container;

        if (palette.on_primary_container)
            accentContainerFg = palette.on_primary_container;

        if (palette.outline_variant)
            outline = palette.outline_variant;
        else if (palette.outline)
            outline = palette.outline;

        if (palette.error)
            error = palette.error;
    }
}