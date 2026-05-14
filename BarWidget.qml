import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.Commons
import qs.Modules.Bar.Extras
import qs.Services.Compositor
import qs.Services.UI
import qs.Widgets

Item {
  id: root

  property var pluginApi: null
  property ShellScreen screen

  property string widgetId: ""
  property string section: ""
  property int sectionWidgetIndex: -1
  property int sectionWidgetsCount: 0

  readonly property var defaults: pluginApi?.manifest?.metadata?.defaultSettings || ({})
  readonly property var cfg: pluginApi?.pluginSettings || ({})

  readonly property string screenName: screen ? screen.name : ""
  readonly property string barPosition: Settings.getBarPositionForScreen(screenName)
  readonly property bool isVertical: barPosition === "left" || barPosition === "right"
  readonly property real barHeight: Style.getBarHeightForScreen(screenName)
  readonly property real capsuleHeight: Style.getCapsuleHeightForScreen(screenName)
  readonly property real barFontSize: Style.getBarFontSizeForScreen(screenName)

  function s(key) {
    return cfg[key] !== undefined ? cfg[key] : defaults[key];
  }

  readonly property string labelMode: s("labelMode")
  readonly property bool hasLabel: labelMode !== "none"
  readonly property string fontWeight: {
    var v = s("fontWeight");
    if (v === "regular") return Style.fontWeightRegular;
    if (v === "medium") return Style.fontWeightMedium;
    if (v === "semibold") return Style.fontWeightSemiBold;
    if (v === "bold") return Style.fontWeightBold;
    return Style.fontWeightBold;
  }
  readonly property bool hideUnoccupied: !!s("hideUnoccupied")
  readonly property bool followFocusedScreen: !!s("followFocusedScreen")
  readonly property int characterCount: {
    const c = s("characterCount") | 0;
    return isVertical ? Math.min(c, 2) : c;
  }
  readonly property real pillSize: s("pillSize")
  readonly property real baseDimensionRatio: pillSize

  readonly property bool showApplications: !!s("showApplications")
  readonly property bool showApplicationsHover: !!s("showApplicationsHover")
  readonly property bool showLayoutSetting: !!s("showLayout")
  readonly property bool showLayout: showLayoutSetting && CompositorService.isNiri && !showApplications
  readonly property bool showLabelsOnlyWhenOccupied: !!s("showLabelsOnlyWhenOccupied")
  readonly property bool colorizeIcons: !!s("colorizeIcons")
  readonly property real unfocusedIconsOpacity: s("unfocusedIconsOpacity")
  readonly property real groupedBorderOpacity: s("groupedBorderOpacity")
  readonly property bool enableScrollWheel: !!s("enableScrollWheel")
  readonly property bool reverseScroll: Settings.data.general.reverseScroll
  readonly property real iconScale: s("iconScale")
  readonly property string focusedColor: s("focusedColor")
  readonly property string occupiedColor: s("occupiedColor")
  readonly property string emptyColor: s("emptyColor")
  readonly property bool showBadge: !!s("showBadge")

  readonly property real layoutWorkspaceWidthScale: s("layoutWorkspaceWidthScale")
  readonly property int layoutMinimumTileSize: Math.max(1, s("layoutMinimumTileSize") | 0)
  readonly property int layoutTileSpacing: Math.max(0, s("layoutTileSpacing") | 0)
  readonly property string layoutFloatingPosition: s("layoutFloatingPosition")
  readonly property string layoutShowFloating: s("layoutShowFloating")
  readonly property string layoutFocusedTileColor: s("layoutFocusedTileColor")
  readonly property string layoutUnfocusedTileColor: s("layoutUnfocusedTileColor")

  readonly property int baseItemSize: Style.toOdd(capsuleHeight * 0.8)
  readonly property int iconSize: Style.toOdd(baseItemSize * iconScale)
  readonly property real textRatio: 0.50

  property string selectedWindowId: ""
  property string selectedAppId: ""

  function getSelectedWindow() {
    if (!selectedWindowId) return null;
    for (var i = 0; i < CompositorService.windows.length; i++) {
      var win = CompositorService.windows[i];
      if (win && (win.id == selectedWindowId)) return win;
    }
    return null;
  }

  property bool isDestroying: false
  property int iconRevision: 0
  property int windowRevision: 0

  property ListModel localWorkspaces: ListModel {}
  property int lastFocusedWorkspaceId: -1
  property real masterProgress: 0.0
  property bool effectsActive: false
  property color effectColor: Color.mPrimary

  property int horizontalPadding: Style.marginS
  property int spacingBetweenPills: Style.marginXS

  property int wheelAccumulatedDelta: 0
  property bool wheelCooldown: false

  signal workspaceChanged(int workspaceId, color accentColor)

  property bool isHovered: false

  HoverHandler {
    id: workspaceHoverHandler
    enabled: showApplications && showApplicationsHover
    onHoveredChanged: {
      if (hovered) { hoverEval.stop(); isHovered = true; } else { hoverEval.restart(); }
    }
  }
  Timer {
    id: hoverEval
    interval: 150
    onTriggered: { isHovered = workspaceHoverHandler.hovered || contextMenu.visible; }
  }

  readonly property bool appVisible: showApplications && (!showApplicationsHover || root.isHovered)

  // ----- layout-mode niri data -----
  // Populated by Main.qml via pluginApi.mainInstance. Each entry is the raw
  // niri window object from `niri msg --json windows`.
  readonly property var niriWindows: pluginApi?.mainInstance?.niriWindows || []

  function windowsForWorkspace(wsId) {
    var tiled = [], floating = [];
    for (var i = 0; i < niriWindows.length; i++) {
      var w = niriWindows[i];
      if (w.workspace_id !== wsId) continue;
      if (w.is_floating) floating.push(w); else tiled.push(w);
    }
    tiled.sort(function(a, b) {
      var p = (a.layout?.pos_in_scrolling_layout?.[0] ?? 0) - (b.layout?.pos_in_scrolling_layout?.[0] ?? 0);
      if (p !== 0) return p;
      return (a.layout?.pos_in_scrolling_layout?.[1] ?? 0) - (b.layout?.pos_in_scrolling_layout?.[1] ?? 0);
    });
    floating.sort(function(a, b) {
      return (a.layout?.tile_pos_in_workspace_view?.[0] ?? 0) - (b.layout?.tile_pos_in_workspace_view?.[0] ?? 0);
    });
    return { tiled: tiled, floating: floating };
  }

  implicitWidth: showLayout ? layoutRow.implicitWidth + horizontalPadding * 2 : (appVisible ? (isVertical ? groupedGrid.implicitWidth : Math.round(groupedGrid.implicitWidth + horizontalPadding * hasLabel)) : (isVertical ? barHeight : computeWidth()))
  implicitHeight: showLayout ? barHeight : (appVisible ? (isVertical ? Math.round(groupedGrid.implicitHeight + horizontalPadding * 0.6 * hasLabel) : barHeight) : (isVertical ? computeHeight() : barHeight))

  function getWorkspaceWidth(ws, activeOverride) {
    const d = Math.round(capsuleHeight * root.baseDimensionRatio);
    const isActive = activeOverride !== undefined ? activeOverride : ws.isActive;
    const factor = isActive ? 2.2 : 1;
    if (labelMode === "none") return Style.toOdd(d * factor);
    var displayText = ws.idx.toString();
    if (ws.name && ws.name.length > 0) {
      if (root.labelMode === "name") displayText = ws.name.substring(0, characterCount);
      else if (root.labelMode === "index+name") displayText = ws.idx.toString() + " " + ws.name.substring(0, characterCount);
    }
    const textWidth = displayText.length * (d * 0.4);
    const padding = d * 0.6;
    return Style.toOdd(Math.max(d * factor, textWidth + padding));
  }
  function getWorkspaceHeight(ws, activeOverride) {
    const d = Math.round(capsuleHeight * root.baseDimensionRatio);
    const isActive = activeOverride !== undefined ? activeOverride : ws.isActive;
    return Style.toOdd(d * (isActive ? 2.2 : 1));
  }
  function computeWidth() {
    let total = 0;
    for (var i = 0; i < localWorkspaces.count; i++) total += getWorkspaceWidth(localWorkspaces.get(i));
    total += Math.max(localWorkspaces.count - 1, 0) * spacingBetweenPills;
    total += horizontalPadding * 2;
    return Style.toOdd(total);
  }
  function computeHeight() {
    let total = 0;
    for (var i = 0; i < localWorkspaces.count; i++) total += getWorkspaceHeight(localWorkspaces.get(i));
    total += Math.max(localWorkspaces.count - 1, 0) * spacingBetweenPills;
    total += horizontalPadding * 2;
    return Style.toOdd(total);
  }

  function getFocusedLocalIndex() {
    for (var i = 0; i < localWorkspaces.count; i++) if (localWorkspaces.get(i).isFocused === true) return i;
    return -1;
  }
  function switchByOffset(offset) {
    if (localWorkspaces.count <= 1) return;
    var current = getFocusedLocalIndex();
    if (current < 0) current = 0;
    var next = (current + offset) % localWorkspaces.count;
    if (next < 0) next = localWorkspaces.count - 1;
    if (next === current) return;
    const ws = localWorkspaces.get(next);
    if (ws && ws.idx !== undefined) CompositorService.switchToWorkspace(ws);
  }

  function scheduleRefresh() { if (!isDestroying) Qt.callLater(refreshWorkspaces); }
  Component.onCompleted: scheduleRefresh()
  Component.onDestruction: { isDestroying = true; }
  onScreenChanged: scheduleRefresh()
  onScreenNameChanged: scheduleRefresh()
  onHideUnoccupiedChanged: scheduleRefresh()

  Connections {
    target: CompositorService
    function onWorkspacesChanged() { scheduleRefresh(); }
    function onWindowListChanged() { root.windowRevision++; scheduleRefresh(); }
    function onActiveWindowChanged() { root.windowRevision++; scheduleRefresh(); }
  }

  function refreshWorkspaces() {
    var targetList = [];
    var focusedOutput = null;
    if (followFocusedScreen) {
      for (var i = 0; i < CompositorService.workspaces.count; i++) {
        const ws = CompositorService.workspaces.get(i);
        if (ws.isFocused) focusedOutput = ws.output.toLowerCase();
      }
    }
    if (screen !== null) {
      const sName = screen.name.toLowerCase();
      for (var i = 0; i < CompositorService.workspaces.count; i++) {
        const ws = CompositorService.workspaces.get(i);
        const matchesScreen = CompositorService.globalWorkspaces || (followFocusedScreen && ws.output.toLowerCase() === focusedOutput) || (!followFocusedScreen && ws.output.toLowerCase() === sName);
        if (!matchesScreen) continue;
        if (hideUnoccupied && !ws.isOccupied && !ws.isFocused) continue;
        var d = { id: ws.id, idx: ws.idx, name: ws.name, output: ws.output, isFocused: ws.isFocused, isActive: ws.isActive, isUrgent: ws.isUrgent, isOccupied: ws.isOccupied };
        if (ws.handle !== null && ws.handle !== undefined) d.handle = ws.handle;
        targetList.push(d);
      }
    }
    var i = 0;
    while (i < localWorkspaces.count || i < targetList.length) {
      if (i < localWorkspaces.count && i < targetList.length) {
        var existing = localWorkspaces.get(i);
        var target = targetList[i];
        if (existing.id === target.id) { localWorkspaces.set(i, target); i++; }
        else { localWorkspaces.remove(i); }
      } else if (i < localWorkspaces.count) {
        localWorkspaces.remove(i);
      } else {
        localWorkspaces.append(targetList[i]); i++;
      }
    }
  }

  NPopupContextMenu {
    id: contextMenu
    onVisibleChanged: {
      if (visible) { hoverEval.stop(); root.isHovered = true; } else { hoverEval.restart(); }
    }
    model: {
      var items = [];
      if (root.selectedWindowId) {
        items.push({ "label": I18n.tr("common.focus"), "action": "focus", "icon": "eye" });
        items.push({ "label": I18n.tr("common.close"), "action": "close", "icon": "x" });
      }
      items.push({ "label": pluginApi?.tr("menu.settings"), "action": "widget-settings", "icon": "settings" });
      return items;
    }
    onTriggered: (action, item) => {
      contextMenu.close();
      PanelService.closeContextMenu(screen);
      const w = root.getSelectedWindow();
      if (action === "focus" && w) CompositorService.focusWindow(w);
      else if (action === "close" && w) CompositorService.closeWindow(w);
      else if (action === "widget-settings") BarService.openPluginSettings(screen, pluginApi.manifest);
      root.selectedWindowId = "";
      root.selectedAppId = "";
    }
  }

  Rectangle {
    id: workspaceBackground
    visible: !appVisible && !showLayout
    width: isVertical ? capsuleHeight : parent.width
    height: isVertical ? parent.height : capsuleHeight
    radius: Style.radiusM
    color: Style.capsuleColor
    border.color: Style.capsuleBorderColor
    border.width: Style.capsuleBorderWidth
    x: isVertical ? Style.pixelAlignCenter(parent.width, width) : 0
    y: isVertical ? 0 : Style.pixelAlignCenter(parent.height, height)
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.RightButton
      onClicked: mouse => {
        if (mouse.button === Qt.RightButton) PanelService.showContextMenu(contextMenu, workspaceBackground, screen);
      }
    }
  }

  Timer { id: wheelDebounce; interval: 150; onTriggered: { root.wheelCooldown = false; root.wheelAccumulatedDelta = 0; } }
  WheelHandler {
    target: root
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    enabled: root.enableScrollWheel
    onWheel: function (event) {
      if (root.wheelCooldown) return;
      var dy = event.angleDelta.y, dx = event.angleDelta.x;
      var delta = Math.abs(dy) >= Math.abs(dx) ? dy : dx;
      root.wheelAccumulatedDelta += delta;
      if (Math.abs(root.wheelAccumulatedDelta) >= 120) {
        var direction = root.wheelAccumulatedDelta > 0 ? -1 : 1;
        if (root.reverseScroll) direction *= -1;
        root.switchByOffset(direction);
        root.wheelCooldown = true;
        wheelDebounce.restart();
        root.wheelAccumulatedDelta = 0;
        event.accepted = true;
      }
    }
  }

  // Horizontal pills
  Row {
    spacing: spacingBetweenPills
    x: horizontalPadding
    y: 0
    visible: !isVertical && !appVisible && !showLayout
    Repeater {
      model: localWorkspaces
      delegate: WorkspacePill {
        required property var model
        workspace: model
        isVertical: false
        baseDimensionRatio: root.baseDimensionRatio
        capsuleHeight: root.capsuleHeight
        barHeight: root.barHeight
        labelMode: root.labelMode
        fontWeight: root.fontWeight
        characterCount: root.characterCount
        textRatio: root.textRatio
        showLabelsOnlyWhenOccupied: root.showLabelsOnlyWhenOccupied
        focusedColor: root.focusedColor
        occupiedColor: root.occupiedColor
        emptyColor: root.emptyColor
        masterProgress: root.masterProgress
        effectsActive: root.effectsActive
        effectColor: root.effectColor
        getWorkspaceWidth: root.getWorkspaceWidth
        getWorkspaceHeight: root.getWorkspaceHeight
      }
    }
  }

  // Vertical pills
  Column {
    spacing: spacingBetweenPills
    x: 0
    y: horizontalPadding
    visible: isVertical && !appVisible && !showLayout
    Repeater {
      model: localWorkspaces
      delegate: WorkspacePill {
        required property var model
        workspace: model
        isVertical: true
        baseDimensionRatio: root.baseDimensionRatio
        capsuleHeight: root.capsuleHeight
        barHeight: root.barHeight
        labelMode: root.labelMode
        fontWeight: root.fontWeight
        characterCount: root.characterCount
        textRatio: root.textRatio
        showLabelsOnlyWhenOccupied: root.showLabelsOnlyWhenOccupied
        focusedColor: root.focusedColor
        occupiedColor: root.occupiedColor
        emptyColor: root.emptyColor
        masterProgress: root.masterProgress
        effectsActive: root.effectsActive
        effectColor: root.effectColor
        getWorkspaceWidth: root.getWorkspaceWidth
        getWorkspaceHeight: root.getWorkspaceHeight
      }
    }
  }

  // ======================================================================
  // showLayout mode — niri window minimap, per workspace shown on this screen
  // ======================================================================
  Row {
    id: layoutRow
    visible: showLayout
    spacing: Style.marginS
    x: horizontalPadding
    y: 0
    height: parent.height

    Repeater {
      model: showLayout ? localWorkspaces : null
      delegate: Item {
        id: wsLayout
        required property var model

        // Binding re-evaluates whenever root.niriWindows changes.
        readonly property var winSets: root.windowsForWorkspace(model.id)

        readonly property int totalTiledColumns: {
          var cols = {};
          for (var i = 0; i < winSets.tiled.length; i++) {
            var x = winSets.tiled[i].layout?.pos_in_scrolling_layout?.[0] ?? 0;
            cols[x] = true;
          }
          return Object.keys(cols).length;
        }
        readonly property bool hasFloating: {
          if (root.layoutShowFloating === "never") return false;
          if (root.layoutShowFloating === "always") return true;
          return winSets.floating.length > 0;
        }

        readonly property real maxHeight: barHeight - Style.marginXS * 2
        readonly property real screenW: {
          var out = CompositorService.displayScales[model.output];
          return (out && out.width) ? out.width : (screen ? screen.width : 1920);
        }
        readonly property real screenH: {
          var out = CompositorService.displayScales[model.output];
          return (out && out.height) ? out.height : (screen ? screen.height : 1080);
        }
        readonly property real scale: maxHeight / (screenH * 0.90)
        readonly property real maxWidth: Math.max(40, screenW * scale * 0.6 * root.layoutWorkspaceWidthScale)

        width: Math.max(40, layoutContent.implicitWidth + Style.marginS * 2)
        height: barHeight

        Rectangle {
          anchors.fill: parent
          radius: Style.radiusM
          color: "transparent"
          border.width: 0

          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
              if (mouse.button === Qt.LeftButton) CompositorService.switchToWorkspace(model);
              else PanelService.showContextMenu(contextMenu, parent, screen);
            }
          }
        }

        // Workspace number badge
        NText {
          anchors.left: parent.left
          anchors.leftMargin: Style.marginXS
          anchors.verticalCenter: parent.verticalCenter
          visible: root.labelMode !== "none"
          text: (model.name && model.name.length > 0 && root.labelMode === "name")
                ? model.name.substring(0, root.characterCount)
                : model.idx.toString()
          family: Settings.data.ui.fontFixed
          font.pointSize: barFontSize * 0.75
          font.weight: fontWeight
          color: model.isFocused ? Color.resolveColorKey(root.focusedColor) : Color.resolveColorKey(root.occupiedColor)
          applyUiScale: false
        }

        Row {
          id: layoutContent
          anchors.verticalCenter: parent.verticalCenter
          x: Style.marginS + (root.labelMode !== "none" ? Style.marginL : 0)
          spacing: root.layoutTileSpacing

          // Floating (left side)
          NiriFloatingView {
            visible: wsLayout.hasFloating && root.layoutFloatingPosition === "left"
            height: wsLayout.maxHeight
            width: wsLayout.maxWidth
            windows: wsLayout.winSets.floating
            scaleFactor: wsLayout.scale
            minimumTileSize: root.layoutMinimumTileSize
            screenName: root.screenName
            focusedColor: Color.resolveColorKey(root.layoutFocusedTileColor)
            occupiedColor: Color.resolveColorKey(root.layoutUnfocusedTileColor)
            onWindowClicked: (w, btn) => root._handleTileClick(w, btn)
          }

          // Tiled columns
          NiriColumnView {
            visible: wsLayout.winSets.tiled.length > 0
            height: wsLayout.maxHeight
            tiled: wsLayout.winSets.tiled
            scaleFactor: wsLayout.scale
            screenHeightPx: wsLayout.screenH
            minimumTileSize: root.layoutMinimumTileSize
            tileSpacing: root.layoutTileSpacing
            screenName: root.screenName
            focusedColor: Color.resolveColorKey(root.layoutFocusedTileColor)
            occupiedColor: Color.resolveColorKey(root.layoutUnfocusedTileColor)
            onWindowClicked: (w, btn) => root._handleTileClick(w, btn)
          }

          // Floating (right side)
          NiriFloatingView {
            visible: wsLayout.hasFloating && root.layoutFloatingPosition === "right"
            height: wsLayout.maxHeight
            width: wsLayout.maxWidth
            windows: wsLayout.winSets.floating
            scaleFactor: wsLayout.scale
            minimumTileSize: root.layoutMinimumTileSize
            screenName: root.screenName
            focusedColor: Color.resolveColorKey(root.layoutFocusedTileColor)
            occupiedColor: Color.resolveColorKey(root.layoutUnfocusedTileColor)
            onWindowClicked: (w, btn) => root._handleTileClick(w, btn)
          }
        }
      }
    }
  }

  function _handleTileClick(w, btn) {
    if (!w) return;
    if (btn === Qt.LeftButton) {
      CompositorService.focusWindow({ id: w.id });
    } else if (btn === Qt.MiddleButton) {
      CompositorService.closeWindow({ id: w.id });
    } else if (btn === Qt.RightButton) {
      selectedWindowId = String(w.id);
      selectedAppId = w.app_id || "";
      PanelService.showContextMenu(contextMenu, root, screen);
    }
  }

  Component {
    id: groupedWorkspaceDelegate

    Rectangle {
      id: groupedContainer
      required property var model
      property var workspaceModel: model
      property var liveWindows: []
      property bool hasWindows: liveWindows.length > 0

      function updateWindows() {
        var wsId = workspaceModel?.id;
        if (wsId !== undefined && wsId !== null) liveWindows = CompositorService.getWindowsForWorkspace(wsId);
        else liveWindows = [];
      }
      Component.onCompleted: Qt.callLater(updateWindows)
      onWorkspaceModelChanged: Qt.callLater(updateWindows)

      Connections {
        target: root
        function onWindowRevisionChanged() { Qt.callLater(groupedContainer.updateWindows); }
      }

      HoverHandler { id: groupHoverHandler }

      width: Style.toOdd((hasWindows ? groupedIconsFlow.implicitWidth : root.iconSize) + (root.isVertical ? (root.baseItemSize - root.iconSize + Style.marginXS) : Style.marginXL))
      height: Style.toOdd((hasWindows ? groupedIconsFlow.implicitHeight : root.iconSize) + (root.isVertical ? Style.marginL : (root.baseItemSize - root.iconSize + Style.marginXS)))
      color: Style.capsuleColor
      radius: Style.radiusS
      border.color: Settings.data.bar.showOutline ? Style.capsuleBorderColor : Qt.alpha((workspaceModel.isFocused ? Color.mPrimary : (groupHoverHandler.hovered ? Color.mHover : Color.mOutline)), root.groupedBorderOpacity)
      border.width: Style.borderS

      Behavior on width { NumberAnimation { duration: Style.animationFast; easing.type: Easing.OutCubic } }
      Behavior on height { NumberAnimation { duration: Style.animationFast; easing.type: Easing.OutCubic } }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: true
        onPressed: mouse => { if (mouse.button === Qt.LeftButton) CompositorService.switchToWorkspace(groupedContainer.workspaceModel); }
        onReleased: mouse => {
          if (mouse.button === Qt.RightButton) {
            mouse.accepted = true;
            root.selectedWindowId = "";
            root.selectedAppId = "";
            PanelService.showContextMenu(contextMenu, root, screen, groupedContainer);
          }
        }
      }

      Flow {
        id: groupedIconsFlow
        x: Style.pixelAlignCenter(parent.width, width)
        y: Style.pixelAlignCenter(parent.height, height)
        spacing: 2
        flow: root.isVertical ? Flow.TopToBottom : Flow.LeftToRight

        Repeater {
          model: groupedContainer.liveWindows
          delegate: Item {
            id: groupedTaskbarItem
            readonly property bool isFocused: modelData?.isFocused ?? false
            width: root.iconSize
            height: root.iconSize

            HoverHandler { id: windowHoverHandler }

            IconImage {
              id: groupedAppIcon
              width: parent.width
              height: parent.height
              source: { root.iconRevision; return ThemeIcons.iconForAppId(modelData?.appId?.toLowerCase()); }
              smooth: true
              asynchronous: true
              opacity: groupedTaskbarItem.isFocused ? Style.opacityFull : root.unfocusedIconsOpacity

              Rectangle {
                visible: groupedTaskbarItem.isFocused || windowHoverHandler.hovered
                anchors.bottomMargin: -2
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: Style.toOdd(root.iconSize * 0.25)
                height: 4
                color: groupedTaskbarItem.isFocused ? Color.mPrimary : Color.mHover
                radius: Math.min(Style.radiusXXS, width / 2)
              }
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              preventStealing: true
              onPressed: mouse => { if (mouse.button === Qt.LeftButton && modelData) CompositorService.focusWindow(modelData); }
              onReleased: mouse => {
                if (mouse.button === Qt.RightButton && modelData) {
                  mouse.accepted = true;
                  root.selectedWindowId = modelData.id || modelData.address || "";
                  root.selectedAppId = modelData.appId;
                  PanelService.showContextMenu(contextMenu, root, screen, groupedTaskbarItem);
                }
              }
              onEntered: { if (modelData) TooltipService.show(groupedTaskbarItem, modelData.title || modelData.appId || "Unknown app.", BarService.getTooltipDirection(root.screenName)); }
              onExited: TooltipService.hide()
            }
          }
        }
      }

      Item {
        id: groupedWorkspaceNumberContainer
        visible: root.labelMode !== "none" && root.showBadge && (!root.showLabelsOnlyWhenOccupied || groupedContainer.hasWindows || groupedContainer.workspaceModel.isFocused)
        anchors { left: parent.left; top: parent.top; leftMargin: -Style.fontSizeXS * 0.55; topMargin: -Style.fontSizeXS * 0.25 }
        width: Math.max(groupedWorkspaceNumber.implicitWidth + Style.margin2XS, Style.fontSizeXXS * 2)
        height: Math.max(groupedWorkspaceNumber.implicitHeight + Style.marginXS, Style.fontSizeXXS * 2)

        Rectangle {
          anchors.fill: parent
          radius: Math.min(Style.radiusL, width / 2)
          color: {
            if (groupedContainer.workspaceModel.isFocused) return Color.resolveColorKey(root.focusedColor);
            if (groupedContainer.workspaceModel.isUrgent) return Color.mError;
            if (groupedContainer.hasWindows) return Color.resolveColorKey(root.occupiedColor);
            return Color.resolveColorKey(root.emptyColor);
          }
          scale: groupedContainer.workspaceModel.isActive ? 1.0 : 0.8
          Behavior on scale { NumberAnimation { duration: Style.animationNormal; easing.type: Easing.OutBack } }
          Behavior on color { enabled: !Color.isTransitioning; ColorAnimation { duration: Style.animationFast; easing.type: Easing.InOutCubic } }
        }

        NText {
          id: groupedWorkspaceNumber
          anchors.centerIn: parent
          text: {
            if (groupedContainer.workspaceModel.name && groupedContainer.workspaceModel.name.length > 0) {
              if (root.labelMode === "name") return groupedContainer.workspaceModel.name.substring(0, root.characterCount);
              if (root.labelMode === "index+name") return (groupedContainer.workspaceModel.idx.toString() + groupedContainer.workspaceModel.name.substring(0, 1));
            }
            return groupedContainer.workspaceModel.idx.toString();
          }
          family: Settings.data.ui.fontFixed
          font { pointSize: barFontSize * 0.75; weight: fontWeight; capitalization: Font.AllUppercase }
          applyUiScale: false
          color: {
            if (groupedContainer.workspaceModel.isFocused) return Color.resolveOnColorKey(root.focusedColor);
            if (groupedContainer.workspaceModel.isUrgent) return Color.mOnError;
            if (groupedContainer.hasWindows) return Color.resolveOnColorKey(root.occupiedColor);
            return Color.resolveOnColorKey(root.emptyColor);
          }
        }
      }
    }
  }

  Flow {
    id: groupedGrid
    visible: appVisible
    x: root.isVertical ? Style.pixelAlignCenter(parent.width, width) : Math.round(horizontalPadding * root.hasLabel)
    y: root.isVertical ? Math.round(horizontalPadding * 0.4 * root.hasLabel) : Style.pixelAlignCenter(parent.height, height)
    spacing: Style.marginS
    flow: root.isVertical ? Flow.TopToBottom : Flow.LeftToRight

    Repeater {
      model: appVisible ? localWorkspaces : null
      delegate: groupedWorkspaceDelegate
    }
  }
}
