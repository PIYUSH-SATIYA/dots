import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Full-screen workspace overview. The desktop is dimmed and blurred behind a
// 5x2 grid of workspaces; each cell lists the windows living there. It is a
// spatial alternative to the launcher's text window search, not a replacement.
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

	Shortcut {
		sequence: "Escape"
		onActivated: OverviewHub.close()
	}

	Shortcut {
		sequence: "Left"
		onActivated: OverviewHub.move(-1, 0)
	}

	Shortcut {
		sequence: "Right"
		onActivated: OverviewHub.move(1, 0)
	}

	Shortcut {
		sequence: "Up"
		onActivated: OverviewHub.move(0, -1)
	}

	Shortcut {
		sequence: "Down"
		onActivated: OverviewHub.move(0, 1)
	}

	Shortcut {
		sequence: "Return"
		onActivated: OverviewHub.activateSelected()
	}

	Shortcut {
		sequence: "Enter"
		onActivated: OverviewHub.activateSelected()
	}

	Shortcut {
		sequence: "1"
		onActivated: OverviewHub.select(1)
	}

	Shortcut {
		sequence: "2"
		onActivated: OverviewHub.select(2)
	}

	Shortcut {
		sequence: "3"
		onActivated: OverviewHub.select(3)
	}

	Shortcut {
		sequence: "4"
		onActivated: OverviewHub.select(4)
	}

	Shortcut {
		sequence: "5"
		onActivated: OverviewHub.select(5)
	}

	Shortcut {
		sequence: "6"
		onActivated: OverviewHub.select(6)
	}

	Shortcut {
		sequence: "7"
		onActivated: OverviewHub.select(7)
	}

	Shortcut {
		sequence: "8"
		onActivated: OverviewHub.select(8)
	}

	Shortcut {
		sequence: "9"
		onActivated: OverviewHub.select(9)
	}

	Shortcut {
		sequence: "0"
		onActivated: OverviewHub.select(10)
	}

	Rectangle {
		anchors.fill: parent
		color: Qt.alpha(Colors.background, 0.55)

		MouseArea {
			anchors.fill: parent
			onClicked: OverviewHub.close()
		}
	}

	Item {
		id: content

		anchors {
			fill: parent
			leftMargin: 88
			rightMargin: 88
			topMargin: 84
			bottomMargin: 56
		}
		opacity: OverviewHub.open ? 1 : 0
		scale: OverviewHub.open ? 1 : 0.985

		Behavior on opacity {
			NumberAnimation {
				duration: 110
			}
		}

		Behavior on scale {
			NumberAnimation {
				duration: 140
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
			height: 24

			Text {
				anchors {
					left: parent.left
					verticalCenter: parent.verticalCenter
				}
				text: "workspaces"
				color: Colors.foreground
				font.family: "CaskaydiaCove Nerd Font Propo"
				font.pixelSize: 13
				font.weight: Font.DemiBold
				font.letterSpacing: 0.3
			}

			Text {
				anchors {
					left: parent.left
					leftMargin: 96
					verticalCenter: parent.verticalCenter
				}
				text: "on " + OverviewHub.currentWorkspace
				color: Qt.alpha(Colors.accent, 0.8)
				font.family: "CaskaydiaCove Nerd Font Propo"
				font.pixelSize: 11
				font.weight: Font.Medium
			}

			Text {
				anchors {
					right: parent.right
					verticalCenter: parent.verticalCenter
				}
				text: "←→↑↓ move   ⏎ switch   esc close"
				color: Qt.alpha(Colors.foreground, 0.4)
				font.family: "CaskaydiaCove Nerd Font Propo"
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
				topMargin: 20
			}
			columns: OverviewHub.columns
			rows: OverviewHub.rows
			spacing: 14

			readonly property real cellWidth: (width - (columns - 1) * spacing) / columns
			readonly property real cellHeight: (height - (rows - 1) * spacing) / rows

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
