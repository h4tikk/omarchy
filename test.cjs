const path = require('path')
const root = __dirname

function fail(description, detail) {
  if (detail) console.error(detail)
  console.error(`not ok - ${description}`)
  process.exit(1)
}

function pass(description) {
  console.log(`ok - ${description}`)
}

function assert(condition, description, detail) {
  if (!condition) fail(description, detail)
  pass(description)
}

function assertEqual(actual, expected, description) {
  assert(
    actual === expected,
    description,
    `expected: ${expected}\nactual:   ${actual}`
  )
}

function assertDeepEqual(actual, expected, description) {
  const actualJson = JSON.stringify(actual)
  const expectedJson = JSON.stringify(expected)
  assert(
    actualJson === expectedJson,
    description,
    `expected: ${expectedJson}\nactual:   ${actualJson}`
  )
}

function requireFromRoot(relativePath) {
  return require(path.join(root, relativePath))
}
const fs = require('fs')
const bar = requireFromRoot('shell/plugins/bar/BarModel.js')

// A widget's slot can be on the bar without being drawn (hidden by the
// widget, or folded away by a drag), so panel routing has to pick the one
// that is actually on screen, whichever registered first.
const drawn = { moduleName: 'omarchy.clock', visible: true, width: 28, height: 81 }
const undrawn = { moduleName: 'omarchy.clock', visible: true, width: 0, height: 26 }
assertEqual(bar.isDrawnSlot(drawn), true, 'bar recognises a drawn slot')
assertEqual(bar.isDrawnSlot(undrawn), false, 'bar recognises a slot with nothing drawn')
assertEqual(bar.pickDrawnSlot([undrawn, drawn]), drawn, 'bar picks the drawn slot when an undrawn one registers first')
assertEqual(bar.pickDrawnSlot([drawn, undrawn]), drawn, 'bar picks the drawn slot when it registers first')
assertEqual(bar.pickDrawnSlot([undrawn]), undrawn, 'bar falls back to an undrawn slot when nothing is drawn')
assertEqual(bar.pickDrawnSlot([]), null, 'bar reports no slot when there are none')
assertEqual(bar.pickDrawnSlot(null), null, 'bar tolerates a missing slot list')

// A described cutoutWidth, or a calibrated [bar] notch-width, splits the center
// sections around the notch instead of moving them beside the right one.
const mode = (width, height) => ({ width, height })
const wide = bar.parseCutouts(JSON.stringify({ panels: [
  { connector: 'eDP', width: 3024, height: 1964, top: 64, cutoutWidth: 370 },
  { connector: 'eDP', width: 2560, height: 1664, top: 56, cutoutWidth: 2560 }
] }))
assertEqual(wide.length, 2, 'an unusable cutoutWidth keeps its panel')
assertEqual(wide[1].cutoutWidth, undefined, 'a cutoutWidth as wide as the panel is left out')
assertEqual(bar.notchSpan(wide, 'top', 'eDP-1', 1512, 982, 2, mode(3024, 1964), 0), 185, 'the described width is in logical pixels')
assertEqual(bar.notchSpan(wide, 'top', 'eDP-1', 1890, 1228, 2, mode(3024, 1964), 0), 232, 'a fractional scale rounds the width up')
assertEqual(bar.centerBesideRight(wide, 'top', 'eDP-1', 1512, 982, 2, mode(3024, 1964), 0), false, 'a notch of known width splits the center sections')
assertEqual(bar.centerBesideRight(wide, 'top', 'eDP-1', 1280, 832, 2, mode(2560, 1664), 0), true, 'one of unknown width still moves them beside the right one')
assertEqual(bar.notchSpan(wide, 'top', 'eDP-1', 1280, 832, 2, mode(2560, 1664), 190), 190, 'a calibrated notch-width stands in for a missing one')
assertEqual(bar.centerBesideRight(wide, 'top', 'eDP-1', 1280, 832, 2, mode(2560, 1664), 190), false, 'and splits the center sections too')
assertEqual(bar.notchSpan(wide, 'top', 'DP-1', 2560, 1440, 1, mode(2560, 1440), 190), 0, 'a calibrated notch-width never reaches an external monitor')
assertEqual(bar.notchSpan(wide, 'top', 'eDP-1', 1512, 982, 2, mode(3024, 1964), 2000), 185, 'an override wider than the screen falls back to the described width')
assertEqual(bar.notchSpan(wide, 'bottom', 'eDP-1', 1512, 982, 2, mode(3024, 1964), 0), 0, 'a bottom bar has no notch to split around')

