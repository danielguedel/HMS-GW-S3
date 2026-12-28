-- pandoc filter for docs/build/build-pdf.sh (skill docs-pdf): GitHub alerts
-- (> [!TIP], > [!WARNING], ...) become callout boxes of the Typst template.
-- A bold start of the first paragraph becomes the box's label; without it the
-- label is the alert type in the document language (metadata doc-lang).
local kinds = { note = true, tip = true, important = true, warning = true, caution = true }
local names = {
  de = { note = "Hinweis", tip = "Tipp", important = "Wichtig", warning = "Warnung", caution = "Vorsicht" },
  en = { note = "Note", tip = "Tip", important = "Important", warning = "Warning", caution = "Caution" },
}
local lang = "en"

local function callout(el)
  local kind = el.classes[1]
  if not kinds[kind] then return nil end
  local blocks = el.content
  table.remove(blocks, 1) -- the title div pandoc adds
  local label = (names[lang] or names.en)[kind]
  local first = blocks[1]
  if first and first.t == "Para" and first.content[1] and first.content[1].t == "Strong" then
    label = pandoc.utils.stringify(first.content[1])
    first.content:remove(1)
    if first.content[1] and first.content[1].t == "Space" then first.content:remove(1) end
  end
  label = label:gsub("\\", "\\\\"):gsub('"', '\\"')
  local out = { pandoc.RawBlock("typst", '#callout("' .. kind .. '", "' .. label .. '")[') }
  for _, b in ipairs(blocks) do out[#out + 1] = b end
  out[#out + 1] = pandoc.RawBlock("typst", "]")
  return out
end

return {
  { Meta = function(m) if m["doc-lang"] then lang = pandoc.utils.stringify(m["doc-lang"]) end end },
  { Div = callout },
}
