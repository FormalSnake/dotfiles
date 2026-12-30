-- One scheme in two renderings of the terminal's own palette. With vim.g.terminal_palette set
-- (config/term.lua asked the terminal) it is truecolor, and the panel shades are mixed from that
-- palette's background and foreground. Without it, every colour is an ANSI index that the
-- outermost terminal resolves, and panels fall back to borders and reverse video.
vim.cmd.highlight("clear")
vim.g.colors_name = "terminal"

local P = vim.o.termguicolors and vim.g.terminal_palette or nil
local black, red, green, yellow, blue, magenta, cyan = 0, 1, 2, 3, 4, 5, 6
local dim, faint = 7, 8 -- secondary text, borders and gutters
-- Mixed in truecolor; the bright slots are not brighter in every palette.
local orange, azure = "orange", "azure"
local ansi_of = { orange = 3, azure = 4 }

local shades = {}
if P then
  local function rgb(h)
    return tonumber(h:sub(2, 3), 16), tonumber(h:sub(4, 5), 16), tonumber(h:sub(6, 7), 16)
  end
  local function mix(a, b, t)
    local ar, ag, ab = rgb(a)
    local br, bg, bb = rgb(b)
    local function ch(x, y)
      return math.floor(x + (y - x) * t + 0.5)
    end
    return ("#%02x%02x%02x"):format(ch(ar, br), ch(ag, bg), ch(ab, bb))
  end
  local dark = vim.o.background == "dark"
  local r, g, b = rgb(P.bg)
  -- A background that is already near black has no room below it, so panels step up instead.
  local pit = dark and (r + g + b) / 3 < 28
  local lift = pit and 0.035 or 0
  shades = {
    fg = P.fg,
    bg = P.bg,
    sunken = pit and mix(P.bg, P.fg, 0.035) or mix(P.bg, "#000000", dark and 0.22 or 0.045),
    raised = mix(P.bg, P.fg, 0.055 + lift),
    raised2 = mix(P.bg, P.fg, 0.11 + lift),
    line = mix(P.bg, P.fg, 0.15),
    selection = mix(P.bg, P.fg, 0.2),
    grey = mix(P.bg, P.fg, 0.32),
    muted = mix(P.bg, P.fg, 0.5),
    add = mix(P.bg, P["2"], 0.18),
    delete = mix(P.bg, P["1"], 0.18),
    change = mix(P.bg, P["3"], 0.14),
    text = mix(P.bg, P["3"], 0.32),
    orange = mix(P["3"], P["1"], 0.45),
    azure = mix(P["4"], P["6"], 0.5),
  }
end

local function color(v)
  if v == nil then
    return nil
  end
  if type(v) == "number" then
    return P and P[tostring(v)] or v
  end
  return shades[v] or (not P and ansi_of[v]) or nil
end

-- A spec is { fg =, bg =, "bold", ... }. Numbers are ANSI slots, strings name a shade and only
-- exist in truecolor. `ansi` replaces the whole spec when there is no palette.
local function hl(group, spec)
  if type(spec) == "string" then
    vim.api.nvim_set_hl(0, group, { link = spec })
    return
  end
  if not P and spec.ansi then
    spec = spec.ansi
  end
  local out, attrs = {}, {}
  for _, a in ipairs(spec) do
    attrs[a] = true
  end
  if P then
    out = attrs
    out.fg, out.bg, out.sp = color(spec.fg), color(spec.bg), color(spec.sp)
  else
    out.ctermfg, out.ctermbg, out.cterm = color(spec.fg), color(spec.bg), attrs
  end
  vim.api.nvim_set_hl(0, group, out)
end

-- A label on a filled block: the terminal background on an accent.
local function pill(c)
  return { fg = "bg", bg = c, "bold", ansi = { fg = black, bg = c, "bold" } }
end
local panel = { bg = "sunken", ansi = {} }
local edge = { fg = "sunken", bg = "sunken", ansi = { fg = faint } }

