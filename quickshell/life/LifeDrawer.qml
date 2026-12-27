import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Life drawer: the clock's attention underline stretches into a full-width
// accent seam, then a frosted sheet pours down from it and melts into the
// bar's glass tint. Content arrives in a short upward cascade.
Scope {
	id: root

	readonly property int barHeight: 28
	readonly property real lineWidth: 22
	readonly property real lineHeight: 2
	readonly property real lineY: root.barHeight - root.lineHeight
	property real reveal: 0

	// Width follows the content, with a slightly roomier minimum and padding.
	readonly property real headerWidth: headerLeft.implicitWidth + 28 + headerHint.implicitWidth
	readonly property string widestTask: {
		let widest = ""
		for (const task of LifeHub.top3) {
			const text = String(task)
			if (text.length > widest.length)
				widest = text
		}
		return widest
	}
	readonly property real taskTextWidth: widestTask.length > 0 ? taskMetrics.advanceWidth + 48 : 0
	readonly property real contentWidth: Math.min(Math.max(500, headerWidth, taskTextWidth), 700)
	readonly property int panelHeight: Math.round(content.implicitHeight + 46)
	readonly property real panelWidth: root.contentWidth + 72

	// Choreography: line stretches first, glass pours down, seam melts away,
	// then content cascades in from top to bottom. The reveal itself eases out
	// in both directions, so opening dashes in and closing snaps shut cleanly.
	readonly property real lineProgress: root.smoothstep(root.clamp01(root.reveal / 0.55))
	readonly property real lineFade: root.smoothstep(root.clamp01((root.reveal - 0.35) / 0.45))
	readonly property real heightProgress: root.smoothstep(root.clamp01((root.reveal - 0.16) / 0.77))
	readonly property real colorProgress: root.smoothstep(root.clamp01((root.reveal - 0.16) / 0.38))
	readonly property real headerReveal: root.smoothstep(root.clamp01((root.reveal - 0.45) / 0.23))
	readonly property real badgesReveal: root.smoothstep(root.clamp01((root.reveal - 0.52) / 0.23))
	readonly property real tasksReveal: root.smoothstep(root.clamp01((root.reveal - 0.58) / 0.26))
	readonly property real buttonReveal: root.smoothstep(root.clamp01((root.reveal - 0.66) / 0.27))
	readonly property real cardRadius: Math.min(18, card.height / 2, 18 * root.heightProgress)

	function clamp01(value) {
		return Math.max(0, Math.min(1, value))
	}

	function easeOutCubic(value) {
		const t = root.clamp01(value)
		return 1 - Math.pow(1 - t, 3)
	}

	function smoothstep(value) {
		const t = root.clamp01(value)
		return t * t * (3 - 2 * t)
	}

	TextMetrics {
		id: taskMetrics

		text: root.widestTask
		font.family: "CaskaydiaCove Nerd Font Propo"
		font.pixelSize: 15
		font.weight: Font.Medium
	}

	NumberAnimation {
		id: revealAnimation

		target: root
		property: "reveal"
		duration: 420
		easing.type: Easing.OutCubic
	}

	Connections {
		target: LifeHub

		function onDrawerOpenChanged() {
			revealAnimation.stop()
			revealAnimation.from = root.reveal
			revealAnimation.to = LifeHub.drawerOpen ? 1 : 0
			revealAnimation.duration = LifeHub.drawerOpen ? 420 : 300
			revealAnimation.easing.type = Easing.OutCubic
			revealAnimation.start()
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
		// card animate in the same coordinate space as the bar itself.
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

		// The clock underline grows along the bar edge before melting away.
		Rectangle {
			id: accentLine

			anchors.horizontalCenter: parent.horizontalCenter
			y: root.lineY
			width: root.lineWidth + (root.panelWidth - root.lineWidth) * root.lineProgress
			height: root.lineHeight
			radius: root.lineHeight / 2
			color: Colors.accent
			opacity: root.reveal <= 0
				? 0
				: (LifeHub.needsAttention ? 0.9 : 0.65) * (1 - root.lineFade)
			visible: opacity > 0
		}

		Rectangle {
			id: card

			anchors.horizontalCenter: parent.horizontalCenter
			y: root.barHeight
			width: root.panelWidth
			height: root.panelHeight * root.heightProgress
			visible: root.reveal > 0
			topLeftRadius: 0
			topRightRadius: 0
			bottomLeftRadius: root.cardRadius
			bottomRightRadius: root.cardRadius
			color: Colors.lifeGlass
			clip: true

			// Seed color melts into the bar's glass tint.
			Rectangle {
				anchors.fill: parent
				topLeftRadius: parent.topLeftRadius
				topRightRadius: parent.topRightRadius
				bottomLeftRadius: parent.bottomLeftRadius
				bottomRightRadius: parent.bottomRightRadius
				color: Colors.accent
				opacity: 1 - root.colorProgress
			}

			// Depth falls off toward the rounded bottom; top stays identical to
			// the bar glass so the seam disappears.
			Rectangle {
				anchors.fill: parent
				topLeftRadius: parent.topLeftRadius
				topRightRadius: parent.topRightRadius
				bottomLeftRadius: parent.bottomLeftRadius
				bottomRightRadius: parent.bottomRightRadius
				gradient: Gradient {
					GradientStop { position: 0.0; color: "transparent" }
					GradientStop { position: 0.48; color: "transparent" }
					GradientStop { position: 1.0; color: Qt.alpha("#000000", 0.14) }
				}
			}

			// Hairline rim, with the top edge masked so it joins the bar.
			Rectangle {
				anchors.fill: parent
				topLeftRadius: parent.topLeftRadius
				topRightRadius: parent.topRightRadius
				bottomLeftRadius: parent.bottomLeftRadius
				bottomRightRadius: parent.bottomRightRadius
				color: "transparent"
				border.width: 1
				border.color: Qt.alpha(Colors.foreground, 0.09)
			}

			Rectangle {
				anchors {
					top: parent.top
					left: parent.left
					right: parent.right
				}
				height: 1
				color: Colors.lifeGlass
			}

			Column {
				id: content

				anchors {
					top: parent.top
					topMargin: 18
					horizontalCenter: parent.horizontalCenter
				}
				width: root.contentWidth
				spacing: 13

				Item {
					id: headerRow

					width: parent.width
					height: 28
					opacity: root.headerReveal
					transform: Translate { y: (1 - root.headerReveal) * 8 }

					Row {
						id: headerLeft

						anchors {
							left: parent.left
							verticalCenter: parent.verticalCenter
						}
						spacing: 10

						Text {
							text: "life"
							color: Colors.accent
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 19
							font.weight: Font.DemiBold
							font.letterSpacing: 0.4
						}

						Rectangle {
							width: 1
							height: 14
							anchors.verticalCenter: parent.verticalCenter
							color: Qt.alpha(Colors.foreground, 0.16)
						}

						Text {
							text: Qt.formatDate(new Date(), "ddd dd MMM yyyy")
							color: Qt.alpha(Colors.foreground, 0.58)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 13
							font.weight: Font.Medium
							font.letterSpacing: 0.2
						}
					}

					Row {
						id: headerHint

						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						spacing: 12

						Row {
							spacing: 5

							Rectangle {
								width: 22
								height: 20
								radius: 5
								color: Qt.alpha(Colors.foreground, 0.05)
								border.width: 1
								border.color: Qt.alpha(Colors.foreground, 0.10)

								Text {
									anchors.centerIn: parent
									text: "⏎"
									color: Colors.accent
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 11
									font.weight: Font.DemiBold
								}
							}

							Text {
								height: 20
								verticalAlignment: Text.AlignVCenter
								text: "open"
								color: Qt.alpha(Colors.foreground, 0.55)
								font.family: "CaskaydiaCove Nerd Font Propo"
								font.pixelSize: 11
								font.weight: Font.Medium
							}
						}

						Row {
							spacing: 5

							Rectangle {
								width: 28
								height: 20
								radius: 5
								color: Qt.alpha(Colors.foreground, 0.05)
								border.width: 1
								border.color: Qt.alpha(Colors.foreground, 0.10)

								Text {
									anchors.centerIn: parent
									text: "esc"
									color: Qt.alpha(Colors.foreground, 0.72)
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 10
									font.weight: Font.DemiBold
								}
							}

							Text {
								height: 20
								verticalAlignment: Text.AlignVCenter
								text: "close"
								color: Qt.alpha(Colors.foreground, 0.55)
								font.family: "CaskaydiaCove Nerd Font Propo"
								font.pixelSize: 11
								font.weight: Font.Medium
							}
						}
					}
				}

				Row {
					id: badgesRow

					width: parent.width
					spacing: 10
					opacity: root.badgesReveal
					transform: Translate { y: (1 - root.badgesReveal) * 8 }

					LifeBadge {
						width: (badgesRow.width - 20) / 3
						label: "morning"
						value: LifeHub.morningDone ? "done" : "pending"
						done: LifeHub.morningDone
					}

					LifeBadge {
						width: (badgesRow.width - 20) / 3
						label: "evening"
						value: LifeHub.eveningDone ? "done" : "pending"
						done: LifeHub.eveningDone
					}

					LifeBadge {
						width: (badgesRow.width - 20) / 3
						label: "inbox"
						value: LifeHub.inboxCount + (LifeHub.inboxCount === 1 ? " item" : " items")
						done: LifeHub.inboxCount === 0
						highlight: LifeHub.inboxCount > 0
						symbol: LifeHub.inboxCount > 0 ? "!" : "✓"
					}
				}

				Column {
					id: tasksColumn

					width: parent.width
					spacing: 10
					opacity: root.tasksReveal
					transform: Translate { y: (1 - root.tasksReveal) * 8 }

					Item {
						width: parent.width
						height: 16

						Text {
							id: taskHeading

							anchors.verticalCenter: parent.verticalCenter
							text: "TODAY'S TOP 3"
							color: Qt.alpha(Colors.foreground, 0.52)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 11
							font.weight: Font.DemiBold
							font.letterSpacing: 1.1
						}

						Rectangle {
							anchors {
								left: taskHeading.right
								leftMargin: 12
								right: parent.right
								verticalCenter: parent.verticalCenter
							}
							height: 1
							color: Qt.alpha(Colors.foreground, 0.09)
						}
					}

					Column {
						id: taskList

						width: parent.width
						spacing: 4
						visible: LifeHub.top3.length > 0

						Repeater {
							model: LifeHub.top3

							delegate: Row {
								required property var modelData
								required property int index

								width: taskList.width
								height: 30
								spacing: 12

								Text {
									width: 22
									height: parent.height
									verticalAlignment: Text.AlignVCenter
									text: String(index + 1).padStart(2, "0")
									color: Qt.alpha(Colors.accent, 0.85)
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 11
									font.weight: Font.DemiBold
									font.letterSpacing: 0.6
								}

								Text {
									width: parent.width - 34
									height: parent.height
									verticalAlignment: Text.AlignVCenter
									text: modelData
									elide: Text.ElideRight
									color: Colors.foreground
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 15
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
					height: 52
					radius: 14
					color: openMouse.containsMouse
						? Qt.alpha(Colors.accent, 0.22)
						: Qt.alpha(Colors.accent, 0.12)
					border.width: 1
					border.color: openMouse.containsMouse
						? Qt.alpha(Colors.accent, 0.48)
						: Qt.alpha(Colors.accent, 0.24)
					opacity: root.buttonReveal
					transform: Translate { y: (1 - root.buttonReveal) * 8 }

					Behavior on color {
						ColorAnimation {
							duration: 140
							easing.type: Easing.OutCubic
						}
					}

					Behavior on border.color {
						ColorAnimation {
							duration: 140
							easing.type: Easing.OutCubic
						}
					}

					Rectangle {
						id: launchIcon

						width: 28
						height: 28
						radius: 9
						anchors {
							left: parent.left
							leftMargin: 14
							verticalCenter: parent.verticalCenter
						}
						color: Qt.alpha(Colors.accent, 0.18)
						border.width: 1
						border.color: Qt.alpha(Colors.accent, 0.30)

						Text {
							anchors.centerIn: parent
							text: "›_"
							color: Colors.accent
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 12
							font.weight: Font.Bold
						}
					}

					Column {
						anchors {
							left: launchIcon.right
							leftMargin: 12
							verticalCenter: parent.verticalCenter
						}
						spacing: 0

						Text {
							text: "Open Life TUI"
							color: Colors.foreground
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 14
							font.weight: Font.DemiBold
						}

						Text {
							text: "capture · plan · review"
							color: Qt.alpha(Colors.foreground, 0.48)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 11
							font.weight: Font.Medium
							font.letterSpacing: 0.2
						}
					}

					Row {
						anchors {
							right: parent.right
							rightMargin: 14
							verticalCenter: parent.verticalCenter
						}
						spacing: 6

						Text {
							height: 22
							verticalAlignment: Text.AlignVCenter
							text: "enter"
							color: Qt.alpha(Colors.foreground, 0.50)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 11
							font.weight: Font.Medium
						}

						Rectangle {
							width: 26
							height: 22
							radius: 6
							color: Qt.alpha(Colors.foreground, 0.05)
							border.width: 1
							border.color: Qt.alpha(Colors.foreground, 0.12)

							Text {
								anchors.centerIn: parent
								text: "⏎"
								color: Colors.accent
								font.family: "CaskaydiaCove Nerd Font Propo"
								font.pixelSize: 12
								font.weight: Font.DemiBold
							}
						}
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

			// Bottom grabber follows the card edge while it unfolds.
			Rectangle {
				anchors {
					horizontalCenter: parent.horizontalCenter
					bottom: parent.bottom
					bottomMargin: 9
				}
				width: 40
				height: 4
				radius: 2
				color: Qt.alpha(Colors.foreground, 0.16)
				opacity: root.buttonReveal
			}
		}
	}
}