assertDeepEqual(bar.notchFit(40, 100, 40, 80, 20), { begin: true, box: true, end: true }, 'an exact fit keeps all sections')
assertDeepEqual(bar.notchFit(39, 99, 40, 80, 20), { begin: false, box: true, end: false }, 'the clock stays when only its neighbours overflow')
assertDeepEqual(bar.notchFit(40, 79, 40, 80, 20), { begin: true, box: false, end: false }, 'a crowded right side leaves the left side alone')
assertEqual(bar.pickDrawnSlot([{ ...drawn, enabled: false }, drawn]), drawn, 'a crowded copy cannot steal a panel from a visible one')
assertEqual(
  bar.pickPanelSlot([
    { slot: { ...drawn, id: 'crowded', enabled: false }, screenName: 'eDP-1', opened: false },
    { slot: { ...drawn, id: 'external' }, screenName: 'DP-1', opened: false }
  ], 'eDP-1').id,
  'external',
  'pickPanelSlot skips a crowded disabled copy on the focused screen in favour of a drawn copy'
)
assertEqual(
  bar.pickPanelSlot([
    { slot: { ...drawn, id: 'crowded-open', enabled: false }, screenName: 'eDP-1', opened: true },
    { slot: { ...drawn, id: 'external' }, screenName: 'DP-1', opened: false }
  ], 'eDP-1').id,
  'crowded-open',
  'pickPanelSlot still reaches an already open panel even if crowding later disabled its slot'
)

// A bar surface is built per monitor, so a panel hotkey has one live copy of
// the widget per screen to choose between.
const internal = { moduleName: 'omarchy.audio', visible: true, width: 28, height: 81 }
const external = { moduleName: 'omarchy.audio', visible: true, width: 28, height: 81 }
const row = (slot, screenName, opened) => ({ slot, screenName, opened: opened === true })
const copies = [row(internal, 'eDP-1'), row(external, 'DP-1')]
assertEqual(
  bar.pickPanelSlot(copies, 'DP-1'),
  external,
  'bar summons a panel on the focused monitor'
)
assertEqual(
  bar.pickPanelSlot(copies, 'eDP-1'),
  internal,
  'bar summons a panel on the focused monitor whichever one it is'
)
assertEqual(
  bar.pickPanelSlot(copies, 'HDMI-A-1'),
  internal,
  'bar falls back to any live copy when the focused monitor has no bar'
)
assertEqual(
  bar.pickPanelSlot(copies, ''),
  internal,
  'bar falls back to any live copy before the compositor reports a focused monitor'
)
assertEqual(
  bar.pickPanelSlot([row(internal, 'eDP-1', true), row(external, 'DP-1')], 'DP-1'),
  internal,
  'bar hides the panel that is open rather than the focused monitor copy'
)
assertEqual(
  bar.pickPanelSlot(
    [row(undrawn, 'DP-1'), row(drawn, 'DP-1'), row(internal, 'eDP-1')],
    'DP-1'
  ),
  drawn,
  'bar still picks the drawn slot among the focused monitor copies'
)
assertEqual(bar.pickPanelSlot([], 'DP-1'), null, 'bar reports no panel slot when there are none')
assertEqual(bar.pickPanelSlot(null, 'DP-1'), null, 'bar tolerates a missing panel slot list')

// The section list lives in Util for QML and in BarModel and TrayModel for
// plain JS; all three run the bar the same way.
const utilSource = fs.readFileSync(root + '/shell/Commons/Util.qml', 'utf8')
const utilSections = JSON.parse(utilSource.match(/readonly property var barSections: (\[[^\]]*\])/)[1])
assertDeepEqual(bar.sections, ['left', 'centerBegin', 'center', 'centerEnd', 'right', 'tray'], 'the bar runs left, centerBegin, center, centerEnd, right, with tray in the tray\'s drawer')
assertDeepEqual(utilSections, bar.sections, 'Util and BarModel list the same bar sections')
const trayModel = requireFromRoot('shell/plugins/bar/widgets/TrayModel.js')
for (const section of bar.sections)
  assert(trayModel.layoutHasWidget({ [section]: ['omarchy.dropbox'] }, 'omarchy.dropbox'), `the tray finds a widget in ${section}`)

