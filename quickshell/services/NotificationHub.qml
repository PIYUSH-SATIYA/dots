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
	// Oldest-first notifications that have not been explicitly dismissed by
	// the user. Timed-out notifications stay here after their toast expires so
	// the notification center can still show them.
	property var history: []
	property var recent: []
	property int nextEntryId: 1

	// Identical notifications arriving inside this window are treated as one.
	// OpenCode starts one notifier per TUI client, so with two TUIs connected
	// to the same server a broadcast event (permission, done) is emitted twice.
	readonly property int dedupeWindowMs: 1500
	readonly property int count: root.history.length

	Component {
		id: closeWatcher

		Connections {
			property int entryId: 0
			property var watched: null

			target: watched

			function onClosed(reason) {
				root.handleClosed(entryId, reason)
			}
		}
	}

	// DND defaults to off; make sure OpenCode's sound is not left muted
	// after a previous session or a crash while DND was enabled.
	Component.onCompleted: Quickshell.execDetached([
		Quickshell.env("HOME") + "/.config/quickshell/scripts/dnd-audio.sh", "off"
	])

	function entryCopy(entry, changes) {
		const next = {
			id: entry.id,
			notification: entry.notification,
			appName: entry.appName,
			summary: entry.summary,
			body: entry.body,
			critical: entry.critical,
			low: entry.low,
			actions: entry.actions,
			expired: entry.expired,
			receivedAt: entry.receivedAt,
			watcher: entry.watcher,
		}

		if (changes) {
			for (const key in changes)
				next[key] = changes[key]
		}

		return next
	}

	function findEntry(id) {
		for (let index = 0; index < root.history.length; index++) {
			if (root.history[index].id === id)
				return root.history[index]
		}

		return null
	}

	function replaceEntry(entry) {
		const next = []
		let replaced = false

		for (let index = 0; index < root.history.length; index++) {
			const current = root.history[index]

			if (current.id === entry.id) {
				next.push(entry)
				replaced = true
			} else {
				next.push(current)
			}
		}

		if (replaced)
			root.history = next
	}

	function removeToast(id) {
		root.toasts = root.toasts.filter(item => item.id !== id)
	}

	function removeEntry(id) {
		let removed = null
		const remaining = []

		for (let index = 0; index < root.history.length; index++) {
			const entry = root.history[index]

			if (entry.id === id)
				removed = entry
			else
				remaining.push(entry)
		}

		if (!removed)
			return null

		root.history = remaining
		root.removeToast(id)

		if (removed.watcher) {
			const watcher = removed.watcher
			Qt.callLater(() => watcher.destroy())
		}

		return removed
	}

	function handleClosed(id, reason) {
		const entry = root.findEntry(id)

		if (!entry)
			return

		root.removeToast(id)

		if (reason !== NotificationCloseReason.Expired) {
			root.removeEntry(id)
			return
		}

		const watcher = entry.watcher

		root.replaceEntry(root.entryCopy(entry, {
			notification: null,
			expired: true,
			watcher: null,
		}))

		if (watcher)
			Qt.callLater(() => watcher.destroy())
	}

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

		const actions = []
		const liveActions = notification.actions || []

		for (let index = 0; index < liveActions.length; index++) {
			const action = liveActions[index]
			actions.push({
				identifier: action.identifier || "",
				text: action.text || "",
			})
		}

		const entry = {
			id: root.nextEntryId,
			notification: notification,
			appName: notification.appName || "",
			summary: notification.summary || "",
			body: notification.body || "",
			critical: notification.urgency === NotificationUrgency.Critical,
			low: notification.urgency === NotificationUrgency.Low,
			actions: actions,
			expired: false,
			receivedAt: now,
			watcher: null,
		}
		root.nextEntryId += 1

		notification.tracked = true
		entry.watcher = closeWatcher.createObject(root, {
			entryId: entry.id,
			watched: notification,
		})
		root.history = root.history.concat([entry])

		if (notification.lastGeneration || root.dnd)
			return

		const next = root.toasts.slice()
		next.push(entry)
		root.toasts = next.slice(-5)
	}

	function expireEntry(id) {
		const entry = root.findEntry(id)

		if (!entry || entry.expired)
			return

		const notification = entry.notification

		if (notification && notification.tracked) {
			notification.expire()
			return
		}

		root.removeEntry(id)
	}

	function dismissEntry(id) {
		const entry = root.removeEntry(id)

		if (!entry)
			return

		const notification = entry.notification

		if (!entry.expired && notification && notification.tracked)
			notification.dismiss()
	}

	function clearAll() {
		const entries = root.history.slice()
		root.history = []
		root.toasts = []

		for (const entry of entries) {
			if (entry.watcher) {
				const watcher = entry.watcher
				Qt.callLater(() => watcher.destroy())
			}

			if (!entry.expired && entry.notification && entry.notification.tracked)
				entry.notification.dismiss()
		}
	}

	function closeOldest() {
		if (root.history.length > 0)
			root.dismissEntry(root.history[0].id)
	}

	function invokeAction(id, actionIndex) {
		const entry = root.findEntry(id)

		if (!entry || entry.expired || !entry.notification)
			return

		const action = entry.notification.actions[actionIndex]

		if (action)
			action.invoke()
	}

	function invokeDefault(id) {
		const entry = root.findEntry(id)

		if (!entry)
			return

		if (entry.expired || !entry.notification) {
			root.dismissEntry(id)
			return
		}

		for (const action of entry.notification.actions) {
			if (action.identifier === "default") {
				action.invoke()
				return
			}
		}

		root.dismissEntry(id)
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
