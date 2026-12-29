import QtQuick
import "../../services"

// Border-free tonal clipboard preview pane. Monospace stays here only for
// decoded text snippets where alignment actually helps reading.
Rectangle {
	id: pane

	property var item: null
	property string previewText: ""
	property string imageSource: ""
	property string notice: ""

	readonly property bool imageSelected: item !== null && item.image === true

	radius: 8
	color: UiPrefs.surfaceRaised

	Text {
		id: label

		x: 16
		y: 12
		text: pane.imageSelected ? "Image" : "Preview"
		color: Qt.alpha(Colors.foreground, 0.44)
		font.family: UiPrefs.font
		font.pixelSize: 11
		font.weight: Font.Medium
	}

	Flickable {
		visible: !pane.imageSelected
		anchors {
			left: parent.left
			right: parent.right
			top: label.bottom
			bottom: parent.bottom
			leftMargin: 16
			rightMargin: 16
			topMargin: 8
			bottomMargin: 14
		}
		contentWidth: width
		contentHeight: previewText.implicitHeight
		clip: true
		boundsBehavior: Flickable.StopAtBounds

		Text {
			id: previewText

			width: parent.width
			text: pane.item
				? (pane.item.binary
					? "[binary clipboard entry]"
					: (pane.previewText || pane.item.preview || pane.item.name || ""))
				: ""
			color: Qt.alpha(Colors.foreground, 0.88)
			wrapMode: Text.Wrap
			textFormat: Text.PlainText
			font.family: UiPrefs.monoFont
			font.pixelSize: 12
			lineHeight: 1.35
		}
	}

	Image {
		visible: pane.imageSelected && pane.imageSource !== ""
		anchors {
			left: parent.left
			right: parent.right
			top: label.bottom
			bottom: parent.bottom
			margins: 16
			topMargin: 10
		}
		source: pane.imageSource
		fillMode: Image.PreserveAspectFit
		asynchronous: true
		cache: false
	}

	Text {
		visible: pane.imageSelected && pane.imageSource === ""
		anchors.centerIn: parent
		text: "Loading image…"
		color: Qt.alpha(Colors.foreground, 0.46)
		font.family: UiPrefs.font
		font.pixelSize: 12
	}

	Rectangle {
		visible: pane.notice !== ""
		anchors {
			bottom: parent.bottom
			horizontalCenter: parent.horizontalCenter
			bottomMargin: 12
		}
		width: Math.min(parent.width - 24, noticeText.implicitWidth + 20)
		height: 26
		radius: 6
		color: UiPrefs.surfaceDeep

		Text {
			id: noticeText

			anchors.centerIn: parent
			text: pane.notice
			color: Colors.accent
			font.family: UiPrefs.font
			font.pixelSize: 11
			font.weight: Font.Medium
		}
	}
}
