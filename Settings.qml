import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Services.Compositor
import qs.Widgets

ColumnLayout {
  id: root
  spacing: Style.marginM

  property var pluginApi: null

  readonly property var cfg: pluginApi?.pluginSettings || ({})
  readonly property var defaults: pluginApi?.manifest?.metadata?.defaultSettings || ({})

  function s(key) { return cfg[key] !== undefined ? cfg[key] : defaults[key]; }

  // Edit copies
  property string valueLabelMode: s("labelMode")
  property bool valueHideUnoccupied: !!s("hideUnoccupied")
  property bool valueFollowFocusedScreen: !!s("followFocusedScreen")
  property int valueCharacterCount: s("characterCount") | 0
  property real valuePillSize: s("pillSize")
  property string valueFontWeight: s("fontWeight")

  property bool valueShowApplications: !!s("showApplications")
  property bool valueShowApplicationsHover: !!s("showApplicationsHover")
  property bool valueShowLayout: !!s("showLayout")

  property bool valueShowLabelsOnlyWhenOccupied: !!s("showLabelsOnlyWhenOccupied")
  property bool valueColorizeIcons: !!s("colorizeIcons")
  property real valueUnfocusedIconsOpacity: s("unfocusedIconsOpacity")
  property real valueGroupedBorderOpacity: s("groupedBorderOpacity")
  property bool valueEnableScrollWheel: !!s("enableScrollWheel")
  property real valueIconScale: s("iconScale")
  property string valueFocusedColor: s("focusedColor")
  property string valueOccupiedColor: s("occupiedColor")
  property string valueEmptyColor: s("emptyColor")
  property bool valueShowBadge: !!s("showBadge")

  property real valueLayoutWorkspaceWidthScale: s("layoutWorkspaceWidthScale")
  property int valueLayoutMinimumTileSize: s("layoutMinimumTileSize") | 0
  property int valueLayoutTileSpacing: s("layoutTileSpacing") | 0
  property string valueLayoutFloatingPosition: s("layoutFloatingPosition")
  property string valueLayoutShowFloating: s("layoutShowFloating")
  property string valueLayoutFocusedTileColor: s("layoutFocusedTileColor")
  property string valueLayoutUnfocusedTileColor: s("layoutUnfocusedTileColor")

  function saveSettings() {
    if (!pluginApi) return;
    var ps = pluginApi.pluginSettings;
    ps.labelMode = valueLabelMode;
    ps.hideUnoccupied = valueHideUnoccupied;
    ps.followFocusedScreen = valueFollowFocusedScreen;
    ps.characterCount = valueCharacterCount;
    ps.pillSize = valuePillSize;
    ps.fontWeight = valueFontWeight;
    ps.showApplications = valueShowApplications;
    ps.showApplicationsHover = valueShowApplicationsHover;
    ps.showLayout = valueShowLayout;
    ps.showLabelsOnlyWhenOccupied = valueShowLabelsOnlyWhenOccupied;
    ps.colorizeIcons = valueColorizeIcons;
    ps.unfocusedIconsOpacity = valueUnfocusedIconsOpacity;
    ps.groupedBorderOpacity = valueGroupedBorderOpacity;
    ps.enableScrollWheel = valueEnableScrollWheel;
    ps.iconScale = valueIconScale;
    ps.focusedColor = valueFocusedColor;
    ps.occupiedColor = valueOccupiedColor;
    ps.emptyColor = valueEmptyColor;
    ps.showBadge = valueShowBadge;
    ps.layoutWorkspaceWidthScale = valueLayoutWorkspaceWidthScale;
    ps.layoutMinimumTileSize = valueLayoutMinimumTileSize;
    ps.layoutTileSpacing = valueLayoutTileSpacing;
    ps.layoutFloatingPosition = valueLayoutFloatingPosition;
    ps.layoutShowFloating = valueLayoutShowFloating;
    ps.layoutFocusedTileColor = valueLayoutFocusedTileColor;
    ps.layoutUnfocusedTileColor = valueLayoutUnfocusedTileColor;
    pluginApi.saveSettings();
  }

  NComboBox {
    label: I18n.tr("bar.workspace.label-mode-label")
    model: [
      { "key": "none", "name": I18n.tr("common.none") },
      { "key": "index", "name": I18n.tr("options.workspace-labels.index") },
      { "key": "name", "name": I18n.tr("options.workspace-labels.name") },
      { "key": "index+name", "name": I18n.tr("options.workspace-labels.index-and-name") }
    ]
    currentKey: valueLabelMode
    onSelected: key => valueLabelMode = key
    minimumWidth: 200
  }

  NSpinBox {
    label: I18n.tr("bar.workspace.character-count-label")
    from: 1; to: 10
    value: valueCharacterCount
    onValueChanged: valueCharacterCount = value
    visible: valueLabelMode === "name"
  }

  NValueSlider {
    label: I18n.tr("bar.workspace.pill-size-label")
    from: 0.4; to: 1.0; stepSize: 0.01
    value: valuePillSize
    defaultValue: defaults.pillSize
    showReset: true
    onMoved: value => valuePillSize = value
    text: Math.round(valuePillSize * 100) + "%"
    visible: !valueShowApplications && !valueShowLayout
  }

  NComboBox {
    label: I18n.tr("bar.workspace.font-weight-label")
    model: [
      { "key": "regular", "name": I18n.tr("common.font-weight-regular") },
      { "key": "medium", "name": I18n.tr("common.font-weight-medium") },
      { "key": "semibold", "name": I18n.tr("common.font-weight-semibold") },
      { "key": "bold", "name": I18n.tr("common.font-weight-bold") }
    ]
    currentKey: valueFontWeight
    onSelected: key => valueFontWeight = key
    minimumWidth: 200
  }

  NToggle {
    label: I18n.tr("bar.workspace.hide-unoccupied-label")
    checked: valueHideUnoccupied
    onToggled: checked => valueHideUnoccupied = checked
  }

  NToggle {
    label: I18n.tr("bar.workspace.follow-focused-screen-label")
    checked: valueFollowFocusedScreen
    onToggled: checked => valueFollowFocusedScreen = checked
  }

  NToggle {
    label: I18n.tr("bar.workspace.enable-scrollwheel-label")
    checked: valueEnableScrollWheel
    onToggled: checked => valueEnableScrollWheel = checked
  }

  NDivider { Layout.fillWidth: true }

  // Show applications (mutually exclusive with Show layout)
  NToggle {
    label: I18n.tr("bar.workspace.show-applications-label")
    checked: valueShowApplications
    onToggled: checked => {
      valueShowApplications = checked;
      if (checked) valueShowLayout = false;
    }
  }
  NToggle {
    label: I18n.tr("bar.workspace.show-applications-hover-label")
    checked: valueShowApplicationsHover
    onToggled: checked => valueShowApplicationsHover = checked
    visible: valueShowApplications
  }

  // The plugin's headline feature.
  NToggle {
    label: pluginApi?.tr("settings.show-layout.label")
    description: pluginApi?.tr("settings.show-layout.desc")
    checked: valueShowLayout
    enabled: CompositorService.isNiri
    onToggled: checked => {
      valueShowLayout = checked;
      if (checked) valueShowApplications = false;
    }
  }

  NText {
    visible: !CompositorService.isNiri
    text: pluginApi?.tr("settings.show-layout.niri-only")
    color: Color.mError
    wrapMode: Text.WordWrap
    Layout.fillWidth: true
  }

  // Layout-specific options
  NSpinBox {
    label: pluginApi?.tr("settings.layout-min-tile.label")
    description: pluginApi?.tr("settings.layout-min-tile.desc")
    from: 1; to: 32
    value: valueLayoutMinimumTileSize
    onValueChanged: valueLayoutMinimumTileSize = value
    visible: valueShowLayout
  }
  NSpinBox {
    label: pluginApi?.tr("settings.layout-spacing.label")
    description: pluginApi?.tr("settings.layout-spacing.desc")
    from: 0; to: 16
    value: valueLayoutTileSpacing
    onValueChanged: valueLayoutTileSpacing = value
    visible: valueShowLayout
  }
  NComboBox {
    label: pluginApi?.tr("settings.layout-floating-position.label")
    model: [
      { "key": "left", "name": pluginApi?.tr("common.left") },
      { "key": "right", "name": pluginApi?.tr("common.right") }
    ]
    currentKey: valueLayoutFloatingPosition
    onSelected: key => valueLayoutFloatingPosition = key
    visible: valueShowLayout
    minimumWidth: 200
  }
  NComboBox {
    label: pluginApi?.tr("settings.layout-show-floating.label")
    model: [
      { "key": "auto", "name": pluginApi?.tr("settings.layout-show-floating.auto") },
      { "key": "always", "name": pluginApi?.tr("settings.layout-show-floating.always") },
      { "key": "never", "name": pluginApi?.tr("settings.layout-show-floating.never") }
    ]
    currentKey: valueLayoutShowFloating
    onSelected: key => valueLayoutShowFloating = key
    visible: valueShowLayout
    minimumWidth: 200
  }
  NColorChoice {
    label: pluginApi?.tr("settings.layout-focused-tile-color.label")
    currentKey: valueLayoutFocusedTileColor
    onSelected: key => valueLayoutFocusedTileColor = key
    visible: valueShowLayout
  }
  NColorChoice {
    label: pluginApi?.tr("settings.layout-unfocused-tile-color.label")
    currentKey: valueLayoutUnfocusedTileColor
    onSelected: key => valueLayoutUnfocusedTileColor = key
    visible: valueShowLayout
  }
  NValueSlider {
    label: pluginApi?.tr("settings.layout-width-scale.label")
    description: pluginApi?.tr("settings.layout-width-scale.desc")
    from: 0.3; to: 2.0; stepSize: 0.05
    value: valueLayoutWorkspaceWidthScale
    defaultValue: defaults.layoutWorkspaceWidthScale
    showReset: true
    onMoved: value => valueLayoutWorkspaceWidthScale = value
    text: Math.round(valueLayoutWorkspaceWidthScale * 100) + "%"
    visible: valueShowLayout
  }

  NDivider { Layout.fillWidth: true }

  NColorChoice {
    label: I18n.tr("bar.workspace.focused-color-label")
    currentKey: valueFocusedColor
    onSelected: key => valueFocusedColor = key
  }
  NColorChoice {
    label: I18n.tr("bar.workspace.occupied-color-label")
    currentKey: valueOccupiedColor
    onSelected: key => valueOccupiedColor = key
  }
  NColorChoice {
    label: I18n.tr("bar.workspace.empty-color-label")
    currentKey: valueEmptyColor
    onSelected: key => valueEmptyColor = key
  }
}
