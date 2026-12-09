local ls = require("luasnip")
local s = ls.snippet
local t = ls.text_node
local i = ls.insert_node
local rep = require("luasnip.extras").rep

-- MMIXAL fields are separated by tabs: label, opcode, operands, comment.
ls.add_snippets("mmix", {
	s("prog", {
		t({ "\tLOC\tData_Segment", "\tGREG\t@", "" }),
		i(1, "Text\tBYTE\t\"Hello\",10,0"),
		t({ "", "", "\tLOC\t#100", "Main\t" }),
		i(0, "LDA\t$255,Text"),
		t({ "", "\tTRAP\t0,Fputs,StdOut", "\tTRAP\t0,Halt,0" }),
	}),
	s("print", {
		t("\tLDA\t$255,"),
		i(1, "Text"),
		t({ "", "\tTRAP\t0,Fputs,StdOut" }),
	}),
	s("halt", { t("\tTRAP\t0,Halt,0") }),
	s("loop", {
		i(1, "Loop"),
		t("\t"),
		i(0, "ADD\t$2,$2,$1\tbody"),
		t({ "", "\tSUB\t" }),
		i(2, "$1"),
		t(","),
		rep(2),
		t({ ",1\tcount down", "\tBP\t" }),
		rep(2),
		t(","),
		rep(1),
		t("\tagain while > 0"),
	}),
	s("sub", {
		i(1, "Sub"),
		t({ "\tGET\t$1,rJ\tsave the return address", "\t" }),
		i(0, "SET\t$0,$0"),
		t({ "", "\tPUT\trJ,$1", "\tPOP\t1,0" }),
	}),
	s("call", {
		t("\tSET\t"),
		i(1, "$2"),
		t(","),
		i(2, "5"),
		t({ "\targument", "\tPUSHJ\t" }),
		i(3, "$1"),
		t(","),
		i(4, "Sub"),
		t("\tresult lands here"),
	}),
})
