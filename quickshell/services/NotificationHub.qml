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
	property var recent: []

	// Identical notifications arriving inside this window are treated as one.
	// OpenCode starts one notifier per TUI client, so with two TUIs connected
	// to the same server a broadcast event (permission, done) is emitted twice.
	readonly property int dedupeWindowMs: 1500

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

		const key = [notification.appName, notification.summary, notification.body].join("\u0001")
		const now = Date.now()
		const recent = root.recent.filter(entry => now - entry.at <= root.dedupeWindowMs)

		if (recent.some(entry => entry.key === key)) {
			root.recent = recent
			// Leave the duplicate untracked: the notification server closes
			// and deletes untracked notifications as soon as Notify returns,
			// so history keeps only the first entry. Do not call dismiss()
			// here; that object is already gone after the emit returns.
			return
		}

		recent.push({
			key: key,
			at: now
		})
		root.recent = recent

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
