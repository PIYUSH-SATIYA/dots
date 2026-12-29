import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Architectural workspace blueprint: flat frosted viewport with a crisp 5x2
// hairline grid and editorial micro-header matching the Life shelf language.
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
		color: Qt.alpha(Colors.background, 0.64)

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
			topMargin: 64
			bottomMargin: 52
		}
		opacity: OverviewHub.open ? 1 : 0
		scale: OverviewHub.open ? 1 : 0.99

		Behavior on opacity {
			NumberAnimation {
				duration: 140
				easing.type: Easing.OutCubic
			}
		}

		Behavior on scale {
			NumberAnimation {
				duration: 180
				easing.type: Easing.OutCubic
			}
		}

		// Micro-header bar.
		Item {
			id: header

			anchors {
				left: parent.left
				right: parent.right
				top: parent.top
			}
			height: 36

			Rectangle {
				id: brandMark

				anchors.left: parent.left
				anchors.verticalCenter: parent.verticalCenter
				width: 6
				height: 6
				color: Colors.accent
			}

			Text {
				id: titleText

				anchors {
					left: brandMark.right
					leftMargin: 8
					verticalCenter: brandMark.verticalCenter
				}
				text: "WORKSPACES"
				color: Colors.accent
				font.family: "CaskaydiaCove Nerd Font Mono"
				font.pixelSize: 11
				font.weight: Font.DemiBold
				font.letterSpacing: 2.2
			}

			Text {
				anchors {
					left: titleText.right
					leftMargin: 18
					verticalCenter: brandMark.verticalCenter
				}
				text: "ACTIVE " + String(OverviewHub.currentWorkspace).padStart(2, "0")
				color: Qt.alpha(Colors.foreground, 0.48)
				font.family: "CaskaydiaCove Nerd Font Mono"
				font.pixelSize: 10
				font.weight: Font.DemiBold
				font.letterSpacing: 1.0
			}

			Text {
				anchors {
					right: parent.right
					verticalCenter: brandMark.verticalCenter
				}
				text: "←→↑↓ / hjkl move   1–0 jump   ⏎ switch   esc close"
				color: Qt.alpha(Colors.foreground, 0.40)
				font.family: "CaskaydiaCove Nerd Font Mono"
				font.pixelSize: 10
				font.letterSpacing: 0.4
			}
		}

		// Outer hairline blueprint frame containing the 5x2 grid.
		Rectangle {
			id: frame

			anchors {
				left: parent.left
				right: parent.right
				top: header.bottom
				bottom: parent.bottom
				topMargin: 12
			}
			color: Qt.alpha(Colors.color0, 0.42)
			border.width: 1
			border.color: Qt.alpha(Colors.foreground, 0.14)

			Grid {
				id: grid

				anchors.fill: parent
				columns: OverviewHub.columns
				rows: OverviewHub.rows
				spacing: 0

				readonly property real cellWidth: width / Math.max(1, columns)
				readonly property real cellHeight: height / Math.max(1, rows)

				Repeater {
					model: OverviewHub.columns * OverviewHub.rows

					delegate: OverviewCell {
						required property int index

						readonly property var cell: window.cellAt(index)

						width: grid.cellWidth
						height: grid.cellHeight
						colIndex: index % OverviewHub.columns
						rowIndex: Math.floor(index / OverviewHub.columns)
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
}
