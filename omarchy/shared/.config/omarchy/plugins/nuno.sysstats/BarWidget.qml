import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// CPU and memory, like Stats on macOS: a CPU graph with history, user load
// stacked under system load, and free and used memory beside it. Reads
// /proc/stat and /proc/meminfo every two seconds. Click opens btop.
BarWidget {
  id: root
  moduleName: "nuno.sysstats"

  readonly property int samples: 30
  readonly property real gib: 1024 * 1024 * 1024

  // Loads from 0 to 1, oldest first.
  property var userHistory: []
  property var systemHistory: []
  property var lastCpu: null

  property real memTotal: 0
  property real memAvailable: 0
  readonly property real memUsed: Math.max(0, memTotal - memAvailable)

  readonly property real userLoad: userHistory.length ? userHistory[userHistory.length - 1] : 0
  readonly property real systemLoad: systemHistory.length ? systemHistory[systemHistory.length - 1] : 0

  function gb(bytes) { return Commons.I18n.formatNumber(bytes / gib, 2) }
  function percent(load) { return Commons.I18n.formatNumber(Math.round(load * 100), 0) }

  function push(list, value) {
    var next = list.slice(Math.max(0, list.length - samples + 1))
    next.push(value)
    return next
  }

  function readCpu(text) {
    var line = String(text).split("\n")[0]
    var f = line.trim().split(/\s+/).slice(1).map(Number)
    if (f.length < 8 || f[0] !== f[0]) return
    // user nice system idle iowait irq softirq steal
    var cpu = { user: f[0] + f[1], system: f[2] + f[5] + f[6], total: 0 }
    for (var i = 0; i < 8; i++) cpu.total += f[i]
    if (lastCpu && cpu.total > lastCpu.total) {
      var dt = cpu.total - lastCpu.total
      userHistory = push(userHistory, Math.min(1, (cpu.user - lastCpu.user) / dt))
      systemHistory = push(systemHistory, Math.min(1, (cpu.system - lastCpu.system) / dt))
      graph.requestPaint()
    }
    lastCpu = cpu
  }

  function readMemory(text) {
    var total = String(text).match(/^MemTotal:\s+(\d+)/m)
    var available = String(text).match(/^MemAvailable:\s+(\d+)/m)
    if (!total || !available) return
    memTotal = Number(total[1]) * 1024
    memAvailable = Number(available[1]) * 1024
  }

  implicitWidth: content.implicitWidth + Style.space(12)
  implicitHeight: button.implicitHeight

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView { id: statFile; path: "/proc/stat"; blockLoading: true }
  FileView { id: memFile; path: "/proc/meminfo"; blockLoading: true }

  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      statFile.reload()
      memFile.reload()
      root.readCpu(statFile.text())
      root.readMemory(memFile.text())
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.implicitWidth
    tooltipText: strings.t("tooltip").arg(root.percent(root.userLoad)).arg(root.percent(root.systemLoad))
      .arg(root.gb(root.memUsed)).arg(root.gb(root.memTotal))
    onPressed: function(mouseButton) {
      root.bar.run("omarchy-launch-or-focus-tui btop")
    }
  }

  Row {
    id: content
    anchors.centerIn: parent
    spacing: Style.space(6)

    Canvas {
      id: graph
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(34)
      height: Math.max(10, root.height - Style.space(10))

      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.fillStyle = Qt.alpha(Commons.Color.bar.text, 0.12)
        ctx.fillRect(0, 0, width, height)
        var n = root.userHistory.length
        if (!n) return
        var step = width / root.samples
        var x0 = width - n * step
        // System on top of user, as Stats stacks them.
        function area(top, bottom, color) {
          ctx.beginPath()
          for (var i = 0; i < n; i++) ctx.lineTo(x0 + (i + 1) * step, height - top(i) * height)
          for (var j = n - 1; j >= 0; j--) ctx.lineTo(x0 + (j + 1) * step, height - bottom(j) * height)
          ctx.closePath()
          ctx.fillStyle = color
          ctx.fill()
        }
        var u = root.userHistory, s = root.systemHistory
        area(function(i) { return u[i] }, function() { return 0 }, Commons.Color.accent)
        area(function(i) { return Math.min(1, u[i] + s[i]) }, function(i) { return u[i] }, Commons.Color.urgent)
      }
    }

    Column {
      anchors.verticalCenter: parent.verticalCenter
      spacing: -2

      Text {
        textFormat: Text.PlainText
        text: strings.t("free").arg(root.gb(root.memAvailable))
        color: Commons.Color.bar.text
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
      Text {
        textFormat: Text.PlainText
        text: strings.t("used").arg(root.gb(root.memUsed))
        color: Commons.Color.bar.text
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }
}
