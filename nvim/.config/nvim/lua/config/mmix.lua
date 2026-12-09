-- [[ MMIX ]]
-- Knuth's teaching assembly (TI1). Tools: mmixal + mmix from MMIXware,
-- built in ~/.local/share/mmixware/src and linked into ~/.local/bin.
--
--   <leader>mr  assemble + run           <leader>mt  assemble + trace
--   <leader>mi  assemble + interactive   <leader>ma  assemble only
--   (interactive: Enter = one step, l1 = show $1, c = continue, q = quit)
-- Errors from mmixal show up as diagnostics every time you save.

-- .mms is also a make file extension; always treat it as MMIX here.
vim.filetype.add({ extension = { mms = "mmix" } })

local ns = vim.api.nvim_create_namespace("mmixal")

-- Assemble into a throwaway object file and turn mmixal's messages
-- ("file.mms", line 2: YZ field is undefined!) into diagnostics.
local function lint(buf, notify)
	local file = vim.api.nvim_buf_get_name(buf)
	if file == "" then
		return
	end
	if vim.fn.executable("mmixal") == 0 then
		vim.notify("mmixal not found. Expected in ~/.local/bin", vim.log.levels.WARN)
		return
	end
	local obj = vim.fn.tempname() .. ".mmo"
	vim.system({ "mmixal", "-o", obj, file }, { text = true }, function(res)
		os.remove(obj)
		local diags = {}
		for line in ((res.stdout or "") .. (res.stderr or "")):gmatch("[^\n]+") do
			local lnum, kind, msg = line:match('^".-", line (%d+)(.-): (.*)$')
			if lnum then
				table.insert(diags, {
					lnum = tonumber(lnum) - 1,
					col = 0,
					message = msg,
					source = "mmixal",
					severity = kind:find("warning") and vim.diagnostic.severity.WARN or vim.diagnostic.severity.ERROR,
				})
			end
		end
		vim.schedule(function()
			if not vim.api.nvim_buf_is_valid(buf) then
				return
			end
			vim.diagnostic.set(ns, buf, diags)
			if notify then
				local errors = #vim.tbl_filter(function(d)
					return d.severity == vim.diagnostic.severity.ERROR
				end, diags)
				vim.notify(errors == 0 and "mmixal: assembled" or ("mmixal: " .. errors .. " error(s)"))
			end
		end)
	end)
end

-- Save, assemble next to the source file, then run mmix with `flags` in a terminal split.
local function run(flags)
	vim.cmd("silent write")
	local file = vim.fn.expand("%:p")
	local prog = vim.fn.fnamemodify(file, ":r")
	local cmd = string.format(
		"mmixal %s && mmix %s %s; echo; echo '[exit: q]'",
		vim.fn.shellescape(file),
		flags,
		vim.fn.shellescape(prog)
	)
	vim.cmd("botright 14new")
	vim.fn.jobstart(cmd, { term = true, cwd = vim.fn.fnamemodify(file, ":h") })
	vim.keymap.set("n", "q", "<cmd>bdelete!<CR>", { buffer = true, desc = "Close MMIX output" })
	vim.cmd("startinsert")
end

-- A new .mms file starts as a program that assembles and runs.
local skeleton = {
	"", -- replaced by "% <file name>"
	"",
	"\tLOC\tData_Segment",
	"\tGREG\t@",
	"Text\tBYTE\t\"Hello, MMIX!\",10,0",
	"",
	"\tLOC\t#100",
	"Main\tLDA\t$255,Text",
	"\tTRAP\t0,Fputs,StdOut",
	"\tTRAP\t0,Halt,0",
}

local group = vim.api.nvim_create_augroup("mmix", { clear = true })

vim.api.nvim_create_autocmd("BufNewFile", {
	group = group,
	pattern = "*.mms",
	callback = function(ev)
		local lines = vim.deepcopy(skeleton)
		lines[1] = "% " .. vim.fn.fnamemodify(ev.file, ":t")
		vim.api.nvim_buf_set_lines(ev.buf, 0, -1, false, lines)
		vim.api.nvim_win_set_cursor(0, { 8, 0 })
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = "mmix",
	callback = function(ev)
		-- MMIXAL is column based: label, opcode, operands, comment, separated by tabs.
		vim.opt_local.expandtab = false
		vim.opt_local.tabstop = 8
		vim.opt_local.shiftwidth = 8
		vim.opt_local.softtabstop = 0
		vim.opt_local.commentstring = "% %s"

		local map = function(keys, fn, desc)
			vim.keymap.set("n", keys, fn, { buffer = ev.buf, desc = "MMIX: " .. desc })
		end
		map("<leader>mr", function()
			run("")
		end, "[R]un")
		map("<leader>mt", function()
			run("-t100 -l")
		end, "[T]race (each instruction, up to 100x)")
		map("<leader>mi", function()
			run("-i")
		end, "[I]nteractive (Enter = step, l1 = show $1, c = continue, q = quit)")
		map("<leader>ma", function()
			vim.cmd("silent write")
			lint(ev.buf, true)
		end, "[A]ssemble only")

		lint(ev.buf)
		vim.api.nvim_create_autocmd("BufWritePost", {
			group = group,
			buffer = ev.buf,
			callback = function()
				lint(ev.buf)
			end,
		})
	end,
})