local groups = {
  -- Editor
  Normal = { fg = "fg" },
  NormalNC = { fg = "fg" },
  NormalFloat = panel,
  FloatBorder = edge,
  FloatTitle = pill(blue),
  FloatFooter = { fg = "muted", bg = "sunken", ansi = { fg = dim } },
  WinSeparator = { fg = "line", ansi = { fg = faint } },
  StatusLine = { fg = "muted", bg = "raised", ansi = {} },
  StatusLineNC = { fg = "grey", bg = "raised", ansi = { fg = faint } },
  TabLine = { fg = "muted", bg = "sunken", ansi = { fg = dim } },
  TabLineFill = { bg = "sunken", ansi = {} },
  TabLineSel = { fg = "fg", bg = "bg", "bold", ansi = { "bold" } },
  WinBar = { "bold" },
  WinBarNC = { fg = "muted", ansi = { fg = dim } },
  LineNr = { fg = "grey", ansi = { fg = faint } },
  CursorLineNr = { fg = "fg", "bold" },
  CursorLine = { bg = "raised", ansi = {} },
  CursorColumn = { bg = "raised", ansi = {} },
  ColorColumn = { bg = "raised", ansi = { fg = faint } },
  SignColumn = {},
  FoldColumn = { fg = "grey", ansi = { fg = faint } },
  Folded = { fg = "muted", bg = "raised", "italic", ansi = { fg = dim, "italic" } },
  EndOfBuffer = { fg = "bg", ansi = { fg = faint } },
  NonText = { fg = "grey", ansi = { fg = faint } },
  Whitespace = { fg = "line", ansi = { fg = faint } },
  SpecialKey = { fg = "grey", ansi = { fg = faint } },
  Conceal = { fg = "muted", ansi = { fg = dim } },
  Visual = { bg = "selection", ansi = { "reverse" } },
  VisualNOS = "Visual",
  Search = { fg = "bg", bg = yellow, ansi = { fg = black, bg = yellow } },
  CurSearch = pill(orange),
  IncSearch = "CurSearch",
  Substitute = "CurSearch",
  MatchParen = { bg = "line", "bold", ansi = { "bold", "underline" } },
  Directory = { fg = blue },
  Title = { fg = blue, "bold" },
  Question = { fg = green },
  MoreMsg = { fg = green },
  ModeMsg = { fg = "muted", ansi = { fg = dim } },
  MsgArea = { fg = "fg" },
  ErrorMsg = { fg = red },
  WarningMsg = { fg = yellow },
  OkMsg = { fg = green },
  QuickFixLine = { bg = "raised2", "bold", ansi = { "bold" } },
  WildMenu = "PmenuSel",

  -- Popup menu
  Pmenu = { fg = "fg", bg = "raised", ansi = {} },
  PmenuSel = { fg = "bg", bg = blue, "bold", ansi = { "reverse" } },
  PmenuKind = { fg = blue, bg = "raised", ansi = { fg = blue } },
  PmenuKindSel = "PmenuSel",
  PmenuExtra = { fg = "muted", bg = "raised", ansi = { fg = dim } },
  PmenuExtraSel = "PmenuSel",
  PmenuMatch = { fg = blue, "bold", ansi = { "bold" } },
  PmenuMatchSel = { "bold" },
  PmenuSbar = { bg = "raised2", ansi = {} },
  PmenuThumb = { bg = "grey", ansi = { bg = faint } },
  PmenuBorder = { fg = "raised", bg = "raised", ansi = { fg = faint } },

  -- Diff and spelling
  DiffAdd = { bg = "add", ansi = { fg = green } },
  DiffDelete = { fg = red, bg = "delete", ansi = { fg = red } },
  DiffChange = { bg = "change", ansi = {} },
  DiffText = { bg = "text", "bold", ansi = { fg = yellow, "bold" } },
  DiffTextAdd = { bg = "text", "bold", ansi = { fg = green, "bold" } },
  Added = { fg = green },
  Removed = { fg = red },
  Changed = { fg = yellow },
  SpellBad = { sp = red, "undercurl" },
  SpellCap = { sp = yellow, "undercurl" },
  SpellLocal = { sp = cyan, "undercurl" },
  SpellRare = { sp = magenta, "undercurl" },

  -- Syntax
  Comment = { fg = "muted", "italic", ansi = { fg = dim, "italic" } },
  Constant = { fg = orange },
  String = { fg = green },
  Character = "String",
  Number = "Constant",
  Boolean = "Constant",
  Float = "Constant",
  Identifier = { fg = "fg" },
  Function = { fg = blue },
  Statement = { fg = magenta },
  Keyword = "Statement",
  Conditional = "Statement",
  Repeat = "Statement",
  Label = "Statement",
  Exception = "Statement",
  Operator = { fg = "muted", ansi = {} },
  PreProc = { fg = magenta },
  Include = "PreProc",
  Define = "PreProc",
  Macro = "PreProc",
  Type = { fg = yellow },
  StorageClass = "Statement",
  Structure = "Type",
  Typedef = "Type",
  Special = { fg = cyan },
  SpecialChar = "Special",
  Delimiter = { fg = "muted", ansi = { fg = dim } },
  SpecialComment = { fg = "muted", "bold", ansi = { fg = dim, "bold" } },
  Tag = { fg = blue },
  Underlined = { "underline" },
  Error = { fg = red },
  Todo = pill(yellow),

  -- Treesitter
  ["@variable"] = { fg = "fg" },
  ["@variable.builtin"] = { fg = red },
  ["@variable.parameter"] = { fg = "fg", "italic" },
  ["@variable.member"] = { fg = "fg" },
  ["@property"] = { fg = "fg" },
  ["@constant.builtin"] = "Constant",
  ["@module"] = { fg = yellow },
  ["@string.escape"] = "Special",
  ["@string.regexp"] = "Special",
  ["@string.special.url"] = { fg = cyan, "underline" },
  ["@type.builtin"] = "Type",
  ["@constructor"] = { fg = yellow },
  ["@function.builtin"] = "Function",
  ["@keyword.return"] = { fg = magenta, "bold" },
  ["@punctuation"] = "Delimiter",
  ["@tag"] = "Tag",
  ["@tag.builtin"] = "Tag",
  ["@tag.attribute"] = { fg = yellow },
  ["@tag.delimiter"] = "Delimiter",
  ["@attribute"] = { fg = magenta },
  ["@comment.todo"] = "Todo",
  ["@comment.error"] = pill(red),
  ["@comment.warning"] = pill(yellow),
  ["@comment.note"] = pill(blue),
  ["@markup.heading"] = { fg = blue, "bold" },
  ["@markup.heading.1"] = { fg = blue, "bold" },
  ["@markup.heading.2"] = { fg = magenta, "bold" },
  ["@markup.heading.3"] = { fg = cyan, "bold" },
  ["@markup.heading.4"] = { fg = green, "bold" },
  ["@markup.heading.5"] = { fg = yellow, "bold" },
  ["@markup.heading.6"] = { fg = red, "bold" },
  ["@markup.strong"] = { "bold" },
  ["@markup.italic"] = { "italic" },
  ["@markup.strikethrough"] = { "strikethrough" },
  ["@markup.underline"] = { "underline" },
  ["@markup.quote"] = { fg = "muted", "italic", ansi = { fg = dim, "italic" } },
  ["@markup.math"] = { fg = cyan },
  ["@markup.link"] = { fg = blue },
  ["@markup.link.label"] = { fg = blue },
  ["@markup.link.url"] = { fg = cyan, "underline" },
  ["@markup.raw"] = { fg = green },
  ["@markup.list"] = { fg = magenta },
  ["@markup.list.checked"] = { fg = green },
  ["@markup.list.unchecked"] = { fg = "muted", ansi = { fg = dim } },
  ["@diff.plus"] = "Added",
  ["@diff.minus"] = "Removed",
  ["@diff.delta"] = "Changed",
  ["@lsp.type.variable"] = {},
  ["@lsp.type.property"] = {},
  ["@lsp.type.parameter"] = "@variable.parameter",
  ["@lsp.type.namespace"] = "@module",
  ["@lsp.typemod.variable.defaultLibrary"] = "@variable.builtin",

  -- LSP and diagnostics
  LspReferenceText = { bg = "raised2", ansi = { "underline" } },
  LspReferenceRead = "LspReferenceText",
  LspReferenceWrite = { bg = "raised2", "bold", ansi = { "bold", "underline" } },
  LspInlayHint = { fg = "grey", "italic", ansi = { fg = faint, "italic" } },
  LspCodeLens = { fg = "grey", ansi = { fg = faint } },
  LspSignatureActiveParameter = { fg = yellow, "bold" },
  DiagnosticError = { fg = red },
  DiagnosticWarn = { fg = yellow },
  DiagnosticInfo = { fg = blue },
  DiagnosticHint = { fg = cyan },
  DiagnosticOk = { fg = green },
  DiagnosticUnderlineError = { sp = red, "undercurl" },
  DiagnosticUnderlineWarn = { sp = yellow, "undercurl" },
  DiagnosticUnderlineInfo = { sp = blue, "underline" },
  DiagnosticUnderlineHint = { sp = cyan, "underline" },
  DiagnosticUnnecessary = { fg = "grey", ansi = { fg = faint } },
  DiagnosticDeprecated = { "strikethrough" },

  -- Statusline and buffer tabs (lua/config/statusline.lua)
  StFile = { fg = "fg", bg = "raised2", ansi = { "bold" } },
  StFileSep = { fg = "raised2", bg = "raised", ansi = { fg = faint } },
  StText = { fg = "muted", bg = "raised", ansi = { fg = dim } },
  StAdded = { fg = green, bg = "raised", ansi = { fg = green } },
  StChanged = { fg = yellow, bg = "raised", ansi = { fg = yellow } },
  StRemoved = { fg = red, bg = "raised", ansi = { fg = red } },
  StError = { fg = red, bg = "raised", ansi = { fg = red } },
  StWarn = { fg = yellow, bg = "raised", ansi = { fg = yellow } },
  StInfo = { fg = blue, bg = "raised", ansi = { fg = blue } },
  StHint = { fg = cyan, bg = "raised", ansi = { fg = cyan } },
  StLsp = { fg = azure, bg = "raised", ansi = { fg = blue } },
  StCwdIcon = pill(red),
  StCwdSep = { fg = red, bg = "raised", ansi = { fg = red } },
  StCwd = { fg = "fg", bg = "raised2", ansi = {} },
  StPosIcon = pill(green),
  StPosSep = { fg = green, bg = "raised2", ansi = { fg = green } },
  StPos = { fg = green, bg = "raised2", ansi = { fg = green } },
  TabOn = { fg = "fg", bg = "bg", "bold", ansi = { "bold" } },
  TabOff = { fg = "muted", bg = "sunken", ansi = { fg = dim } },
  TabOnMod = { fg = green, bg = "bg", ansi = { fg = green } },
  TabOffMod = { fg = green, bg = "sunken", ansi = { fg = green } },
  TabOnClose = { fg = red, bg = "bg", ansi = { fg = red } },
  TabOffClose = { fg = "grey", bg = "sunken", ansi = { fg = faint } },
  TabTitle = pill(blue),

  -- gitsigns
  GitSignsAdd = "Added",
  GitSignsChange = "Changed",
  GitSignsDelete = "Removed",
  GitSignsCurrentLineBlame = { fg = "grey", "italic", ansi = { fg = faint, "italic" } },

  -- snacks.nvim
  SnacksIndent = { fg = "raised2", ansi = { fg = faint } },
  SnacksIndentScope = { fg = "grey", ansi = { fg = dim } },
  SnacksBackdrop = { bg = "sunken", ansi = {} },
  SnacksDashboardHeader = { fg = blue },
  SnacksDashboardIcon = { fg = blue },
  SnacksDashboardKey = { fg = orange },
  SnacksDashboardDesc = { fg = "fg" },
  SnacksDashboardFooter = { fg = "muted", ansi = { fg = dim } },
  SnacksDashboardSpecial = { fg = magenta },
  SnacksDashboardTitle = { fg = blue, "bold" },
  SnacksDashboardDir = { fg = "muted", ansi = { fg = dim } },
  SnacksDashboardFile = { fg = "fg" },
  SnacksPicker = panel,
  SnacksPickerBorder = edge,
  SnacksPickerTitle = pill(blue),
  SnacksPickerInput = { fg = "fg", bg = "raised2", ansi = {} },
  SnacksPickerInputBorder = { fg = "raised2", bg = "raised2", ansi = { fg = faint } },
  SnacksPickerInputTitle = pill(red),
  SnacksPickerInputSearch = pill(red),
  SnacksPickerList = { bg = "raised", ansi = {} },
  SnacksPickerListBorder = { fg = "raised", bg = "raised", ansi = { fg = faint } },
  SnacksPickerListTitle = pill(blue),
  SnacksPickerPreview = panel,
  SnacksPickerPreviewBorder = edge,
  SnacksPickerPreviewTitle = pill(green),
  SnacksPickerBoxBorder = edge,
  SnacksPickerListCursorLine = { bg = "selection", ansi = { "reverse" } },
  SnacksPickerPreviewCursorLine = { bg = "raised", ansi = {} },
  SnacksPickerDir = { fg = "muted", ansi = { fg = dim } },
  SnacksPickerMatch = { fg = blue, "bold", ansi = { fg = yellow, "bold" } },
  SnacksPickerPrompt = { fg = red },
  SnacksPickerTree = { fg = "line", ansi = { fg = faint } },
  SnacksPickerTotals = { fg = "muted", ansi = { fg = dim } },
  SnacksPickerPathHidden = { fg = "muted", ansi = { fg = dim } },
  SnacksPickerPathIgnored = { fg = "grey", ansi = { fg = faint } },
  SnacksPickerGitStatusUntracked = { fg = "muted", ansi = { fg = dim } },
  SnacksExplorer = panel,
  SnacksExplorerBorder = edge,
  SnacksExplorerInput = { fg = "fg", bg = "raised", ansi = {} },
  SnacksExplorerInputBorder = { fg = "raised", bg = "raised", ansi = { fg = faint } },
  SnacksNotifierInfo = panel,
  SnacksNotifierWarn = panel,
  SnacksNotifierError = panel,
  SnacksNotifierDebug = panel,
  SnacksNotifierTrace = panel,
  SnacksNotifierBorderInfo = edge,
  SnacksNotifierBorderWarn = edge,
  SnacksNotifierBorderError = edge,
  SnacksNotifierBorderDebug = edge,
  SnacksNotifierBorderTrace = edge,
  SnacksNotifierTitleInfo = { fg = blue, bg = "sunken", "bold", ansi = { fg = blue } },
  SnacksNotifierTitleWarn = { fg = yellow, bg = "sunken", "bold", ansi = { fg = yellow } },
  SnacksNotifierTitleError = { fg = red, bg = "sunken", "bold", ansi = { fg = red } },
  SnacksInputNormal = panel,
  SnacksInputBorder = edge,
  SnacksInputTitle = pill(blue),

  -- noice
  NoiceCmdlinePopup = panel,
  NoiceCmdlinePopupBorder = edge,
  NoiceCmdlinePopupTitle = pill(blue),
  NoiceCmdlinePopupBorderSearch = edge,
  NoiceCmdlinePopupTitleSearch = pill(yellow),
  NoiceCmdlineIcon = { fg = blue },
  NoiceCmdlineIconSearch = { fg = yellow },
  NoiceConfirm = panel,
  NoiceConfirmBorder = edge,
  NoicePopup = panel,
  NoicePopupBorder = edge,
  NoiceMini = { fg = "muted", bg = "sunken", ansi = { fg = dim } },
  NoiceLspProgressTitle = { fg = "muted", ansi = { fg = dim } },
  NoiceLspProgressClient = { fg = blue },
  NoiceVirtualText = { fg = "muted", ansi = { fg = dim } },

  -- blink.cmp
  BlinkCmpMenu = "Pmenu",
  BlinkCmpMenuBorder = "PmenuBorder",
  BlinkCmpMenuSelection = "PmenuSel",
  BlinkCmpScrollBarThumb = "PmenuThumb",
  BlinkCmpScrollBarGutter = "PmenuSbar",
  BlinkCmpDoc = panel,
  BlinkCmpDocBorder = edge,
  BlinkCmpDocSeparator = { fg = "line", bg = "sunken", ansi = { fg = faint } },
  BlinkCmpSignatureHelp = panel,
  BlinkCmpSignatureHelpBorder = edge,
  BlinkCmpLabel = { fg = "fg" },
  BlinkCmpLabelMatch = { fg = blue, "bold", ansi = { "bold" } },
  BlinkCmpLabelDeprecated = { fg = "grey", "strikethrough", ansi = { fg = faint, "strikethrough" } },
  BlinkCmpLabelDetail = { fg = "muted", ansi = { fg = dim } },
  BlinkCmpLabelDescription = { fg = "muted", ansi = { fg = dim } },
  BlinkCmpSource = { fg = "grey", ansi = { fg = faint } },
  BlinkCmpKind = { fg = blue },
  BlinkCmpGhostText = { fg = "grey", ansi = { fg = faint } },

  -- which-key, flash, trouble, todo-comments, treesitter-context, lazy
  WhichKey = { fg = blue },
  WhichKeyGroup = { fg = magenta },
  WhichKeyDesc = { fg = "fg" },
  WhichKeySeparator = { fg = "grey", ansi = { fg = faint } },
  WhichKeyNormal = panel,
  WhichKeyBorder = edge,
  WhichKeyTitle = pill(blue),
  FlashLabel = pill(magenta),
  FlashMatch = { fg = cyan },
  FlashCurrent = { fg = yellow },
  FlashBackdrop = { fg = "grey", ansi = { fg = faint } },
  TroubleNormal = panel,
  TroubleNormalNC = panel,
  TreesitterContext = { bg = "raised", ansi = {} },
  TreesitterContextLineNumber = { fg = "grey", bg = "raised", ansi = { fg = faint } },
  TreesitterContextBottom = { ansi = { "underline" } },
  LazyNormal = panel,
  LazyButton = { bg = "raised2", ansi = {} },
  LazyButtonActive = pill(blue),
  LazyH1 = pill(blue),
  LazySpecial = { fg = blue },
  LazyProp = { fg = "muted", ansi = { fg = dim } },
  LazyDimmed = { fg = "muted", ansi = { fg = dim } },
  MasonNormal = panel,

  -- mini.icons
  MiniIconsAzure = { fg = azure },
  MiniIconsBlue = { fg = blue },
  MiniIconsCyan = { fg = cyan },
  MiniIconsGreen = { fg = green },
  MiniIconsGrey = { fg = "muted", ansi = { fg = dim } },
  MiniIconsOrange = { fg = orange },
  MiniIconsPurple = { fg = magenta },
  MiniIconsRed = { fg = red },
  MiniIconsYellow = { fg = yellow },

  -- render-markdown: headings sit on a tinted band in truecolor
  RenderMarkdownH1 = "@markup.heading.1",
  RenderMarkdownH2 = "@markup.heading.2",
  RenderMarkdownH3 = "@markup.heading.3",
  RenderMarkdownH4 = "@markup.heading.4",
  RenderMarkdownH5 = "@markup.heading.5",
  RenderMarkdownH6 = "@markup.heading.6",
  RenderMarkdownH1Bg = { fg = blue, bg = "raised", "bold", ansi = { fg = blue, "bold" } },
  RenderMarkdownH2Bg = { fg = magenta, bg = "raised", "bold", ansi = { fg = magenta, "bold" } },
  RenderMarkdownH3Bg = { fg = cyan, bg = "raised", "bold", ansi = { fg = cyan, "bold" } },
  RenderMarkdownH4Bg = { fg = green, bg = "raised", "bold", ansi = { fg = green, "bold" } },
  RenderMarkdownH5Bg = { fg = yellow, bg = "raised", "bold", ansi = { fg = yellow, "bold" } },
  RenderMarkdownH6Bg = { fg = red, bg = "raised", "bold", ansi = { fg = red, "bold" } },
  RenderMarkdownCode = { bg = "sunken", ansi = {} },
  RenderMarkdownCodeBorder = { fg = "muted", bg = "sunken", ansi = { fg = faint } },
  RenderMarkdownCodeInline = { fg = green, bg = "raised", ansi = { fg = green } },
  RenderMarkdownBullet = { fg = magenta },
  RenderMarkdownDash = { fg = "line", ansi = { fg = faint } },
  RenderMarkdownQuote = { fg = "grey", ansi = { fg = faint } },
  RenderMarkdownTableHead = { fg = "grey", ansi = { fg = faint } },
  RenderMarkdownTableRow = { fg = "grey", ansi = { fg = faint } },
  RenderMarkdownUnchecked = { fg = "muted", ansi = { fg = dim } },
  RenderMarkdownChecked = { fg = green },
  RenderMarkdownTodo = { fg = yellow },
  RenderMarkdownLink = { fg = blue },
  RenderMarkdownMath = { fg = cyan },
  RenderMarkdownInfo = { fg = blue },
  RenderMarkdownSuccess = { fg = green },
  RenderMarkdownHint = { fg = cyan },
  RenderMarkdownWarn = { fg = yellow },
  RenderMarkdownError = { fg = red },
}

-- The mode block of the statusline, one colour per mode.
for mode, c in pairs({ Normal = blue, Insert = magenta, Visual = cyan, Replace = orange, Command = green, Terminal = green, Select = yellow }) do
  groups["StMode" .. mode] = pill(c)
  groups["StModeSep" .. mode] = { fg = c, bg = "raised2", ansi = { fg = c } }
end

for group, spec in pairs(groups) do
  hl(group, spec)
end

-- The :terminal buffers and anything else that reads these get the same palette.
if P then
  for i = 0, 15 do
    vim.g["terminal_color_" .. i] = P[tostring(i)]
  end
end
