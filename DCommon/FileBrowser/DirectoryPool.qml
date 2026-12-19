pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

QtObject {
    id: pool

    property var backend: Host.files
    property string activePath: ""
    property var heldPaths: []
    property bool includeHidden: false
    property var filters: []
    property string sortKey: "name"
    property bool sortDesc: false
    property bool dirsFirst: true
    property bool hiddenLast: true
    property string nameFilter: ""
    property bool thumbnailsEnabled: true
    property string thumbnailSize: "normal"
    property real thumbnailSizeLimit: -1
    property bool networkThumbnails: true

    property var active: null
    property var _models: new Map()

    readonly property DirectoryModel empty: DirectoryModel {
        backend: pool.backend
    }

    readonly property Component _modelComponent: Component {
        DirectoryModel {
            backend: pool.backend
            includeHidden: pool.includeHidden
            filters: pool.filters
            sortKey: pool.sortKey
            sortDesc: pool.sortDesc
            dirsFirst: pool.dirsFirst
            hiddenLast: pool.hiddenLast
            nameFilter: path === pool.activePath ? pool.nameFilter : ""
            thumbnailsEnabled: pool.thumbnailsEnabled
            thumbnailSize: pool.thumbnailSize
            thumbnailSizeLimit: pool.thumbnailSizeLimit
            networkThumbnails: pool.networkThumbnails
            onGone: pool.forget(path)
        }
    }

    readonly property Timer _sweep: Timer {
        interval: 0
        onTriggered: pool._sweepModels()
    }

    function modelFor(path) {
        const existing = _models.get(path);
        if (existing)
            return existing;
        // path after creation, or reload runs before the backend binding exists
        const created = _modelComponent.createObject(pool);
        created.path = path;
        _models.set(path, created);
        _sweep.restart();
        return created;
    }

    function forget(path) {
        const model = _models.get(path);
        if (!model || path === activePath)
            return;
        _models.delete(path);
        model.destroy();
    }

    function has(path) {
        return _models.has(path);
    }

    function repageAll() {
        _sweepModels();
        for (const model of _models.values())
            model.repageIfChanged();
    }

    function _sync() {
        active = activePath === "" ? empty : modelFor(activePath);
        _sweep.restart();
    }

    function _sweepModels() {
        const keep = new Set(heldPaths);
        keep.add(activePath);
        for (const [path, model] of _models) {
            if (keep.has(path))
                continue;
            _models.delete(path);
            model.destroy();
        }
    }

    onActivePathChanged: _sync()
    onHeldPathsChanged: _sweep.restart()
    Component.onCompleted: _sync()
}
