vim.opt.clipboard = "unnamedplus"

-- 보이지 않는 공백 표시
vim.opt.list = true

-- 저장 시 자동 포매터(Ruff 등)가 빈 줄을 지우는 동작 비활성화
vim.g.autoformat = false

-- 파일 끝 빈 줄/공백 자동 제거(trim_newlines) 방지
vim.opt.fixendofline = false
vim.opt.relativenumber = false

-- 마크다운의 백틱·강조 기호 등을 커서 줄이 아니어도 그대로 표시
vim.opt.conceallevel = 0

vim.opt.keymodel:append({ "startsel", "stopsel" })
vim.opt.selectmode:append("key")
vim.opt.whichwrap:append("<,>,[,]")

vim.opt.showtabline = 2
vim.opt.tabline = "%!v:lua.require'config.toolbar'.render()"
require("config.toolbar").setup_colors()