// Panel tabbing and positional hotkeys take the center as one section.
for (const region of ['centerBegin', 'center', 'centerEnd'])
  assertDeepEqual(bar.navigationRegions(region), ['centerBegin', 'center', 'centerEnd'], `panel navigation from ${region} walks all three center sections`)
assertDeepEqual(bar.navigationRegions('left'), ['left'], 'panel navigation in the left section stays in it')
assertDeepEqual(bar.navigationRegions('right'), ['right'], 'panel navigation in the right section stays in it')

assertEqual(bar.popoutAlign('left'), 'start', 'left-section panels align to the start edge')
assertEqual(bar.popoutAlign('right'), 'end', 'right-section panels align to the end edge')
assertEqual(bar.popoutAlign('tray', 'right'), 'end', 'tray-section panels follow a right-side tray to the end edge')
assertEqual(bar.popoutAlign('tray', 'left'), 'start', 'tray-section panels follow a left-side tray to the start edge')
for (const region of ['centerBegin', 'center', 'centerEnd']) {
  assertEqual(bar.popoutAlign('tray', region), '', `tray-section panels in a ${region} tray keep icon anchoring`)
  assertEqual(bar.popoutAlign(region), '', `${region} panels keep icon anchoring`)
}

// The first and last of several widgets in the centered box grow away from
// its middle, as centerBegin's and centerEnd's do; one alone grows both ways.
assertDeepEqual([0, 1, 2].map(index => bar.slotEdge(3, index, 'center', 'end', 'start')), ['end', 'center', 'start'], 'the outer widgets of several grow away from the middle')
assertEqual(bar.slotEdge(1, 0, 'center', 'end', 'start'), 'center', 'a widget alone in the box grows both ways')
assertDeepEqual([0, 1].map(index => bar.slotEdge(2, index, 'end', '', '')), ['end', 'end'], 'a section without outer edges hands every widget its own')

// Every widget on the bar has a key it keeps wherever it moves, so each bar
// surface keeps one widget per key and hands it to whichever section shows it.
const widgetMemo = {}
const firstLayout = bar.layoutWidgets({ left: ['t.menu'], center: [{ id: 't.clock', format: 'HH:mm' }], right: [{ id: 't.audio' }] }, widgetMemo)
assertDeepEqual(Object.keys(firstLayout.sections), bar.sections, 'every section has its list of keys')
assertDeepEqual(firstLayout.keys, [...firstLayout.keys].sort(), 'the keys come in a fixed order, so a move never reorders the widgets')
assertDeepEqual(firstLayout.keys.length, 3, 'one key per entry')
const clockKey = firstLayout.sections.center[0]
assertDeepEqual(firstLayout.entries[clockKey], { id: 't.clock', format: 'HH:mm' }, 'a key\'s entry is the layout entry')
const movedLayout = bar.layoutWidgets({ left: ['t.menu', { id: 't.clock', format: 'HH:mm' }], right: [{ id: 't.audio' }] }, widgetMemo)
assertEqual(movedLayout.sections.left[1], clockKey, 'a widget moved to another section keeps its key')
assertEqual(movedLayout.entries[clockKey], firstLayout.entries[clockKey], 'and its entry object, so it hears of nothing')
assertDeepEqual(movedLayout.keys, firstLayout.keys, 'a move adds and removes no keys')
const changedLayout = bar.layoutWidgets({ left: ['t.menu'], centerEnd: [{ id: 't.clock', format: 'HH:mm:ss' }], right: [{ id: 't.audio' }] }, widgetMemo)
assertEqual(changedLayout.sections.centerEnd[0], clockKey, 'a widget moved and changed in one write keeps its key, and is updated in place')
assertDeepEqual(changedLayout.entries[clockKey], { id: 't.clock', format: 'HH:mm:ss' }, 'with its new settings')
assertEqual(changedLayout.entries[changedLayout.sections.left[0]], movedLayout.entries[movedLayout.sections.left[0]], 'an unchanged entry keeps its object')
const goneLayout = bar.layoutWidgets({ left: ['t.menu'], right: [{ id: 't.audio' }] }, widgetMemo)
assert(!goneLayout.keys.includes(clockKey), 'a widget the layout drops loses its key')
assertEqual(goneLayout.entries[clockKey], changedLayout.entries[clockKey], 'but keeps its entry for that update, so it isn\'t handed empty settings on its way out')
assertEqual(bar.layoutWidgets({ left: ['t.menu'], right: [{ id: 't.audio' }] }, widgetMemo).entries[clockKey], undefined, 'and only for that update')
const backLayout = bar.layoutWidgets({ left: ['t.menu'], center: [{ id: 't.clock', format: 'HH:mm:ss' }], right: [{ id: 't.audio' }] }, widgetMemo)
assert(backLayout.sections.center[0] !== clockKey, 'a widget added again is a new widget')

