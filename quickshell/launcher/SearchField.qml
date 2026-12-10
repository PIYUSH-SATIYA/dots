import QtQuick
import Quickshell
import "../services"

// Search bar for the launcher: the query in monospace with a muted placeholder.
// Owns the text input and all keyboard navigation.
Rectangle {
	id: field

	property var controller: null
	property string placeholder: ""
	property string rightHint: ""
	property alias text: input.text

	readonly property alias input: input

	function focusInput() {
		input.forceActiveFocus()
		input.cursorPosition = input.text.length
	}

	function unfocus() {
		input.focus = false
	}

	height: 40
	color: "transparent"

	Text {
		anchors {
			left: parent.left
			verticalCenter: parent.verticalCenter
			leftMargin: 12
		}
		text: field.placeholder
		visible: input.text.length === 0
		color: Colors.muted
		font.family: Tui.font
		font.pixelSize: 13
	}

	Text {
		anchors {
			right: parent.right
			verticalCenter: parent.verticalCenter
			rightMargin: 12
		}
		text: field.rightHint
		visible: text !== ""
		color: Colors.muted
		font.family: Tui.font
		font.pixelSize: 10
		font.letterSpacing: 0.3
	}

	TextInput {
		id: input

		anchors {
			left: parent.left
			right: parent.right
			verticalCenter: parent.verticalCenter
			leftMargin: 12
			rightMargin: field.rightHint === "" ? 12 : 190
		}
		height: 24
		verticalAlignment: TextInput.AlignVCenter
		text: ""
		color: Colors.foreground
		selectionColor: Qt.alpha(Colors.accent, 0.4)
		selectedTextColor: Colors.foreground
		font.family: Tui.font
		font.pixelSize: 13
		selectByMouse: true
		clip: true
		onTextEdited: {
			LauncherHub.query = text

			if (field.controller)
				field.controller.selected = 0
		}
		Keys.onPressed: (event) => {
			if (!field.controller)
				return

			const mode = field.controller.effectiveMode
			const gridMode = mode === "symbols" || mode === "themes" || mode === "wallpapers"
			const gridStep = mode === "symbols" ? 4 : (gridMode ? 2 : 1)
			const pageStep = mode === "themes" || mode === "wallpapers" ? 4 : 6

			if (event.key === Qt.Key_Escape) {
				field.controller.close()
				event.accepted = true
			} else if (gridMode && event.key === Qt.Key_Left) {
				field.controller.moveSelection(-1)
				event.accepted = true
			} else if (gridMode && event.key === Qt.Key_Right) {
				field.controller.moveSelection(1)
				event.accepted = true
			} else if (event.key === Qt.Key_Up) {
				field.controller.moveSelection(-gridStep)
				event.accepted = true
			} else if (event.key === Qt.Key_Down) {
				field.controller.moveSelection(gridStep)
				event.accepted = true
			} else if (event.key === Qt.Key_PageUp) {
				field.controller.moveSelection(-pageStep)
				event.accepted = true
			} else if (event.key === Qt.Key_PageDown) {
				field.controller.moveSelection(pageStep)
				event.accepted = true
			} else if (mode === "wallpapers" && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
				field.controller.toggleWallpaperScope()
				event.accepted = true
			} else if (event.key === Qt.Key_Tab) {
				field.controller.moveSelection(1)
				event.accepted = true
			} else if (event.key === Qt.Key_Backtab) {
				field.controller.moveSelection(-1)
				event.accepted = true
			} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
				field.controller.activateSelected()
				event.accepted = true
			} else if (mode === "clipboard" && (event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_D) {
				if (event.modifiers & Qt.ShiftModifier)
					field.controller.clearClipboard()
				else
					field.controller.deleteSelectedClipboard()

				event.accepted = true
			} else if (mode === "clipboard" && (event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_E) {
				field.controller.editSelectedClipboard()
				event.accepted = true
			} else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_N) {
				field.controller.moveSelection(1)
				event.accepted = true
			} else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_P) {
				field.controller.moveSelection(-1)
				event.accepted = true
			}
		}
	}
}
