pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
	id: root

	property var server: null
	property bool centerOpen: false
	property bool dnd: false
	property var toasts: []

	// DND defaults to off; make sure OpenCode's sound is not left muted
	// after a previous session or a crash while DND was enabled.
	Component.onCompleted: Quickshell.execDetached([
		Quickshell.env("HOME") + "/.config/quickshell/scripts/dnd-audio.sh", "off"
	])

	readonly property var tracked: root.server && root.server.trackedNotifications ? (root.server.trackedNotifications.values || []) : []
	readonly property int count: root.tracked ? root.tracked.length : 0

	function toggleCenter() {
		root.toasts = []
		root.centerOpen = !root.centerOpen
	}

	function toggleDnd() {
		root.dnd = !root.dnd
		if (root.dnd)
			root.toasts = []
		Quickshell.execDetached([
			Quickshell.env("HOME") + "/.config/quickshell/scripts/dnd-audio.sh",
			root.dnd ? "on" : "off"
		])
	}

	function register(notification) {
		if (!notification)
			return

		notification.tracked = true
		if (notification.lastGeneration || root.dnd)
			return

		const next = root.toasts.slice()
		next.unshift(notification)
		root.toasts = next.slice(0, 5)
	}

	function removeToast(notification) {
		root.toasts = root.toasts.filter(item => item !== notification)
	}

	function clearAll() {
		const items = root.tracked.slice()
		for (const notification of items)
			notification.dismiss()
	}

	function closeOldest() {
		const items = root.tracked.slice()
		if (items.length > 0)
			items[0].dismiss()
	}

	function invokeDefault(notification) {
		if (!notification)
			return

		for (const action of notification.actions) {
			if (action.identifier === "default") {
				action.invoke()
				return
			}
		}

		notification.dismiss()
	}

	function toastTimeout(notification) {
		if (!notification)
			return 0
		if (notification.expireTimeout > 0)
			return notification.expireTimeout
		if (notification.expireTimeout === 0)
			return 0
		if (notification.urgency === NotificationUrgency.Critical)
			return 0
		if (notification.urgency === NotificationUrgency.Low)
			return 5000
		return 10000
	}
}
