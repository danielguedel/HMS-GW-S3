-- pandoc filter for docs/build/build-pdf.sh: GitHub alerts (> [!TIP],
-- > [!WARNING], ...) become callout boxes of the Typst template. A bold
-- start of the first paragraph becomes the box's label; without it the
-- label is the alert type (Tip, Warning, ...).
local kinds = { note = true, tip = true, important = true, warning = true, caution = true }

function Div(el)
  local kind = el.classes[1]
  if not kinds[kind] then return nil end
  local blocks = el.content
  local label = pandoc.utils.stringify(blocks[1])
  table.remove(blocks, 1) -- the title div pandoc adds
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
