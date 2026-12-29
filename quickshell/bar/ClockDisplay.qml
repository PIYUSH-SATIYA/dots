import QtQuick
import Quickshell
import "../common"
import "../services"

BarChunk {
	id: root

	// 0 = time, 1 = date only, 2 = date + calendar
	property int mode: 0
	property bool calendarOpen: false
	readonly property bool showDate: mode > 0

	function cycleMode() {
		root.mode = (root.mode + 1) % 3
	}

	function stepMode(direction) {
		root.mode = (root.mode + (direction > 0 ? 1 : 2)) % 3
	}

	function sameDay(left, right) {
		return left.getFullYear() === right.getFullYear()
			&& left.getMonth() === right.getMonth()
			&& left.getDate() === right.getDate()
	}

	function buildMonth(year, month, today) {
		const first = new Date(year, month, 1)
		const offset = (first.getDay() + 6) % 7
		const days = []

		for (let index = 0; index < 42; ++index) {
			const date = new Date(year, month, 1 - offset + index)
			const inMonth = date.getMonth() === month
			days.push({
				day: inMonth ? date.getDate() : 0,
				today: inMonth && root.sameDay(date, today),
			})
		}

		return {
			name: Qt.formatDateTime(first, "MMMM"),
			days: days,
		}
	}

	function buildYear(now) {
		const today = new Date(now.getFullYear(), now.getMonth(), now.getDate())
		const months = []

		for (let month = 0; month < 12; ++month)
			months.push(root.buildMonth(now.getFullYear(), month, today))

		return months
	}

	readonly property var calendarMonths: root.buildYear(clock.date)
	readonly property var weekdayLabels: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

	text: root.showDate ? Qt.formatDateTime(clock.date, "ddd dd MMM yyyy") : Qt.formatDateTime(clock.date, "HH:mm")
	horizontalPadding: 15
	fontSize: 14
	letterSpacing: 0.4

	SystemClock {
		id: clock

		precision: SystemClock.Minutes
	}

	Timer {
		id: calendarCloseTimer

		interval: 220
		onTriggered: root.calendarOpen = false
	}

	MouseArea {
		id: clockMouse

		anchors.fill: parent
		cursorShape: Qt.PointingHandCursor
		acceptedButtons: Qt.LeftButton | Qt.RightButton
		hoverEnabled: true
		onEntered: {
			if (root.mode !== 2)
				return

			calendarCloseTimer.stop()
			root.calendarOpen = true
		}
		onExited: calendarCloseTimer.restart()
		onClicked: (mouse) => {
			if (mouse.button === Qt.LeftButton) {
				LifeHub.toggleDrawer()
			} else {
				Quickshell.execDetached(["foot", "--app-id=peaclock", "peaclock"])
			}
		}
		onWheel: (wheel) => {
			if (wheel.angleDelta.y !== 0)
				root.stepMode(wheel.angleDelta.y > 0 ? 1 : -1)
		}
	}

	onModeChanged: {
		calendarCloseTimer.stop()
		root.calendarOpen = root.mode === 2
	}

	// Subtle Life-OS attention accent: a 2px line at the bar's bottom edge,
	// fully hidden when nothing needs attention. Not a button — the clock
	// itself remains the click target.
	Rectangle {
		id: lifeAccent

		anchors {
			bottom: parent.bottom
			horizontalCenter: parent.horizontalCenter
		}
		width: 22
		height: 2
		radius: 1
		color: Colors.accent
		// The drawer morphs directly out of this line; while the drawer overlay
		// owns that spot, let the morphing seed stand in for it.
		opacity: !LifeHub.drawerOpen && LifeHub.needsAttention ? 0.9 : 0
		visible: opacity > 0

		Behavior on opacity {
			NumberAnimation {
				duration: 180
				easing.type: Easing.OutCubic
			}
		}
	}

	PopupWindow {
		id: calendarPopup

		visible: root.calendarOpen
		anchor.item: root
		anchor.edges: Edges.Bottom
		anchor.gravity: Edges.Bottom
		anchor.margins.top: 0
		anchor.adjustment: PopupAdjustment.Slide
		implicitWidth: 688
		implicitHeight: 472
		color: "transparent"
		grabFocus: false

		Rectangle {
			anchors.fill: parent
			radius: 0
			color: Qt.alpha(Colors.color0, 0.72)
			border.width: 1
			border.color: Qt.alpha(Colors.foreground, 0.14)

			HoverHandler {
				onHoveredChanged: {
					if (hovered)
						calendarCloseTimer.stop()
					else
						calendarCloseTimer.restart()
				}
			}

			Column {
				anchors {
					fill: parent
					margins: 20
					topMargin: 16
				}
				spacing: 12

				Item {
					width: parent.width
					height: 28

					Rectangle {
						id: calMark

						anchors.left: parent.left
						anchors.verticalCenter: parent.verticalCenter
						width: 6
						height: 6
						color: Colors.accent
					}

					Text {
						anchors {
							left: calMark.right
							leftMargin: 8
							verticalCenter: calMark.verticalCenter
						}
						text: "CALENDAR"
						color: Colors.accent
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 10
						font.weight: Font.DemiBold
						font.letterSpacing: 2.2
					}

					Text {
						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						text: String(clock.date.getFullYear())
						color: Colors.foreground
						font.family: "CaskaydiaCove Nerd Font Propo"
						font.pixelSize: 20
						font.weight: Font.Bold
					}

					Rectangle {
						anchors.bottom: parent.bottom
						anchors.left: parent.left
						anchors.right: parent.right
						height: 1
						color: Qt.alpha(Colors.foreground, 0.10)
					}
				}

				Grid {
					width: parent.width
					columns: 4
					rows: 3
					columnSpacing: 16
					rowSpacing: 12

					Repeater {
						model: root.calendarMonths

						delegate: Column {
							required property var modelData

							width: 150
							spacing: 3

							Text {
								width: parent.width
								text: String(modelData.name).toUpperCase()
								color: Qt.alpha(Colors.foreground, 0.72)
								font.family: "CaskaydiaCove Nerd Font Mono"
								font.pixelSize: 9
								font.weight: Font.DemiBold
								font.letterSpacing: 1.4
							}

							Row {
								width: parent.width
								height: 12

								Repeater {
									model: root.weekdayLabels

									delegate: Text {
										required property var modelData

										width: parent.width / 7
										text: modelData
										color: Qt.alpha(Colors.foreground, 0.34)
										horizontalAlignment: Text.AlignHCenter
										font.family: "CaskaydiaCove Nerd Font Mono"
										font.pixelSize: 7
										font.weight: Font.DemiBold
									}
								}
							}

							Grid {
								width: parent.width
								columns: 7
								rows: 6
								columnSpacing: 0
								rowSpacing: 1

								Repeater {
									model: modelData.days

									delegate: Rectangle {
										required property var modelData

										width: parent.width / 7
										height: 15
										radius: 0
										color: modelData.today ? Colors.accent : "transparent"

										Text {
											anchors.centerIn: parent
											text: modelData.day > 0 ? modelData.day : ""
											color: modelData.today ? Colors.background : Qt.alpha(Colors.foreground, 0.82)
											font.family: "CaskaydiaCove Nerd Font Mono"
											font.pixelSize: 9
											font.weight: modelData.today ? Font.Bold : Font.Medium
										}
									}
								}
							}
						}
					}
				}
			}
		}
	}
}
