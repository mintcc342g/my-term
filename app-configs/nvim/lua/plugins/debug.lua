return {
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "debugpy" } },
  },
  {
    "rcarriga/nvim-dap-ui",
    keys = {
      { "<leader>du", function() require("config.toolbar").toggle_debug() end, desc = "Debug Panel" },
    },
    opts = {
      controls = { enabled = false },
      expand_lines = false,
      wrap = false,
      layouts = {
        {
          position = "left",
          size = 40,
          elements = {
            { id = "scopes", size = 0.45 },
            { id = "stacks", size = 0.25 },
            { id = "breakpoints", size = 0.2 },
            { id = "watches", size = 0.1 },
          },
        },
        { position = "bottom", size = 12, elements = { "console" } },
      },
    },
    config = function(_, opts)
      require("dapui").setup(opts)
      require("config.toolbar").setup_debug()
    end,
  },
  {
    "mfussenegger/nvim-dap",
    keys = {
      { "<F5>", "<cmd>DapContinue<cr>", desc = "Debug: Start/Continue" },
      { "<F9>", "<cmd>DapToggleBreakpoint<cr>", desc = "Debug: Toggle Breakpoint" },
      { "<F10>", "<cmd>DapStepOver<cr>", desc = "Debug: Step Over" },
      { "<F11>", "<cmd>DapStepInto<cr>", desc = "Debug: Step Into" },
      { "<S-F11>", "<cmd>DapStepOut<cr>", desc = "Debug: Step Out" },
      { "<S-F5>", "<cmd>DapTerminate<cr>", desc = "Debug: Stop" },
    },
  },
}
