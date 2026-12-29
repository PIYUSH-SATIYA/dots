import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Life shelf: a wide, low command strip that drops straight out of the bar.
// The clock underline stretches across its full width, then the panel unrolls
// beneath it like a blind. Three flat editorial columns cover the essentials
// without nested cards or pills. A transparent backdrop closes on click.
Scope {
	id: root

	readonly property int barHeight: 28
	readonly property real lineWidth: 22
	readonly property real lineHeight: 2
	readonly property real lineY: root.barHeight - root.lineHeight

	readonly property int panelHeight: 208
	readonly property int leftColumnWidth: 220
	readonly property int rightColumnWidth: 208

	readonly property string widestTask: {
		let widest = ""
		for (const task of LifeHub.top3) {
			const text = String(task)
			if (text.length > widest.length)
				widest = text
		}
		return widest
	}
	readonly property real taskTextWidth: widestTask.length > 0 ? taskMetrics.advanceWidth : 0
	// Left/right column padding plus the 01/02/03 index gutter.
	readonly property real middleColumnWidth: Math.min(Math.max(380, taskTextWidth + 94), 660)
	readonly property real panelWidth: root.leftColumnWidth + 1 + root.middleColumnWidth + 1 + root.rightColumnWidth

	property real reveal: 0

	// Line first, then the blind; content simply rides the unfolding edge.
	readonly property real lineProgress: root.smoothstep(root.clamp01(root.reveal / 0.42))
	readonly property real lineFade: root.smoothstep(root.clamp01((root.reveal - 0.52) / 0.34))
	readonly property real heightProgress: root.smoothstep(root.clamp01((root.reveal - 0.34) / 0.58))
	readonly property real surfaceReveal: root.smoothstep(root.clamp01((root.reveal - 0.38) / 0.34))

	function clamp01(value) {
		return Math.max(0, Math.min(1, value))
	}

	function smoothstep(value) {
		const t = root.clamp01(value)
		return t * t * (3 - 2 * t)
	}

	function dayNumber() {
		return Qt.formatDate(new Date(), "dd")
	}

	function weekdayName() {
		return Qt.formatDate(new Date(), "dddd")
	}

	function monthYear() {
		return Qt.formatDate(new Date(), "MMMM yyyy")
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
		duration: 440
		easing.type: Easing.OutCubic
	}

	Connections {
		target: LifeHub

		function onDrawerOpenChanged() {
			revealAnimation.stop()
			revealAnimation.from = root.reveal
			revealAnimation.to = LifeHub.drawerOpen ? 1 : 0
			revealAnimation.duration = UiPrefs.animDuration(LifeHub.drawerOpen ? 360 : 220)
			revealAnimation.easing.type = Easing.OutCubic
			if (revealAnimation.duration === 0)
				root.reveal = revealAnimation.to
			else
				revealAnimation.start()
		}
	}

	// Click anywhere outside the shelf to retract.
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
		// Pull the overlay layer up over the bar so the underline and shelf
		// animate in the bar's own coordinate space.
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

		// Clicking the bar while the shelf is open retracts it.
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

		// The clock underline stretches along the bar edge, then feeds the
		// blind that unrolls below it.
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
			visible: root.reveal > 0 && root.heightProgress > 0
			color: Qt.alpha(Colors.color0, 0.56)
			clip: true

			// Fixed-height surface: the growing card clips this like a blind
			// instead of reflowing its columns during the animation.
			Item {
				id: surface

				width: parent.width
				height: root.panelHeight
				opacity: root.surfaceReveal

				Row {
					anchors.fill: parent

					// ── Column 1: date + check-ins ──────────────────────────
					Item {
						width: root.leftColumnWidth
						height: parent.height

						Rectangle {
							id: brandMark

							x: 26
							y: 28
							width: 6
							height: 6
							color: Colors.accent
						}

						Text {
							anchors {
								left: brandMark.right
								leftMargin: 8
								verticalCenter: brandMark.verticalCenter
							}
							text: "LIFE"
							color: Colors.accent
							font.family: "CaskaydiaCove Nerd Font Mono"
							font.pixelSize: 11
							font.weight: Font.DemiBold
							font.letterSpacing: 2.2
						}

						Item {
							x: 26
							y: 54
							width: 174
							height: 54

							Row {
								anchors.verticalCenter: parent.verticalCenter
								spacing: 12

								Text {
									height: 54
									verticalAlignment: Text.AlignVCenter
									text: root.dayNumber()
									color: Colors.foreground
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 44
									font.weight: Font.Bold
								}

								Item {
									width: 102
									height: 54

									Column {
										anchors.verticalCenter: parent.verticalCenter
										spacing: 2

										Text {
											text: root.weekdayName()
											color: Colors.foreground
											font.family: "CaskaydiaCove Nerd Font Propo"
											font.pixelSize: 15
											font.weight: Font.DemiBold
										}

										Text {
											text: root.monthYear()
											color: Qt.alpha(Colors.foreground, 0.55)
											font.family: "CaskaydiaCove Nerd Font Propo"
											font.pixelSize: 12
											font.weight: Font.Medium
										}
									}
								}
							}
						}

						Rectangle {
							x: 26
							y: 124
							width: 174
							height: 1
							color: Qt.alpha(Colors.foreground, 0.10)
						}

						Column {
							x: 26
							y: 138
							width: 174
							spacing: 8

							Item {
								width: parent.width
								height: 18

								Text {
									id: morningMark

									anchors.verticalCenter: parent.verticalCenter
									text: LifeHub.morningDone ? "✓" : "○"
									color: LifeHub.morningDone ? Colors.accent : Qt.alpha(Colors.foreground, 0.45)
									font.family: "CaskaydiaCove Nerd Font Mono"
									font.pixelSize: 12
									font.weight: Font.DemiBold
								}

								Text {
									anchors {
										left: morningMark.right
										leftMargin: 10
										verticalCenter: parent.verticalCenter
									}
									text: "Morning"
									color: LifeHub.morningDone
										? Colors.foreground
										: Qt.alpha(Colors.foreground, 0.72)
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 13
									font.weight: Font.Medium
								}

								Text {
									anchors {
										right: parent.right
										verticalCenter: parent.verticalCenter
									}
									text: LifeHub.morningDone ? "done" : "pending"
									color: LifeHub.morningDone
										? Qt.alpha(Colors.foreground, 0.42)
										: Colors.warning
									font.family: "CaskaydiaCove Nerd Font Mono"
									font.pixelSize: 10
									font.weight: Font.DemiBold
									font.letterSpacing: 0.4
								}
							}

							Item {
								width: parent.width
								height: 18

								Text {
									id: eveningMark

									anchors.verticalCenter: parent.verticalCenter
									text: LifeHub.eveningDone ? "✓" : "○"
									color: LifeHub.eveningDone ? Colors.accent : Qt.alpha(Colors.foreground, 0.45)
									font.family: "CaskaydiaCove Nerd Font Mono"
									font.pixelSize: 12
									font.weight: Font.DemiBold
								}

								Text {
									anchors {
										left: eveningMark.right
										leftMargin: 10
										verticalCenter: parent.verticalCenter
									}
									text: "Evening"
									color: LifeHub.eveningDone
										? Colors.foreground
										: Qt.alpha(Colors.foreground, 0.72)
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 13
									font.weight: Font.Medium
								}

								Text {
									anchors {
										right: parent.right
										verticalCenter: parent.verticalCenter
									}
									text: LifeHub.eveningDone ? "done" : "pending"
									color: LifeHub.eveningDone
										? Qt.alpha(Colors.foreground, 0.42)
										: Colors.warning
									font.family: "CaskaydiaCove Nerd Font Mono"
									font.pixelSize: 10
									font.weight: Font.DemiBold
									font.letterSpacing: 0.4
								}
							}
						}
					}

					Rectangle {
						width: 1
						height: parent.height
						color: Qt.alpha(Colors.foreground, 0.10)
					}

					// ── Column 2: today's top three ─────────────────────────
					Item {
						width: root.middleColumnWidth
						height: parent.height

						Item {
							x: 24
							y: 24
							width: parent.width - 48
							height: 14

							Text {
								anchors.verticalCenter: parent.verticalCenter
								text: "TODAY / TOP 3"
								color: Qt.alpha(Colors.foreground, 0.52)
								font.family: "CaskaydiaCove Nerd Font Mono"
								font.pixelSize: 10
								font.weight: Font.DemiBold
								font.letterSpacing: 1.8
							}
						}

						Rectangle {
							x: 24
							y: 48
							width: parent.width - 48
							height: 1
							color: Qt.alpha(Colors.foreground, 0.10)
						}

						Column {
							id: taskList

							x: 24
							y: 58
							width: parent.width - 48
							spacing: 0
							visible: LifeHub.top3.length > 0

							Repeater {
								model: LifeHub.top3

								delegate: Item {
									required property var modelData
									required property int index

									width: taskList.width
									height: 40

									Text {
										width: 22
										height: parent.height
										verticalAlignment: Text.AlignVCenter
										text: String(index + 1).padStart(2, "0")
										color: Qt.alpha(Colors.accent, 0.85)
										font.family: "CaskaydiaCove Nerd Font Mono"
										font.pixelSize: 10
										font.weight: Font.DemiBold
										font.letterSpacing: 0.4
									}

									Text {
										x: 32
										width: parent.width - 32
										height: parent.height
										verticalAlignment: Text.AlignVCenter
										text: modelData
										elide: Text.ElideRight
										color: Colors.foreground
										font.family: "CaskaydiaCove Nerd Font Propo"
										font.pixelSize: 15
										font.weight: Font.Medium
									}

									Rectangle {
										anchors.bottom: parent.bottom
										width: parent.width
										height: 1
										color: Qt.alpha(Colors.foreground, 0.07)
										visible: index < LifeHub.top3.length - 1
									}
								}
							}
						}

						Text {
							x: 24
							y: 64
							visible: LifeHub.top3.length === 0
							text: "No unchecked tasks in now.md"
							color: Qt.alpha(Colors.foreground, 0.55)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 14
							font.weight: Font.Medium
						}
					}

					Rectangle {
						width: 1
						height: parent.height
						color: Qt.alpha(Colors.foreground, 0.10)
					}

					// ── Column 3: inbox + launch ────────────────────────────
					Item {
						width: root.rightColumnWidth
						height: parent.height

						Item {
							x: 24
							y: 24
							width: parent.width - 48
							height: 14

							Text {
								anchors.verticalCenter: parent.verticalCenter
								text: "INBOX"
								color: LifeHub.inboxCount > 0
									? Colors.warning
									: Qt.alpha(Colors.foreground, 0.52)
								font.family: "CaskaydiaCove Nerd Font Mono"
								font.pixelSize: 10
								font.weight: Font.DemiBold
								font.letterSpacing: 1.8
							}

							Text {
								anchors {
									right: parent.right
									verticalCenter: parent.verticalCenter
								}
								text: "ESC"
								color: Qt.alpha(Colors.foreground, 0.32)
								font.family: "CaskaydiaCove Nerd Font Mono"
								font.pixelSize: 9
								font.weight: Font.DemiBold
								font.letterSpacing: 1.0
							}
						}

						Rectangle {
							x: 24
							y: 48
							width: parent.width - 48
							height: 1
							color: Qt.alpha(Colors.foreground, 0.10)
						}

						Item {
							x: 24
							y: 58
							width: parent.width - 48
							height: 54

							Text {
								id: inboxNumber

								anchors.verticalCenter: parent.verticalCenter
								text: String(LifeHub.inboxCount)
								color: LifeHub.inboxCount > 0
									? Colors.warning
									: Colors.foreground
								font.family: "CaskaydiaCove Nerd Font Propo"
								font.pixelSize: 44
								font.weight: Font.Bold
							}

							Column {
								anchors {
									left: inboxNumber.right
									leftMargin: 10
									verticalCenter: parent.verticalCenter
								}
								spacing: 1

								Text {
									text: "items"
									color: LifeHub.inboxCount > 0
										? Colors.foreground
										: Qt.alpha(Colors.foreground, 0.55)
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 13
									font.weight: Font.Medium
								}

								Text {
									text: LifeHub.inboxCount > 0 ? "waiting" : "clear"
									color: Qt.alpha(Colors.foreground, 0.45)
									font.family: "CaskaydiaCove Nerd Font Mono"
									font.pixelSize: 10
									font.weight: Font.DemiBold
									font.letterSpacing: 0.4
								}
							}
						}

						Rectangle {
							id: openButton

							x: 24
							width: parent.width - 48
							height: 44
							anchors.bottom: parent.bottom
							anchors.bottomMargin: 22
							radius: 2
							color: openMouse.containsMouse
								? Colors.accent
								: Qt.alpha(Colors.accent, 0.14)
							border.width: 1
							border.color: openMouse.containsMouse
								? Colors.accent
								: Qt.alpha(Colors.accent, 0.55)

							Behavior on color {
								ColorAnimation {
									duration: 130
									easing.type: Easing.OutCubic
								}
							}

							Text {
								anchors {
									left: parent.left
									leftMargin: 12
									verticalCenter: parent.verticalCenter
								}
								text: "OPEN LIFE TUI"
								color: openMouse.containsMouse
									? Colors.background
									: Colors.foreground
								font.family: "CaskaydiaCove Nerd Font Mono"
								font.pixelSize: 10
								font.weight: Font.DemiBold
								font.letterSpacing: 0.8
							}

							Text {
								anchors {
									right: parent.right
									rightMargin: 12
									verticalCenter: parent.verticalCenter
								}
								text: "⏎"
								color: openMouse.containsMouse
									? Colors.background
									: Colors.accent
								font.family: "CaskaydiaCove Nerd Font Mono"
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

			// Crisp bottom edge that travels with the unrolling blind.
			Rectangle {
				anchors.bottom: parent.bottom
				width: parent.width
				height: 1
				color: Qt.alpha(Colors.foreground, 0.16)
			}
		}
	}
}
