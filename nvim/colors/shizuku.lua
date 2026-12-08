-- Shizuku — dawn-sky palette shared with the Quickshell / Hyprland rice.
-- Background is left transparent so kitty's blur shows through; floats are solid.

vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then vim.cmd("syntax reset") end

local c = {
  bg        = "#20202F",
  bg_dark   = "#1A1A27",
  surface   = "#363849",
  surface2  = "#2A2A3C",
  border    = "#4D4F63",
  border2   = "#6F7288",
  fg        = "#E9CDB0",
  fg_dim    = "#C5B8AB",
  muted     = "#9E8C9C",
  comment   = "#7E7486",
  peach     = "#E2AAA1",
  peach_hi  = "#EBBDA5",
  cream     = "#E9CDB0",
  mauve     = "#B49CB4",
  slate     = "#7A8CA8",
  blue      = "#93A6C4",
  sage      = "#90A89C",
  teal      = "#8AA0A0",
  rose      = "#C08080",
  gold      = "#D8B98A",
  none      = "NONE",
}

-- follow the wallpaper: quickshell/scripts/wallpaper.py writes ~/.cache/shizuku/theme.json
do
  local f = io.open(vim.fn.expand("~/.cache/shizuku/theme.json"), "r")
  if f then
    local ok, t = pcall(vim.json.decode, f:read("*a"))
    f:close()
    local w = ok and t and t.colors
    if w then
      c.bg, c.surface, c.surface2 = w.bg, w.surface, w.surfaceAlt
      c.border, c.border2 = w.border, w.borderMid
      c.fg, c.fg_dim, c.muted = w.fg, w.fgDim, w.muted
      c.peach, c.peach_hi, c.cream = w.peach, w.peachHi, w.cream
      c.slate, c.mauve = w.slateBlue, w.slateBlue
      c.sage, c.teal, c.rose = w.sage, w.teal, w.rose
      c.gold = w.gold or c.gold
      c.dynamic = true
      c.light = t.mode == "light"
    end
  end
end

local function blend(fg, bg, a)
  local function ch(hex, i) return tonumber(hex:sub(i, i + 1), 16) end
  local out = "#"
  for _, i in ipairs({ 2, 4, 6 }) do
    out = out .. string.format("%02X", math.floor(ch(fg, i) * a + ch(bg, i) * (1 - a) + 0.5))
  end
  return out
end

-- set 'background' before claiming the colorscheme name, so changing it doesn't re-source this file
vim.o.background = c.light and "light" or "dark"
vim.g.colors_name = "shizuku"

if c.dynamic then
  c.comment = blend(c.muted, c.bg, 0.8)
  c.blue = blend(c.slate, c.cream, 0.55)
  c.bg_dark = blend(c.bg, "#000000", c.light and 0.94 or 0.8)
end