// The tray's drawer section reaches half the bar's thickness past either end,
// so an empty one is hit across the thickness, and the stretch only grows as
// room opens in the section from either end.
assertDeepEqual(bar.sectionDropZone({ x: 700, y: 3, width: 0, height: 20 }, 26, false), { x: 687, y: 3, width: 26, height: 20 }, 'an empty tray section is hit across the bar\'s thickness')
assertDeepEqual(bar.sectionDropZone({ x: 4, y: 300, width: 20, height: 30 }, 28, true), { x: 4, y: 286, width: 20, height: 58 }, 'a vertical bar reaches past the section along y')
const sectionZone = bar.sectionDropZone({ x: 700, y: 0, width: 0, height: 26 }, 26, false)
const grownLeft = bar.sectionDropZone({ x: 670, y: 0, width: 30, height: 26 }, 26, false)
const grownRight = bar.sectionDropZone({ x: 700, y: 0, width: 30, height: 26 }, 26, false)
for (const grown of [grownLeft, grownRight])
  assert(grown.x <= sectionZone.x && grown.x + grown.width >= sectionZone.x + sectionZone.width, 'room opening in the section, from either end, keeps the stretch it reached before')
const menuSlot = { id: 'menu' }
const indicatorsSlot = { id: 'indicators' }
const boxClock = { id: 'clock' }
const weatherSlot = { id: 'weather' }
const dropRow = (slot, region, x, width) => ({ slot, region, x, y: 0, width, height: 26 })
const trayRows = [dropRow(weatherSlot, 'tray', 660, 40), dropRow(menuSlot, 'right', 740, 30)]
assertEqual(bar.traySectionDropTarget(trayRows, null, { x: 680 }, false), null, 'no tray section, no drop in it')
assertEqual(bar.traySectionDropTarget(trayRows, bar.sectionDropZone({ x: 660, y: 0, width: 40, height: 26 }, 26, false), { x: 720 }, false), null, 'off the section, its widgets are out of reach')
assertDeepEqual(bar.traySectionDropTarget(trayRows, bar.sectionDropZone({ x: 660, y: 0, width: 40, height: 26 }, 26, false), { x: 690 }, false), { slot: weatherSlot, after: true }, 'over the section, a drop lands among its widgets')
assertDeepEqual(bar.traySectionDropTarget([trayRows[1]], sectionZone, { x: 708 }, false), { region: 'tray', after: true }, 'over an empty section, a drop lands in it')
const besideTray = { id: 'beside' }
assertDeepEqual(bar.traySectionDropTarget([trayRows[1], dropRow(besideTray, 'right', 705, 30)], sectionZone, { x: 708 }, false, besideTray), { slot: besideTray, after: false }, 'over the dragged widget\'s own room, it goes back')
// The tray's own ends stay where a drop lands beside the tray, even where its
// section reaches them with no pinned icons between: here the tray alone in
// centerEnd, hanging off the center box, with its section first.
const trayAtBox = { id: 'tray' }
const elsewhen = { id: 'elsewhen' }
const inSection = { id: 'indicators' }
const boxRow = dropRow(elsewhen, 'center', 300, 100)
const trayRow = dropRow(trayAtBox, 'centerEnd', 400, 120)
const trayAtBoxZone = bar.sectionDropZone({ x: 400, y: 0, width: 80, height: 26 }, 26, false, { x: 400, y: 0, width: 120, height: 26 })
const dropAt = x => bar.traySectionDropTarget([boxRow, trayRow, dropRow(inSection, 'tray', 400, 80)], trayAtBoxZone, { x }, false) ||
  bar.centerDropTarget([boxRow, trayRow], { x: 300, y: 0, width: 100, height: 26 }, { x }, false)
