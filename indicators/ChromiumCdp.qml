import QtQuick
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui

BarIndicator {
  id: root

  property bool connected: false
  property bool refreshPending: false

  active: connected
  activeText: "󰊯"
  inactiveText: "󰊯"
  activeTooltipText: "Disconnect Chromium CDP"
  inactiveTooltipText: "Connect Chromium CDP"
  useActiveColor: true
  activeColor: Commons.Color.urgent

  function refresh() {
    if (!root.bar) return
    if (statusProc.running) {
      root.refreshPending = true
      return
    }
    root.refreshPending = false
    statusProc.running = true
  }

  onBarChanged: refresh()
  Component.onCompleted: refresh()

  // No polling: chromium-cdp triggers `omarchy-shell -q omarchy.indicators refresh`
  // on connect and disconnect.
  Connections {
    target: root.indicatorHost
    ignoreUnknownSignals: true
    function onRefreshRequested() { root.refresh() }
  }

  Process {
    id: statusProc
    command: [
      "sh", "-c",
      "sock=\"${CDP_SOCKET_PATH:-${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/chromium-cdp.sock}\"; [ -S \"$sock\" ] && curl -sf --max-time 2 --unix-socket \"$sock\" http://localhost/status | grep -q '\"connected\": true'"
    ]
    onExited: function(exitCode, exitStatus) {
      root.connected = exitCode === 0 && exitStatus === 0
      if (root.refreshPending) Qt.callLater(root.refresh)
    }
  }

  Process {
    id: stopProc
    command: ["chromium-cdp", "stop"]
    onExited: function() {
      if (root.indicatorHost) root.indicatorHost.refresh()
      else root.refresh()
    }
  }

  onPressed: function() {
    if (!root.bar || stopProc.running) return
    if (root.connected) stopProc.running = true
    else root.bar.run("chromium-cdp connect")
  }
}
