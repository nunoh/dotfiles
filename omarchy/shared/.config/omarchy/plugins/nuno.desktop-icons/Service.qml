import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

Item {
  id: root

  property var shell: null
  property var manifest: null

  readonly property string home: Quickshell.env("HOME")
  readonly property string pluginDir: (manifest && manifest.__sourceDir)
    ? manifest.__sourceDir
    : (home + "/.config/omarchy/plugins/nuno.desktop-icons")
  readonly property string listScript: pluginDir + "/desktop_list.py"

  property string desktopDir: home + "/Desktop"
  property var items: []
  property bool scanQueued: false

  function refresh() {
    if (scanProc.running) {
      scanQueued = true
      return
    }
    scanProc.stdoutBuf = ""
    scanProc.running = true
  }

  function scheduleRefresh() {
    debounceTimer.restart()
  }

  function openItem(item) {
    if (!item || !item.path) return
    if (item.isDir) {
      Util.execArgv(["uwsm-app", "--", "folio", item.path])
    } else if (item.isDesktopFile) {
      Util.execArgv(["uwsm-app", "--", "gio", "launch", item.path])
    } else {
      Util.execArgv(["uwsm-app", "--", "gio", "open", item.path])
    }
  }

  function previewItem(item) {
    if (!item || !item.path) return
    Util.execArgv(["uwsm-app", "--", "folio", "preview", "--folders-first", item.path])
  }

  function openFolderInFolio(path) {
    if (!path) return
    Util.execArgv(["uwsm-app", "--", "folio", path])
  }

  function copyPath(path) {
    if (!path) return
    Util.execArgv(["wl-copy", "--", path])
  }

  function trashItem(item) {
    if (!item || !item.path) return
    trashProc.command = ["gio", "trash", "--", item.path]
    trashProc.running = true
  }

  function renameItem(item, newName) {
    if (!item || !item.path || !newName) return
    var nextPath = root.desktopDir + "/" + newName
    renameProc.command = ["mv", "-n", "--", item.path, nextPath]
    renameProc.running = true
  }

  Timer {
    id: debounceTimer
    interval: 120
    repeat: false
    onTriggered: root.refresh()
  }

  // Fallback watcher restart if inotifywait ever exits (e.g. Desktop dir recreated)
  Timer {
    id: watchRetryTimer
    interval: 2000
    repeat: false
    onTriggered: {
      if (!watchProc.running && root.desktopDir.length > 0) {
        watchProc.running = true
      }
    }
  }

  Process {
    id: scanProc
    property string stdoutBuf: ""
    command: ["python3", root.listScript]

    stdout: SplitParser {
      splitMarker: ""
      onRead: function(data) {
        scanProc.stdoutBuf += data
      }
    }

    onExited: function(exitCode) {
      if (exitCode === 0 && scanProc.stdoutBuf.length > 0) {
        try {
          var parsed = JSON.parse(scanProc.stdoutBuf)
          if (parsed && typeof parsed.desktopDir === "string" && parsed.desktopDir.length > 0) {
            var changed = parsed.desktopDir !== root.desktopDir
            root.desktopDir = parsed.desktopDir
            if (changed && watchProc.running) {
              watchProc.running = false
              watchRetryTimer.restart()
            } else if (!watchProc.running) {
              watchProc.running = true
            }
          }
          if (parsed && Array.isArray(parsed.items)) {
            root.items = parsed.items
          }
        } catch (e) {
          console.warn("nuno.desktop-icons: failed to parse desktop_list.py output:", e)
        }
      }
      if (root.scanQueued) {
        root.scanQueued = false
        Qt.callLater(root.refresh)
      }
    }
  }

  Process {
    id: watchProc
    command: [
      "inotifywait", "-m", "-q",
      "-e", "create", "-e", "delete", "-e", "moved_to", "-e", "moved_from", "-e", "close_write", "-e", "attrib",
      "--format", "%e",
      root.desktopDir
    ]

    stdout: SplitParser {
      onRead: function() {
        root.scheduleRefresh()
      }
    }

    onExited: {
      watchRetryTimer.restart()
    }
  }

  Process {
    id: trashProc
    onExited: root.scheduleRefresh()
  }

  Process {
    id: renameProc
    onExited: root.scheduleRefresh()
  }

  Component.onCompleted: {
    refresh()
  }

  DesktopWindow {
    targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    items: root.items
    desktopDir: root.desktopDir
    onOpenItem: function(item) { root.openItem(item) }
    onPreviewItem: function(item) { root.previewItem(item) }
    onOpenFolderInFolio: function(path) { root.openFolderInFolio(path) }
    onCopyPath: function(path) { root.copyPath(path) }
    onTrashItem: function(item) { root.trashItem(item) }
    onRenameItem: function(item, newName) { root.renameItem(item, newName) }
    onRefreshRequested: root.refresh()
  }
}
