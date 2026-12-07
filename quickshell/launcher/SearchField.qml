import QtQuick
import Quickshell
import "../services"

// Search bar for the launcher. Owns the text input, placeholder and all
// keyboard navigation, which keeps the focus/keys contract in one file.
Rectangle {
	id: field

	property var controller: null
	property string placeholder: ""
	property alias text: input.text

	readonly property alias input: input

	function focusInput() {
		input.forceActiveFocus()
		input.cursorPosition = input.text.length
	}

	function unfocus() {
		input.focus = false
	}

	height: 46
	color: "transparent"

	Rectangle {
		anchors {
			left: parent.left
			right: parent.right
			bottom: parent.bottom
		}
		height: 1
		color: Qt.alpha(Colors.foreground, 0.08)
	}

	Text {
		anchors {
			left: parent.left
			verticalCenter: parent.verticalCenter
			leftMargin: 10
		}
		text: field.placeholder
		visible: input.text.length === 0
		color: Colors.muted
		font.family: "Inter"
		font.pixelSize: 14
		font.weight: Font.Medium
	}

	TextInput {
		id: input

		anchors {
			left: parent.left
			right: parent.right
			verticalCenter: parent.verticalCenter
			leftMargin: 10
			rightMargin: 10
		}
		height: 26
		text: ""
		color: Colors.foreground
		selectionColor: Qt.alpha(Colors.accent, 0.4)
		selectedTextColor: Colors.foreground
		font.family: "Inter"
		font.pixelSize: 14
		font.weight: Font.Medium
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
			const gridMode = mode === "symbols"
			const gridStep = gridMode ? 4 : 1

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
				field.controller.moveSelection(-6)
				event.accepted = true
			} else if (event.key === Qt.Key_PageDown) {
				field.controller.moveSelection(6)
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
