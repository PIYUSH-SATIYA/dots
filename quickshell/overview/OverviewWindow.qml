import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Spatial Workspace Stage: replaces the repetitive 5x2 grid of mostly-empty
// boxes with a large live focus stage for the selected workspace above a sleek
// 10-slot horizontal workspace dock with miniature layout previews.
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
		return { id: index + 1, total: 0, windows: [], cards: [] }
	}

	readonly property var focusedCell: window.cellAt(OverviewHub.selected)

	Shortcut { sequence: "Escape"; onActivated: OverviewHub.close() }
	Shortcut { sequence: "Left"; onActivated: OverviewHub.move(-1, 0) }
	Shortcut { sequence: "Right"; onActivated: OverviewHub.move(1, 0) }
	Shortcut { sequence: "h"; onActivated: OverviewHub.move(-1, 0) }
	Shortcut { sequence: "l"; onActivated: OverviewHub.move(1, 0) }
	Shortcut { sequence: "Up"; onActivated: OverviewHub.move(-1, 0) }
	Shortcut { sequence: "Down"; onActivated: OverviewHub.move(1, 0) }
	Shortcut { sequence: "k"; onActivated: OverviewHub.move(-1, 0) }
	Shortcut { sequence: "j"; onActivated: OverviewHub.move(1, 0) }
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

	// Solid calm backdrop.
	Rectangle {
		anchors.fill: parent
		color: Qt.alpha(Colors.background, 0.96)

		MouseArea {
			anchors.fill: parent
			onClicked: OverviewHub.close()
		}
	}

	Item {
		id: content

		anchors {
			fill: parent
			leftMargin: 64
			rightMargin: 64
			topMargin: 44
			bottomMargin: 44
		}
		opacity: OverviewHub.open ? 1 : 0

		Behavior on opacity {
			NumberAnimation {
				duration: UiPrefs.animDuration(150)
				easing.type: Easing.OutCubic
			}
		}

		// ── Header ──────────────────────────────────────────────────────────
		Item {
			id: header

			anchors {
				left: parent.left
				right: parent.right
				top: parent.top
			}
			height: 44

			Row {
				anchors.left: parent.left
				anchors.verticalCenter: parent.verticalCenter
				spacing: 14

				Text {
					text: "Workspace " + (window.focusedCell.id === 10 ? "0" : window.focusedCell.id)
					color: Colors.foreground
					font.family: UiPrefs.displayFont
					font.pixelSize: 24
					font.weight: Font.Bold
				}

				Rectangle {
					visible: window.focusedCell.id === OverviewHub.currentWorkspace
					anchors.verticalCenter: parent.verticalCenter
					width: curTxt.implicitWidth + 16
					height: 22
					radius: 6
					color: UiPrefs.surfaceSelected

					Text {
						id: curTxt

						anchors.centerIn: parent
						text: "Current"
						color: Colors.accent
						font.family: UiPrefs.font
						font.pixelSize: 11
						font.weight: Font.DemiBold
					}
				}

				Text {
					anchors.verticalCenter: parent.verticalCenter
					text: window.focusedCell.total > 0
						? (window.focusedCell.total + (window.focusedCell.total === 1 ? " window" : " windows"))
						: "Empty"
					color: Qt.alpha(Colors.foreground, 0.44)
					font.family: UiPrefs.font
					font.pixelSize: 13
				}
			}

			Text {
				anchors {
					right: parent.right
					verticalCenter: parent.verticalCenter
				}
				text: "Arrows / hjkl  ·  1–0  ·  Enter  ·  Esc"
				color: Qt.alpha(Colors.foreground, 0.40)
				font.family: UiPrefs.font
				font.pixelSize: 11
			}
		}

		// ── Hero focus stage for selected workspace ─────────────────────────
		Rectangle {
			id: stage

			anchors {
				left: parent.left
				right: parent.right
				top: header.bottom
				bottom: dock.top
				topMargin: 16
				bottomMargin: 22
			}
			radius: 16
			color: Colors.color0

			MouseArea {
				anchors.fill: parent
				cursorShape: Qt.PointingHandCursor
				onClicked: OverviewHub.activateSelected()
			}

			// Scaled live monitor canvas centered inside the stage.
			Item {
				id: monitorCanvas

				readonly property real aspect: OverviewHub.monitorWidth / Math.max(1, OverviewHub.monitorHeight)
				readonly property real maxW: stage.width - 56
				readonly property real maxH: stage.height - 56

				width: Math.min(maxW, maxH * aspect)
				height: width / aspect
				anchors.centerIn: parent

				Rectangle {
					anchors.fill: parent
					radius: 10
					color: Qt.alpha(Colors.background, 0.50)
				}

				Repeater {
					model: window.focusedCell.windows

					delegate: Rectangle {
						id: winRect

						required property var modelData

						x: modelData.x / OverviewHub.monitorWidth * monitorCanvas.width + 4
						y: modelData.y / OverviewHub.monitorHeight * monitorCanvas.height + 4
						width: Math.max(24, modelData.width / OverviewHub.monitorWidth * monitorCanvas.width - 8)
						height: Math.max(24, modelData.height / OverviewHub.monitorHeight * monitorCanvas.height - 8)
						radius: 10
						color: winMouse.containsMouse
							? UiPrefs.surfaceSelected
							: Qt.alpha(Colors.foreground, 0.08)

						Column {
							anchors {
								left: parent.left
								right: parent.right
								top: parent.top
								margins: 18
							}
							spacing: 4
							visible: winRect.width > 90 && winRect.height > 54

							Text {
								width: parent.width
								text: String(winRect.modelData.appClass || "window")
								elide: Text.ElideRight
								color: Colors.accent
								font.family: UiPrefs.displayFont
								font.pixelSize: 13
								font.weight: Font.Bold
							}

							Text {
								width: parent.width
								text: winRect.modelData.title || ""
								elide: Text.ElideRight
								wrapMode: Text.Wrap
								maximumLineCount: 2
								color: Qt.alpha(Colors.foreground, 0.84)
								font.family: UiPrefs.font
								font.pixelSize: 14
								font.weight: Font.Medium
							}
						}

						MouseArea {
							id: winMouse

							anchors.fill: parent
							hoverEnabled: true
							cursorShape: Qt.PointingHandCursor
							onClicked: OverviewHub.focusWindow(winRect.modelData.address)
						}
					}
				}

				// Calm empty-workspace centerpiece.
				Column {
					anchors.centerIn: parent
					visible: window.focusedCell.total === 0
					spacing: 6

					Text {
						anchors.horizontalCenter: parent.horizontalCenter
						text: "Empty workspace"
						color: Qt.alpha(Colors.foreground, 0.56)
						font.family: UiPrefs.displayFont
						font.pixelSize: 18
						font.weight: Font.DemiBold
					}

					Text {
						anchors.horizontalCenter: parent.horizontalCenter
						text: "Press Enter or click to switch here"
						color: Qt.alpha(Colors.foreground, 0.34)
						font.family: UiPrefs.font
						font.pixelSize: 12
					}
				}
			}
		}

		// ── Bottom 10-slot workspace dock ───────────────────────────────────
		Row {
			id: dock

			anchors {
				left: parent.left
				right: parent.right
				bottom: parent.bottom
			}
			height: 112
			spacing: 10

			readonly property real slotWidth: (width - spacing * 9) / 10

			Repeater {
				model: 10

				delegate: OverviewCell {
					required property int index

					readonly property var cell: window.cellAt(index)

					width: dock.slotWidth
					height: dock.height
					workspaceId: cell.id
					total: cell.total
					windows: cell.windows
					monitorWidth: OverviewHub.monitorWidth
					monitorHeight: OverviewHub.monitorHeight
					current: cell.id === OverviewHub.currentWorkspace
					selected: index === OverviewHub.selected
					onActivated: OverviewHub.switchTo(index)
				}
			}
		}
	}
}
