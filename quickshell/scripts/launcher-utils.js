.pragma library

// Pure helpers used by the launcher. No QML objects here so the module can be
// imported as a JS library and unit-reasoned about in isolation.

function normalize(value) {
	return String(value || "").toLowerCase()
}

function prettyTheme(name) {
	if (!name)
		return ""

	return String(name).replace(/[-_]/g, " ").replace(/\b\w/g, character => character.toUpperCase())
}

function scoreItem(item, query) {
	const haystack = normalize(item.search || item.name || "")

	if (haystack === query)
		return 0

	const index = haystack.indexOf(query)

	if (index < 0)
		return -1

	if (index === 0)
		return 1

	const previous = haystack.charAt(index - 1)

	if (previous === " " || previous === "-" || previous === "/" || previous === ".")
		return 2

	return 3
}

function scoreItems(items, query) {
	if (!Array.isArray(items))
		return []

	if (!query)
		return items.slice(0, 100)

	const scored = []

	for (let index = 0; index < items.length; index++) {
		const item = items[index]
		const rank = scoreItem(item, query)

		if (rank < 0)
			continue

		scored.push({
			item: item,
			rank: rank,
			label: normalize(item.name),
		})
	}

	scored.sort((left, right) => {
		if (left.rank !== right.rank)
			return left.rank - right.rank

		if (left.label < right.label)
			return -1

		if (left.label > right.label)
			return 1

		return 0
	})

	return scored.slice(0, 100).map(entry => entry.item)
}

function webUri(value) {
	if (/^https?:\/\//i.test(value))
		return value

	if (/^[\w.-]+\.[a-z]{2,}(\/.*)?$/i.test(value))
		return "https://" + value

	return "https://duckduckgo.com/?q=" + encodeURIComponent(value)
}
