return {
  {
    "folke/tokyonight.nvim",
    opts = {
      style = "night",
      on_highlights = function(hl)
        hl.DiagnosticVirtualTextWarn.bg = "NONE"
        hl.DiagnosticVirtualTextError.bg = "NONE"
        hl.DiagnosticVirtualTextInfo.bg = "NONE"
        hl.DiagnosticVirtualTextHint.bg = "NONE"
      end,
    },
  },
}
