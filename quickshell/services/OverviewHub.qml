pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Workspace overview state: the ten workspaces, the windows inside them, the
// keyboard selection, and the Hyprland dispatches. Visuals live in
// overview/OverviewWindow.qml; everything that talks to the compositor is
// here so the window stays declarative.
Singleton {
	id: root

	readonly property int columns: 5
	readonly property int rows: 2
	readonly property int maximumCards: 4

	property bool open: false
	property int selected: 0
	property int currentWorkspace: 1
	property int monitorWidth: 1920
	property int monitorHeight: 1080
	property var workspaces: []

	function clampWorkspace(id) {
		const value = Number(id) || 1
		return Math.max(1, Math.min(root.columns * root.rows, value))
	}

	function show() {
		root.open = true
		root.selected = root.clampWorkspace(root.currentWorkspace) - 1
		root.refresh()
	}

	function close() {
		root.open = false
	}

	function toggle() {
		if (root.open)
			root.close()
		else
			root.show()
	}

	function move(dx, dy) {
		const column = root.selected % root.columns
		const row = Math.floor(root.selected / root.columns)
		const nextColumn = Math.max(0, Math.min(root.columns - 1, column + dx))
		const nextRow = Math.max(0, Math.min(root.rows - 1, row + dy))

		root.selected = nextRow * root.columns + nextColumn
	}

	function select(id) {
		root.selected = root.clampWorkspace(id) - 1
	}

	function activateSelected() {
		root.switchTo(root.selected)
	}

	function switchTo(index) {
		const id = index + 1
		root.dispatch("hl.dsp.focus({ workspace = \"" + id + "\" })")
		root.close()
	}

	function focusWindow(address) {
		if (!address)
			return

		// Focus switches workspace and raises the window in one dispatcher, so
		// a card click does not need a separate workspace hop.
		root.dispatch("hl.dsp.focus({ window = \"address:" + address + "\" })")
		root.close()
	}

	function dispatch(expression) {
		Quickshell.execDetached(["hyprctl", "dispatch", expression])
	}

	function refresh() {
		if (!root.open || refreshProcess.running)
			return

		refreshProcess.running = true
	}

	function parse(text) {
		let data

		try {
			data = JSON.parse(text)
		} catch (error) {
			console.warn("overview: could not parse hyprctl output:", error)
			return
		}

		const clients = Array.isArray(data.clients) ? data.clients : []
		const monitors = Array.isArray(data.monitors) ? data.monitors : []
		const focusedMonitor = monitors.find(monitor => monitor.focused) || monitors[0]
		const active = focusedMonitor && focusedMonitor.activeWorkspace
			? focusedMonitor.activeWorkspace.id
			: 1

		root.currentWorkspace = root.clampWorkspace(active)

		if (focusedMonitor) {
			root.monitorWidth = Number(focusedMonitor.width) || 1920
			root.monitorHeight = Number(focusedMonitor.height) || 1080
		}

		const cells = []

		for (let id = 1; id <= root.columns * root.rows; ++id)
			cells.push({ id: id, total: 0, windows: [], cards: [] })

		for (const client of clients) {
			const workspace = client.workspace || {}

			if (workspace.type !== "normal" || !workspace.id)
				continue

			const cell = cells[workspace.id - 1]

			if (!cell)
				continue

			const position = Array.isArray(client.at) ? client.at : [0, 0]
			const size = Array.isArray(client.size) ? client.size : [0, 0]

			cell.windows.push({
				address: String(client.address || ""),
				appClass: String(client.class || "window"),
				title: String(client.title || ""),
				x: Number(position[0]) || 0,
				y: Number(position[1]) || 0,
				width: Number(size[0]) || 0,
				height: Number(size[1]) || 0,
				recent: Number(client.focusHistoryID !== undefined ? client.focusHistoryID : 999),
			})
		}

		for (const cell of cells) {
			// focusHistoryID is a global recency rank: 0 is the active window.
			// The map needs every window; only the title list is capped.
			cell.windows.sort((left, right) => left.recent - right.recent)
			cell.total = cell.windows.length
			cell.cards = cell.windows.slice(0, root.maximumCards)
		}

		root.workspaces = cells
	}

	onOpenChanged: {
		if (!root.open)
			refreshTimer.stop()
	}

	Process {
		id: refreshProcess

		command: [
			"bash",
			"-c",
			// One process, one JSON document: two sequential hyprctl calls keep
			// clients and monitors consistent with each other.
			'printf \'{"clients":\'; hyprctl -j clients; printf \',"monitors":\'; hyprctl -j monitors; printf \'}\'',
		]

		stdout: StdioCollector {
			onStreamFinished: root.parse(this.text)
		}

		onExited: {
			if (root.open)
				refreshTimer.restart()
		}
	}

	Timer {
		id: refreshTimer

		interval: 1200
		repeat: false
		onTriggered: root.refresh()
	}
}
