import QtQuick
import Quickshell.Services.Mpris
import "../common"
import "../services"

BarChunk {
	id: root

	readonly property var player: {
		const players = Mpris.players.values
		for (const entry of players) {
			if (entry.isPlaying)
				return entry

		}
		return players.length > 0 ? players[0] : null
	}

	function displayText() {
		if (!root.player)
			return ""

		const artist = root.player.trackArtist ? root.player.trackArtist + " - " : ""
		const title = artist + (root.player.trackTitle || "")
		return title.length > 35 ? title.substring(0, 35) + "…" : title
	}

	function togglePlayback() {
		if (!root.player)
			return

		if (!root.player.canControl) {
			console.warn("MediaPlayer: player", root.player.identity, "cannot be controlled")
			return
		}

		if (root.player.isPlaying) {
			if (root.player.canPause)
				root.player.pause()
		} else if (root.player.canPlay) {
			root.player.play()
		}
	}

	visible: root.player !== null && root.text.length > 0
	text: root.displayText()
	color: mouse.containsMouse
		? Colors.accent
		: (root.player && !root.player.isPlaying ? Colors.muted : Colors.foreground)
	opacity: root.player && !root.player.isPlaying && !mouse.containsMouse ? 0.6 : 1

	MouseArea {
		id: mouse

		anchors.fill: parent
		cursorShape: Qt.PointingHandCursor
		hoverEnabled: true
		acceptedButtons: Qt.LeftButton | Qt.RightButton
		onClicked: (event) => {
			if (!root.player)
				return

			if (event.button === Qt.LeftButton)
				root.togglePlayback()
			else
				root.player.stop()
		}
		onWheel: (wheel) => {
			if (!root.player)
				return

			if (wheel.angleDelta.y > 0)
				root.player.previous()
			else
				root.player.next()
		}
	}

}
