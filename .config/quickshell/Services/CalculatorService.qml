pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    function evaluate(expr) {
        const raw = String(expr || "").trim();
        if (raw === "")
            return null;

        if (!/^[0-9+\-*/%^().,\s]+$/.test(raw))
            return null;

        const normalized = raw.replace(/,/g, ".").replace(/\^/g, "**");
        if (normalized.trim() === "")
            return null;

        try {
            const fn = new Function("return (" + normalized + ");");
            const value = fn();
            if (typeof value !== "number" || !isFinite(value))
                return null;

            let result = Number(parseFloat(value.toPrecision(10)));
            if (Object.is(result, -0))
                result = 0;
            return String(result);
        } catch (e) {
            return null;
        }
    }

    property string _pendingCopy: ""

    function copy(result) {
        const text = String(result ?? "");
        if (text === "")
            return;
        _pendingCopy = text;
        copyProcess.command = ["wl-copy", "--", text];
        copyProcess.running = true;
    }

    Process {
        id: copyProcess
        running: false
    }
}
