import QtQuick
import Quickshell
import Quickshell.Io
import "../services"

// Workspace overview entry point: the window plus an IPC surface so the
// keybind, scripts, and tests can all drive the same toggle.
Scope {
	id: root

	OverviewWindow {}

	IpcHandler {
		target: "overview"

		function toggle() {
			OverviewHub.toggle()
		}

		function open() {
			OverviewHub.show()
		}

		function close() {
			OverviewHub.close()
		}

		function move(dx: int, dy: int) {
			OverviewHub.move(dx, dy)
		}

		function select(id: int) {
			OverviewHub.select(id)
		}

		function activate() {
			OverviewHub.activateSelected()
		}

		function focusWindow(address: string) {
			OverviewHub.focusWindow(address)
		}
	}
}
