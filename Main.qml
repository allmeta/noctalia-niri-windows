import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Services.Compositor

Item {
  id: root

  property var pluginApi: null

  // Parsed array from `niri msg --json windows`. Each entry has the full niri
  // window struct including layout.{tile_size, pos_in_scrolling_layout,
  // tile_pos_in_workspace_view}. Quickshell.Niri's bindings don't surface the
  // layout fields, so we shell out and merge on every change.
  property var niriWindows: []

  readonly property bool isNiri: CompositorService.isNiri

  Process {
    id: niriQuery
    command: ["niri", "msg", "--json", "windows"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var parsed = JSON.parse(text);
          if (Array.isArray(parsed)) root.niriWindows = parsed;
        } catch (e) {
          Logger.w("NiriWindows", "Failed to parse niri windows:", e);
        }
      }
    }
  }

  Timer {
    id: debounce
    interval: 50
    onTriggered: { if (root.isNiri) niriQuery.running = true; }
  }

  function refresh() { debounce.restart(); }

  Connections {
    target: CompositorService
    function onWindowListChanged() { root.refresh(); }
    function onActiveWindowChanged() { root.refresh(); }
    function onWorkspacesChanged() { root.refresh(); }
  }

  Component.onCompleted: {
    if (isNiri) {
      Logger.i("NiriWindows", "Plugin active");
      refresh();
    } else {
      Logger.w("NiriWindows", "Not on niri — layout mode will be hidden");
    }
  }
}