assertDeepEqual(dropAt(405), { slot: trayAtBox, after: false }, 'just past the center box, a drop lands before a tray whose section comes first')
assertDeepEqual(dropAt(395), { slot: elsewhen, after: true }, 'over the end of the box, a drop still lands in the box')
assertDeepEqual(dropAt(425), { slot: inSection, after: false }, 'further in, a drop goes into the tray section')
assertDeepEqual(bar.sectionDropZone({ x: 480, y: 0, width: 40, height: 26 }, 26, false, { x: 400, y: 0, width: 120, height: 26 }), { x: 467, y: 0, width: 40, height: 26 }, 'a section that ends the tray stops short of its end, so a drop there lands after the tray')
assertDeepEqual(bar.sectionDropZone({ x: 400, y: 0, width: 0, height: 26 }, 26, false, { x: 400, y: 0, width: 120, height: 26 }), { x: 413, y: 0, width: 26, height: 26 }, 'an empty section at the tray\'s start is hit across the bar\'s thickness, inward')
assertDeepEqual(bar.sectionDropZone({ x: 400, y: 0, width: 0, height: 26 }, 26, false, { x: 400, y: 0, width: 40, height: 26 }), { x: 413, y: 0, width: 14, height: 26 }, 'in a tray too short for both, the tray\'s ends still come first')
assertDeepEqual(bar.sectionDropZone({ x: 4, y: 300, width: 20, height: 30 }, 28, true, { x: 0, y: 260, width: 28, height: 120 }), { x: 4, y: 286, width: 20, height: 58 }, 'a section well inside the tray reaches past it by half the bar\'s thickness as before')

// Two entries with one id keep their own widgets: by their settings first,
// then in order.
const dupeMemo = {}
const dupes = bar.layoutWidgets({ centerBegin: [{ id: 'omarchy.indicators', items: ['Dnd'] }], right: [{ id: 'omarchy.indicators', items: ['NightLight'] }] }, dupeMemo)
const dnd = dupes.sections.centerBegin[0]
const night = dupes.sections.right[0]
assert(dnd !== night, 'repeated widgets get keys of their own')
const dupesMoved = bar.layoutWidgets({ left: [{ id: 'omarchy.indicators', items: ['NightLight'] }], centerBegin: [{ id: 'omarchy.indicators', items: ['Dnd'] }] }, dupeMemo)
assertEqual(dupesMoved.sections.left[0], night, 'one of two entries with one id moved past the other keeps its own widget')
assertEqual(dupesMoved.sections.centerBegin[0], dnd, 'as does the other')
const dupesChanged = bar.layoutWidgets({ left: [{ id: 'omarchy.indicators', items: ['NightLight'] }], centerBegin: [{ id: 'omarchy.indicators', items: ['Dnd', 'Reminder'] }] }, dupeMemo)
assertDeepEqual([dupesChanged.sections.left[0], dupesChanged.sections.centerBegin[0]], [night, dnd], 'the one whose settings changed takes the widget its id has left over')
// One of two entries with one id changing, or going, leaves the other with
// its own widget, in its own section.
const pairMemo = {}
const pair = bar.layoutWidgets({ left: [{ id: 't.b', tag: 'x' }, 't.menu'], right: ['t.a', { id: 't.b', tag: 'y' }] }, pairMemo)
const pairChanged = bar.layoutWidgets({ left: [{ id: 't.b', tag: 'y' }, 't.menu'], right: ['t.a', { id: 't.b', tag: 'y' }] }, pairMemo)
assertDeepEqual([pairChanged.sections.left[0], pairChanged.sections.right[1]], [pair.sections.left[0], pair.sections.right[1]], 'an entry changed to match its twin in another section keeps its own widget')
const both = bar.layoutWidgets({ right: [{ id: 't.b', tag: 'x' }, { id: 't.b', tag: 'y' }] }, {})
const bothMemo = {}
bar.layoutWidgets({ right: [{ id: 't.b', tag: 'x' }, { id: 't.b', tag: 'y' }] }, bothMemo)
const bothMoved = bar.layoutWidgets({ left: [{ id: 't.b', tag: 'y' }, { id: 't.b', tag: 'x' }] }, bothMemo)
assertDeepEqual(bothMoved.sections.left.map(key => bothMoved.entries[key].tag + ':' + key), ['y:' + both.sections.right[1], 'x:' + both.sections.right[0]], 'two entries with one id moved to another section, and reordered, each keep their own widget')
const pairGone = bar.layoutWidgets({ left: ['t.menu'], right: ['t.a', { id: 't.b', tag: 'z' }] }, pairMemo)
assertEqual(pairGone.sections.right[1], pair.sections.right[1], 'with its twin gone, a changed entry keeps its own widget rather than the one going')
// Ids are anything a layout says.
const protoMemo = {}
for (const id of ['constructor', 'hasOwnProperty', 'toString', '__proto__']) {
  bar.layoutWidgets({ right: [{ id }] }, protoMemo)
  const twice = bar.layoutWidgets({ right: [{ id }, { id, w: 2 }] }, protoMemo)
  assertEqual(twice.sections.right.length, 2, `a widget with the id ${id} is just a widget`)
}
const twinMemo = {}
const twinsBefore = bar.layoutWidgets({ right: ['t.ind', 't.ind', 't.ind'] }, twinMemo).sections.right
const twinsAfter = bar.layoutWidgets({ right: [{ id: 't.ind', items: ['Dnd'] }, 't.ind', 't.ind'] }, twinMemo).sections.right
assertDeepEqual(twinsAfter, twinsBefore, 'one of three identical entries changing leaves every widget in its place')
const customTwinMemo = {}
const customBefore = bar.layoutWidgets({ right: [{ id: 'local.x', exec: 'date' }, { id: 'local.x', exec: 'date' }, { id: 'local.x', exec: 'date' }] }, customTwinMemo).sections.right
const customAfter = bar.layoutWidgets({ right: [{ id: 'local.x', exec: 'uptime' }, { id: 'local.x', exec: 'date' }, { id: 'local.x', exec: 'date' }] }, customTwinMemo).sections.right
assert(!customBefore.includes(customAfter[0]) && customAfter[1] === customBefore[1] && customAfter[2] === customBefore[2], 'a changed custom module among identical ones is rebuilt in its place, and the others stay put')
const sameMemo = {}
const twins = bar.layoutWidgets({ right: ['t.a', 't.a'] }, sameMemo)
assertDeepEqual(bar.layoutWidgets({ right: ['t.a', 't.a'] }, sameMemo).sections.right, twins.sections.right, 'identical entries keep their keys in order')

