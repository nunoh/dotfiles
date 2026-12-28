import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// AI plan usage like CodexBar's meter: per agent, the 5-hour window as the
// top capsule and the weekly window as the bottom one, with a caret under it
// at the share of the week already gone, so you can pace yourself.
// Reads the records the built-in omarchy.agents widget keeps in
// ~/.local/state/omarchy/agents/usage, so that widget must stay enabled; every
// agent there with both windows gets a meter, in the Agents panel's order.
// Hover shows the details card; click forces a limits refresh.
BarWidget {
  id: root
  moduleName: "nuno.aiusage"

  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/agents"
  readonly property string usageDir: stateDir + "/usage"
  readonly property string assetsDir: (Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy") + "/shell/plugins/agents/assets"
  // Provider logos beside each meter and in the card. Off for now.
  readonly property bool showLogos: false
  readonly property real minuteMs: 60 * 1000
  readonly property real hourMs: 60 * minuteMs
  readonly property real dayMs: 24 * hourMs
  // The Agents widget's own default order, for agents its panel was never
  // dragged into order for.
  readonly property var defaultOrder: ["claude", "codex", "grok", "kimi", "cursor", "grokbot", "copilot", "muse", "agy",
    "kimchi", "hermes", "devin", "vibe", "qwen", "opencode", "zai", "ollama", "minimax", "openrouter", "deepseek",
    "fireworks", "synthetic", "local"]

  // Moves the carets and countdowns along; the records themselves are watched.
  property real now: Date.now()
  // Raw usage records by agent id, and the order dragged in the Agents panel.
  property var records: ({})
  property var panelOrder: []

  function rank(id) {
    var i = panelOrder.indexOf(id)
    if (i >= 0) return i
    i = defaultOrder.indexOf(id)
    return panelOrder.length + (i >= 0 ? i : defaultOrder.length)
  }

  // One { id, name, tier, fetchedAt, session, weekly } per agent with both
  // windows, in panel order.
  readonly property var shown: {
    var out = []
    for (var id in records) {
      var record = records[id]
      var limits = Array.isArray(record.limits) ? record.limits : []
      var session = window(limits, /session|5-hour/i, 5 * hourMs)
      var weekly = window(limits, /week|7-day/i, 7 * dayMs)
      if (!session || !weekly) continue
      out.push({
        id: id,
        name: String(record.name || id).slice(0, 32),
        tier: String(record.tierLabel || "").slice(0, 24),
        fetchedAt: Number(record.limitsFetchedAt) || 0,
        session: session,
        weekly: weekly
      })
    }
    out.sort(function(a, b) { return rank(a.id) - rank(b.id) || (a.id < b.id ? -1 : 1) })
    return out
  }

  // A limits entry as { percent, resetsAt, elapsed }, fractions; null if absent.
  function window(limits, pattern, lengthMs) {
    for (var i = 0; i < limits.length; i++) {
      var entry = limits[i]
      if (!entry || !pattern.test(String(entry.label || ""))) continue
      var percent = Number(entry.percent)
      var resetsAt = Date.parse(entry.resetsAt)
      if (!(percent >= 0) || isNaN(resetsAt)) return null
      var expired = resetsAt <= now
      return {
        percent: expired ? 0 : Math.min(1, percent),
        resetsAt: resetsAt,
        elapsed: expired ? 0 : Math.max(0, Math.min(1, 1 - (resetsAt - now) / lengthMs))
      }
    }
    return null
  }

  function update(id, record) {
    var next = Object.assign({}, records)
    if (record && typeof record === "object") next[id] = record
    else delete next[id]
    records = next
  }

  function percent(value) { return Commons.I18n.formatNumber(Math.round(value * 100), 0) }

  function duration(ms) {
    ms = Math.max(0, ms)
    var d = Math.floor(ms / dayMs), h = Math.floor(ms % dayMs / hourMs), m = Math.floor(ms % hourMs / minuteMs)
    if (d > 0) return strings.t("duration.dh").arg(Commons.I18n.formatNumber(d, 0)).arg(Commons.I18n.formatNumber(h, 0))
    if (h > 0) return strings.t("duration.hm").arg(Commons.I18n.formatNumber(h, 0)).arg(Commons.I18n.formatNumber(m, 0))
    return strings.t("duration.m").arg(Commons.I18n.formatNumber(Math.max(1, m), 0))
  }

  function clock(ms, format) { return Qt.locale(Commons.I18n.formatLocale).toString(new Date(ms), format) }

  // Points of the window used beyond (or short of) the time gone.
  function pace(w) {
    var delta = Math.round((w.percent - w.elapsed) * 100)
    if (Math.abs(delta) < 3) return strings.t("pace.on")
    return strings.t(delta > 0 ? "pace.over" : "pace.under").arg(Commons.I18n.formatNumber(Math.abs(delta), 0))
  }

  function meterColor(value) { return value >= 0.9 ? Commons.Color.urgent : Commons.Color.bar.text }

  // ------------------------------------------------------------ data

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    path: root.stateDir + "/order.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        root.panelOrder = Array.isArray(parsed) ? parsed.map(String).slice(0, 64) : []
      } catch (e) { root.panelOrder = [] }
    }
  }

  // Every record the Agents widget writes, so a newly signed-in agent shows up
  // without listing it here.
  FolderListModel {
    id: recordFiles
    folder: "file://" + root.usageDir
    nameFilters: ["*.json"]
    showDirs: false
  }

  Repeater {
    model: recordFiles
    delegate: Item {
      id: recordItem
      required property string fileName
      readonly property string agentId: fileName.replace(/\.json$/, "")
      Component.onDestruction: root.update(agentId, null)
      FileView {
        path: root.usageDir + "/" + recordItem.fileName
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
          try { root.update(recordItem.agentId, JSON.parse(text())) } catch (e) { root.update(recordItem.agentId, null) }
        }
        onLoadFailed: root.update(recordItem.agentId, null)
      }
    }
  }

  Timer {
    interval: root.popupOpen ? 15 * 1000 : 60 * 1000
    running: root.shown.length > 0
    repeat: true
    onTriggered: root.now = Date.now()
  }

  // ------------------------------------------------------------ pieces

  component Capsule: Item {
    property real value: 0
    property color fill: Commons.Color.bar.text
    property color base: Commons.Color.bar.text

    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: Qt.alpha(parent.base, 0.28)
    }
    Item {
      width: parent.width * Math.max(0, Math.min(1, parent.value))
      height: parent.height
      clip: true
      Rectangle {
        width: parent.parent.width
        height: parent.height
        radius: height / 2
        color: parent.parent.fill
      }
    }
    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: "transparent"
      border.width: 1
      border.color: Qt.alpha(parent.base, 0.5)
    }
  }

  // An upward triangle centred at `at` (0..1) of its width.
  component Caret: Item {
    id: caretBox
    property real at: 0
    property real half: Style.space(3)
    property color fill: Commons.Color.bar.text
    Shape {
      x: Math.max(0, Math.min(caretBox.width - 2 * caretBox.half, caretBox.at * caretBox.width - caretBox.half))
      width: 2 * caretBox.half
      height: caretBox.height
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeWidth: 0
        strokeColor: "transparent"
        fillColor: caretBox.fill
        startX: caretBox.half; startY: 0
        PathLine { x: 2 * caretBox.half; y: caretBox.height }
        PathLine { x: 0; y: caretBox.height }
        PathLine { x: caretBox.half; y: 0 }
      }
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  // The agent's mark from the Agents panel, used only as a shape: a flat
  // light grey (the text colour, dimmed) painted through it, so every
  // provider reads the same whatever colours its file has.
  component Logo: Item {
    id: logo
    property string agentId: ""
    property color tint: Commons.Color.popups.text
    visible: root.showLogos
    opacity: 0.8

    Image {
      id: mark
      anchors.fill: parent
      visible: false
      source: logo.agentId ? "file://" + root.assetsDir + "/" + logo.agentId + ".svg" : ""
      sourceSize: Qt.size(logo.width * 2, logo.height * 2)
      fillMode: Image.PreserveAspectFit
      smooth: true
      layer.enabled: true
    }
    Rectangle {
      anchors.fill: parent
      color: logo.tint
      layer.enabled: true
      layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: mark
      }
    }
  }

  // ------------------------------------------------------------ bar

  // The ids on the bar as one string, so the meters are rebuilt only when an
  // agent comes or goes, not each time the clock re-evaluates `shown`.
  readonly property string shownKey: shown.map(function(m) { return m.id }).join(",")
  function meter(id) {
    for (var i = 0; i < shown.length; i++) if (shown[i].id === id) return shown[i]
    return null
  }

  // The meter under the mouse, which the card describes and hangs from.
  property string hoverId: ""
  property Item hoverItem: null
  readonly property var current: meter(hoverId)

  property bool popupOpen: false
  function close() { popupOpen = false }

  // Hovering a meter or the card keeps it open; leaving both closes it after a
  // beat, so crossing the gap between them doesn't flicker.
  readonly property bool hovering: tracker.containsMouse || popup.containsMouse
  onHoveringChanged: {
    if (hovering) { closeDelay.stop(); now = Date.now(); popupOpen = current !== null }
    else closeDelay.restart()
  }
  onCurrentChanged: if (hovering) popupOpen = current !== null
  Timer { id: closeDelay; interval: 200; onTriggered: root.popupOpen = false }

  visible: shown.length > 0
  implicitWidth: visible ? content.implicitWidth + Style.space(12) : 0
  implicitHeight: button.implicitHeight


  // The meter at x, widened by half the gap on each side; the last one picked
  // stays while the pointer crosses to the card.
  function pickAt(x) {
    if (!tracker.containsMouse) return
    var half = content.spacing / 2
    for (var i = 0; i < content.children.length; i++) {
      var item = content.children[i]
      if (!item.visible || typeof item.modelData !== "string") continue
      var left = item.mapToItem(root, 0, 0).x
      if (x >= left - half && x < left + item.width + half) {
        hoverItem = item
        hoverId = item.modelData
        return
      }
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.implicitWidth
    onPressed: function(mouseButton) {
      root.bar.run("omarchy-agent-usage-update --limits-only")
    }
  }

  // Follows the pointer to pick the meter under it. Takes no buttons, so
  // clicks still reach the button underneath.
  MouseArea {
    id: tracker
    anchors.fill: parent
    z: 1
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
    cursorShape: Qt.PointingHandCursor
    onEntered: root.pickAt(mouseX)
    onPositionChanged: root.pickAt(mouseX)
  }

  Row {
    id: content
    anchors.centerIn: parent
    spacing: Style.space(8)

    Repeater {
      model: root.shownKey ? root.shownKey.split(",") : []
      delegate: Row {
        id: pair
        required property string modelData
        readonly property var m: root.meter(modelData)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(4)
        visible: m !== null

        Component.onDestruction: if (root.hoverItem === pair) root.hoverItem = null

        Logo {
          anchors.verticalCenter: parent.verticalCenter
          agentId: pair.modelData
          tint: Commons.Color.bar.text
          width: Style.space(10)
          height: width
        }

        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(2)

          Capsule {
            width: Style.space(22)
            height: Style.space(7)
            value: pair.m ? pair.m.session.percent : 0
            fill: root.meterColor(value)
          }
          Capsule {
            width: Style.space(22)
            height: Style.space(7)
            value: pair.m ? pair.m.weekly.percent : 0
            fill: root.meterColor(value)
          }
          Caret {
            width: Style.space(22)
            height: Style.space(3)
            at: pair.m ? pair.m.weekly.elapsed : 0
          }
        }
      }
    }
  }

  // ------------------------------------------------------------ card

  PopupCard {
    id: popup
    anchorItem: root.hoverItem || root
    bar: root.bar
    owner: root
    open: root.popupOpen
    triggerMode: "hover"
    contentWidth: popup.fittedContentWidth(Style.space(300))
    contentHeight: popup.fittedContentHeight(card.implicitHeight)

    Column {
      id: card
      readonly property var agent: root.current || ({ id: "", name: "", tier: "", fetchedAt: 0,
        session: { percent: 0, resetsAt: 0, elapsed: 0 }, weekly: { percent: 0, resetsAt: 0, elapsed: 0 } })
      width: parent.width
      spacing: Style.space(10)

      // Logo, name, plan.
      Item {
        width: parent.width
        height: Math.max(nameRow.implicitHeight, tier.implicitHeight)
        Row {
          id: nameRow
          spacing: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          Logo {
            anchors.verticalCenter: parent.verticalCenter
            agentId: card.agent.id
            width: Style.space(16)
            height: width
          }
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: card.agent.name
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }
        }
        Label {
          id: tier
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: card.agent.tier
          opacity: 0.55
        }
      }

      // One window: title and percent, the bar, then when it resets.
      Repeater {
        model: [
          { title: strings.t("session.title"), key: "session" },
          { title: strings.t("weekly.title"), key: "weekly" }
        ]
        delegate: Column {
          required property var modelData
          readonly property var w: card.agent[modelData.key]
          readonly property bool weekly: modelData.key === "weekly"
          width: card.width
          spacing: Style.space(4)

          Item {
            width: parent.width
            height: title.implicitHeight
            Label { id: title; text: modelData.title; opacity: 0.8 }
            Label {
              anchors.right: parent.right
              text: strings.t("used").arg(root.percent(w.percent))
              font.bold: true
              color: w.percent >= 0.9 ? Commons.Color.urgent : Commons.Color.popups.text
            }
          }

          Column {
            width: parent.width
            spacing: Style.space(2)
            Capsule {
              width: parent.width
              height: Style.space(6)
              base: Commons.Color.popups.text
              value: w.percent
              fill: w.percent >= 0.9 ? Commons.Color.urgent : Commons.Color.popups.text
            }
            Caret {
              visible: weekly
              width: parent.width
              height: Style.space(4)
              half: Style.space(4)
              at: w.elapsed
              fill: Commons.Color.popups.text
            }
          }

          Item {
            width: parent.width
            height: resets.implicitHeight
            Label {
              id: resets
              opacity: 0.55
              font.pixelSize: Style.font.caption
              text: weekly
                ? strings.t("resets.at").arg(root.clock(w.resetsAt, "ddd HH:mm")).arg(root.duration(w.resetsAt - root.now))
                : strings.t("resets.in").arg(root.duration(w.resetsAt - root.now))
            }
            Label {
              visible: weekly
              anchors.right: parent.right
              opacity: 0.55
              font.pixelSize: Style.font.caption
              text: root.pace(w)
            }
          }
        }
      }

      Label {
        width: card.width
        topPadding: Style.space(4)
        horizontalAlignment: Text.AlignHCenter
        opacity: 0.4
        font.pixelSize: Style.font.caption
        text: card.agent.fetchedAt > 0
          ? strings.t("footer").arg(root.duration(root.now - card.agent.fetchedAt))
          : strings.t("refresh")
      }
    }
  }
}
