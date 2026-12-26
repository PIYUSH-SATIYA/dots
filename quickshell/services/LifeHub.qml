pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Life-OS state for the bar and the slide-down drawer.
// Polls ~/.local/bin/life-status every 15s, refreshes on drawer open/close,
// and owns the drawer open state so the clock, IPC, and drawer agree.
Singleton {
	id: root

	readonly property string statusScript: Quickshell.env("HOME") + "/.local/bin/life-status"
	readonly property string floatScript: Quickshell.env("HOME") + "/.local/bin/life-tui-float"

	property int inboxCount: 0
	property bool morningDone: false
	property bool eveningDone: false
	property bool needsAttention: false
	property var top3: []
	property bool ready: false
	property bool drawerOpen: false

	function refresh() {
		if (statusProcess.running)
			return

		statusProcess.running = true
	}

	function openDrawer() {
		root.refresh()
		root.drawerOpen = true
	}

	function closeDrawer() {
		root.drawerOpen = false
		root.refresh()
	}

	function toggleDrawer() {
		if (root.drawerOpen)
			root.closeDrawer()
		else
			root.openDrawer()
	}

	function launchTui() {
		root.drawerOpen = false
		Quickshell.execDetached(["bash", root.floatScript, "drawer"])
		refreshTimer.restart()
	}

	Component.onCompleted: root.refresh()

	Process {
		id: statusProcess

		command: ["bash", root.statusScript]

		stdout: StdioCollector {
			onStreamFinished: {
				const text = this.text.trim()
				if (!text)
					return

				let data
				try {
					data = JSON.parse(text)
				} catch (error) {
					console.warn("life-status: could not parse output:", error)
					return
				}

				root.inboxCount = Number(data.inbox_count) || 0
				root.morningDone = data.morning_done === true
				root.eveningDone = data.evening_done === true
				root.top3 = Array.isArray(data.top3) ? data.top3.map(String) : []
				root.needsAttention = data.needs_attention === true
				root.ready = true
			}
		}
	}

	Timer {
		id: pollTimer

		interval: 15000
		repeat: true
		running: true
		onTriggered: root.refresh()
	}

	Timer {
		id: refreshTimer

		interval: 1200
		onTriggered: root.refresh()
	}
}
