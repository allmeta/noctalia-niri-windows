import QtQuick
import qs.Commons
import qs.Services.UI

Item {
  id: root

  property var windows: []
  property real scaleFactor: 1.0
  property int minimumTileSize: 2
  property string screenName: ""
  property color focusedColor: Color.mPrimary
  property color occupiedColor: Qt.alpha("#ffffff", 0.30)

  signal windowClicked(var window, int button)

  Repeater {
    model: root.windows
    delegate: Rectangle {
      required property var modelData
      readonly property real fx: (modelData.layout?.tile_pos_in_workspace_view?.[0] ?? 0) * root.scaleFactor
      readonly property real fy: (modelData.layout?.tile_pos_in_workspace_view?.[1] ?? 0) * root.scaleFactor
      readonly property real fw: Math.max(root.minimumTileSize, (modelData.layout?.tile_size?.[0] ?? 0) * root.scaleFactor)
      readonly property real fh: Math.max(root.minimumTileSize, (modelData.layout?.tile_size?.[1] ?? 0) * root.scaleFactor)

      x: Math.max(0, Math.min(root.width - fw, fx))
      y: Math.max(0, Math.min(root.height - fh, fy))
      width: Math.min(fw, root.width)
      height: Math.min(fh, root.height)
      radius: 1
      color: modelData.is_focused ? Qt.alpha(root.focusedColor, 0.85) : Qt.alpha(root.occupiedColor, 0.85)
      border.color: modelData.is_urgent ? Qt.alpha("#fb2c36", 0.8) : "transparent"
      border.width: modelData.is_urgent ? 1 : 0

      MouseArea {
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
