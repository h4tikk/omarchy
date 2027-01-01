function wifiIcon(strength) {
  const bars = Math.max(0, Math.min(4, Math.ceil((strength || 0) * 4)))
  return ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][bars]
}

function nowPlaying(player) {
  if (!player) return ""
  const artist = (player.trackArtist || "").trim()
  const title = (player.trackTitle || "").trim()
  if (!title) return artist || player.identity || "Медиа"
  return artist && !title.toLowerCase().includes(artist.toLowerCase()) ? artist + " — " + title : title
}

function distroIcon(release) {
  function field(key) {
    const line = release.split("\n").find(row => row.startsWith(key + "="))
    return line ? line.slice(key.length + 1).trim().replace(/^["']|["']$/g, "") : ""
  }
  for (const id of [field("ID"), ...field("ID_LIKE").split(/\s+/)]) {
    if (id === "nixos") return "\uf313"
    if (id === "arch") return "\uf303"
    if (id === "void") return "\uf32e"
  }
  return "◈"
}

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

function place(layout, id, section, index) {
  const previous = section ? layout[section].findIndex(entry => entry.id === id) : -1
  let selected = { id: id }
  for (const key of Object.keys(layout)) {
    const entries = layout[key]
    selected = entries.find(e => e.id === id) || selected
    layout[key] = entries.filter(e => e.id !== id)
  }
  if (!section) return
  const target = layout[section]
  const at = index === undefined ? target.length : index - (previous >= 0 && previous < index ? 1 : 0)
  target.splice(Math.max(0, at), 0, selected)
}

if (typeof module !== "undefined") module.exports = { wifiIcon, nowPlaying, distroIcon, normalize, rank, remember, place }
