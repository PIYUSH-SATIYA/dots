import QtQuick
import "../services"
import "data/Utils.js" as Utils
import "data/Help.js" as HelpData

// Launcher data model: mode/query resolution, result scoring, and the
// selection index. No processes, timers, or visuals. The controller mutates
// catalog/remoteItems; the window reads the derived properties.
QtObject {
	id: model

	readonly property var prefixModes: ({
		"=": "calc",
		"/": "files",
		".": "symbols",
		"@": "web",
		">": "runner",
		":": "clipboard",
		"?": "keybinds",
		"`": "themes",
		"!": "wallpapers",
		"$": "windows",
	})
	readonly property var modeLabels: ({
		apps: "Applications",
		files: "Files",
		clipboard: "Clipboard",
		themes: "Themes",
		wallpapers: "Wallpapers",
		keybinds: "Keybinds",
		symbols: "Symbols",
		calc: "Calculator",
		web: "Web",
		runner: "Runner",
		windows: "Windows",
		help: "Help",
	})
	readonly property string effectiveMode: {
		if (LauncherHub.mode === "apps")
			return model.prefixModes[LauncherHub.query.charAt(0)] || "apps"

		return model.modeLabels[LauncherHub.mode] ? LauncherHub.mode : "apps"
	}
	readonly property string effectiveQuery: {
		if (LauncherHub.mode === "apps" && model.prefixModes[LauncherHub.query.charAt(0)])
			return LauncherHub.query.slice(1)

		return LauncherHub.query
	}
	readonly property bool remoteMode: model.effectiveMode === "files" || model.effectiveMode === "calc"
	readonly property bool specialMode: model.effectiveMode === "web" || model.effectiveMode === "runner" || model.effectiveMode === "help"
	readonly property string modeLabel: model.modeLabels[model.effectiveMode] || "Applications"
	readonly property string placeholderText: {
		if (model.effectiveMode === "files")
			return "search files"

		if (model.effectiveMode === "clipboard")
			return "search clipboard"

		if (model.effectiveMode === "calc")
			return "expression"

		if (model.effectiveMode === "web")
			return "url or search"

		if (model.effectiveMode === "runner")
			return "command"

		if (model.effectiveMode === "symbols")
			return "search symbols"

		if (model.effectiveMode === "wallpapers")
			return "search wallpapers"

		if (model.effectiveMode === "themes")
			return "search themes"

		if (model.effectiveMode === "keybinds")
			return "search keybinds"

		if (model.effectiveMode === "windows")
			return "search windows"

		if (model.effectiveMode === "help")
			return "search modes"

		return "search applications"
	}
	readonly property var helpItems: HelpData.items
	readonly property var results: model.computeResults()
	readonly property var selectedItem: model.results[model.selected] || null
	readonly property string wallpaperTheme: model.catalog.wallpaperTheme || ""
	readonly property var wallpaperItems: Array.isArray(model.catalog.wallpapers) ? model.catalog.wallpapers : []

	property var catalog: ({})
	property var remoteItems: []
	property string wallpaperScope: "theme"
	property int selected: 0
	property bool catalogLoaded: false
	property string message: ""
	property var fzfIndices: null
	property string fzfKey: ""

	function currentFzfKey() {
		const q = model.effectiveQuery.trim()
		if (!q)
			return ""
		const scope = model.effectiveMode === "wallpapers"
			? (model.wallpaperScope === "all" || !model.wallpaperTheme ? "all" : model.wallpaperTheme)
			: ""
		return model.effectiveMode + "\n" + scope + "\n" + q
	}

	function computeResults() {
		const query = Utils.normalize(model.effectiveQuery.trim())

		if (model.remoteMode)
			return model.remoteItems

		if (model.effectiveMode === "help")
			return model.helpItems

		if (model.effectiveMode === "web") {
			if (!query)
				return []

			const value = model.effectiveQuery.trim()
			const target = Utils.webUri(value)

			return [{
				kind: "web",
				name: value,
				subtitle: target,
				icon: "applications-internet",
				action: "web",
				arg: target,
				search: query,
			}]
		}

		if (model.effectiveMode === "runner") {
			if (!query)
				return []

			const value = model.effectiveQuery.trim()

			return [{
				kind: "runner",
				name: value,
				subtitle: "Run command",
				icon: "utilities-terminal",
				action: "runner",
				arg: value,
				search: query,
			}]
		}

		const source = model.effectiveMode === "wallpapers"
			? model.wallpaperItems
			: (model.catalog[model.effectiveMode] || [])

		if (!query) {
			if (model.effectiveMode === "wallpapers") {
				const scoped = model.wallpaperScope === "all" || !model.wallpaperTheme
					? source
					: source.filter(entry => entry.theme === model.wallpaperTheme)
				return scoped
			}
			return source.slice(0, 100)
		}

		// Primary path: ranked integer indices returned by fzf.
		if (Array.isArray(model.fzfIndices) && model.fzfKey === model.currentFzfKey()) {
			const mapped = []
			for (let i = 0; i < model.fzfIndices.length; i++) {
				const entry = source[model.fzfIndices[i]]
				if (entry)
					mapped.push(entry)
			}
			return mapped
		}

		// Instant interim fallback while fzf finishes (~25 ms) so typing never
		// flashes an empty list.
		if (model.effectiveMode === "wallpapers") {
			const scoped = model.wallpaperScope === "all" || !model.wallpaperTheme
				? source
				: source.filter(entry => entry.theme === model.wallpaperTheme)
			return Utils.scoreItems(scoped, query)
		}

		return Utils.scoreItems(source, query)
	}

	function emptyText() {
		if (model.message)
			return model.message

		if (!model.catalogLoaded && !model.remoteMode && !model.specialMode)
			return "loading..."

		if (model.effectiveMode === "web")
			return "type a search or url"

		if (model.effectiveMode === "runner")
			return "type a command to run"

		if (model.remoteMode && !model.effectiveQuery.trim())
			return "type to search " + model.modeLabel.toLowerCase()

		if (model.effectiveMode === "wallpapers" && model.catalogLoaded) {
			if (model.wallpaperScope === "theme" && model.wallpaperTheme)
				return "no wallpapers for " + Utils.prettyTheme(model.wallpaperTheme)

			return "no wallpapers found"
		}

		return "no results"
	}
}
