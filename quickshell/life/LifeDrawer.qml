import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Slide-down Life drawer. The card grows out of the clock's bottom underline:
// the 22x2 accent line stretches along the bar edge, then blooms downward into
// a frosted card that shares the bar's tint and blur so it reads as the bar
// itself extending. A full-screen transparent backdrop handles click-outside;
// the card is blurred by the Hyprland layer rule for "quickshell-life-drawer".
Scope {
	id: root

	readonly property int barHeight: 28
	readonly property real lineWidth: 22
	readonly property real lineHeight: 2
	readonly property real lineY: root.barHeight - root.lineHeight
	property real reveal: LifeHub.drawerOpen ? 1 : 0

	// Width follows the actual content (capped so long tasks elide).
	readonly property real headerWidth: headerLeft.implicitWidth + 28 + headerHint.implicitWidth
	readonly property real badgesWidth: badgesRow.implicitWidth
	readonly property string widestTask: {
		let widest = ""
		for (const task of LifeHub.top3) {
			const text = String(task)
			if (text.length > widest.length)
				widest = text
		}
		return widest
	}
	readonly property real taskTextWidth: widestTask.length > 0 ? taskMetrics.advanceWidth + 26 : 0
	readonly property real contentWidth: Math.min(Math.max(340, headerWidth, badgesWidth, taskTextWidth), 620)
	readonly property int panelHeight: Math.round(content.implicitHeight + 50)
	readonly property real panelWidth: root.contentWidth + 56
	readonly property real widthProgress: Math.min(1, root.reveal / 0.52)
	readonly property real dropProgress: Math.min(1, root.reveal / 0.16)
	readonly property real heightProgress: Math.max(0, Math.min(1, (root.reveal - 0.14) / 0.86))
	readonly property real colorProgress: Math.max(0, Math.min(1, (root.reveal - 0.10) / 0.45))
	readonly property real contentReveal: Math.max(0, Math.min(1, (root.reveal - 0.56) / 0.44))
	readonly property color glassColor: Qt.alpha(Colors.color0, 0.56)

	TextMetrics {
		id: taskMetrics

		text: root.widestTask
		font.family: "CaskaydiaCove Nerd Font Propo"
		font.pixelSize: 16
		font.weight: Font.Medium
	}

	Behavior on reveal {
		NumberAnimation {
			duration: 280
			easing.type: Easing.OutCubic
		}
	}

	// Click anywhere outside the card to retract.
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
		// Pull the overlay layer up over the bar so the underline seed and the
		// card can animate in the same coordinate space as the bar itself.
		margins {
			top: -root.barHeight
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

		// Clicking the bar while the drawer is open retracts it.
		MouseArea {
			anchors {
				top: parent.top
				left: parent.left
				right: parent.right
			}
			height: root.barHeight
			enabled: LifeHub.drawerOpen
			onClicked: LifeHub.closeDrawer()
		}

		Rectangle {
			id: morph

			anchors.horizontalCenter: parent.horizontalCenter
			width: root.lineWidth + (root.panelWidth - root.lineWidth) * root.widthProgress
			height: root.lineHeight + (root.panelHeight - root.lineHeight) * root.heightProgress
			y: root.lineY + (root.barHeight - root.lineY) * root.dropProgress
			topLeftRadius: 1 - root.heightProgress
			topRightRadius: 1 - root.heightProgress
			bottomLeftRadius: Math.min(14, height / 2, 1 + 13 * root.heightProgress)
			bottomRightRadius: Math.min(14, height / 2, 1 + 13 * root.heightProgress)
			color: Qt.alpha(Colors.color0, 0.56)
			clip: true

			// The underline's accent color fades away as the card blooms into
			// the same frosted glass as the bar.
			Rectangle {
				anchors.fill: parent
				topLeftRadius: parent.topLeftRadius
				topRightRadius: parent.topRightRadius
				bottomLeftRadius: parent.bottomLeftRadius
				bottomRightRadius: parent.bottomRightRadius
				color: Colors.accent
				opacity: 1 - root.colorProgress
			}

			Item {
				id: contentLayer

				anchors.fill: parent
				opacity: root.contentReveal

				MouseArea {
					anchors.fill: parent
					onClicked: (mouse) => mouse.accepted = true
				}

				// Soft bottom edge and drawer grabber, inset to stay inside
				// the rounded bottom corners.
				Rectangle {
					anchors {
						left: parent.left
						right: parent.right
						bottom: parent.bottom
						leftMargin: 16
						rightMargin: 16
					}
					height: 1
					color: Qt.alpha(Colors.foreground, 0.14)
				}

				Rectangle {
					anchors {
						horizontalCenter: parent.horizontalCenter
						bottom: parent.bottom
						bottomMargin: 9
					}
					width: 40
					height: 4
					radius: 2
					color: Qt.alpha(Colors.foreground, 0.18)
				}

				Column {
					id: content

					anchors {
						top: parent.top
						topMargin: 18
						horizontalCenter: parent.horizontalCenter
					}
					width: root.contentWidth
					spacing: 14

					Item {
						id: headerRow

						width: parent.width
						height: 26

						Row {
							id: headerLeft

							anchors {
								left: parent.left
								verticalCenter: parent.verticalCenter
							}
							spacing: 12

							Text {
								text: "life"
								color: Colors.accent
								font.family: "CaskaydiaCove Nerd Font Propo"
								font.pixelSize: 20
								font.weight: Font.DemiBold
								font.letterSpacing: 0.6
							}

							Rectangle {
								width: 1
								height: 16
								anchors.verticalCenter: parent.verticalCenter
								color: Qt.alpha(Colors.foreground, 0.18)
							}

							Text {
								text: Qt.formatDate(new Date(), "ddd dd MMM yyyy")
								color: Colors.muted
								font.family: "CaskaydiaCove Nerd Font Propo"
								font.pixelSize: 14
								font.weight: Font.Medium
							}
						}

						Text {
							id: headerHint

							anchors {
								right: parent.right
								verticalCenter: parent.verticalCenter
							}
							text: "⏎ open tui   esc close"
							color: Qt.alpha(Colors.foreground, 0.55)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 12
							font.weight: Font.Medium
						}
					}

					Row {
						id: badgesRow

						spacing: 10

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
						id: tasksColumn

						width: parent.width
						spacing: 10

						Text {
							text: "TODAY'S TOP 3"
							color: Colors.muted
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 12
							font.weight: Font.DemiBold
							font.letterSpacing: 1.0
						}

						Column {
							width: parent.width
							spacing: 6
							visible: LifeHub.top3.length > 0

							Repeater {
								model: LifeHub.top3

								delegate: Row {
									required property var modelData

									width: parent.width
									height: 28
									spacing: 10

									Item {
										width: 16
										height: 28

										Text {
											anchors.centerIn: parent
											text: "○"
											color: Colors.accent
											font.family: "CaskaydiaCove Nerd Font Propo"
											font.pixelSize: 14
											font.weight: Font.DemiBold
										}
									}

									Text {
										width: parent.width - 26
										height: 28
										text: modelData
										elide: Text.ElideRight
										verticalAlignment: Text.AlignVCenter
										color: Colors.foreground
										font.family: "CaskaydiaCove Nerd Font Propo"
										font.pixelSize: 16
										font.weight: Font.Medium
									}
								}
							}
						}

						Text {
							visible: LifeHub.top3.length === 0
							text: "No unchecked tasks in now.md"
							color: Qt.alpha(Colors.foreground, 0.55)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 14
							font.weight: Font.Medium
						}
					}

					Rectangle {
						id: openButton

						width: parent.width
						height: 46
						radius: 10
						color: openMouse.containsMouse
							? Qt.alpha(Colors.accent, 0.30)
							: Qt.alpha(Colors.accent, 0.16)
						border.width: 1
						border.color: openMouse.containsMouse
							? Qt.alpha(Colors.accent, 0.55)
							: Qt.alpha(Colors.accent, 0.25)

						Behavior on color {
							ColorAnimation {
								duration: 140
								easing.type: Easing.OutCubic
							}
						}

						Text {
							anchors {
								left: parent.left
								leftMargin: 18
								verticalCenter: parent.verticalCenter
							}
							text: "open life tui"
							color: Colors.foreground
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 15
							font.weight: Font.DemiBold
						}

						Text {
							anchors {
								right: parent.right
								rightMargin: 18
								verticalCenter: parent.verticalCenter
							}
							text: "enter ⏎"
							color: Qt.alpha(Colors.accent, 0.95)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 13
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
