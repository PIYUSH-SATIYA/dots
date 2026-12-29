import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Frosted workspace overview — all workspaces visible at once with clean
// tonal tiles, Inter typography, zero outer frames or grid border lines.
PanelWindow {
	id: window

	visible: OverviewHub.open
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
	WlrLayershell.namespace: "quickshell-overview"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.keyboardFocus: OverviewHub.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

	function cellAt(index) {
		const cells = OverviewHub.workspaces
		if (cells && cells[index])
			return cells[index]
		return {
			id: index + 1,
			total: 0,
			windows: [],
			cards: [],
		}
	}

	Shortcut { sequence: "Escape"; onActivated: OverviewHub.close() }
	Shortcut { sequence: "Left"; onActivated: OverviewHub.move(-1, 0) }
	Shortcut { sequence: "Right"; onActivated: OverviewHub.move(1, 0) }
	Shortcut { sequence: "Up"; onActivated: OverviewHub.move(0, -1) }
	Shortcut { sequence: "Down"; onActivated: OverviewHub.move(0, 1) }
	Shortcut { sequence: "h"; onActivated: OverviewHub.move(-1, 0) }
	Shortcut { sequence: "l"; onActivated: OverviewHub.move(1, 0) }
	Shortcut { sequence: "k"; onActivated: OverviewHub.move(0, -1) }
	Shortcut { sequence: "j"; onActivated: OverviewHub.move(0, 1) }
	Shortcut { sequence: "Return"; onActivated: OverviewHub.activateSelected() }
	Shortcut { sequence: "Enter"; onActivated: OverviewHub.activateSelected() }
	Shortcut { sequence: "1"; onActivated: OverviewHub.select(1) }
	Shortcut { sequence: "2"; onActivated: OverviewHub.select(2) }
	Shortcut { sequence: "3"; onActivated: OverviewHub.select(3) }
	Shortcut { sequence: "4"; onActivated: OverviewHub.select(4) }
	Shortcut { sequence: "5"; onActivated: OverviewHub.select(5) }
	Shortcut { sequence: "6"; onActivated: OverviewHub.select(6) }
	Shortcut { sequence: "7"; onActivated: OverviewHub.select(7) }
	Shortcut { sequence: "8"; onActivated: OverviewHub.select(8) }
	Shortcut { sequence: "9"; onActivated: OverviewHub.select(9) }
	Shortcut { sequence: "0"; onActivated: OverviewHub.select(10) }

	Rectangle {
		anchors.fill: parent
		color: Qt.alpha(Colors.background, 0.26)

		MouseArea {
			anchors.fill: parent
			onClicked: OverviewHub.close()
		}
	}

	Item {
		id: content

		anchors {
			fill: parent
			leftMargin: 72
			rightMargin: 72
			topMargin: 56
			bottomMargin: 52
		}
		opacity: OverviewHub.open ? 1 : 0

		Behavior on opacity {
			NumberAnimation {
				duration: UiPrefs.animDuration(150)
				easing.type: Easing.OutCubic
			}
		}

		Item {
			id: header

			anchors {
				left: parent.left
				right: parent.right
				top: parent.top
			}
			height: 32

			Text {
				id: titleText

				anchors {
					left: parent.left
					verticalCenter: parent.verticalCenter
				}
				text: "Workspaces"
				color: Colors.foreground
				font.family: UiPrefs.displayFont
				font.pixelSize: 16
				font.weight: Font.DemiBold
			}

			Text {
				anchors {
					left: titleText.right
					leftMargin: 14
					verticalCenter: parent.verticalCenter
				}
				text: "Active " + OverviewHub.currentWorkspace
				color: Colors.accent
				font.family: UiPrefs.font
				font.pixelSize: 12
				font.weight: Font.Medium
			}

			Text {
				anchors {
					right: parent.right
					verticalCenter: parent.verticalCenter
				}
				text: "Arrows / hjkl  ·  1–0  ·  Enter  ·  Esc"
				color: Qt.alpha(Colors.foreground, 0.42)
				font.family: UiPrefs.font
				font.pixelSize: 11
			}
		}

		Grid {
			id: grid

			anchors {
				left: parent.left
				right: parent.right
				top: header.bottom
				bottom: parent.bottom
				topMargin: 18
			}
			columns: OverviewHub.columns
			rows: OverviewHub.rows
			spacing: 14

			readonly property real cellWidth: (width - (columns - 1) * spacing) / Math.max(1, columns)
			readonly property real cellHeight: (height - (rows - 1) * spacing) / Math.max(1, rows)

			Repeater {
				model: OverviewHub.columns * OverviewHub.rows

				delegate: OverviewCell {
					required property int index

					readonly property var cell: window.cellAt(index)

					width: grid.cellWidth
					height: grid.cellHeight
					workspaceId: cell.id
					total: cell.total
					windows: cell.windows
					cards: cell.cards
					monitorWidth: OverviewHub.monitorWidth
					monitorHeight: OverviewHub.monitorHeight
					current: cell.id === OverviewHub.currentWorkspace
					selected: index === OverviewHub.selected
					onActivated: OverviewHub.switchTo(index)
					onWindowActivated: OverviewHub.focusWindow(address)
				}
			}
		}
	}
}
