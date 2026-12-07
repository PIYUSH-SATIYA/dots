import QtQuick
import "../../services"

// One row per launcher result. The controller owns results and selection, and
// the selected row is inverse video. No gutter, kind tag, or cell border: the
// active mode is already shown once in the prompt, so rows only need the name
// and the muted detail.
ListView {
	id: list

	property var controller: null

	signal activated(var item)

	model: list.controller ? list.controller.results : []
	spacing: 0
	clip: true
	boundsBehavior: Flickable.StopAtBounds

	delegate: Rectangle {
		id: row

		required property var modelData
		required property int index

		readonly property bool selected: list.controller !== null && index === list.controller.selected
		readonly property bool hovered: rowMouse.containsMouse
		readonly property real contentWidth: list.width - 20
		readonly property real nameWidth: row.modelData.subtitle
			? Math.round(row.contentWidth * 0.45)
			: row.contentWidth

		width: list.width
		height: Tui.rowHeight
		radius: 0
		color: row.selected
			? Colors.foreground
			: (row.hovered ? Qt.alpha(Colors.foreground, 0.06) : "transparent")

		Row {
			anchors.fill: parent
			anchors.leftMargin: 10
			anchors.rightMargin: 10
			spacing: 10

			Text {
				width: row.nameWidth
				height: parent.height
				text: row.modelData.name || ""
				color: row.selected ? Colors.background : Colors.foreground
				verticalAlignment: Text.AlignVCenter
				elide: Text.ElideRight
				textFormat: Text.PlainText
				font.family: Tui.font
				font.pixelSize: 14
			}

			Text {
				width: Math.max(0, parent.width - row.nameWidth - 10)
				height: parent.height
				text: row.modelData.subtitle || ""
				color: row.selected ? Colors.background : Colors.muted
				opacity: row.selected ? 0.85 : 0.6
				verticalAlignment: Text.AlignVCenter
				elide: Text.ElideRight
				textFormat: Text.PlainText
				font.family: Tui.font
				font.pixelSize: 12
			}
		}

		MouseArea {
			id: rowMouse

			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: list.activated(row.modelData)
		}
	}
}