local hl = {
  -- editor
  Normal          = { fg = c.fg, bg = c.none },
  NormalNC        = { fg = c.fg, bg = c.none },
  NormalFloat     = { fg = c.fg, bg = c.surface2 },
  FloatBorder     = { fg = c.border2, bg = c.surface2 },
  FloatTitle      = { fg = c.bg, bg = c.peach, bold = true },
  WinSeparator    = { fg = c.border },
  Cursor          = { fg = c.bg, bg = c.peach },
  CursorLine      = { bg = blend(c.surface, c.bg, 0.55) },
  CursorLineNr    = { fg = c.peach, bold = true },
  LineNr          = { fg = c.border2 },
  SignColumn      = { bg = c.none },
  FoldColumn      = { fg = c.border2, bg = c.none },
  Folded          = { fg = c.muted, bg = c.surface2 },
  ColorColumn     = { bg = c.surface2 },
  EndOfBuffer     = { fg = c.bg },
  NonText         = { fg = c.border },
  Whitespace      = { fg = c.border },
  SpecialKey      = { fg = c.border2 },
  Visual          = { bg = blend(c.peach, c.bg, 0.25) },
  Search          = { fg = c.bg, bg = c.cream },
  IncSearch       = { fg = c.bg, bg = c.peach },
  CurSearch       = { fg = c.bg, bg = c.peach, bold = true },
  Substitute      = { fg = c.bg, bg = c.rose },
  MatchParen      = { fg = c.peach_hi, bg = c.surface, bold = true },
  Pmenu           = { fg = c.fg_dim, bg = c.surface2 },
  PmenuSel        = { fg = c.bg, bg = c.peach, bold = true },
  PmenuSbar       = { bg = c.surface2 },
  PmenuThumb      = { bg = c.border2 },
  StatusLine      = { fg = c.fg_dim, bg = c.none },
  StatusLineNC    = { fg = c.muted, bg = c.none },
  TabLine         = { fg = c.muted, bg = c.surface2 },
  TabLineSel      = { fg = c.bg, bg = c.peach },
  TabLineFill     = { bg = c.none },
  WinBar          = { fg = c.fg_dim },
  Title           = { fg = c.peach, bold = true },
  Directory       = { fg = c.slate },
  ModeMsg         = { fg = c.fg_dim },
  MoreMsg         = { fg = c.sage },
  Question        = { fg = c.sage },
  ErrorMsg        = { fg = c.rose },
  WarningMsg      = { fg = c.gold },
  QuickFixLine    = { bg = c.surface },
  SpellBad        = { sp = c.rose, undercurl = true },
  SpellCap        = { sp = c.gold, undercurl = true },
  DiffAdd         = { bg = blend(c.sage, c.bg, 0.2) },
  DiffChange      = { bg = blend(c.slate, c.bg, 0.2) },
  DiffDelete      = { bg = blend(c.rose, c.bg, 0.2) },
  DiffText        = { bg = blend(c.slate, c.bg, 0.4) },

  -- syntax
  Comment         = { fg = c.comment, italic = true },
  Constant        = { fg = c.gold },
  String          = { fg = c.sage },
  Character       = { fg = c.sage },
  Number          = { fg = c.gold },
  Boolean         = { fg = c.gold, bold = true },
  Float           = { fg = c.gold },
  Identifier      = { fg = c.fg },
  Function        = { fg = c.peach },
  Statement       = { fg = c.mauve },
  Conditional     = { fg = c.mauve },
  Repeat          = { fg = c.mauve },
  Label           = { fg = c.mauve },
  Operator        = { fg = c.fg_dim },
  Keyword         = { fg = c.mauve, italic = true },
  Exception       = { fg = c.rose },
  PreProc         = { fg = c.teal },
  Include         = { fg = c.teal },
  Define          = { fg = c.teal },
  Macro           = { fg = c.teal },
  Type            = { fg = c.blue },
  StorageClass    = { fg = c.mauve },
  Structure       = { fg = c.blue },
  Typedef         = { fg = c.blue },
  Special         = { fg = c.peach_hi },
  SpecialChar     = { fg = c.peach_hi },
  Delimiter       = { fg = c.muted },
  Tag             = { fg = c.peach },
  Underlined      = { underline = true },
  Error           = { fg = c.rose },
  Todo            = { fg = c.bg, bg = c.gold, bold = true },

  -- treesitter
  ["@variable"]           = { fg = c.fg },
  ["@variable.builtin"]   = { fg = c.rose, italic = true },
  ["@variable.parameter"] = { fg = c.fg_dim, italic = true },
  ["@variable.member"]    = { fg = c.cream },
  ["@property"]           = { fg = c.cream },
  ["@constant.builtin"]   = { fg = c.gold, bold = true },
  ["@module"]             = { fg = c.teal },
  ["@string.escape"]      = { fg = c.peach_hi },
  ["@string.regexp"]      = { fg = c.peach_hi },
  ["@function.builtin"]   = { fg = c.peach_hi },
  ["@function.method"]    = { fg = c.peach },
  ["@constructor"]        = { fg = c.blue },
  ["@keyword.return"]     = { fg = c.rose, italic = true },
  ["@keyword.function"]   = { fg = c.mauve, italic = true },
  ["@punctuation"]        = { fg = c.muted },
  ["@tag"]                = { fg = c.peach },
  ["@tag.attribute"]      = { fg = c.cream, italic = true },
  ["@tag.delimiter"]      = { fg = c.muted },
  ["@markup.heading"]     = { fg = c.peach, bold = true },
  ["@markup.link"]        = { fg = c.slate, underline = true },
  ["@markup.raw"]         = { fg = c.sage },
  ["@markup.strong"]      = { bold = true },
  ["@markup.italic"]      = { italic = true },

  -- lsp / diagnostics
  ["@lsp.type.parameter"] = { link = "@variable.parameter" },
  ["@lsp.type.property"]  = { link = "@property" },
  LspReferenceText        = { bg = c.surface },
  LspReferenceRead        = { bg = c.surface },
  LspReferenceWrite       = { bg = c.surface, underline = true },
  LspInlayHint            = { fg = c.border2, italic = true },
  DiagnosticError         = { fg = c.rose },
  DiagnosticWarn          = { fg = c.gold },
  DiagnosticInfo          = { fg = c.slate },
  DiagnosticHint          = { fg = c.teal },
  DiagnosticOk            = { fg = c.sage },
  DiagnosticVirtualTextError = { fg = c.rose, bg = blend(c.rose, c.bg, 0.1) },
  DiagnosticVirtualTextWarn  = { fg = c.gold, bg = blend(c.gold, c.bg, 0.1) },
  DiagnosticVirtualTextInfo  = { fg = c.slate, bg = blend(c.slate, c.bg, 0.1) },
  DiagnosticVirtualTextHint  = { fg = c.teal, bg = blend(c.teal, c.bg, 0.1) },
  DiagnosticUnderlineError   = { sp = c.rose, undercurl = true },
  DiagnosticUnderlineWarn    = { sp = c.gold, undercurl = true },
  DiagnosticUnderlineInfo    = { sp = c.slate, undercurl = true },
  DiagnosticUnderlineHint    = { sp = c.teal, undercurl = true },

  -- git
  Added   = { fg = c.sage },
  Changed = { fg = c.slate },
  Removed = { fg = c.rose },
  GitSignsAdd    = { fg = c.sage },
  GitSignsChange = { fg = c.slate },
  GitSignsDelete = { fg = c.rose },

  -- snacks (picker, dashboard, notifier, indent)
  SnacksPickerMatch       = { fg = c.peach, bold = true },
  SnacksPickerDir         = { fg = c.muted },
  SnacksPickerTitle       = { link = "FloatTitle" },
  SnacksPickerPrompt      = { fg = c.peach },
  SnacksIndent            = { fg = blend(c.border, c.bg, 0.6) },
  SnacksIndentScope       = { fg = c.peach },
  SnacksDashboardHeader   = { fg = c.peach },
  SnacksDashboardIcon     = { fg = c.cream },
  SnacksDashboardKey      = { fg = c.peach, bold = true },
  SnacksDashboardDesc     = { fg = c.fg_dim },
  SnacksDashboardFooter   = { fg = c.muted, italic = true },

  -- blink.cmp
  BlinkCmpMenu            = { link = "Pmenu" },
  BlinkCmpMenuBorder      = { link = "FloatBorder" },
  BlinkCmpMenuSelection   = { bg = c.surface, bold = true },
  BlinkCmpLabelMatch      = { fg = c.peach, bold = true },
  BlinkCmpKind            = { fg = c.cream },
  BlinkCmpDoc             = { link = "NormalFloat" },
  BlinkCmpDocBorder       = { link = "FloatBorder" },

  -- which-key / flash / mini
  WhichKey          = { fg = c.peach },
  WhichKeyGroup     = { fg = c.slate },
  WhichKeyDesc      = { fg = c.fg_dim },
  WhichKeySeparator = { fg = c.border2 },
  FlashLabel        = { fg = c.bg, bg = c.rose, bold = true },
  FlashMatch        = { fg = c.cream, bg = c.surface },
  MiniIconsAzure    = { fg = c.blue },
  MiniIconsBlue     = { fg = c.slate },
  MiniIconsCyan     = { fg = c.teal },
  MiniIconsGreen    = { fg = c.sage },
  MiniIconsGrey     = { fg = c.muted },
  MiniIconsOrange   = { fg = c.peach },
  MiniIconsPurple   = { fg = c.mauve },
  MiniIconsRed      = { fg = c.rose },
  MiniIconsYellow   = { fg = c.gold },
  OilDir            = { fg = c.slate, bold = true },
}

for group, spec in pairs(hl) do vim.api.nvim_set_hl(0, group, spec) end

-- terminal colours inside :terminal
local term = { c.surface, c.rose, c.sage, c.gold, c.slate, c.mauve, c.teal, c.fg_dim,
               c.border2, c.peach, c.sage, c.cream, c.blue, c.mauve, c.teal, c.fg }
for i, col in ipairs(term) do vim.g["terminal_color_" .. (i - 1)] = col end

-- shared with lualine
package.loaded["shizuku.palette"] = c
