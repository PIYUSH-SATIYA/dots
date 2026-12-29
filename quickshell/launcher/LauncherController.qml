import QtQuick
import Quickshell
import Quickshell.Io
import "../services"

// Launcher orchestration. Owns the derived model, the clipboard helper, the
// catalog/remote-query processes, activation, navigation, and the LauncherHub
// lifecycle wiring. It never touches visuals except by emitting
// focusRequested(); the window binds to the forwarded properties below.
Item {
	id: root

	visible: false

	signal focusRequested()

	readonly property string dataScript: Quickshell.env("HOME") + "/.config/quickshell/scripts/launcher-data.py"
	readonly property string fzfScript: Quickshell.env("HOME") + "/.config/quickshell/scripts/launcher-fzf.py"
	readonly property string clipboardEditScript: Quickshell.env("HOME") + "/.config/quickshell/scripts/clipboard-edit.sh"

	LauncherModel {
		id: model
	}

	ClipboardController {
		id: clipboard

		launcher: root
	}

	// Model forwards: the public surface read by the window and views.
	property alias selected: model.selected
	property alias wallpaperScope: model.wallpaperScope
	property alias catalog: model.catalog
	property alias remoteItems: model.remoteItems
	property alias message: model.message
	property alias catalogLoaded: model.catalogLoaded

	readonly property string effectiveMode: model.effectiveMode
	readonly property string effectiveQuery: model.effectiveQuery
	readonly property bool remoteMode: model.remoteMode
	readonly property bool specialMode: model.specialMode
	readonly property string modeLabel: model.modeLabel
	readonly property string placeholderText: model.placeholderText
	readonly property var results: model.results
	readonly property var selectedItem: model.selectedItem
	readonly property string wallpaperTheme: model.wallpaperTheme
	readonly property var wallpaperItems: model.wallpaperItems

	// Clipboard forwards: state for the preview pane, actions for the keys.
	readonly property string clipboardPreview: clipboard.clipboardPreview
	readonly property string clipboardImageSource: clipboard.clipboardImageSource
	readonly property string clipboardNotice: clipboard.clipboardNotice

	property int querySerial: 0
	property bool queryBusy: false
	property bool queryPending: false
	property int fzfSerial: 0
	property bool fzfBusy: false
	property bool fzfPending: false

	readonly property bool fzfMode: !root.remoteMode && !root.specialMode

	function requestFocus() {
		root.focusRequested()
	}

	function emptyText() {
		return model.emptyText()
	}

	function toggleWallpaperScope() {
		root.wallpaperScope = root.wallpaperScope === "theme" ? "all" : "theme"
		root.selected = 0
		root.scheduleFzf()
	}

	function close() {
		LauncherHub.close()
	}

	function moveSelection(delta) {
		if (root.results.length === 0)
			return

		let next = root.selected + delta

		if (next < 0)
			next = root.results.length - 1

		if (next >= root.results.length)
			next = 0

		root.selected = next
	}

	function activateSelected() {
		const item = root.results[root.selected]

		if (root.results.length > 0) {
			root.activate(item)
			return
		}

		const query = root.effectiveQuery.trim()

		if (!query)
			return

		// Remote modes briefly have no results while fd/qalc is still running.
		if (root.remoteMode && (root.queryBusy || root.queryPending || searchTimer.running))
			return

		// Local catalogs also start empty until launcher-data.py finishes.
		if (!root.remoteMode && !root.specialMode && !root.catalogLoaded)
			return

		if (root.message)
			return

		Quickshell.execDetached([
			"chromium",
			"https://www.google.com/search?q=" + encodeURIComponent(query),
		])
		root.close()
	}

	function copyText(value) {
		Quickshell.execDetached([
			"bash",
			"-c",
			"printf %s \"$1\" | wl-copy",
			"launcher-copy",
			String(value),
		])
	}

	function activate(item) {
		if (!item)
			return

		if (item.action === "mode") {
			LauncherHub.show(item.arg)
			Qt.callLater(root.requestFocus)
			return
		}

		if (item.action === "app") {
			if (item.desktop)
				Quickshell.execDetached(["gio", "launch", item.desktop])
			else if (item.exec)
				Quickshell.execDetached(["bash", "-lc", item.exec])
		} else if (item.action === "clipboard") {
			const identifier = String(item.arg || "").replace(/[^0-9]/g, "")

			if (identifier)
				Quickshell.execDetached([
					"bash",
					"-c",
					"cliphist decode \"$1\" | wl-copy",
					"launcher-clipboard",
					identifier,
				])
		} else if (item.action === "theme") {
			Quickshell.execDetached([
				"bash",
				Quickshell.env("HOME") + "/.config/theme-system/set-theme.sh",
				item.arg,
			])
		} else if (item.action === "wallpaper") {
			Quickshell.execDetached([
				"bash",
				Quickshell.env("HOME") + "/.config/theme-system/set-wallpaper.sh",
				item.arg,
			])
		} else if (item.action === "file") {
			Quickshell.execDetached(["xdg-open", item.arg])
		} else if (item.action === "copy") {
			root.copyText(item.arg)
		} else if (item.action === "web") {
			Quickshell.execDetached(["xdg-open", item.arg])
		} else if (item.action === "runner") {
			Quickshell.execDetached(["bash", "-lc", item.arg])
		} else if (item.action === "window") {
			HyprlandActions.focusWindow(item.arg)
		}

		root.close()
	}

	function refreshCatalog() {
		if (catalogProcess.running)
			return

		catalogProcess.running = true
	}

	function refreshClipboard() {
		clipboard.refresh()
	}

	function syncClipboard() {
		clipboard.sync()
	}

	function refreshClipboardPreview() {
		clipboard.refreshPreview()
	}

	function deleteSelectedClipboard() {
		clipboard.deleteSelected()
	}

	function clearClipboard() {
		clipboard.clearAll()
	}

	function editSelectedClipboard() {
		clipboard.editSelected()
	}

	function scheduleRemote() {
		if (!LauncherHub.open)
			return

		if (root.effectiveQuery.trim())
			searchTimer.restart()
		else
			root.clearRemote()
	}

	function startQuery() {
		if (!root.remoteMode || !root.effectiveQuery.trim()) {
			root.queryPending = false
			return
		}

		root.queryBusy = true
		root.queryPending = false
		queryProcess.serial = root.querySerial
		queryProcess.requestMode = root.effectiveMode
		queryProcess.requestQuery = root.effectiveQuery.trim()
		queryProcess.running = true
	}

	function requestRemote() {
		root.querySerial += 1

		if (root.queryBusy || queryProcess.running) {
			root.queryPending = true
			return
		}

		root.startQuery()
	}

	function clearRemote() {
		root.querySerial += 1
		root.queryPending = false
		root.remoteItems = []
		root.message = ""
	}

	function scheduleFzf() {
		if (!LauncherHub.open || !root.fzfMode) {
			root.clearFzf()
			return
		}

		if (root.effectiveQuery.trim())
			fzfTimer.restart()
		else
			root.clearFzf()
	}

	function startFzf() {
		const q = root.effectiveQuery.trim()
		if (!root.fzfMode || !q) {
			root.fzfPending = false
			return
		}

		const scope = root.effectiveMode === "wallpapers"
			? (root.wallpaperScope === "all" || !root.wallpaperTheme ? "all" : root.wallpaperTheme)
			: ""

		root.fzfBusy = true
		root.fzfPending = false
		fzfProcess.serial = root.fzfSerial
		fzfProcess.requestMode = root.effectiveMode
		fzfProcess.requestQuery = q
		fzfProcess.requestScope = scope
		fzfProcess.requestKey = model.currentFzfKey()
		fzfProcess.running = true
	}

	function requestFzf() {
		root.fzfSerial += 1

		if (root.fzfBusy || fzfProcess.running) {
			root.fzfPending = true
			return
		}

		root.startFzf()
	}

	function clearFzf() {
		root.fzfSerial += 1
		root.fzfPending = false
		fzfTimer.stop()
		model.fzfIndices = null
		model.fzfKey = ""
	}

	Component.onCompleted: {
		if (LauncherHub.open) {
			root.refreshCatalog()
			Qt.callLater(root.requestFocus)
		}
	}

	Connections {
		target: LauncherHub

		function onOpenChanged() {
			if (!LauncherHub.open) {
				root.clearRemote()
				root.clearFzf()
				clipboard.reset()
				return
			}

			root.selected = 0
			root.remoteItems = []
			root.message = ""
			clipboard.clearNotice()
			root.refreshCatalog()
			root.scheduleRemote()
			root.scheduleFzf()
			root.syncClipboard()
			root.refreshClipboardPreview()
			Qt.callLater(root.requestFocus)
		}

		function onModeChanged() {
			if (!LauncherHub.open)
				return

			root.selected = 0
			root.remoteItems = []
			clipboard.clearNotice()
			root.scheduleRemote()
			root.scheduleFzf()
			root.syncClipboard()
			root.refreshClipboardPreview()
			Qt.callLater(root.requestFocus)
		}

		function onQueryChanged() {
			root.selected = 0
		}
	}

	Connections {
		target: model

		function onEffectiveModeChanged() {
			root.selected = 0
			root.wallpaperScope = "theme"
			root.remoteItems = []
			clipboard.clearNotice()
			root.scheduleRemote()
			root.scheduleFzf()
			root.syncClipboard()
			root.refreshClipboardPreview()
			Qt.callLater(root.requestFocus)
		}

		function onEffectiveQueryChanged() {
			root.selected = 0
			root.scheduleRemote()
			root.scheduleFzf()
		}

		function onSelectedItemChanged() {
			root.refreshClipboardPreview()
		}
	}

	onResultsChanged: {
		if (root.selected >= root.results.length)
			root.selected = Math.max(0, root.results.length - 1)
	}

	Timer {
		id: searchTimer

		interval: 140
		onTriggered: {
			if (root.remoteMode && root.effectiveQuery.trim())
				root.requestRemote()
		}
	}

	Timer {
		id: fzfTimer

		interval: 45
		onTriggered: {
			if (LauncherHub.open && root.fzfMode && root.effectiveQuery.trim())
				root.requestFzf()
		}
	}

	Process {
		id: fzfProcess

		property int serial: 0
		property string requestMode: "apps"
		property string requestQuery: ""
		property string requestScope: ""
		property string requestKey: ""

		command: ["python3", root.fzfScript, fzfProcess.requestMode, fzfProcess.requestQuery, fzfProcess.requestScope]

		stdout: StdioCollector {
			onStreamFinished: {
				if (fzfProcess.serial !== root.fzfSerial)
					return

				const text = this.text.trim()
				if (!text) {
					model.fzfIndices = []
					model.fzfKey = fzfProcess.requestKey
					return
				}

				try {
					const data = JSON.parse(text)
					model.fzfIndices = Array.isArray(data) ? data : []
					model.fzfKey = fzfProcess.requestKey
				} catch (error) {
					model.fzfIndices = null
					model.fzfKey = ""
				}
			}
		}

		onExited: {
			root.fzfBusy = false

			if (root.fzfPending || fzfProcess.serial !== root.fzfSerial) {
				root.fzfPending = false
				if (LauncherHub.open && root.fzfMode && root.effectiveQuery.trim())
					root.startFzf()
			}
		}
	}

	Process {
		id: catalogProcess

		command: ["python3", root.dataScript, "all", ""]

		stdout: StdioCollector {
			onStreamFinished: {
				const text = this.text.trim()

				if (!text)
					return

				try {
					const data = JSON.parse(text)

					if (data && typeof data === "object" && !Array.isArray(data)) {
						root.catalog = data
						root.catalogLoaded = true
						root.message = ""
						if (LauncherHub.open && root.fzfMode && root.effectiveQuery.trim())
							root.scheduleFzf()
					}
				} catch (error) {
					root.message = "Launcher data failed to load"
				}
			}
		}

		onExited: (exitCode) => {
			if (exitCode !== 0)
				root.message = "Launcher data unavailable"
		}
	}

	Process {
		id: queryProcess

		property int serial: 0
		property string requestMode: "files"
		property string requestQuery: ""

		command: ["python3", root.dataScript, queryProcess.requestMode, queryProcess.requestQuery]

		stdout: StdioCollector {
			onStreamFinished: {
				if (queryProcess.serial !== root.querySerial)
					return

				const text = this.text.trim()

				if (!text) {
					root.remoteItems = []
					return
				}

				try {
					const data = JSON.parse(text)
					root.remoteItems = Array.isArray(data) ? data : []
					root.message = ""
				} catch (error) {
					root.remoteItems = []
					root.message = "Launcher query failed"
				}
			}
		}

		onExited: (exitCode) => {
			root.queryBusy = false

			if (root.queryPending || queryProcess.serial !== root.querySerial) {
				root.queryPending = false

				if (root.remoteMode && root.effectiveQuery.trim())
					root.startQuery()
			}

			if (exitCode !== 0 && queryProcess.serial === root.querySerial)
				root.message = "Launcher query failed"
		}
	}
}