// One of two entries with one id changed to match the other keeps its own
// widget, as does the other.
const matchMemo = {}
const matchBefore = bar.layoutWidgets({ right: [{ id: 't.clock', format: 'A' }, { id: 't.clock', format: 'B' }] }, matchMemo).sections.right
assertDeepEqual(bar.layoutWidgets({ right: [{ id: 't.clock', format: 'B' }, { id: 't.clock', format: 'B' }] }, matchMemo).sections.right, matchBefore, 'an entry changed to match its twin keeps its own widget')

// A move the bar writes itself says which widget went where, so each of two
// widgets alike in every way keeps its own instance: the dragged one where it
// lands, the other where it was.
const dragMemo = {}
const dragFrom = bar.layoutWidgets({ left: ['t.menu'], right: ['t.a', 't.ind', 't.c', 't.ind'] }, dragMemo).sections
const [firstInd, secondInd] = [dragFrom.right[1], dragFrom.right[3]]
dragMemo.expected = { left: [dragFrom.left[0], firstInd], right: [dragFrom.right[0], dragFrom.right[2], secondInd] }
const dragTo = bar.layoutWidgets({ left: ['t.menu', 't.ind'], right: ['t.a', 't.c', 't.ind'] }, dragMemo).sections
assertEqual(dragTo.left[1], firstInd, 'the first of two identical widgets dragged to another section takes its own instance with it')
assertEqual(dragTo.right[2], secondInd, 'and the other keeps its own where it was')
assertEqual(dragMemo.expected, null, 'the bar\'s word on a move holds for that write alone')
dragMemo.expected = { left: [dragTo.left[0]], right: [secondInd, dragTo.right[0], dragTo.right[1], firstInd] }
const dragBack = bar.layoutWidgets({ left: ['t.menu'], right: ['t.ind', 't.a', 't.c', 't.ind'] }, dragMemo).sections
assertDeepEqual([dragBack.right[0], dragBack.right[3]], [secondInd, firstInd], 'one of two identical widgets dragged past the other within a section keeps its own instance')
dragMemo.expected = { left: [dragBack.right[1]], right: [] }
const notAsSaid = bar.layoutWidgets({ left: ['t.menu'], right: ['t.ind', 't.a', 't.c', 't.ind'] }, dragMemo).sections
assertDeepEqual(notAsSaid, dragBack, 'a layout that isn\'t the one the bar expected is matched by its entries, as one written from elsewhere')

