import QtQuick
import Quickshell
import "../services"

// Clean borderless search bar: no prompt chevron, subtle tonal surface, Inter
// typography. Owns keyboard navigation across all launcher modes.
Item {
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

	height: 48

	Rectangle {
		anchors {
			fill: parent
			leftMargin: 16
			rightMargin: 16
			topMargin: 2
			bottomMargin: 2
		}
		radius: 8
		color: UiPrefs.surfaceRaised

		Text {
			anchors {
				left: parent.left
				leftMargin: 14
				verticalCenter: parent.verticalCenter
			}
			text: field.placeholder
			visible: input.text.length === 0
			color: Qt.alpha(Colors.foreground, 0.40)
			font.family: UiPrefs.font
			font.pixelSize: 14
		}

		Text {
			anchors {
				right: parent.right
				rightMargin: 14
				verticalCenter: parent.verticalCenter
			}
			text: field.rightHint
			visible: text !== ""
			color: Qt.alpha(Colors.foreground, 0.45)
			font.family: UiPrefs.font
			font.pixelSize: 11
		}

		TextInput {
			id: input

			anchors {
				left: parent.left
				right: parent.right
				verticalCenter: parent.verticalCenter
				leftMargin: 14
				rightMargin: field.rightHint === "" ? 14 : 160
			}
			height: 26
			verticalAlignment: TextInput.AlignVCenter
			text: ""
			color: Colors.foreground
			selectionColor: Qt.alpha(Colors.accent, 0.30)
			selectedTextColor: Colors.foreground
			font.family: UiPrefs.font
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
				const gridMode = mode === "symbols" || mode === "themes" || mode === "wallpapers"
				const filmstripMode = mode === "themes" || mode === "wallpapers"
				const gridStep = mode === "symbols" ? 4 : (filmstripMode ? 3 : 1)
				const pageStep = filmstripMode ? 4 : 6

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
}
