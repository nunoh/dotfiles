import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

// Which connection carries traffic when Wi-Fi and Ethernet are both up.
// Left click switches the preference; right click re-reads it.
// The work is done by ~/.local/bin/netpref (NetworkManager route metrics).
BarWidget {
  id: root
  moduleName: "nuno.netpref"

  readonly property string netpref: Quickshell.env("HOME") + "/.local/bin/netpref"

  property string kind: ""      // "wifi", "wired", "other" or "none"
  property string device: ""
  property bool busy: false

  function parse(text) {
    var parts = String(text).trim().split(/\s+/)
    root.kind = parts[0] || "none"
    root.device = parts[1] || ""
  }

  function refresh() {
    if (!statusProc.running) statusProc.running = true
  }

  function setPreference(mode) {
    if (actionProc.running) return
    root.busy = true
    actionProc.command = [root.netpref, mode]
    actionProc.running = true
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  ShellIpc {
    target: "nuno.netpref"
    function refresh(): void { root.refresh() }
    function toggle(): void { root.setPreference("toggle") }
    function wifi(): void { root.setPreference("wifi") }
    function wired(): void { root.setPreference("wired") }
  }

  Process {
    id: statusProc
    command: [root.netpref, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.parse(text)
    }
  }

  Process {
    id: actionProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.parse(text)
    }
    onExited: {
      root.busy = false
      root.refresh()
    }
  }

  // Cheap poll so the icon follows cable unplugs, the CS2 wrapper, etc.
  Timer {
    interval: 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.kind === "wired" ? "󰈀" : root.kind === "wifi" ? "󰖩" : "󰲛"
    slotSize: Style.bar.statusSlot
    active: root.kind === "wired"
    tooltipText: {
      if (root.busy) return "Switching…"
      if (root.kind === "wired") return "Using Ethernet (" + root.device + ")\nClick to prefer Wi-Fi"
      if (root.kind === "wifi") return "Using Wi-Fi (" + root.device + ")\nClick to prefer Ethernet"
      if (root.kind === "other") return "Using " + root.device
      return "No route to the internet"
    }
    onPressed: function(b) {
      if (b === Qt.RightButton) root.refresh()
      else root.setPreference("toggle")
    }
  }
}
