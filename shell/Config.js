function normalize(settings) {
  const bar = settings.bar
  const layout = {}
  for (const section of ["left", "centerBegin", "center", "centerEnd", "right", "tray"]) {
    layout[section] = (bar.layout[section] || []).map(item => {
      const entry = typeof item === "string" ? { id: item } : Object.assign({}, item)
      if (!entry.id.startsWith("omarchy.")) entry.id = "omarchy." + entry.id
      return entry
    })
  }
  return Object.assign({}, bar, { layout: layout })
}

function rank(entries, query, history) {
  const words = query.toLowerCase().trim().split(/\s+/)
  return entries.filter(e => !e.noDisplay && e.name).map(e => {
    const name = e.name.toLowerCase()
    const text = [name, e.id, e.genericName, ...(e.keywords || [])].join(" ").toLowerCase()
    if (!words.every(word => text.includes(word))) return null
    const index = history.indexOf(e.id)
    return { entry: e, score: (name.startsWith(words[0]) ? 100 : 0) + (index < 0 ? 0 : 30 - index) }
  }).filter(Boolean).sort((a,b) => b.score - a.score || a.entry.name.localeCompare(b.entry.name)).map(m => m.entry)
}

function remember(history, id) {
  return [id, ...history.filter(value => value !== id)].slice(0, 30)
}

function place(layout, id, section) {
  let selected = { id: id }
  for (const key of Object.keys(layout)) {
    const entries = layout[key]
    selected = entries.find(e => e.id === id) || selected
    layout[key] = entries.filter(e => e.id !== id)
  }
  if (section) layout[section].push(selected)
}

if (typeof module !== "undefined") module.exports = { normalize, rank, remember, place }
