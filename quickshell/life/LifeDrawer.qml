import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Slide-down Life drawer. It hangs from the bottom edge of the 28px bar as a
// centered sheet and slides out from behind the bar edge. A full-screen
// transparent backdrop handles click-outside; the sheet itself is blurred by
// the Hyprland layer rule for "quickshell-life-drawer".
Scope {
	id: root

	readonly property int barHeight: 28
	property real reveal: LifeHub.drawerOpen ? 1 : 0
	readonly property int panelHeight: content.implicitHeight + 32

	Behavior on reveal {
		NumberAnimation {
			duration: 220
			easing.type: Easing.OutCubic
		}
	}

	// Click anywhere outside the sheet to retract.
	PanelWindow {
		id: backdrop

		visible: LifeHub.drawerOpen
		anchors {
			top: true
			bottom: true
			left: true
			right: true
		}
		exclusiveZone: 0
		focusable: false
		color: "transparent"
		WlrLayershell.namespace: "quickshell-life-drawer-backdrop"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

		MouseArea {
			anchors.fill: parent
			onClicked: LifeHub.closeDrawer()
		}
	}

	PanelWindow {
		id: panelWindow

		visible: LifeHub.drawerOpen || root.reveal > 0
		anchors {
			top: true
			left: true
			right: true
		}
		implicitHeight: root.barHeight + root.panelHeight
		exclusiveZone: 0
		focusable: true
		aboveWindows: true
		color: "transparent"
		WlrLayershell.namespace: "quickshell-life-drawer"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: LifeHub.drawerOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

		Shortcut {
			sequence: "Escape"
			context: Qt.WindowShortcut
			onActivated: LifeHub.closeDrawer()
		}

		Shortcut {
			sequence: "Return"
			context: Qt.WindowShortcut
			onActivated: {
				if (LifeHub.drawerOpen)
					LifeHub.launchTui()
			}
		}

		Shortcut {
			sequence: "Enter"
			context: Qt.WindowShortcut
			onActivated: {
				if (LifeHub.drawerOpen)
					LifeHub.launchTui()
			}
		}

		// Clicking the bar while the drawer covers it retracts the drawer.
		MouseArea {
			anchors {
				top: parent.top
				left: parent.left
				right: parent.right
			}
			height: root.barHeight
			onClicked: LifeHub.closeDrawer()
		}

		// The sheet is clipped below the bar edge so it appears to slide out
		// from underneath the bar.
		Item {
			id: clipArea

			anchors {
				top: parent.top
				topMargin: root.barHeight
				left: parent.left
				right: parent.right
				bottom: parent.bottom
			}
			clip: true

			Rectangle {
				id: panel

				anchors.horizontalCenter: parent.horizontalCenter
				width: Math.min(parent.width - 48, 760)
				height: root.panelHeight
				y: -(root.panelHeight + 4) * (1 - root.reveal)
				radius: 14
				topLeftRadius: 0
				topRightRadius: 0
				color: Qt.alpha(Colors.color0, 0.95)

				MouseArea {
					anchors.fill: parent
					onClicked: (mouse) => mouse.accepted = true
				}

				Column {
					id: content

					anchors {
						top: parent.top
						left: parent.left
						right: parent.right
						margins: 18
					}
					spacing: 12
					opacity: root.reveal

					Item {
						width: parent.width
						height: 20

						Row {
							anchors {
								left: parent.left
								verticalCenter: parent.verticalCenter
							}
							spacing: 10

							Text {
								text: "life"
								color: Colors.accent
								font.family: "CaskaydiaCove Nerd Font Propo"
								font.pixelSize: 14
								font.weight: Font.DemiBold
								font.letterSpacing: 0.4
							}

							Text {
								text: Qt.formatDate(new Date(), "ddd dd MMM yyyy")
								color: Colors.muted
								font.family: "CaskaydiaCove Nerd Font Propo"
								font.pixelSize: 11
								font.weight: Font.Medium
							}
						}

						Text {
							anchors {
								right: parent.right
								verticalCenter: parent.verticalCenter
							}
							text: "⏎ open tui   esc close"
							color: Qt.alpha(Colors.foreground, 0.45)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 10
							font.weight: Font.Medium
						}
					}

					Row {
						spacing: 8

						LifeBadge {
							label: "morning"
							value: LifeHub.morningDone ? "✓ done" : "pending"
							done: LifeHub.morningDone
						}

						LifeBadge {
							label: "evening"
							value: LifeHub.eveningDone ? "✓ done" : "pending"
							done: LifeHub.eveningDone
						}

						LifeBadge {
							label: "inbox"
							value: LifeHub.inboxCount + (LifeHub.inboxCount === 1 ? " item" : " items")
							highlight: LifeHub.inboxCount > 0
						}
					}

					Column {
						width: parent.width
						spacing: 6

						Text {
							text: "today's top 3"
							color: Colors.muted
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 10
							font.weight: Font.DemiBold
							font.letterSpacing: 0.5
						}

						Column {
							width: parent.width
							spacing: 4
							visible: LifeHub.top3.length > 0

							Repeater {
								model: LifeHub.top3

								delegate: Row {
									required property var modelData

									width: parent.width
									height: 18
									spacing: 8

									Item {
										width: 14
										height: 18

										Text {
											anchors.centerIn: parent
											text: "○"
											color: Colors.accent
											font.family: "CaskaydiaCove Nerd Font Propo"
											font.pixelSize: 11
											font.weight: Font.DemiBold
										}
									}

									Text {
										width: parent.width - 22
										height: 18
										text: modelData
										elide: Text.ElideRight
										verticalAlignment: Text.AlignVCenter
										color: Colors.foreground
										font.family: "CaskaydiaCove Nerd Font Propo"
										font.pixelSize: 13
										font.weight: Font.Medium
									}
								}
							}
						}

						Text {
							visible: LifeHub.top3.length === 0
							text: "no unchecked tasks in now.md"
							color: Qt.alpha(Colors.foreground, 0.5)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 12
							font.weight: Font.Medium
						}
					}

					Rectangle {
						id: openButton

						width: parent.width
						height: 36
						radius: 8
						color: openMouse.containsMouse
							? Qt.alpha(Colors.accent, 0.28)
							: Qt.alpha(Colors.accent, 0.16)

						Behavior on color {
							ColorAnimation {
								duration: 140
								easing.type: Easing.OutCubic
							}
						}

						Text {
							anchors {
								left: parent.left
								leftMargin: 14
								verticalCenter: parent.verticalCenter
							}
							text: "open life tui"
							color: Colors.foreground
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 13
							font.weight: Font.DemiBold
						}

						Text {
							anchors {
								right: parent.right
								rightMargin: 14
								verticalCenter: parent.verticalCenter
							}
							text: "enter ⏎"
							color: Qt.alpha(Colors.accent, 0.9)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 11
							font.weight: Font.DemiBold
						}

						MouseArea {
							id: openMouse

							anchors.fill: parent
							cursorShape: Qt.PointingHandCursor
							hoverEnabled: true
							onClicked: LifeHub.launchTui()
						}
					}
				}
			}
		}
	}
}
