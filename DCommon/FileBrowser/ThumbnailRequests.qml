pragma ComponentBehavior: Bound

import QtQuick
import "FilePreview.js" as FilePreview

QtObject {
    property var backend: null
    property string size: "normal"
    property real sizeLimit: -1

    property var _inFlight: new Set()
    property var _pending: new Set()
    property var _failed: new Set()

    onSizeChanged: {
        _pending.clear();
        _failed.clear();
    }

    function wanted(entry) {
        if (!entry.thumbnailable || _inFlight.has(entry.path) || _pending.has(entry.path) || _failed.has(entry.path) || FilePreview.thumbnailCovers(entry.thumbnail, size))
            return false;
        return sizeLimit < 0 || entry.size <= sizeLimit || !(entry.mime ?? "").startsWith("image/");
    }

    function request(paths, watchId, apply) {
        if (paths.length === 0 || !backend)
            return;
        const requestedSize = size;
        for (const path of paths)
            _inFlight.add(path);
        backend.thumbnails(paths, requestedSize, watchId, result => {
            for (const path of paths)
                _inFlight.delete(path);
            if (result.error || requestedSize !== size)
                return;
            const ready = [];
            for (const item of result.results || []) {
                if (item.thumbnail) {
                    _pending.delete(item.path);
                    _failed.delete(item.path);
                    ready.push(item);
                    continue;
                }
                if (item.failed) {
                    _pending.delete(item.path);
                    _failed.add(item.path);
                    continue;
                }
                if (item.pending)
                    _pending.add(item.path);
            }
            if (ready.length > 0)
                apply(ready);
        });
    }

    function clearPath(path) {
        _pending.delete(path);
        _failed.delete(path);
    }

    function reset() {
        _inFlight = new Set();
        _pending = new Set();
        _failed = new Set();
    }
}