const sortedMemo = {}
const unsorted = bar.layoutWidgets({ right: [{ id: 'local.status', exec: 'date', interval: 5 }] }, sortedMemo)
const resorted = bar.layoutWidgets({ right: [{ exec: 'date', id: 'local.status', interval: 5 }] }, sortedMemo)
assertEqual(resorted.sections.right[0], unsorted.sections.right[0], 'an entry written back with its keys sorted keeps its widget')
assertEqual(resorted.entries[resorted.sections.right[0]], unsorted.entries[unsorted.sections.right[0]], 'and its entry object')
const customKey = resorted.sections.right[0]
assert(bar.layoutWidgets({ right: [{ id: 'local.status', exec: 'uptime', interval: 5 }] }, sortedMemo).sections.right[0] !== customKey, 'a custom module, which reads its entry directly, gets a new widget when its entry changes')
const turnMemo = {}
const plain = bar.layoutWidgets({ right: [{ id: 'local.x' }] }, turnMemo).sections.right[0]
const turned = bar.layoutWidgets({ right: [{ id: 'local.x', exec: 'date' }] }, turnMemo).sections.right[0]
assert(turned !== plain, 'an entry that becomes a custom module gets a new widget')
assert(bar.layoutWidgets({ right: [{ id: 'local.x' }] }, turnMemo).sections.right[0] !== turned, 'as does a custom module that stops being one')

// A section's rows hold just their keys, so a row is the same object for as
// long as it is shown, and the model only adds, moves and removes rows.
const rowMemo = {}
const firstRows = bar.sectionRows(['a#1', 'b#2'], [], rowMemo)
assertDeepEqual(firstRows, [{ key: 'a#1', kind: 'widget' }, { key: 'b#2', kind: 'widget' }], 'a widget\'s row is its key')
const reordered = bar.sectionRows(['b#2', 'a#1'], [], rowMemo)
assert(reordered[0] === firstRows[1] && reordered[1] === firstRows[0], 'reordered rows are the very same objects')
assert(bar.sectionRows(['a#1', 'b#2', 'c#3'], [], rowMemo)[0] === firstRows[0], 'a row added beside others leaves theirs alone')
assertDeepEqual(
  bar.sectionRows(['a#1', 'b#2'], [2, 1], {}).map(row => row.kind + ':' + (row.place === undefined ? row.key : row.place)),
  ['widget:a#1', 'spacer:1', 'widget:b#2', 'spacer:2'],
  'a spacer sits before the widget at its index, or past the last'
)
assertDeepEqual(
  bar.sectionRows([], [0], {}).map(row => row.key),
  ['room:0'],
  'an empty section holds just the spacer'
)

// A layout places items on whole pixels, so the places get whole lengths
// that add up to the rounded room, however it is split between them.
for (const extent of [29, 30, 47]) {
  for (const shares of [{ 0: 1 }, { 0: 0.5, 3: 0.5 }, { 0: 0.33, 1: 0.33, 2: 0.34 }, { 1: 0.71, 2: 0.29 }, { 0: 0.05, 2: 0.15, 4: 0.8 }]) {
    const lengths = bar.roomLengths(extent, shares)
    assertEqual(Object.values(lengths).reduce((sum, length) => sum + length, 0), extent, `the places add up to the whole ${extent}px room for ${JSON.stringify(shares)}`)
    assert(Object.values(lengths).every(length => Number.isInteger(length)), 'every place is a whole number of pixels')
  }
}
assertDeepEqual(bar.roomLengths(40, { 2: 0.5 }), { 2: 20 }, 'a half open room is half as long')

assertEqual(bar.moduleString({ id: 'custom', label: 42 }, 'label', 'fallback'), '42', 'bar stringifies module settings')

