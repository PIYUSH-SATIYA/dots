import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "scripts/launcher-utils.js" as Utils
import "scripts/launcher-help.js" as HelpData

Scope {
	id: root

	readonly property string dataScript: Quickshell.env("HOME") + "/.config/quickshell/scripts/launcher-data.py"
	readonly property string clipboardEditScript: Quickshell.env("HOME") + "/.config/quickshell/scripts/clipboard-edit.sh"
	readonly property var prefixModes: ({
		"=": "calc",
		"/": "files",
		".": "symbols",
		"@": "web",
		">": "runner",
		":": "clipboard",
		"?": "keybinds",
		"`": "themes",
		"!": "wallpapers",
		"$": "windows",
	})
	readonly property var modeLabels: ({
		apps: "Applications",
		files: "Files",
		clipboard: "Clipboard",
		themes: "Themes",
		wallpapers: "Wallpapers",
		keybinds: "Keybinds",
		symbols: "Symbols",
		calc: "Calculator",
		web: "Web",
		runner: "Runner",
		windows: "Windows",
		help: "Help",
	})
	readonly property string effectiveMode: {
		if (LauncherHub.mode === "apps")
			return root.prefixModes[LauncherHub.query.charAt(0)] || "apps"

		return root.modeLabels[LauncherHub.mode] ? LauncherHub.mode : "apps"
	}
	readonly property string effectiveQuery: {
		if (LauncherHub.mode === "apps" && root.prefixModes[LauncherHub.query.charAt(0)])
			return LauncherHub.query.slice(1)

		return LauncherHub.query
	}
	readonly property bool remoteMode: root.effectiveMode === "files" || root.effectiveMode === "calc"
	readonly property bool specialMode: root.effectiveMode === "web" || root.effectiveMode === "runner" || root.effectiveMode === "help"
	readonly property string modeLabel: root.modeLabels[root.effectiveMode] || "Applications"
	readonly property string placeholderText: {
		if (root.effectiveMode === "files")
			return "Search files..."

		if (root.effectiveMode === "clipboard")
			return "Search clipboard..."

		if (root.effectiveMode === "calc")
			return "Enter an expression..."

		if (root.effectiveMode === "web")
			return "Search the web or enter a URL..."

		if (root.effectiveMode === "runner")
			return "Enter a command..."

		if (root.effectiveMode === "symbols")
			return "Search symbols..."

		if (root.effectiveMode === "wallpapers")
			return "Search wallpapers..."

		if (root.effectiveMode === "themes")
			return "Search themes..."

		return "Search applications..."
	}
	readonly property var helpItems: HelpData.items
	readonly property var results: root.computeResults()
	readonly property var selectedItem: root.results[root.selected] || null
	readonly property string wallpaperTheme: root.catalog.wallpaperTheme || ""
	readonly property var wallpaperItems: Array.isArray(root.catalog.wallpapers) ? root.catalog.wallpapers : []

	property var catalog: ({})
	property var remoteItems: []
	property string wallpaperScope: "theme"
	property int selected: 0
	property bool catalogLoaded: false
	property string message: ""
	property int querySerial: 0
	property bool queryBusy: false
	property bool queryPending: false
	property bool clipboardRefreshing: false
	property bool clipboardRefreshPending: false
	property string clipboardPreview: ""
	property string clipboardImageSource: ""
	property string clipboardNotice: ""
	property bool clipboardClearArmed: false
	property int previewSerial: 0
	property bool previewPending: false

	function computeResults() {
		const query = Utils.normalize(root.effectiveQuery.trim())

		if (root.remoteMode)
			return root.remoteItems

		if (root.effectiveMode === "help")
			return root.helpItems

		if (root.effectiveMode === "web") {
			if (!query)
				return []

			const value = root.effectiveQuery.trim()
			const target = Utils.webUri(value)

			return [{
				kind: "web",
				name: value,
				subtitle: target,
				icon: "applications-internet",
				action: "web",
				arg: target,
				search: query,
			}]
		}

		if (root.effectiveMode === "runner") {
			if (!query)
				return []

			const value = root.effectiveQuery.trim()

			return [{
				kind: "runner",
				name: value,
				subtitle: "Run command",
				icon: "utilities-terminal",
				action: "runner",
				arg: value,
				search: query,
			}]
		}

		if (root.effectiveMode === "wallpapers") {
			const scoped = root.wallpaperScope === "all" || !root.wallpaperTheme
				? root.wallpaperItems
				: root.wallpaperItems.filter(entry => entry.theme === root.wallpaperTheme)

			return Utils.scoreItems(scoped, query)
		}

		return Utils.scoreItems(root.catalog[root.effectiveMode] || [], query)
	}

	function emptyText() {
		if (root.message)
			return root.message

		if (!root.catalogLoaded && !root.remoteMode && !root.specialMode)
			return "Loading..."

		if (root.effectiveMode === "web")
			return "Type a search or URL"

		if (root.effectiveMode === "runner")
			return "Type a command to run"

		if (root.remoteMode && !root.effectiveQuery.trim())
			return "Type to search " + root.modeLabel.toLowerCase()

		if (root.effectiveMode === "wallpapers" && root.catalogLoaded) {
			if (root.wallpaperScope === "theme" && root.wallpaperTheme)
				return "No wallpapers for " + Utils.prettyTheme(root.wallpaperTheme)

			return "No wallpapers found"
		}

		return "No results"
	}

	function panelWidth(mode) {
		if (mode === "clipboard")
			return 1040

		if (mode === "wallpapers")
			return 1180

		if (mode === "files" || mode === "keybinds")
			return 760

		if (mode === "symbols")
			return 500

		return 660
	}

	function panelHeight(mode) {
		if (mode === "clipboard")
			return 680

		if (mode === "keybinds")
			return 600

		if (mode === "files" || mode === "symbols")
			return 560

		return 500
	}

	function focusSearch() {
		if (root.effectiveMode === "wallpapers") {
			wallpaperCarousel.forceActiveFocus()
			return
		}

		searchField.focus()
	}

	function toggleWallpaperScope() {
		root.wallpaperScope = root.wallpaperScope === "theme" ? "all" : "theme"
		root.selected = 0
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
		root.activate(root.results[root.selected])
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
			Qt.callLater(root.focusSearch)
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
		} else if (item.action === "dynamic") {
			Quickshell.execDetached([
				"bash",
				Quickshell.env("HOME") + "/.config/theme-system/set-dynamic.sh",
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
			Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + item.arg])
		}

		root.close()
	}

	function refreshCatalog() {
		if (catalogProcess.running)
			return

		catalogProcess.running = true
	}

	function refreshClipboard() {
		if (root.clipboardRefreshing) {
			root.clipboardRefreshPending = true
			return
		}

		root.clipboardRefreshing = true
		root.clipboardRefreshPending = false
		clipboardProcess.running = true
	}

	function syncClipboard() {
		if (LauncherHub.open && root.effectiveMode === "clipboard")
			root.refreshClipboard()
	}

	function previewIdentifier(item) {
		return String(item && item.arg || "").replace(/[^0-9]/g, "")
	}

	function previewImagePath(item, identifier) {
		const runtimeDir = Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
		const extension = item && item.imageExt ? item.imageExt : "png"

		return runtimeDir + "/quickshell-clipboard-" + identifier + "." + extension
	}

	function refreshClipboardPreview() {
		const item = root.selectedItem

		if (root.effectiveMode !== "clipboard" || !item) {
			root.previewSerial += 1
			root.previewPending = false
			root.clipboardPreview = ""
			root.clipboardImageSource = ""
			return
		}

		const identifier = root.previewIdentifier(item)

		if (!identifier) {
			root.clipboardPreview = ""
			root.clipboardImageSource = ""
			return
		}

		root.previewSerial += 1
		root.previewPending = false
		root.clipboardPreview = ""
		root.clipboardImageSource = ""

		if (item.image) {
			if (clipboardImageProcess.running) {
				root.previewPending = true
				return
			}

			root.startClipboardImage(identifier, root.previewSerial)
			return
		}

		if (item.binary)
			return

		if (clipboardPreviewProcess.running) {
			root.previewPending = true
			return
		}

		root.startClipboardPreview(identifier, root.previewSerial)
	}

	function startClipboardPreview(identifier, serial) {
		clipboardPreviewProcess.requestId = identifier
		clipboardPreviewProcess.requestSerial = serial
		clipboardPreviewProcess.running = true
	}

	function startClipboardImage(identifier, serial) {
		clipboardImageProcess.requestId = identifier
		clipboardImageProcess.requestSerial = serial
		clipboardImageProcess.requestPath = root.previewImagePath(root.selectedItem, identifier)
		clipboardImageProcess.running = true
	}

	function deleteSelectedClipboard() {
		const item = root.selectedItem

		if (root.effectiveMode !== "clipboard" || !item || clipboardDeleteProcess.running)
			return

		const identifier = root.previewIdentifier(item)

		if (!identifier)
			return

		clipboardDeleteProcess.requestId = identifier
		clipboardDeleteProcess.running = true
	}

	function clearClipboard() {
		if (root.effectiveMode !== "clipboard" || clipboardClearProcess.running)
			return

		if (!root.clipboardClearArmed) {
			root.clipboardClearArmed = true
			root.clipboardNotice = "Press Ctrl+Shift+D again to clear all"
			clipboardNoticeTimer.restart()
			return
		}

		root.clipboardClearArmed = false
		root.clipboardNotice = "Clearing clipboard history..."
		clipboardNoticeTimer.restart()
		clipboardClearProcess.running = true
	}

	function editSelectedClipboard() {
		const item = root.selectedItem

		if (root.effectiveMode !== "clipboard" || !item)
			return

		if (item.binary) {
			root.clipboardNotice = "Binary entries cannot be edited"
			clipboardNoticeTimer.restart()
			return
		}

		const identifier = root.previewIdentifier(item)

		if (!identifier)
			return

		Quickshell.execDetached(["bash", root.clipboardEditScript, identifier])
		root.close()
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

	Component.onCompleted: {
		if (LauncherHub.open) {
			root.refreshCatalog()
			Qt.callLater(root.focusSearch)
		}
	}

	Connections {
		target: LauncherHub

		function onOpenChanged() {
			if (!LauncherHub.open) {
				root.clearRemote()
				root.clipboardPreview = ""
				root.clipboardImageSource = ""
				root.clipboardNotice = ""
				root.clipboardClearArmed = false
				searchField.text = ""
				return
			}

			root.selected = 0
			root.remoteItems = []
			root.message = ""
			root.clipboardNotice = ""
			root.clipboardClearArmed = false
			searchField.text = LauncherHub.query
			root.refreshCatalog()
			root.scheduleRemote()
			root.syncClipboard()
			root.refreshClipboardPreview()
			Qt.callLater(root.focusSearch)
		}

		function onModeChanged() {
			if (!LauncherHub.open)
				return

			root.selected = 0
			root.remoteItems = []
			root.clipboardNotice = ""
			root.clipboardClearArmed = false
			searchField.text = LauncherHub.query
			root.scheduleRemote()
			root.syncClipboard()
			root.refreshClipboardPreview()
			Qt.callLater(root.focusSearch)
		}

		function onQueryChanged() {
			if (searchField.text !== LauncherHub.query)
				searchField.text = LauncherHub.query

			root.selected = 0
		}
	}

	onEffectiveModeChanged: {
		root.selected = 0
		root.wallpaperScope = "theme"
		root.remoteItems = []
		root.clipboardNotice = ""
		root.clipboardClearArmed = false
		root.scheduleRemote()
		root.syncClipboard()
		root.refreshClipboardPreview()
		Qt.callLater(root.focusSearch)
	}

	onEffectiveQueryChanged: {
		root.selected = 0
		root.scheduleRemote()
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
		id: clipboardNoticeTimer

		interval: 3000
		onTriggered: {
			root.clipboardNotice = ""
			root.clipboardClearArmed = false
		}
	}

	Process {
		id: clipboardProcess

		command: ["python3", root.dataScript, "clipboard"]

		stdout: StdioCollector {
			onStreamFinished: {
				const text = this.text.trim()

				if (!text)
					return

				try {
					const data = JSON.parse(text)

					if (Array.isArray(data)) {
						const next = Object.assign({}, root.catalog)
						next.clipboard = data
						root.catalog = next
					}
				} catch (error) {
					root.message = "Clipboard refresh failed"
				}
			}
		}

		onExited: {
			root.clipboardRefreshing = false

			if (root.clipboardRefreshPending) {
				root.refreshClipboard()
				return
			}

			if (root.effectiveMode === "clipboard")
				root.refreshClipboardPreview()
		}
	}

	Process {
		id: clipboardPreviewProcess

		property string requestId: ""
		property int requestSerial: 0

		command: ["cliphist", "decode", clipboardPreviewProcess.requestId]

		stdout: StdioCollector {
			onStreamFinished: {
				if (clipboardPreviewProcess.requestSerial !== root.previewSerial)
					return

				root.clipboardPreview = this.text
			}
		}

		onExited: {
			if (root.previewPending)
				root.refreshClipboardPreview()
		}
	}

	Process {
		id: clipboardImageProcess

		property string requestId: ""
		property int requestSerial: 0
		property string requestPath: ""

		command: [
			"bash",
			"-c",
			"rm -f \"$2\"; cliphist decode \"$1\" > \"$2\"",
			"cliphist-image",
			clipboardImageProcess.requestId,
			clipboardImageProcess.requestPath,
		]

		onExited: (exitCode) => {
			if (exitCode === 0 && clipboardImageProcess.requestSerial === root.previewSerial)
				root.clipboardImageSource = "file://" + clipboardImageProcess.requestPath

			if (root.previewPending)
				root.refreshClipboardPreview()
		}
	}

	Process {
		id: clipboardDeleteProcess

		property string requestId: ""

		command: [
			"bash",
			"-c",
			"printf '%s\\n' \"$1\" | cliphist delete",
			"cliphist-delete",
			clipboardDeleteProcess.requestId,
		]

		onExited: (exitCode) => {
			if (exitCode === 0) {
				root.clipboardNotice = "Entry deleted"
				root.refreshClipboard()
			} else {
				root.clipboardNotice = "Delete failed"
			}

			clipboardNoticeTimer.restart()
		}
	}

	Process {
		id: clipboardClearProcess

		command: ["cliphist", "wipe"]

		onExited: (exitCode) => {
			if (exitCode === 0) {
				root.selected = 0
				root.clipboardNotice = "Clipboard history cleared"
				root.refreshClipboard()
			} else {
				root.clipboardNotice = "Clear failed"
			}

			clipboardNoticeTimer.restart()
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

	PanelWindow {
		id: window

		visible: LauncherHub.open
		anchors {
			top: true
			bottom: true
			left: true
			right: true
		}
		exclusiveZone: 0
		focusable: true
		aboveWindows: true
		color: "transparent"
		WlrLayershell.namespace: "quickshell-launcher"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: LauncherHub.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

		onVisibleChanged: {
			if (visible)
				Qt.callLater(root.focusSearch)
			else
				searchField.unfocus()
		}

		Shortcut {
			sequence: "Escape"
			context: Qt.WindowShortcut
			onActivated: root.close()
		}

		Rectangle {
			anchors.fill: parent
			color: "transparent"

			MouseArea {
				anchors.fill: parent
				onClicked: root.close()
			}
		}

		Rectangle {
			id: panel

			readonly property bool wallpaperMode: root.effectiveMode === "wallpapers"

			anchors.centerIn: parent
			anchors.verticalCenterOffset: -14
			width: Math.min(root.panelWidth(root.effectiveMode), parent.width - 80)
			height: panel.wallpaperMode
				? Math.round(panel.width * 0.82 * 9 / 16)
				: Math.min(root.panelHeight(root.effectiveMode), parent.height - 100)
			radius: 14
			color: panel.wallpaperMode ? "transparent" : Qt.alpha("#050605", 0.985)

			MouseArea {
				anchors.fill: parent
			}

			Column {
				anchors {
					fill: parent
					margins: panel.wallpaperMode ? 0 : 12
				}
				spacing: 0

				LauncherSearchField {
					id: searchField

					visible: root.effectiveMode !== "wallpapers"
					width: parent.width
					controller: root
					placeholder: root.placeholderText
				}

				Row {
					id: contentRow

					readonly property real previewWidth: root.effectiveMode === "clipboard" ? Math.round(width * 0.58) : 0

					width: parent.width
					height: Math.max(0, parent.height - (searchField.visible ? searchField.height : 0))
					spacing: 10

					Item {
						id: listArea

						width: root.effectiveMode === "clipboard"
							? Math.max(0, contentRow.width - contentRow.previewWidth - contentRow.spacing)
							: contentRow.width
						height: parent.height


						LauncherResultList {
							id: launcherList

							visible: root.effectiveMode !== "symbols" && root.effectiveMode !== "wallpapers"
							anchors.fill: parent
							items: root.results
							selectedIndex: root.selected
							onActivated: item => root.activate(item)
						}

						LauncherSymbolGrid {
							id: symbolGrid

							visible: root.effectiveMode === "symbols"
							anchors.fill: parent
							items: root.results
							selectedIndex: root.selected
							onActivated: item => root.activate(item)
						}

						LauncherWallpaperCarousel {
							id: wallpaperCarousel

							visible: root.effectiveMode === "wallpapers"
							anchors.fill: parent
							items: root.results
							selectedIndex: root.selected
							controller: root
							focus: root.effectiveMode === "wallpapers"
							onActivated: item => root.activate(item)
						}

						Text {
							anchors.centerIn: parent
							width: parent.width - 40
							visible: root.results.length === 0
							text: root.emptyText()
							color: Colors.muted
							horizontalAlignment: Text.AlignHCenter
							wrapMode: Text.Wrap
							textFormat: Text.PlainText
							font.family: "Inter"
							font.pixelSize: 13
							font.weight: Font.Normal
						}

					}

					LauncherClipboardPreview {
						id: previewPane

						visible: root.effectiveMode === "clipboard"
						width: contentRow.previewWidth
						height: parent.height
						item: root.selectedItem
						previewText: root.clipboardPreview
						imageSource: root.clipboardImageSource
						notice: root.clipboardNotice
					}
				}

			}
		}
	}

	onSelectedItemChanged: root.refreshClipboardPreview()

	onSelectedChanged: {
		if (root.selected < 0 || root.selected >= root.results.length)
			return

		if (root.effectiveMode === "symbols")
			symbolGrid.positionViewAtIndex(root.selected, GridView.Contain)
		else if (root.effectiveMode === "wallpapers")
			wallpaperCarousel.currentIndex = root.selected
		else
			launcherList.positionViewAtIndex(root.selected, ListView.Contain)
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
			if (LauncherHub.open && root.effectiveMode === mode) {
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
