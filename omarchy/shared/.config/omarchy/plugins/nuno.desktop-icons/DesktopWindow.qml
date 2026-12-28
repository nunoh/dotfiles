import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: root

  required property var targetScreen
  required property var items
  required property string desktopDir

  signal openItem(var item)
  signal previewItem(var item)
  signal openFolderInFolio(string path)
  signal copyPath(string path)
  signal trashItem(var item)
  signal renameItem(var item, string newName)
  signal refreshRequested()

  property string selectedPath: ""

  // Context menu state
  property bool menuOpen: false
  property var menuItem: null
  property real menuX: 0
  property real menuY: 0

  // Rename dialog state
  property bool renameOpen: false
  property var renameTarget: null
  property string renameError: ""

  readonly property int edgeMargin: Math.max(16, Style.gapsOut * 3)
  readonly property int cellWidth: Math.round(Style.space(98))
  readonly property int cellHeight: Math.round(Style.space(102))
  readonly property int iconBoxSize: Math.round(Style.space(48))
  readonly property int gridGapX: Math.round(Style.space(8))
  readonly property int gridGapY: Math.round(Style.space(8))

  function selectedIndex() {
    if (!root.items || !root.selectedPath) return -1
    for (var i = 0; i < root.items.length; i++) {
      if (root.items[i].path === root.selectedPath) return i
    }
    return -1
  }

  function selectedItem() {
    var idx = selectedIndex()
    return idx >= 0 ? root.items[idx] : null
  }

  function moveSelection(delta) {
    if (!root.items || root.items.length === 0) return
    var idx = selectedIndex()
    if (idx < 0) {
      root.selectedPath = root.items[0].path
      return
    }
    var next = Math.max(0, Math.min(root.items.length - 1, idx + delta))
    root.selectedPath = root.items[next].path
  }

  function closeMenu() {
    menuOpen = false
    menuItem = null
  }

  function openContextMenu(item, xPos, yPos) {
    selectedPath = item.path
    menuItem = item
    menuX = xPos
    menuY = yPos
    menuOpen = true
  }

  function startRename(item) {
    closeMenu()
    renameTarget = item
    renameError = ""
    renameOpen = true
    renameField.text = item.fileName
    Qt.callLater(function() {
      renameField.forceActiveFocus()
      var dot = item.isDir ? -1 : item.fileName.lastIndexOf(".")
      if (dot > 0) renameField.select(0, dot)
      else renameField.selectAll()
    })
  }

  function closeRename() {
    renameOpen = false
    renameTarget = null
    renameError = ""
  }

  function commitRename() {
    if (!renameTarget) return
    var nextName = String(renameField.text || "").trim()
    if (nextName.length === 0) {
      renameError = "Name cannot be empty"
      return
    }
    if (nextName.indexOf("/") !== -1 || nextName === "." || nextName === "..") {
      renameError = "Invalid file name"
      return
    }
    if (nextName === renameTarget.fileName) {
      closeRename()
      return
    }
    for (var i = 0; i < root.items.length; i++) {
      if (root.items[i].fileName === nextName) {
        renameError = "A file with that name already exists"
        return
      }
    }
    var target = renameTarget
    closeRename()
    root.renameItem(target, nextName)
  }

  function resolveIconSource(item) {
    if (!item) return ""
    // For .desktop app shortcuts, prefer Omarchy's active app icon theme (e.g. Papercraft)
    if (item.isDesktopFile && item.iconName) {
      var themed = Quickshell.iconPath(item.iconName, true)
      if (themed && themed.length > 0) return themed
    }
    // Prefer guaranteed crisp vector SVG path from desktop_list.py
    if (item.iconPath && item.iconPath.length > 0) {
      return Util.fileUrl(item.iconPath)
    }
    if (item.iconName && item.iconName.length > 0) {
      var fallback = Quickshell.iconPath(item.iconName, true)
      if (fallback && fallback.length > 0) return fallback
    }
    return ""
  }

  // Main desktop icons surface on WlrLayer.Bottom (above wallpaper, below all windows)
  PanelWindow {
    id: surface
    screen: root.targetScreen
    visible: root.targetScreen !== null
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }

    WlrLayershell.namespace: "nuno-desktop-icons"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0

    readonly property real dpr: screen ? screen.devicePixelRatio : 1
    readonly property int availHeight: Math.max(root.cellHeight, surface.height - root.edgeMargin * 2)
    readonly property int rowsPerCol: Math.max(1, Math.floor((availHeight + root.gridGapY) / (root.cellHeight + root.gridGapY)))
    readonly property int totalItems: root.items ? root.items.length : 0
    readonly property int colCount: totalItems > 0 ? Math.ceil(totalItems / rowsPerCol) : 0
    readonly property int usedRows: totalItems > 0 ? Math.min(totalItems, rowsPerCol) : 0

    // Only capture clicks inside the occupied icon grid so clicking/double-clicking
    // empty wallpaper still passes straight through to Omarchy's wallpaper/theme switcher.
    mask: Region {
      item: surface.totalItems > 0 ? gridBounds : null
    }

    Item {
      id: keyHandler
      anchors.fill: parent
      focus: !root.menuOpen && !root.renameOpen

      Keys.onPressed: function(event) {
        if (root.menuOpen || root.renameOpen) return
        var sel = root.selectedItem()
        if (event.key === Qt.Key_Space) {
          if (sel) {
            root.previewItem(sel)
            event.accepted = true
          }
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          if (sel) {
            root.openItem(sel)
            event.accepted = true
          }
        } else if (event.key === Qt.Key_F2) {
          if (sel) {
            root.startRename(sel)
            event.accepted = true
          }
        } else if (event.key === Qt.Key_Delete) {
          if (sel) {
            root.trashItem(sel)
            event.accepted = true
          }
        } else if (event.key === Qt.Key_Escape) {
          root.selectedPath = ""
          event.accepted = true
        } else if (event.key === Qt.Key_Down) {
          root.moveSelection(1)
          event.accepted = true
        } else if (event.key === Qt.Key_Up) {
          root.moveSelection(-1)
          event.accepted = true
        } else if (event.key === Qt.Key_Right) {
          root.moveSelection(surface.rowsPerCol)
          event.accepted = true
        } else if (event.key === Qt.Key_Left) {
          root.moveSelection(-surface.rowsPerCol)
          event.accepted = true
        }
      }
    }

    Item {
      id: gridBounds
      x: root.edgeMargin
      y: root.edgeMargin
      width: surface.colCount > 0 ? surface.colCount * root.cellWidth + (surface.colCount - 1) * root.gridGapX : 0
      height: surface.usedRows > 0 ? surface.usedRows * root.cellHeight + (surface.usedRows - 1) * root.gridGapY : 0

      Repeater {
        model: root.items

        delegate: Item {
          id: tile
          required property var modelData
          required property int index

          readonly property int col: Math.floor(index / surface.rowsPerCol)
          readonly property int row: index % surface.rowsPerCol
          readonly property bool isSelected: root.selectedPath === modelData.path
          readonly property bool isHovered: tileMouse.containsMouse

          x: col * (root.cellWidth + root.gridGapX)
          y: row * (root.cellHeight + root.gridGapY)
          width: root.cellWidth
          height: root.cellHeight

          // Hover & selection card
          Rectangle {
            anchors.fill: parent
            radius: Math.max(6, Style.cornerRadius)
            color: tile.isSelected
              ? Util.alpha(Commons.Color.accent, 0.28)
              : (tile.isHovered ? Qt.rgba(0, 0, 0, 0.34) : "transparent")
            border.width: tile.isSelected || tile.isHovered ? 1 : 0
            border.color: tile.isSelected
              ? Util.alpha(Commons.Color.accent, 0.78)
              : Qt.rgba(1, 1, 1, 0.22)

            Behavior on color {
              ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
            }
          }

          Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.round(Style.space(8))
            spacing: Math.round(Style.space(6))
            width: parent.width - Math.round(Style.space(8))

            // Icon or rounded image thumbnail
            Item {
              id: iconHolder
              width: root.iconBoxSize
              height: root.iconBoxSize
              anchors.horizontalCenter: parent.horizontalCenter

              // Crisp rounded image thumbnail for image files
              Item {
                visible: tile.modelData.isImage
                anchors.fill: parent

                Rectangle {
                  id: thumbFrame
                  anchors.fill: parent
                  radius: Math.max(6, Math.min(10, Style.cornerRadius > 0 ? Style.cornerRadius : 7))
                  color: Qt.rgba(0, 0, 0, 0.35)
                  border.width: 1
                  border.color: Qt.rgba(1, 1, 1, 0.28)
                }

                Item {
                  id: thumbMask
                  anchors.fill: parent
                  anchors.margins: 1
                  visible: false
                  layer.enabled: tile.modelData.isImage

                  Rectangle {
                    anchors.fill: parent
                    radius: Math.max(5, thumbFrame.radius - 1)
                    color: "white"
                  }
                }

                Image {
                  anchors.fill: parent
                  anchors.margins: 1
                  source: tile.modelData.isImage
                    ? (Util.fileUrl(tile.modelData.path) + "?v=" + tile.modelData.mtime)
                    : ""
                  sourceSize.width: Math.ceil(root.iconBoxSize * surface.dpr)
                  sourceSize.height: Math.ceil(root.iconBoxSize * surface.dpr)
                  fillMode: Image.PreserveAspectCrop
                  asynchronous: true
                  smooth: true
                  mipmap: true
                  cache: false
                  layer.enabled: tile.modelData.isImage
                  layer.smooth: true
                  layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: thumbMask
                  }
                }
              }

              // Crisp vector SVG icon for folders, files, and .desktop apps
              Image {
                id: vectorIcon
                visible: !tile.modelData.isImage && source !== ""
                anchors.centerIn: parent
                width: root.iconBoxSize
                height: root.iconBoxSize
                source: tile.modelData.isImage ? "" : root.resolveIconSource(tile.modelData)
                sourceSize.width: Math.ceil(root.iconBoxSize * surface.dpr)
                sourceSize.height: Math.ceil(root.iconBoxSize * surface.dpr)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                mipmap: true
              }

              // Fallback Nerd Font glyph if no icon found
              Text {
                visible: !tile.modelData.isImage && (vectorIcon.source === "" || vectorIcon.status === Image.Error)
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: tile.modelData.isDir ? "\u{F024B}" : "\u{F0214}"
                color: Commons.Color.foreground
                font.family: Style.font.family
                font.pixelSize: Math.round(root.iconBoxSize * 0.78)
                style: Text.Outline
                styleColor: Qt.rgba(0, 0, 0, 0.7)
              }

              // Subtle symlink corner badge
              Rectangle {
                visible: tile.modelData.isSymlink
                width: Math.round(Style.space(16))
                height: width
                radius: Math.round(width / 2)
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                color: Qt.rgba(0, 0, 0, 0.72)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.45)

                Text {
                  anchors.centerIn: parent
                  textFormat: Text.PlainText
                  text: "↗"
                  color: "#ffffff"
                  font.pixelSize: Math.max(9, Math.round(parent.height * 0.65))
                  font.bold: true
                }
              }
            }

            // Crisp, legible 2-line filename over any wallpaper
            Item {
              width: parent.width
              height: labelText.implicitHeight + 4

              Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width, labelText.paintedWidth + 10)
                height: labelText.paintedHeight + 4
                radius: Math.max(4, Math.min(6, Style.cornerRadius > 0 ? Style.cornerRadius : 4))
                color: tile.isSelected
                  ? Util.alpha(Commons.Color.background, 0.78)
                  : Qt.rgba(0, 0, 0, 0.46)
              }

              Text {
                id: labelText
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 8
                textFormat: Text.PlainText
                text: tile.modelData.name
                color: "#ffffff"
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                maximumLineCount: 2
                elide: Text.ElideRight
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.85)
              }
            }
          }

          MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            onPressed: function(mouse) {
              keyHandler.forceActiveFocus()
              root.selectedPath = tile.modelData.path
            }

            onClicked: function(mouse) {
              if (mouse.button === Qt.RightButton) {
                var pt = tile.mapToItem(surface.contentItem, mouse.x, mouse.y)
                root.openContextMenu(tile.modelData, pt.x, pt.y)
              } else {
                root.selectedPath = tile.modelData.path
              }
            }

            onDoubleClicked: function(mouse) {
              if (mouse.button === Qt.LeftButton) {
                root.selectedPath = tile.modelData.path
                root.openItem(tile.modelData)
              }
            }
          }
        }
      }
    }
  }

  // Right-click context menu on WlrLayer.Overlay so clicking anywhere outside dismisses it
  PanelWindow {
    id: menuWindow
    screen: root.targetScreen
    visible: root.menuOpen && root.targetScreen !== null
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }

    WlrLayershell.namespace: "nuno-desktop-icons-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.menuOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: root.closeMenu()
    }

    Item {
      anchors.fill: parent
      focus: root.menuOpen
      Keys.onEscapePressed: root.closeMenu()
    }

    BorderSurface {
      id: menuCard
      readonly property int pad: Math.round(Style.space(6))
      readonly property int cardWidth: Math.max(
        Math.round(Style.space(188)),
        Math.ceil(Math.max(openRow.contentWidth, previewRow.contentWidth, folioRow.contentWidth, renameRow.contentWidth, copyRow.contentWidth, trashRow.contentWidth, refreshRow.contentWidth)) + pad * 2
      )

      x: Math.max(8, Math.min(menuWindow.width - width - 8, root.menuX))
      y: Math.max(8, Math.min(menuWindow.height - height - 8, root.menuY))
      width: cardWidth
      height: menuCol.implicitHeight + pad * 2
      radius: Math.max(6, Style.cornerRadius)
      color: Commons.Color.popups.background
      borderSpec: Border.flat(Commons.Color.popups.border, 1)

      Column {
        id: menuCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: menuCard.pad
        spacing: Math.round(Style.space(2))

        PopupMenuRow {
          id: openRow
          text: root.menuItem && root.menuItem.isDir ? "Open in Folio" : "Open"
          onTriggered: {
            var item = root.menuItem
            root.closeMenu()
            if (item) root.openItem(item)
          }
        }

        PopupMenuRow {
          id: previewRow
          text: "Quick Look (Space)"
          onTriggered: {
            var item = root.menuItem
            root.closeMenu()
            if (item) root.previewItem(item)
          }
        }

        PopupMenuRow {
          id: folioRow
          text: "Show Desktop in Folio"
          onTriggered: {
            root.closeMenu()
            root.openFolderInFolio(root.desktopDir)
          }
        }

        Rectangle {
          width: parent.width
          height: 1
          color: Util.alpha(Commons.Color.popups.border, 0.28)
        }

        PopupMenuRow {
          id: renameRow
          text: "Rename…"
          onTriggered: {
            if (root.menuItem) root.startRename(root.menuItem)
          }
        }

        PopupMenuRow {
          id: copyRow
          text: "Copy Path"
          onTriggered: {
            var item = root.menuItem
            root.closeMenu()
            if (item) root.copyPath(item.path)
          }
        }

        PopupMenuRow {
          id: trashRow
          text: "Move to Trash"
          onTriggered: {
            var item = root.menuItem
            root.closeMenu()
            if (item) root.trashItem(item)
          }
        }

        Rectangle {
          width: parent.width
          height: 1
          color: Util.alpha(Commons.Color.popups.border, 0.28)
        }

        PopupMenuRow {
          id: refreshRow
          text: "Refresh"
          onTriggered: {
            root.closeMenu()
            root.refreshRequested()
          }
        }
      }
    }
  }

  // Centered Omarchy-styled Rename dialog on WlrLayer.Overlay
  PanelWindow {
    id: renameWindow
    screen: root.targetScreen
    visible: root.renameOpen && root.targetScreen !== null
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }

    WlrLayershell.namespace: "nuno-desktop-icons-rename"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.renameOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
      anchors.fill: parent
      color: Commons.Color.menu.scrim
      MouseArea {
        anchors.fill: parent
        onClicked: root.closeRename()
      }
    }

    BorderSurface {
      anchors.centerIn: parent
      width: Math.min(renameWindow.width - 32, Math.round(Style.space(360)))
      height: renameCol.implicitHeight + Style.spacing.panelPadding * 2
      radius: Math.max(6, Style.cornerRadius)
      color: Commons.Color.popups.background
      borderSpec: Border.flat(Commons.Color.popups.border, 1)

      Column {
        id: renameCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Style.spacing.panelPadding
        spacing: Style.spacing.controlGap

        Text {
          textFormat: Text.PlainText
          text: "Rename"
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        TextField {
          id: renameField
          width: parent.width
          placeholderText: "New name"
          Keys.onEscapePressed: root.closeRename()
          onAccepted: root.commitRename()
        }

        Text {
          visible: root.renameError.length > 0
          width: parent.width
          wrapMode: Text.Wrap
          textFormat: Text.PlainText
          text: root.renameError
          color: Commons.Color.urgent
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }

        Row {
          anchors.right: parent.right
          spacing: Style.spacing.controlGap

          Button {
            text: "Cancel"
            bordered: true
            onClicked: root.closeRename()
          }

          Button {
            text: "Rename"
            bordered: true
            selected: true
            onClicked: root.commitRename()
          }
        }
      }
    }
  }
}