assertEqual(bar.expandPath('~/module.qml', '/home/dhh'), '/home/dhh/module.qml', 'bar expands tilde paths')
assertEqual(bar.expandPath('$HOME/module.qml', '/home/dhh'), '/home/dhh/module.qml', 'bar expands HOME paths')
assert(bar.customModuleSafeName('local.weather'), 'bar accepts safe custom module names')
assert(!bar.customModuleSafeName('../escape'), 'bar rejects path traversal custom module names')
assertEqual(bar.customModuleType({ id: 'custom', exec: 'date' }), 'command', 'bar infers command custom modules')
assertEqual(bar.customModuleType({ id: 'custom', source: '~/Custom.qml' }), 'qml', 'bar infers qml custom modules')
assertEqual(
  bar.customModulePath({ id: 'local.weather' }, '/home/dhh', '/home/dhh/.config/omarchy'),
  '/home/dhh/.config/omarchy/bar/modules/local.weather.qml',
  'bar builds default custom module paths'
)

const config = require('./shell/Config.js')
const defaults = require('./default/settings.json')
const layout = config.normalize(defaults).layout
assertEqual(layout.left[0].id, 'omarchy.launcher', 'launcher is available on an empty desktop')
const trayEntry = layout.right.find(w => w.id === 'omarchy.tray')
trayEntry.pinned = ['test-app']
config.place(layout, 'omarchy.tray', 'center')
assertEqual(layout.right.includes(trayEntry), false, 'moving a widget removes its old slot')
assertDeepEqual(layout.center.at(-1).pinned, ['test-app'], 'moving the tray keeps pinned apps')
const entries = [
  { id: 'hidden', name: 'Editor', noDisplay: true },
  { id: 'text', name: 'Text editor', keywords: ['программирование'] },
  { id: 'code', name: 'Editor Pro' }
]
assertDeepEqual(config.rank(entries, 'editor', ['text']).map(e => e.id), ['code','text'], 'prefix matches win and hidden apps stay hidden')
assertEqual(config.rank(entries, 'ПРОГ text', [])[0].id, 'text', 'search combines keywords and localized text')
assertDeepEqual(config.rank(entries, 'shutdown', []), [], 'search does not insert system commands')
assertDeepEqual(config.remember(['text','code'], 'code'), ['code','text'], 'history moves an app to the front without duplicates')

assert(config.distroIcon('ID="nixos"\nID_LIKE=arch') === "", "prefer distro over family")
assert(config.distroIcon('ID=derivative\nID_LIKE="linux arch"') === "", "recognize Arch derivatives")
assert(config.distroIcon("ID=void") === "", "recognize Void Linux")
assert(config.distroIcon("BUILD_ID=arch") === "◈", "ignore unrelated release fields")

const ordered = { left: [{id:"a", size:3},{id:"b"},{id:"c"}], center: [], right: [{id:"d"}] }
config.place(ordered,"a","left",3)
assert(ordered.left.map(e => e.id).join("") === "bca", "move downward past previous position")
config.place(ordered,"a","right",0)
assert(ordered.left.length === 2 && ordered.right[0].size === 3, "insert before first widget without losing settings")
config.place(ordered,"d","right",0)
assert(ordered.right.map(e => e.id).join("") === "da", "move upward within a section")

assert(new Set([0, .1, .3, .6, .9].map(config.wifiIcon)).size === 5, "Wi-Fi signal uses distinct levels including unknown")
assert(config.wifiIcon(.25) !== config.wifiIcon(.26) && config.wifiIcon(2) === config.wifiIcon(1), "Wi-Fi threshold and upper bound")
assert(config.nowPlaying({trackArtist:"Player", trackTitle:"Song"}) === "Player — Song", "include artist and track")
assert(config.nowPlaying({trackArtist:"Player", trackTitle:"Player — Song"}) === "Player — Song", "avoid repeating the artist")

assertDeepEqual(bar.moduleSpans([
  {key:"a",length:30,joinPrevious:true}, {key:"b",length:0,joinPrevious:true},
  {key:"c",length:24,joinPrevious:true}, {key:"d",length:0},
  {key:"e",length:18,joinPrevious:true}, {key:"f",length:40}
]), {a:54,e:18,f:40}, "merge visible neighbors and preserve boundaries when a group leader disappears")
