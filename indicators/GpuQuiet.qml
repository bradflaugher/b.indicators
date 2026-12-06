import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

BarIndicator {
  id: root

  property bool supported: false
  property bool quiet: false
  property bool refreshPending: false

  revealWhenInactive: supported
  active: supported && quiet
  activeText: "󰛓"
  inactiveText: "󰛓"
  activeTooltipText: "Disable GPU Quiet Mode (1650 MHz cap)"
  inactiveTooltipText: "Enable GPU Quiet Mode (1650 MHz cap)"

  function checkSupport() {
    if (!root.bar || supportProc.running) return
    supportProc.running = true
  }

  function refresh() {
    if (!root.bar) return
    if (!root.supported) {
      checkSupport()
      return
    }
    if (statusProc.running) {
      root.refreshPending = true
      return
    }
    root.refreshPending = false
    statusProc.running = true
  }

  onBarChanged: checkSupport()
  Component.onCompleted: checkSupport()

  // No polling: n1x-gpu-quiet triggers `omarchy-shell -q omarchy.indicators refresh`
  // on enable and disable.
  Connections {
    target: root.indicatorHost
    ignoreUnknownSignals: true
    function onRefreshRequested() { root.refresh() }
  }

  Process {
    id: supportProc
    command: ["sh", "-c", "command -v n1x-gpu-quiet >/dev/null 2>&1 && n1x-gpu-quiet supported"]
    onExited: function(exitCode, exitStatus) {
      root.supported = exitCode === 0 && exitStatus === 0
      if (root.supported) root.refresh()
      else root.quiet = false
    }
  }

  Process {
    id: statusProc
    command: ["n1x-gpu-quiet", "status"]
    onExited: function(exitCode, exitStatus) {
      root.quiet = exitCode === 0 && exitStatus === 0
      if (root.refreshPending) Qt.callLater(root.refresh)
    }
  }

  Process {
    id: toggleProc
    command: ["n1x-gpu-quiet", "toggle"]
    onExited: function(exitCode, exitStatus) {
      if ((exitCode !== 0 || exitStatus !== 0) && root.bar)
        Util.execArgv(["omarchy-notification-send", "Could not toggle GPU Quiet Mode", "Run scripts/install-n1x-gpu-quiet.sh to set up the sudoers rule."])
      if (root.indicatorHost) root.indicatorHost.refresh()
      else root.refresh()
    }
  }

  onPressed: function() {
    if (!root.bar || !root.supported || toggleProc.running) return
    toggleProc.running = true
  }
}
