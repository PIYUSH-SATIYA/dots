import QtQuick
import Quickshell
import Quickshell.Io
import "../services"

// Clipboard side of the launcher: list refresh, text/image preview, delete,
// clear, and edit. Every clipboard Process/Timer lives here. The launcher
// controller supplies the selection and owns the catalog object.
Item {
	id: root

	visible: false

	// The LauncherController. Used for selectedItem, effectiveMode, catalog,
	// message, dataScript/clipboardEditScript, close(), and selected.
	property var launcher: null

	property bool refreshing: false
	property bool refreshPending: false
	property string clipboardPreview: ""
	property string clipboardImageSource: ""
	property string clipboardNotice: ""
	property bool clearArmed: false
	property int previewSerial: 0
	property bool previewPending: false

	function identifier(item) {
		return String(item && item.arg || "").replace(/[^0-9]/g, "")
	}

	function imagePath(item, id) {
		const runtimeDir = Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
		const extension = item && item.imageExt ? item.imageExt : "png"

		return runtimeDir + "/quickshell-clipboard-" + id + "." + extension
	}

	function refresh() {
		if (root.refreshing) {
			root.refreshPending = true
			return
		}

		root.refreshing = true
		root.refreshPending = false
		clipboardProcess.running = true
	}

	function sync() {
		if (LauncherHub.open && root.launcher.effectiveMode === "clipboard")
			root.refresh()
	}

	function refreshPreview() {
		const item = root.launcher.selectedItem

		if (root.launcher.effectiveMode !== "clipboard" || !item) {
			root.previewSerial += 1
			root.previewPending = false
			root.clipboardPreview = ""
			root.clipboardImageSource = ""
			return
		}

		const id = root.identifier(item)

		if (!id) {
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

			root.startImage(id, root.previewSerial)
			return
		}

		if (item.binary)
			return

		if (clipboardPreviewProcess.running) {
			root.previewPending = true
			return
		}

		root.startPreview(id, root.previewSerial)
	}

	function startPreview(id, serial) {
		clipboardPreviewProcess.requestId = id
		clipboardPreviewProcess.requestSerial = serial
		clipboardPreviewProcess.running = true
	}

	function startImage(id, serial) {
		clipboardImageProcess.requestId = id
		clipboardImageProcess.requestSerial = serial
		clipboardImageProcess.requestPath = root.imagePath(root.launcher.selectedItem, id)
		clipboardImageProcess.running = true
	}

	function deleteSelected() {
		const item = root.launcher.selectedItem

		if (root.launcher.effectiveMode !== "clipboard" || !item || clipboardDeleteProcess.running)
			return

		const id = root.identifier(item)

		if (!id)
			return

		clipboardDeleteProcess.requestId = id
		clipboardDeleteProcess.running = true
	}

	function clearAll() {
		if (root.launcher.effectiveMode !== "clipboard" || clipboardClearProcess.running)
			return

		if (!root.clearArmed) {
			root.clearArmed = true
			root.clipboardNotice = "Press Ctrl+Shift+D again to clear all"
			clipboardNoticeTimer.restart()
			return
		}

		root.clearArmed = false
		root.clipboardNotice = "Clearing clipboard history..."
		clipboardNoticeTimer.restart()
		clipboardClearProcess.running = true
	}

	function editSelected() {
		const item = root.launcher.selectedItem

		if (root.launcher.effectiveMode !== "clipboard" || !item)
			return

		if (item.binary) {
			root.clipboardNotice = "Binary entries cannot be edited"
			clipboardNoticeTimer.restart()
			return
		}

		const id = root.identifier(item)

		if (!id)
			return

		Quickshell.execDetached(["bash", root.launcher.clipboardEditScript, id])
		root.launcher.close()
	}

	function clearNotice() {
		root.clipboardNotice = ""
		root.clearArmed = false
	}

	function reset() {
		root.previewSerial += 1
		root.previewPending = false
		root.clipboardPreview = ""
		root.clipboardImageSource = ""
		root.clearNotice()
	}

	Timer {
		id: clipboardNoticeTimer

		interval: 3000
		onTriggered: root.clearNotice()
	}

	Process {
		id: clipboardProcess

		command: ["python3", root.launcher.dataScript, "clipboard"]

		stdout: StdioCollector {
			onStreamFinished: {
				const text = this.text.trim()

				if (!text)
					return

				try {
					const data = JSON.parse(text)

					if (Array.isArray(data)) {
						const next = Object.assign({}, root.launcher.catalog)
						next.clipboard = data
						root.launcher.catalog = next
					}
				} catch (error) {
					root.launcher.message = "Clipboard refresh failed"
				}
			}
		}

		onExited: {
			root.refreshing = false

			if (root.refreshPending) {
				root.refresh()
				return
			}

			if (root.launcher.effectiveMode === "clipboard")
				root.refreshPreview()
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
				root.refreshPreview()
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
				root.refreshPreview()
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
				root.refresh()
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
				root.launcher.selected = 0
				root.clipboardNotice = "Clipboard history cleared"
				root.refresh()
			} else {
				root.clipboardNotice = "Clear failed"
			}

			clipboardNoticeTimer.restart()
		}
	}
}
