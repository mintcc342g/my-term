return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        win = {
          input = {
            keys = {
              ["<a-w>"] = false,
            },
          },
          list = {
            keys = {
              ["<a-w>"] = false,
            },
          },
          preview = {
            keys = {
              ["<a-w>"] = false,
            },
          },
        },
        sources = {
          explorer = {
            hidden = true,
            ignored = true,
            win = {
              input = { keys = { ["<D-b>"] = { "close", mode = { "i", "n" } } } },
            },
            layout = function()
              local sidebar = vim.deepcopy(require("snacks.picker.config.layouts").sidebar)
              sidebar.preview = false
              sidebar.layout[1].border = "none"
              sidebar.layout[1].title = nil
              return sidebar
            end,
          },
          files = { hidden = true },
        },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter-context",
    opts = { mode = "topline", max_lines = 3 },
  },
  -- =========================================================================
  -- 1. 테마 설정 (VS Code Dark+)
  -- =========================================================================
  {
    "Mofiqul/vscode.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      style = "dark",
      transparent = false,
      italic_comments = true,
    },
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "vscode",
    },
  },

  -- =========================================================================
  -- 2. 분할 창 개별 파일 탭 표시
  -- =========================================================================
  {
    "akinsho/bufferline.nvim",
    enabled = false,
  },
  {
    "b0o/incline.nvim",
    event = "BufReadPre",
    config = function()
      require("incline").setup({
        window = {
          padding = 1,
          margin = { horizontal = 0, vertical = 0 },
        },
        render = function(props)
          local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ":t")
          if filename == "" then
            filename = "[No Name]"
          end
          local modified = vim.bo[props.buf].modified and " ●" or ""
          return {
            { " 󰌠 ", guifg = "#ffd43b" },
            { filename .. modified .. " ", gui = props.focused and "bold" or "none" },
          }
        end,
      })
    end,
  },

  -- =========================================================================
  -- 3. Git Blame 인라인 표시 (커서 이동 즉시 줄 끝에 회색 글씨로 표시)
  -- =========================================================================
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      current_line_blame = true,
      current_line_blame_opts = {
        delay = 0,
      },
    },
  },

  -- =========================================================================
  -- 4. LSP 이중 프로세스 실행 원천 차단
  -- =========================================================================
  {
    "mason-org/mason-lspconfig.nvim",
    optional = true,
    opts = {
      automatic_enable = false,
    },
  },
  {
    "mason-org/mason-lspconfig.nvim",
    optional = true,
    opts = {
      automatic_enable = false,
    },
  },

  -- =========================================================================
  -- 5. Python 언어 검사 규칙 (Pyright / Basedpyright 타입 체크 비활성화)
  -- =========================================================================
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      opts.diagnostics = vim.tbl_deep_extend("force", opts.diagnostics or {}, {
        virtual_text = false,
        float = {
          border = "rounded",
          source = "if_many",
        },
      })

      opts.servers = opts.servers or {}
      opts.servers.ruff_lsp = { enabled = false }
      opts.servers.basedpyright = { enabled = false }
      opts.servers.pyright = vim.tbl_deep_extend("force", opts.servers.pyright or {}, {
        settings = {
          python = {
            analysis = {
              typeCheckingMode = "off",
            },
          },
        },
      })
    end,
  },

  -- =========================================================================
  -- 6. 중복 린터 차단 & 에러·경고 자동 팝업
  -- =========================================================================
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = {
      linters_by_ft = {
        python = {},
      },
    },
  },
  {
    "LazyVim/LazyVim",
    opts = function()
      vim.opt.updatetime = 250
      local diag_group = vim.api.nvim_create_augroup("AutoDiagnosticFloat", { clear = true })
      vim.api.nvim_create_autocmd("CursorHold", {
        group = diag_group,
        callback = function()
          vim.diagnostic.open_float(nil, { focusable = false, scope = "line" })
        end,
      })
    end,
  },
  {
    "mg979/vim-visual-multi",
    branch = "master",
    init = function()
      vim.g.VM_maps = vim.tbl_extend("force", vim.g.VM_maps or {}, {
        ["Goto Prev"] = "",
        ["Goto Next"] = "",
      })
    end,
  },
}
