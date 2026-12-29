import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "../common"
import "../services"

// Bento Control & Notification stack anchored FLUSH beneath the bar (top margin 0).
// Features wide state-aware connectivity tiles, two full-height tactile level
// faders with integrated icon + percentage, and a calm empty-state card.
Scope {
	id: root

	property real reveal: 0

	readonly property int panelWidth: 384
	readonly property real slideOffset: (1 - root.reveal) * 24

	readonly property bool btEnabled: !!(Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled)

	function volumeIcon(value) {
		if (Stats.muted || value <= 0) return "󰝟"
		if (value < 50) return "󰖀"
		return "󰕾"
	}

	function brightnessIcon(value) {
		if (value >= 75) return "󰃠"
		if (value >= 50) return "󰃟"
		if (value >= 25) return "󰃝"
		return "󰃞"
	}

	NumberAnimation {
		id: revealAnim

		target: root
		property: "reveal"
		easing.type: Easing.OutCubic
	}

	Connections {
		target: NotificationHub

		function onCenterOpenChanged() {
			revealAnim.stop()
			const dur = UiPrefs.animDuration(NotificationHub.centerOpen ? 190 : 130)
			if (dur === 0) {
				root.reveal = NotificationHub.centerOpen ? 1 : 0
				return
			}
			revealAnim.from = root.reveal
			revealAnim.to = NotificationHub.centerOpen ? 1 : 0
			revealAnim.duration = dur
			revealAnim.start()
		}
	}

	Timer {
		id: volumeCommitTimer

		interval: 75
		onTriggered: {
			Osd.setVolume(volFader.dragValue)
			Stats.volume = Math.round(volFader.dragValue)
		}
	}

	Timer {
		id: brightnessCommitTimer

		interval: 75
		onTriggered: {
			Osd.setBrightness(briFader.dragValue)
			Stats.brightness = Math.round(briFader.dragValue)
		}
	}

	NotificationServer {
		id: server

		keepOnReload: true
		bodySupported: true
		actionsSupported: true
		imageSupported: false
		onNotification: notification => NotificationHub.register(notification)
	}

	Component.onCompleted: NotificationHub.server = server

	NotificationToasts {}

	PanelWindow {
		id: centerBackdrop

		visible: NotificationHub.centerOpen
		anchors {
			top: true
			bottom: true
			left: true
			right: true
		}
		exclusiveZone: 0
		focusable: false
		color: "transparent"
		WlrLayershell.namespace: "quickshell-notification-backdrop"
		WlrLayershell.layer: WlrLayer.Top
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

		MouseArea {
			anchors.fill: parent
			onClicked: NotificationHub.centerOpen = false
		}
	}

	PanelWindow {
		id: centerWindow

		visible: NotificationHub.centerOpen || root.reveal > 0
		anchors {
			top: true
			bottom: true
			right: true
		}
		// Flush beneath the bar (bar already reserves 28px via exclusiveZone).
		margins {
			top: 0
			right: 0
		}
		implicitWidth: root.panelWidth
		exclusiveZone: 0
		focusable: true
		aboveWindows: true
		color: "transparent"
		WlrLayershell.namespace: "quickshell-notification-center"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: NotificationHub.centerOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

		Shortcut {
			sequence: "Escape"
			context: Qt.WindowShortcut
			onActivated: NotificationHub.centerOpen = false
		}

		Rectangle {
			id: sheet

			anchors.fill: parent
			color: UiPrefs.surface
			opacity: root.reveal

			transform: Translate {
				x: root.slideOffset
			}

			Column {
				anchors.fill: parent
				spacing: 0

				// ── Header ──────────────────────────────────────────────────
				Item {
					id: header

					width: parent.width
					height: 48

					Text {
						anchors {
							left: parent.left
							leftMargin: 20
							verticalCenter: parent.verticalCenter
						}
						text: "Control"
						color: Colors.foreground
						font.family: UiPrefs.displayFont
						font.pixelSize: 16
						font.weight: Font.DemiBold
					}

					Item {
						width: 26
						height: 26
						anchors {
							right: parent.right
							rightMargin: 16
							verticalCenter: parent.verticalCenter
						}

						Text {
							anchors.centerIn: parent
							text: "×"
							color: closeMouse.containsMouse ? Colors.error : Qt.alpha(Colors.foreground, 0.55)
							font.family: UiPrefs.font
							font.pixelSize: 18
						}

						MouseArea {
							id: closeMouse

							anchors.fill: parent
							cursorShape: Qt.PointingHandCursor
							hoverEnabled: true
							onClicked: NotificationHub.centerOpen = false
						}
					}
				}

				// ── Wide connectivity bento pair ────────────────────────────
				Row {
					id: connRow

					anchors.horizontalCenter: parent.horizontalCenter
					width: parent.width - 32
					height: 60
					spacing: 8

					// Wi-Fi tile.
					Rectangle {
						width: (connRow.width - 8) / 2
						height: connRow.height
						radius: UiPrefs.radiusCard
						color: Stats.wifiConnected
							? UiPrefs.surfaceSelected
							: (wifiMouse.containsMouse ? UiPrefs.surfaceHover : UiPrefs.surfaceRaised)

						Row {
							anchors {
								left: parent.left
								right: parent.right
								verticalCenter: parent.verticalCenter
								leftMargin: 14
								rightMargin: 12
							}
							spacing: 11

							Rectangle {
								width: 32
								height: 32
								radius: 16
								anchors.verticalCenter: parent.verticalCenter
								color: Stats.wifiConnected ? Colors.accent : Qt.alpha(Colors.foreground, 0.08)

								Text {
									anchors.centerIn: parent
									text: "󰤨"
									color: Stats.wifiConnected ? Colors.background : Qt.alpha(Colors.foreground, 0.72)
									font.family: UiPrefs.iconFont
									font.pixelSize: 15
								}
							}

							Column {
								anchors.verticalCenter: parent.verticalCenter
								spacing: 0

								Text {
									text: "Wi-Fi"
									color: Colors.foreground
									font.family: UiPrefs.displayFont
									font.pixelSize: 12
									font.weight: Font.DemiBold
								}

								Text {
									text: Stats.wifiConnected ? "Connected" : "Offline"
									color: Stats.wifiConnected ? Colors.accent : Qt.alpha(Colors.foreground, 0.45)
									font.family: UiPrefs.font
									font.pixelSize: 10
								}
							}
						}

						MouseArea {
							id: wifiMouse

							anchors.fill: parent
							hoverEnabled: true
							cursorShape: Qt.PointingHandCursor
							onClicked: Quickshell.execDetached(["foot", "--app-id", "floating_impala", "impala"])
						}
					}

					// Bluetooth tile.
					Rectangle {
						width: (connRow.width - 8) / 2
						height: connRow.height
						radius: UiPrefs.radiusCard
						color: root.btEnabled
							? UiPrefs.surfaceSelected
							: (btMouse.containsMouse ? UiPrefs.surfaceHover : UiPrefs.surfaceRaised)

						Row {
							anchors {
								left: parent.left
								right: parent.right
								verticalCenter: parent.verticalCenter
								leftMargin: 14
								rightMargin: 12
							}
							spacing: 11

							Rectangle {
								width: 32
								height: 32
								radius: 16
								anchors.verticalCenter: parent.verticalCenter
								color: root.btEnabled ? Colors.accent : Qt.alpha(Colors.foreground, 0.08)

								Text {
									anchors.centerIn: parent
									text: "󰂯"
									color: root.btEnabled ? Colors.background : Qt.alpha(Colors.foreground, 0.72)
									font.family: UiPrefs.iconFont
									font.pixelSize: 15
								}
							}

							Column {
								anchors.verticalCenter: parent.verticalCenter
								spacing: 0

								Text {
									text: "Bluetooth"
									color: Colors.foreground
									font.family: UiPrefs.displayFont
									font.pixelSize: 12
									font.weight: Font.DemiBold
								}

								Text {
									text: root.btEnabled ? "Active" : "Off"
									color: root.btEnabled ? Colors.accent : Qt.alpha(Colors.foreground, 0.45)
									font.family: UiPrefs.font
									font.pixelSize: 10
								}
							}
						}

						MouseArea {
							id: btMouse

							anchors.fill: parent
							hoverEnabled: true
							cursorShape: Qt.PointingHandCursor
							onClicked: Quickshell.execDetached(["foot", "--app-id", "floating_bluetui", "bluetui"])
						}
					}
				}

				Item { width: 1; height: 8 }

				// ── Compact 3-tile utility strip ────────────────────────────
				Row {
					id: utilRow

					anchors.horizontalCenter: parent.horizontalCenter
					width: parent.width - 32
					height: 46
					spacing: 8

					readonly property real tileW: (width - 16) / 3

					ControlButton {
						width: utilRow.tileW
						height: utilRow.height
						icon: "󰏘"
						label: "Picker"
						onClicked: Quickshell.execDetached(["hyprpicker", "-a", "-n"])
					}

					ControlButton {
						width: utilRow.tileW
						height: utilRow.height
						icon: NotificationHub.dnd ? "󰂛" : "󰂚"
						label: NotificationHub.dnd ? "DND On" : "DND"
						active: NotificationHub.dnd
						onClicked: NotificationHub.toggleDnd()
					}

					ControlButton {
						width: utilRow.tileW
						height: utilRow.height
						icon: UiPrefs.animationsEnabled ? "󰓅" : "󰌪"
						label: UiPrefs.animationMode === "auto"
							? (UiPrefs.powerSaver ? "Motion Off*" : "Motion")
							: (UiPrefs.animationMode === "on" ? "Motion On" : "Motion Off")
						active: UiPrefs.animationsEnabled
						onClicked: UiPrefs.cycleAnimationMode()
					}
				}

				Item { width: 1; height: 12 }

				// ── Tactile full-height level faders ────────────────────────
				Column {
					id: faders

					anchors.horizontalCenter: parent.horizontalCenter
					width: parent.width - 32
					spacing: 8

					// Volume fader.
					Rectangle {
						id: volFader

						property bool dragging: false
						property real dragValue: Stats.volume
						readonly property real displayValue: dragging ? dragValue : Stats.volume
						readonly property real ratio: Math.max(0, Math.min(1, displayValue / 100))

						function valueAt(x) {
							return Math.max(0, Math.min(100, Math.round((x / Math.max(1, width)) * 100)))
						}

						width: faders.width
						height: 42
						radius: UiPrefs.radiusCard
						color: UiPrefs.surfaceRaised
						clip: true

						Rectangle {
							width: parent.width * volFader.ratio
							height: parent.height
							radius: UiPrefs.radiusCard
							color: Stats.muted ? Qt.alpha(Colors.foreground, 0.14) : Qt.alpha(Colors.accent, 0.28)
						}

						Text {
							anchors {
								left: parent.left
								leftMargin: 14
								verticalCenter: parent.verticalCenter
							}
							text: root.volumeIcon(volFader.displayValue)
							color: Stats.muted ? Colors.muted : Colors.foreground
							font.family: UiPrefs.iconFont
							font.pixelSize: 16
						}

						Text {
							anchors {
								left: parent.left
								leftMargin: 42
								verticalCenter: parent.verticalCenter
							}
							text: Stats.muted ? "Muted" : "Sound"
							color: Qt.alpha(Colors.foreground, 0.88)
							font.family: UiPrefs.displayFont
							font.pixelSize: 12
							font.weight: Font.Medium
						}

						Text {
							anchors {
								right: parent.right
								rightMargin: 14
								verticalCenter: parent.verticalCenter
							}
							text: Math.round(volFader.displayValue) + "%"
							color: Colors.foreground
							font.family: UiPrefs.displayFont
							font.pixelSize: 12
							font.weight: Font.DemiBold
						}

						MouseArea {
							anchors.fill: parent
							cursorShape: Qt.PointingHandCursor
							acceptedButtons: Qt.LeftButton | Qt.RightButton
							onPressed: (e) => {
								if (e.button === Qt.RightButton) {
									Osd.toggleMute()
									return
								}
								volFader.dragging = true
								volFader.dragValue = volFader.valueAt(e.x)
								volumeCommitTimer.restart()
							}
							onPositionChanged: (e) => {
								if (!volFader.dragging) return
								volFader.dragValue = volFader.valueAt(e.x)
								volumeCommitTimer.restart()
							}
							onReleased: (e) => {
								if (!volFader.dragging) return
								volFader.dragValue = volFader.valueAt(e.x)
								volFader.dragging = false
								volumeCommitTimer.stop()
								Osd.setVolume(volFader.dragValue)
								Stats.volume = Math.round(volFader.dragValue)
							}
							onCanceled: volFader.dragging = false
						}
					}

					// Brightness fader.
					Rectangle {
						id: briFader

						property bool dragging: false
						property real dragValue: Stats.brightness
						readonly property real displayValue: dragging ? dragValue : Stats.brightness
						readonly property real ratio: Math.max(0, Math.min(1, displayValue / 100))

						function valueAt(x) {
							return Math.max(0, Math.min(100, Math.round((x / Math.max(1, width)) * 100)))
						}

						width: faders.width
						height: 42
						radius: UiPrefs.radiusCard
						color: UiPrefs.surfaceRaised
						clip: true

						Rectangle {
							width: parent.width * briFader.ratio
							height: parent.height
							radius: UiPrefs.radiusCard
							color: Qt.alpha(Colors.accent, 0.28)
						}

						Text {
							anchors {
								left: parent.left
								leftMargin: 14
								verticalCenter: parent.verticalCenter
							}
							text: root.brightnessIcon(briFader.displayValue)
							color: Colors.foreground
							font.family: UiPrefs.iconFont
							font.pixelSize: 16
						}

						Text {
							anchors {
								left: parent.left
								leftMargin: 42
								verticalCenter: parent.verticalCenter
							}
							text: "Display"
							color: Qt.alpha(Colors.foreground, 0.88)
							font.family: UiPrefs.displayFont
							font.pixelSize: 12
							font.weight: Font.Medium
						}

						Text {
							anchors {
								right: parent.right
								rightMargin: 14
								verticalCenter: parent.verticalCenter
							}
							text: Math.round(briFader.displayValue) + "%"
							color: Colors.foreground
							font.family: UiPrefs.displayFont
							font.pixelSize: 12
							font.weight: Font.DemiBold
						}

						MouseArea {
							anchors.fill: parent
							cursorShape: Qt.PointingHandCursor
							onPressed: (e) => {
								briFader.dragging = true
								briFader.dragValue = briFader.valueAt(e.x)
								brightnessCommitTimer.restart()
							}
							onPositionChanged: (e) => {
								if (!briFader.dragging) return
								briFader.dragValue = briFader.valueAt(e.x)
								brightnessCommitTimer.restart()
							}
							onReleased: (e) => {
								if (!briFader.dragging) return
								briFader.dragValue = briFader.valueAt(e.x)
								briFader.dragging = false
								brightnessCommitTimer.stop()
								Osd.setBrightness(briFader.dragValue)
								Stats.brightness = Math.round(briFader.dragValue)
							}
							onCanceled: briFader.dragging = false
						}
					}
				}

				Item { width: 1; height: 8 }

				// ── Media ───────────────────────────────────────────────────
				ControlMedia {
					id: media

					width: parent.width
				}

				// ── Notifications header ────────────────────────────────────
				Item {
					id: notifHeader

					width: parent.width
					height: 38

					Text {
						anchors {
							left: parent.left
							leftMargin: 20
							verticalCenter: parent.verticalCenter
						}
						text: "Notifications"
						color: Qt.alpha(Colors.foreground, 0.62)
						font.family: UiPrefs.displayFont
						font.pixelSize: 12
						font.weight: Font.DemiBold
					}

					Text {
						anchors {
							right: parent.right
							rightMargin: 20
							verticalCenter: parent.verticalCenter
						}
						visible: NotificationHub.count > 0
						text: String(NotificationHub.count)
						color: Colors.accent
						font.family: UiPrefs.font
						font.pixelSize: 11
						font.weight: Font.Bold
					}
				}

				// ── Notification feed ───────────────────────────────────────
				Item {
					width: parent.width
					height: Math.max(0, parent.height - header.height - connRow.height - 8 - utilRow.height - 12 - faders.height - 8 - media.height - notifHeader.height - footer.height)

					ListView {
						anchors {
							fill: parent
							leftMargin: 16
							rightMargin: 16
						}
						model: NotificationHub.history.slice()
						spacing: 8
						clip: true
						boundsBehavior: Flickable.StopAtBounds

						delegate: NotificationCard {
							required property var modelData

							width: ListView.view.width
							entry: modelData
						}
					}

					// Calm empty state instead of bare void.
					Rectangle {
						anchors {
							centerIn: parent
							verticalCenterOffset: -24
						}
						visible: NotificationHub.count === 0
						width: 220
						height: 112
						radius: UiPrefs.radiusSheet
						color: UiPrefs.surfaceRaised

						Column {
							anchors.centerIn: parent
							spacing: 6

							Text {
								anchors.horizontalCenter: parent.horizontalCenter
								text: "󰂚"
								color: Qt.alpha(Colors.accent, 0.65)
								font.family: UiPrefs.iconFont
								font.pixelSize: 22
							}

							Text {
								anchors.horizontalCenter: parent.horizontalCenter
								text: "All caught up"
								color: Qt.alpha(Colors.foreground, 0.78)
								font.family: UiPrefs.displayFont
								font.pixelSize: 13
								font.weight: Font.DemiBold
							}

							Text {
								anchors.horizontalCenter: parent.horizontalCenter
								text: NotificationHub.dnd ? "Do Not Disturb is active" : "No unread alerts"
								color: Qt.alpha(Colors.foreground, 0.40)
								font.family: UiPrefs.font
								font.pixelSize: 11
							}
						}
					}
				}

				// ── Footer actions ──────────────────────────────────────────
				Item {
					id: footer

					width: parent.width
					height: 58

					Row {
						anchors {
							fill: parent
							leftMargin: 16
							rightMargin: 16
							topMargin: 8
							bottomMargin: 14
						}
						spacing: 8

						Rectangle {
							width: (parent.width - 8) / 2
							height: parent.height
							radius: UiPrefs.radiusControl
							color: NotificationHub.dnd
								? UiPrefs.surfaceSelected
								: (dndMouse.containsMouse ? UiPrefs.surfaceHover : UiPrefs.surfaceRaised)

							Text {
								anchors.centerIn: parent
								text: NotificationHub.dnd ? "DND On" : "DND Off"
								color: NotificationHub.dnd ? Colors.accent : Colors.foreground
								font.family: UiPrefs.font
								font.pixelSize: 12
								font.weight: Font.Medium
							}

							MouseArea {
								id: dndMouse

								anchors.fill: parent
								hoverEnabled: true
								cursorShape: Qt.PointingHandCursor
								onClicked: NotificationHub.toggleDnd()
							}
						}

						Rectangle {
							width: (parent.width - 8) / 2
							height: parent.height
							radius: UiPrefs.radiusControl
							color: clearMouse.containsMouse
								? Qt.alpha(Colors.error, 0.16)
								: UiPrefs.surfaceRaised

							Text {
								anchors.centerIn: parent
								text: "Clear all"
								color: clearMouse.containsMouse ? Colors.error : Colors.foreground
								font.family: UiPrefs.font
								font.pixelSize: 12
								font.weight: Font.Medium
							}

							MouseArea {
								id: clearMouse

								anchors.fill: parent
								hoverEnabled: true
								cursorShape: Qt.PointingHandCursor
								onClicked: NotificationHub.clearAll()
							}
						}
					}
				}
			}
		}
	}

	IpcHandler {
		target: "notifications"

		function toggleCenter() { NotificationHub.toggleCenter() }
		function openCenter() { NotificationHub.centerOpen = true }
		function closeCenter() { NotificationHub.centerOpen = false }
		function toggleDnd() { NotificationHub.toggleDnd() }
		function closeOldest() { NotificationHub.closeOldest() }
		function clearAll() { NotificationHub.clearAll() }
	}
}
