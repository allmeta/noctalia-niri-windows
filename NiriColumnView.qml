import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Services.UI

Row {
  id: root

  property var tiled: []
  property real scaleFactor: 1.0
  property real screenHeightPx: 1080
  property int minimumTileSize: 2
  property int tileSpacing: 1
  property string screenName: ""
  property color focusedColor: Color.mPrimary
  property color occupiedColor: Qt.alpha("#ffffff", 0.30)

  signal windowClicked(var window, int button)

  spacing: tileSpacing

  Repeater {
    model: root._columns

    delegate: Column {
      id: colItem
      required property var modelData
      spacing: root.tileSpacing

      readonly property var windows: modelData
      readonly property real colWidth: Math.max(root.minimumTileSize, (windows[0]?.layout?.tile_size?.[0] ?? 0) * root.scaleFactor)

      Repeater {
        model: colItem.windows

        delegate: Rectangle {
          required property var modelData
          width: colItem.colWidth
          height: {
            var totalScreenH = root.screenHeightPx * 0.90;
            if (colItem.windows.length === 1) {
              var h = (modelData.layout?.tile_size?.[1] ?? 0) / totalScreenH * root.height;
              return Math.max(root.minimumTileSize, Math.min(root.height, h));
            }
            // Multi-window column: split available height proportional to tile sizes.
            var totalTileH = 0;
            for (var i = 0; i < colItem.windows.length; i++)
              totalTileH += (colItem.windows[i].layout?.tile_size?.[1] ?? 0);
            if (totalTileH <= 0) return root.minimumTileSize;
            var avail = root.height - (colItem.windows.length - 1) * root.tileSpacing;
            return Math.max(root.minimumTileSize, Math.round(avail * (modelData.layout?.tile_size?.[1] ?? 0) / totalTileH));
          }
          radius: 1
          color: modelData.is_focused ? Qt.alpha(root.focusedColor, 0.85) : Qt.alpha(root.occupiedColor, 0.85)
          border.color: modelData.is_urgent ? Qt.alpha("#fb2c36", 0.8) : "transparent"
          border.width: modelData.is_urgent ? 1 : 0

          MouseArea {
            id: tileMouse
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => root.windowClicked(modelData, mouse.button)
            onEntered: TooltipService.show(parent, modelData.title || modelData.app_id || "Unknown app.", BarService.getTooltipDirection(root.screenName))
            onExited: TooltipService.hide()
          }
        }
      }
    }
  }

  // Group tiled windows into columns by pos_in_scrolling_layout[0].
  readonly property var _columns: {
    var m = {};
    for (var i = 0; i < tiled.length; i++) {
      var w = tiled[i];
      var x = w.layout?.pos_in_scrolling_layout?.[0] ?? 0;
      if (!m[x]) m[x] = [];
      m[x].push(w);
    }
    var keys = Object.keys(m).map(function(k) { return parseInt(k, 10); }).sort(function(a, b) { return a - b; });
    var out = [];
    for (var j = 0; j < keys.length; j++) {
      var col = m[keys[j]].slice();
      col.sort(function(a, b) {
        return (a.layout?.pos_in_scrolling_layout?.[1] ?? 0) - (b.layout?.pos_in_scrolling_layout?.[1] ?? 0);
      });
      out.push(col);
    }
    return out;
  }
}
