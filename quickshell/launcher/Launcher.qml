import QtQuick
import Quickshell
import Quickshell.Io
import "../services"

// Launcher entry point: controller (state/processes) + window (visuals) + IPC.
Scope {
	id: root

	LauncherController {
		id: controller
	}

	LauncherWindow {
		controller: controller
	}

	IpcHandler {
		target: "launcher"

		function toggle() {
			LauncherHub.toggle()
		}

		function open(mode: string) {
			LauncherHub.show(mode)
		}

		function toggleMode(mode: string) {
			if (LauncherHub.open && controller.effectiveMode === mode) {
				LauncherHub.close()
				return
			}

			LauncherHub.show(mode)
		}

		function close() {
			LauncherHub.close()
		}

		function setQuery(query: string) {
			LauncherHub.setQuery(query)
		}
	}
}
