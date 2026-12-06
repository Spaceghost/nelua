local lester = require 'nelua.thirdparty.lester'
local describe, it = lester.describe, lester.it

local fs = require 'nelua.utils.fs'
local config = require 'nelua.configer'.get()
local expect = require 'spec.tools.expect'

describe("C generator", function()

lester.before(function()
  -- must disable dead code elimination to do these tests
  config.pragmas.nodce = true
end)

lester.after(function()
  -- must disable dead code elimination to do these tests
  config.pragmas.nodce = nil
end)

it("empty file", function()
  expect.generate_c("", [[
int main(int argc, char** argv) {
  return 0;
}]])
end)

it("return", function()
  expect.generate_c("return", [[
int nelua_main(int argc, char** argv) {
  return 0;
}]])
  expect.generate_c("return 1", [[
int nelua_main(int argc, char** argv) {
  return 1;
}]])
  expect.generate_c("return 1")
  expect.generate_c("if false then return end", [[
int nelua_main(int argc, char** argv) {
  if(false) {
    return 0;
  }
  return 0;
}
]])
  expect.run_error_c([[
    return 1, 2
  ]], "multiple returns in main is not supported")
  expect.run_error_c([[return 'ok']], "main cannot return value of type")
end)

it("local variable", function()
  expect.generate_c("local a = 1", "int64_t a = 1;")
end)

it("global variable", function()
  expect.generate_c("global a = 1", "static int64_t a = 1;\n")
end)

it("number", function()
  expect.generate_c("local a = 99", "99")
  expect.generate_c("local a = 1.5", "1.5")
  expect.generate_c("local a = 1e2", "100")
  expect.generate_c("local a = 2.5e-16", "2.5e-16")
  expect.generate_c("local a = 0x1f", "0x1f")
  expect.generate_c("local a = 0b10", "0x2")
  expect.generate_c("local a = 1e129", "1e+129;")
  expect.generate_c("local a = #[aster.Number{99}]#", "99;")
end)

it("number literals", function()
  expect.generate_c("local a = 1_integer", "int64_t a = 1;")
  expect.generate_c("local a = 1_uinteger", "uint64_t a = 1U;")
  expect.generate_c("local a = 1_number", "double a = 1.0;")
  expect.generate_c("local a = 1_byte", "uint8_t a = 1U;")
  expect.generate_c("local a = 1_isize", "intptr_t a = 1;")
  expect.generate_c("local a = 1_int8", "int8_t a = 1;")
  expect.generate_c("local a = 1_int16", "int16_t a = 1;")
  expect.generate_c("local a = 1_int32", "int32_t a = 1;")
  expect.generate_c("local a = 1_int64", "int64_t a = 1;")
  expect.generate_c("local a = 1_int128", "__int128 a = 1;")
  expect.generate_c("local a = 1_usize", "uintptr_t a = 1U;")
  expect.generate_c("local a = 1_uint8", "uint8_t a = 1U;")
  expect.generate_c("local a = 1_uint16", "uint16_t a = 1U;")
  expect.generate_c("local a = 1_uint32", "uint32_t a = 1U;")
  expect.generate_c("local a = 1_uint64", "uint64_t a = 1U;")
  expect.generate_c("local a = 1_uint128", "unsigned __int128 a = 1U;")
  expect.generate_c("local a = 1_float32", "float a = 1.0f;")
  expect.generate_c("local a = 1_float64", "double a = 1.0;")
  expect.generate_c("local a = 1_float128", "__float128 a = 1.0q;")

  expect.generate_c("local a = 1_cchar", "char a = 1;")
  expect.generate_c("local a = 1_cschar", "signed char a = 1;")
  expect.generate_c("local a = 1_cshort", "short a = 1;")
  expect.generate_c("local a = 1_cint", "int a = 1;")
  expect.generate_c("local a = 1_cshort", "short a = 1;")
  expect.generate_c("local a = 1_clong", "long a = 1;")
  expect.generate_c("local a = 1_clonglong", "long long a = 1;")
  expect.generate_c("local a = 1_cptrdiff", "ptrdiff_t a = 1;")
  expect.generate_c("local a = 1_cuchar", "unsigned char a = 1U;")
  expect.generate_c("local a = 1_cushort", "unsigned short a = 1U;")
  expect.generate_c("local a = 1_cuint", "unsigned int a = 1U;")
  expect.generate_c("local a = 1_cushort", "unsigned short a = 1U;")
  expect.generate_c("local a = 1_culong", "unsigned long a = 1U;")
  expect.generate_c("local a = 1_culonglong", "unsigned long long a = 1U;")
  expect.generate_c("local a = 1_csize", "size_t a = 1U;")
  expect.generate_c("local a = 1_clongdouble", "long double a = 1.0l;")

  expect.generate_c("local a = ' '_byte", "uint8_t a = 32U;")
  expect.generate_c("local a = ' '_int8", "int8_t a = 32;")
  expect.generate_c("local a = ' '_uint8", "uint8_t a = 32U;")
  expect.generate_c("local a = ' '_cchar", "char a = ' ';")
  expect.generate_c("local a = ' '_cschar", "signed char a = 32;")
  expect.generate_c("local a = ' '_cuchar", "unsigned char a = 32U;")
  expect.generate_c("local a = 'str'_cstring", 'char* a = (char*)"str"')
end)

it("type cast", function()
  expect.generate_c("do local b = 1_u64; local a = (@int16)(b) end", "int16_t a = (int16_t)b")
  expect.generate_c("do local b = 1_u8; local a = (@int64)(b) end", "int64_t a = (int64_t)b")
  expect.generate_c([[
    local a: usize
    local b: number
    local x = (@usize)((a + 1) / b)
  ]], "x = (uintptr_t)((a + 1) / b);")

  expect.generate_c([[
    local R = @record{x: integer}
    local a = (@[4]integer)()
    local i = (@integer)()
    local u = (@uinteger)()
    local b = (@boolean)()
    local p = (@pointer)()
    local n = (@number)()
    local f = (@float32)()
    local r = (@R)()
  ]], {
    "static nlint64_arr4 a = {.v = {0}};",
    "static int64_t i = 0;",
    "static uint64_t u = 0U;",
    "static bool b = false;",
    "static void* p = NULL;",
    "static double n = 0.0;",
    "static float f = 0.0f;",
    "static R r = {0};",
  })

  expect.generate_c([[
    local recA = @record{a: integer}
    local recB = @record{b: integer}
    local x: recA
    local y = ((@*recB)(&x).b)
  ]], "y = ((recB_ptr)(&x))->b;")
end)

it("string", function()
  expect.generate_c([[local a = "hello"]], [["hello"]])
  expect.generate_c([[local a = "\001"]], [["\001"]])
  expect.generate_c([[local a = #[string.rep('\0', 256)]# ]], [[0x00,0x00,0x00]])
  expect.generate_c([==[
    local function f(s: cstring)
      print(s)
    end
    local STR: cstring <comptime> = "\z
      AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA\z
      AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA\z
    "
    f(STR)
    f(STR)
  ]==], [[static char nelua_strlit_1[161] = "AAAA]])

  expect.run_c([[
    local Foo = @record{text: *[4]cchar}
    local foo = Foo{text = 'asd'}
    assert(foo.text == 'asd')

    local texts: string = 'asd'
    local textcs: *[4]cchar = texts
    assert(textcs == 'asd')

    local text: *[4]cchar = 'asd'
    assert(text == 'asd')
    print(text)
  ]], [[asd]])
end)

it("boolean", function()
  expect.generate_c("local a = true", "bool a = true")
  expect.generate_c("local a = false", "bool a = false")

  expect.generate_c([[
    local function f() return nil end
    local b1: boolean = f()
    local b2: boolean = not f()
  ]], {
    "b1 = (f(), false);",
    "b2 = (!(f(), false));",
  })

end)

it("nil", function()
  expect.generate_c("local a: niltype", "nlniltype a;")
  expect.generate_c("local a: niltype = nil", "nlniltype a = NELUA_NIL;")
  expect.generate_c("local function f(a: niltype) end f(nil)", "f(NELUA_NIL);")
  expect.generate_c("local function f() <nosideeffect> return nil end assert(f() == f())",
    "(f(), f(), true)")
  expect.generate_c("local function f() <nosideeffect> return nil end assert(f() ~= f())",
    "(f(), f(), false)")
  expect.run_c([=[
    local function f(): void end
    local ret: niltype = f()
    print(ret)

    local function f() end
    local function g() return f() end
    local res = g()
    assert(res == nil)

    local function f(x: auto): auto x = nil return x end
    f(nil)
  ]=], 'nil')
end)

it("call", function()
  expect.generate_c("local f: function(); f()", "f();")
  expect.generate_c("local f: function(integer), g: function(): integer; f(g())", "f(g())")
  expect.generate_c("local f: function(integer,integer), a:integer, b:integer; f(a, b)", "f(a, b)")
  expect.generate_c("local f: function(integer): function(integer), a:integer, b:integer; f(a)(b)", "f(a)(b)")
  expect.generate_c("local a: record{f: function()}; a.f()", "a.f()")
  expect.generate_c("local A=@record{f: function(*A)}; local a: A; a:f()", "(&a)->f((&a))")
  expect.generate_c("local f: function(); do f() end", "f();")
  expect.generate_c("local f: function(function()), g:function():function(); do f(g()) end", "f(g())")
  expect.generate_c("local f: function(integer,integer), a:integer, b:integer; do f(a, b) end", "f(a, b)")
  expect.generate_c("local f: function(integer): function(integer), a:integer, b:integer; do f(a)(b) end", "f(a)(b)")
  expect.generate_c("local a: record{f: function()}; do a.f() end", "a.f()")
  expect.generate_c("local A=@record{f: function(*A)}; do local a: A; a:f() end", "(&a)->f((&a))")
end)

it("callbacks", function()
  expect.generate_c("local f: function(x: integer): integer",
    "typedef int64_t %(%*function_%w+%)%(int64_t%);", true)
  expect.run_c([[
    local function call_callback(callback: function(integer, integer): integer): integer
      return callback(1, 2)
    end

    local function mycallback(x: integer, y: integer): integer
      assert(x == 1 and y == 2)
      return x + y
    end

    local mycallback_proxy = mycallback
    assert(mycallback(1, 2) == 3)
    assert(mycallback_proxy(1 ,2) == 3)
    assert(call_callback(mycallback) == 3)

    local callback_type = @function(x: integer, y: integer): integer
    local mycallback_proxy2: callback_type
    assert(not mycallback_proxy2)
    assert(mycallback_proxy2 == nilptr)
    mycallback_proxy2 = mycallback
    assert(mycallback_proxy2)
    assert(mycallback_proxy2 ~= nilptr)
    assert(mycallback_proxy2(1, 2) == 3)

    local function f(x: integer) return x + 1 end
    local r: record{f: function(x: integer):integer} = {f=f}
    assert(r.f(1) == 2)
]])
  expect.generate_c([[
local function foo(x: integer): void end
local cb: auto = (@pointer)(foo)
local F: type = @function(integer):void;
((@F)(cb))(1)
]], [[((F)cb)(1);]])
end)

it("if", function()
  expect.generate_c("if nilptr then\nend","if(false) {\n")
  expect.generate_c("if nil then\nend","if(false) {\n")
  expect.generate_c("if 1 then\nend","if((1, true)) {\n")
  expect.generate_c("local a: boolean; if a then\nend","if(a) {\n")
  expect.generate_c("if true then\nend","if(true) {\n  }")
  expect.generate_c("if true then\nelseif true then\nend", "if(true) {\n  } else if(true) {\n  }")
  expect.generate_c("if true then\nelse\nend", "if(true) {\n  } else {\n  }")
  expect.generate_c([[
  local a: boolean, b: boolean
  if a and b then end]],
  "if((a && b)) {\n")
  expect.generate_c([[
  local a: boolean, b: boolean, c: boolean
  if a and b or c then end]],
  "if(((a && b) || c)) {\n")
  expect.generate_c([[
  local a: boolean, b: boolean
  if a and not b then end]],
  "if((a && (!b))) {\n")
end)

it("switch", function()
  expect.generate_c([[local a: integer, f: function(), g: function(), h: function()
    switch a
      case 1 then
        f()
      case 2, 3, 4 then
        g()
    else
      h()
    end
  ]],[[
  switch(a) {
    case 1: {
      f();
      break;
    }
    case 2:
    case 3:
    case 4: {
      g();
      break;
    }
    default: {
      h();
      break;
    }
  }]])
end)

it("fallthrough", function()
  expect.run_c([[
    local function f(a: integer): integer
      local res = 0
      switch a do
      case 1 then
        res = res + 1
        fallthrough
      case 2 then
        res = res + 2
      case 5 then
        res = res + 5
        fallthrough
      case 3 then
        res = res + 3
      case 4 then
        res = res + 4
        fallthrough
      else
        res = res + 10
      end
      return res
    end

    assert(f(1) == 3)
    assert(f(2) == 2)
    assert(f(3) == 3)
    assert(f(4) == 14)
    assert(f(5) == 8)
  ]])
end)

it("do", function()
  expect.generate_c("do\n  return\nend", "return 0;\n")
end)

it("defer", function()
  expect.generate_c("do local x: int64 = 1 defer x = 2 end x = 3 end", [[{
    int64_t x = 1;
    x = 3;
    { /* defer */
      x = 2;
    }
  }]])
  expect.run_c([[
    local function g(x: integer): integer
      print(x)
      return x
    end
    local function f(): integer
      defer g(4) end
      return g(5)
    end
    f()

    local function f(): (integer, integer)
      defer g(1) end
      return g(3), g(2)
    end
    f()

    defer g(-1) end
    return g(0)
  ]], '5\n4\n3\n2\n1\n0\n-1')
end)

it("move", function()
  -- `move` yields the value and zeroes its operand
  expect.run_c([[
    local Buf <owned> = @record{x: integer, y: integer}
    function Buf:__close() end
    local a: Buf = {1, 2}
    local pa = &a
    local b = move(a)
    assert(b.x == 1 and b.y == 2)
    assert(pa.x == 0 and pa.y == 0)
    local P = @record{b: Buf, n: integer}
    local p: P = {b = move(b), n = 3}
    local c = move(p.b)
    assert(c.x == 1 and c.y == 2 and p.b.x == 0 and p.b.y == 0 and p.n == 3)
    local arr: [2]Buf = {move(c), Buf{5, 6}}
    local parr = &arr
    local arr2 = move(arr)
    assert(arr2[0].x == 1 and arr2[1].y == 6)
    assert(parr[0].x == 0 and parr[1].y == 0)
    local function f(x: Buf): Buf
      local px = &x
      local y = move(x)
      assert(px.x == 0 and px.y == 0)
      return y
    end
    local d = f(move(arr2[1]))
    assert(d.x == 5 and d.y == 6 and arr2[1].x == 0)
    print('ok')
  ]], 'ok')
  -- a moved `<close>` receiver closes once, the source never closes a live value
  expect.run_c([[
    local closes = 0
    local Res <owned> = @record{id: integer}
    function Res:__close()
      if self.id ~= 0 then closes = closes + 1 end
    end
    do
      local a: Res = {7}
      do
        local b <close> = move(a)
        assert(b.id == 7)
      end
      assert(closes == 1)
      a = Res{8}
      a:__close()
    end
    assert(closes == 2)
    print('ok')
  ]], 'ok')
end)

it("close", function()
  expect.run_c([[
    local R = @record{x: integer}
    function R:__close() print(self.x) end
    do
      local a: R <close> = {1}
      local b: R <close> = {2}
    end
    do
      local a: R <close>, b: R <close> = {3}, {4}
    end
    print('end')

    do -- close for loops
      local R: type = @record{x: integer}
      function R:__close()
        self.x = self.x + 1
      end

      local function upto(limit: integer, k: integer): (boolean, integer)
        return k + 1 <= limit, k + 1
      end

      local r: R
      local pr: *R = &r
      for k in upto,10,0,pr do end -- first close
      for k in upto,10,0,pr do break end -- second close
      for k in upto,10,0,pr do continue end -- third close
      assert(r.x == 3)
    end
  ]], '2\n1\n4\n3\nend')
end)

it("while", function()
  expect.generate_c("while true do\nend", "while(true) {")
end)

it("repeat", function()
  expect.generate_c("repeat until true", [[
  {
    bool _repeat_stop;
    do {
      _repeat_stop = true;
    } while(!_repeat_stop);
  }]])
  expect.generate_c([[
    repeat
      local a = true
    until a
  ]], [[
  {
    bool _repeat_stop;
    do {
      bool a = true;
      _repeat_stop = a;
    } while(!_repeat_stop);
  }]])
  expect.run_c([[
    local x = 0
    repeat
      x = x + 1
      local a = (x == 4)
    until a
    print(x)
    assert(x == 4)
  ]])
  expect.run_c([[
    local defer_count = 0
    local i, j = 0, 0
    repeat
      defer defer_count = defer_count + 1 end
      i = i + 1
      if i > 5 then continue end
      j = j + 1
    until i >= 10
    assert(i == 10 and j == 5 and defer_count == 10)
  ]])
end)

it("for", function()
  expect.generate_c("local a: integer, b: integer; for i=a,b do end", {
    "for(int64_t i = a, _end = b; i <= _end; i += 1) {"})
  expect.generate_c("local a: integer, b: integer, c: integer; for i=a,b do i=c end", {
    "for(int64_t _it = a, _end = b; _it <= _end; _it += 1) {",
    "int64_t i = _it;"})
  expect.generate_c("local a: integer, b: integer, c: integer; for i=a,b,c do end",
    "for(int64_t i = a, _end = b, _step = c; " ..
    "_step >= 0 ? i <= _end : i >= _end; i += _step) {")
  expect.generate_c(
    "for i=1,<2 do end",
    "for(int64_t i = 1; i < 2; i += 1)")
  expect.generate_c(
    "for i=2,1,-1 do end",
    "for(int64_t i = 2; i >= 1; i += -1)")
  expect.generate_c([[
  local last <const> = -1
  for i=5,0,last do end
  ]], "for(int64_t i = 5, _end = 0; _step >= 0 ? i <= _end : i >= _end; i += last)")
  expect.run_c([[
    local x = 0
    for i=1,10 do x = x + 1 end
    assert(x == 10)
    x = 0
    for i=1,<10 do x = x + 1 end
    assert(x == 9)
    x = 0
    for i=1,10,2 do x = x + 1 end
    assert(x == 5)
    x = 0
    for i=10,1,-1 do x = x + 1 end
    assert(x == 10)
    local step = -2
    x = 0
    for i=10,1,step do x = x + 1 end
    assert(x == 5)
    local s: usize = 0
    for i=10_usize,>0_usize,-1 do
      s = s + i
    end
    assert(s == 55)
  ]])
end)

it("break and continue", function()
  expect.generate_c("while true do break end", "break;")
  expect.generate_c("while true do continue end", "continue;")

  expect.run_c([[
    local a = 0
    for i=1,10 do
      switch i
      case 1 then a = 1 continue
      case 2 then break
      else a = 2
      end
      a = 3
    end
    assert(a == 1)

    a = 0
    while true do
      switch 1
      case 1 then a = 1 break
      end
      a = 2
      break
    end
    assert(a == 1)

    a = 0
    repeat
      switch 1
      case 1 then a = 1 break
      end
      a = 2
    until false
    assert(a == 1)
  ]])
end)

it("goto", function()
  expect.generate_c("::mylabel::\ngoto mylabel", "mylabel:;\n  goto mylabel;")
end)

it("variable declaration", function()
  expect.generate_c("local a: integer", "int64_t a;")
  expect.generate_c("local a: integer = 0", "int64_t a = 0;")
  -- expect.generate_c("local π = 3.14", "double uCF80 = 3.14;")
end)

it("operation on comptime variables", function()
  expect.generate_c([[
    local a <comptime> = false
    local b <comptime> = not a
    local c = b
  ]], "c = true;")
  expect.generate_c([[
    local a <comptime> = 2
    local b <comptime> = -a
    local c = b
  ]], "c = -2;")
  expect.generate_c([[
    local a = @integer == @integer
    local b = @integer ~= @number
  ]], {"a = true;", "b = true;"})
  expect.generate_c([[
    local a <comptime>, b <comptime> = 1, 2
    local c <const> = (@int32)(a * b)
  ]], "static const int32_t c = 2;")
  expect.generate_c([[
    local a <comptime> = 0xffffffffffffffff_u
    local c <const> = a + a
  ]], "static const uint64_t c = 18446744073709551614ULL;")
  expect.generate_c([[
    local a <comptime> = 0x7fffffffffffffff
    local c <const> = a + a
  ]], "static const int64_t c = -2;")
  expect.generate_c([[
    local huge1: float64 = #[math.huge]#
    local huge2: float64 = #[-math.huge]#
    local nan: float64 = #[0.0/0.0]#
    local huge1f: float32 = #[math.huge]#
    local huge2f: float32 = #[-math.huge]#
    local nanf: float32 = #[0.0/0.0]#
    local cllmin: clonglong = -9223372036854775808
    local cllflt: clonglong = 11.0
  ]], {
    "huge1 = NELUA_INF",
    "huge2 = -NELUA_INF",
    "nan = NELUA_NAN",
    "huge1f = NELUA_INFF",
    "huge2f = -NELUA_INFF",
    "nanf = NELUA_NANF",
    "cllmin = (-9223372036854775807LL-1)",
    "cllflt = 11",
  })
  expect.generate_c([[
    local s <comptime> = 'hello\n'_cstring
    local function printf(format: cstring, ...: cvarargs): cint <cimport,nodecl,cinclude'<stdio.h>'> end
    printf(s)
  ]], [[printf((char*)"hello\n");]])
  expect.generate_c([[
    local ADDR: *uinteger <comptime> = (@*uinteger)(0xfffffffff)
    local a = ADDR
  ]], "a = ((nluint64_ptr)0xfffffffff)")
  expect.run_c([[
    -- sum/sub/mul
    assert(3 + 4 == 7)
    assert(3 - 4 == -1)
    assert(3 * 4 == 12)

    -- bor
    assert(3 | 5 == 7)
    --assert(-0xfffffffffffffffd_u64 & 5 == 7)
    --assert(-3 & -5 == -1)
    --assert(-3_i32 & 0xfffffffb_u32 == -7)
  ]])
end)

it("assignment", function()
  expect.generate_c("local a,b = 1,2; a = b" ,"a = b;")
end)

it("multiple assignment", function()
  expect.generate_c("local a,b,x,y=1,2,3,4; a, b = x, y", {
    "_asgntmp_1 = x;", "_asgntmp_2 = y;",
    "a = _asgntmp_1;", "b = _asgntmp_2;" })
  --expect.generate_c("local a: table, x:integer, y:integer; a.b, a[b] = x, y", {
  --  "_asgntmp_1 = x;", "_asgntmp_2 = y;",
  --  "a.b = _asgntmp_1;", "a[b] = _asgntmp_2;" })
  expect.run_c([[
    local a, b = 1,2
    a, b = b, a
    assert(a == 2 and b == 1)
  ]])
end)

it("uses one temporary for plain two-way swaps", function()
  expect.generate_c("local a,b=1,2; a,b=b,a", {
    "_asgntmp_1 = a;", "a = b;", "b = _asgntmp_1;" })
  expect.generate_c([[
    local Pair = @record{a: *integer, b: *integer}
    function Pair:swap() self.a,self.b = self.b,self.a end
  ]], {"_asgntmp_1 = self->a;", "self->a = self->b;", "self->b = _asgntmp_1;"})
  expect.generate_c("local a: integer <volatile>; local b=2; a,b=b,a", {
    "_asgntmp_1 = b;", "_asgntmp_2 = a;" })
  expect.generate_c("local a: int32; local b: int64; a,b=b,a", "_asgntmp_2")
  expect.run_c([[
    local hits = 0
    local Pair = @record{a: integer, b: integer}
    local pair: Pair = {1,2}
    local function get(): *Pair hits = hits + 1; return &pair end
    pair.a,pair.b = get().b,get().a
    assert(hits == 2 and pair.a == 2 and pair.b == 1)
  ]])
end)

it("function definition", function()
  expect.generate_c("local function f() end",
    "void f(void) {\n}")
  expect.generate_c(
    "local function f(): integer return 0 end",
    "int64_t f(void) {\n  return 0;\n")
  expect.generate_c(
    "local function f(a: integer): integer return a end",
    "int64_t f(int64_t a) {\n  return a;\n}")
end)

it("anonymous functions", function()
  expect.generate_c([[
    local R = @record{f: function(integer): R, x: integer}
    local function newR(r: R) return r end
    local a = newR{f = function(x: integer) return newR{x=x} end}
  ]], {
    "return newR((R){.x = x});",
    "a = newR((R){.f = anonfunc});",
  })
  expect.run_c([[
    local function call1(f: function()) f() end
    local function call2(f: function(x: integer): integer) return f(1) end

    call1(function() print 'hello' end)
    assert(call2(function(x: integer) <nosideeffect> return x+1 end) == 2)

    do -- issue #114
      local function f(a: string) end
      local A = function() f('hello world') end
      A()
    end

    do
      local a = (function(): integer return 10 end)()
      assert(a == 10)

      local b = (function(): integer return 10 end)() + 10
      assert(b == 20)
    end
  ]], "hello")
end)

it("poly functions", function()
  expect.run_c([[
    local function f(x: auto, y: auto)
      return x
    end
    f()
    assert(f(1) == 1)
    assert(f(true,2) == true)

    global function get(x: auto)
      return x, x+1
    end
    local i: number, f: number
    i, f = get(1)
    assert(f == 2)

    local function printtype(x: auto)
      ## if x.type.is_float then
        print('float', x)
      ## elseif x.type.is_integral then
        print('integral', x)
      ## elseif x.type.is_boolean then
        print('boolean', x)
      ## elseif x.type.is_boolean then
        print('f', x)
      ## else
        print('unknown')
      ## end
      return x
    end
    assert(printtype(1) == 1)
    assert(printtype(3.14) == 3.14)
    assert(printtype(true) == true)
    assert(printtype(false) == false)
    assert(printtype(f) == f)
    printtype()

    do
      local function f() <polymorphic>
        ## assert(false)
      end
      local function g() <polymorphic>
        return 1
      end
      assert(g() == 1)
    end
  ]])
end)

it("poly function aliases", function()
  expect.run_c([[
    local function f(x: auto) return x + 1 end
    local g = f
    assert(g(1) == 2)
    assert(g(1.0) == 2.0)

    local Foo = @record{}
    function Foo.foo(x: auto) return x + 1 end
    local Boo = @record{}
    local Boo.boo = Foo.foo
    assert(Boo.boo(1) == 2)
    assert(Boo.boo(1.0) == 2.0)
  ]])
end)

it("poly function for records", function()
  expect.run_c([[
    local R = @record{}
    function R.f(x: auto)
      return x
    end
    assert(R.f(1) == 1)
    assert(R.f(2) == 2)
    assert(R.f(true) == true)
    assert(R.f(false) == false)
    local i: integer, b: boolean
    assert(R.f(i) == 0 and R.f(b) == false)

    local R = @record{v: integer}
    function R:f(x: auto)
      return x
    end
    function R:setget(v: auto)
      self.v = v
      return v
    end
    local r: R
    local x = r:setget(1)
    assert(r:f(1) == 1)
    assert(r:f('x') == 'x')
    assert(x == 1)
    assert(r.v == 1)
    assert(r:setget(2) == 2)
    assert(r.v == 2)
  ]])
end)

it("poly functions with comptime arguments", function()
  expect.run_c([[
    local function cast(T: type, value: auto)
      return (@T)(value)
    end

    local a = cast(@boolean, 1)
    assert(a == true)

    local b = cast(@number, 1)
    assert(b == 1.0)

    local c = cast(@number, 2)
    assert(c == 2.0)

    local function iszero(x: auto)
      if x == 0 then
        return true
      else
        return false
      end
    end

    assert(iszero(0) == true)
    assert(iszero(1) == false)
    assert(iszero(2) == false)
  ]])

  expect.run_c([[
    local function f(a: string <comptime>)
       ## if a.value == 'test' then
          return 1
       ## else
          return 2
       ## end
    end

    local function g(a: integer <comptime>)
       ## if a.value == 1 then
          return 1
       ## elseif a.value == 2 then
          return 2
       ## else
          return 0
       ## end
    end

    local function h(a: auto <comptime>)
      ## if a.type.is_niltype then
        return 0
      ## else
        return a
      ## end
    end

    assert(f('test') == 1) assert(f('test') == 1)
    assert(f('else') == 2) assert(f('else') == 2)
    assert(g(1) == 1) assert(g(1) == 1)
    assert(g(2) == 2) assert(g(2) == 2)
    assert(g(3) == 0) assert(g(3) == 0)
    assert(g(4) == 0) assert(g(4) == 0)
    assert(h(1) == 1) assert(h(1) == 1)
    assert(h(2) == 2) assert(h(2) == 2)
    assert(h() == 0) assert(h() == 0)

    local function f(x: function(): integer <comptime>)
      return x()
    end
    local function g1() return 1 end
    local function g2() return 2 end
    assert(f(g1) == 1)
    assert(f(g2) == 2)
    assert(f(function(): integer return 1 end) == 1)
    assert(f(function(): integer return 2 end) == 2)
  ]])
end)

it("recursive functions", function()
  expect.run_c([[
    local function decrement(n: integer): integer
      if n == 0 then
        return 0
      else
        return decrement(n - 1)
      end
    end
    local a: integer = decrement(5)
    assert(a == 0)

    local function fi(x: integer): integer
      if x == 0 then return 0 end
      return fi(x-1)
    end
    fi(3)

    local function fa(x: auto): integer
      if x == 0 then return 0 end
      return fa(x-1)
    end
    fa(3)
  ]])
end)

it("global function definition", function()
  expect.generate_c("local function f() end", "static void f(void);")
  expect.run_c([[
    global function f(x: integer) return x+1 end
    assert(f(1) == 2)
  ]])
end)

it("function return", function()
  expect.generate_c([[
    local function f(): integer return 0 end
  ]], "int64_t f(void) {\n  return 0;")
  expect.generate_c([[
    local function f(): niltype return end
  ]], "return NELUA_NIL;")
  expect.generate_c([[
    local function f(): string return (@string){} end
  ]], "nlstring f(void) {\n  return (nlstring){0};")
  expect.generate_c([[
    local function f() return end
  ]], "return;")
end)

it("function multiple returns", function()
  expect.generate_c([[
    local function f(): (integer, boolean) return 1, true end
  ]], {
    "nlmulret_[%w_]+ f",
    "return %(nlmulret_[%w_]+%){1, true};"
  }, true)
  expect.generate_c([[do
    local function f(): (integer, boolean) return 1, true end
    local a, b = f()
    local c = f()
  end]], {
    "int64_t a = _asgnret_%d+%.r1;",
    "bool b = _asgnret_%d+%.r2;",
    "int64_t c = f%(%)%.r1",
  }, true)
  expect.run_c([[
    local function f(): (integer, boolean) return 1, true end
    local function g() return 2, true end
    local a, b = f()
    local c = g()
    assert(a == 1)
    assert(b == true)
    assert(c == 2)
    a, b = f()
    c = g()
    assert(a == 1)
    assert(b == true)
    assert(c == 2)

    local function t(): (boolean, integer) return false, 1 end
    local function u(): (boolean, number) return t() end
    local a, b, c = 2, u()
    assert(a == 2 and b == false and c == 1)

    local R = @record{x: integer}
    function R.foo(self: *R): (boolean, integer) return true, self.x end
    function R:boo(): (boolean, integer) return true, self.x end
    local r = R{1}
    local function foo(): (boolean, integer) return R.foo(r) end
    local function boo(): (boolean, integer) return r:boo() end
    local a,b = foo()
    assert(a == true and b == 1)
    a,b = boo()
    assert(a == true and b == 1)

    local function f1(): integer
      return 1
    end
    local function f2(): (integer, integer)
      return 1, 2
    end
    local function g1(x: integer)
      assert(x == 1)
    end
    local function g2(x: integer, y: integer)
      assert(x == 1)
      assert(y == 2)
    end
    local function h1(): integer
      return f1()
    end
    local function h2(): (integer, integer)
      return f2()
    end
    local function hh2(): (integer, integer)
      return f2(), 2
    end
    g1(f1())
    g1(f2())
    g2(f1(), 2)
    g2(f2())
    g1(h1())
    g2(h2())
    local a: integer = f1()
    g2(hh2())
    local a: integer = f1()
    assert(a == 1)
    local a: integer = f2()
    assert(a == 1)
    local a: integer, b: integer = f2()
    assert(a == 1 and b == 2)
    a, b = f2()
    assert(a == 1 and b == 2)
    local a: integer, b: integer = f2(), 3
    assert(a == 1 and b == 3)
    assert(f1() == 1)
  ]])
  expect.run_c([[
    local function getf()
      local function f(): (integer, integer)
        return 1, 2
      end
      return f
    end
    local f = getf()
    local a,b = f()
    assert(a == 1 and b == 2)

    do
      local function f() return (@[0]int64){}, 1 end
      local a, b = f()
      assert(b == 1)
    end

    do
      local function f(): (integer, integer) return 1 end
      local function g(): (integer, integer) return end
      local a, b = f()
      assert(a == 1 and b == 0)
      a, b = g()
      assert(a == 0 and b == 0)
    end
  ]])
  expect.run_c([[
    local function f(): integer return 1 end
    local function g(): (integer, integer) return 1,2 end
    local function h(): (integer, integer, integer) return 1,2,3 end
    local function sum(...: varargs): integer
      local n: integer = 0
      ## for i=1,select('#', ...) do
        n = n + #[select(i, ...)]#
      ## end
      return n
    end
    assert(sum(f()) == 1)
    assert(sum(g()) == 3)
    assert(sum(h()) == 6)
    assert(sum((f())) == 1)
    assert(sum((g())) == 1)
    assert(sum((h())) == 1)
  ]])
end)

it("call with multiple args", function()
  expect.generate_c([[do
    local function f(): (integer, boolean) return 1, true end
    local function g(a: int32, b: integer, c: boolean) end
    g(1, f())
  end]], {
    "nlmulret_[%w_]+ _tmp%d+ = f%(%)",
    "g%(1, _tmp%d+.r1, _tmp%d+.r2%);"
  }, true)
  expect.run_c([[do
    local function f(): (integer, integer) return 1, 2 end
    local function g(a: integer, b: integer, c: integer) return a + b + c end
    assert(g(3, f()) == 6)
    assert(g(3, f(), 0) == 4)
    assert(g(3, 0, f()) == 4)
  end]])
end)

it("call with omitted args", function()
  expect.run_c([[do
    local function f(x: integer, y: integer): integer return x+y end
    assert(f() == 0)
    assert(f(1) == 1)
    assert(f(1,2) == 3)

    local function g(x: string) return x end
    assert(g() == '')
    assert(g'a' == 'a')
  end]])
end)

it("call with side effects", function()
  expect.run_c([[do
    local function f(x: integer) print(x) return x end
    local function g(a: integer, b: integer, c: integer) return a+b+c end
    assert(f(1) + f(2) + f(3) == 6)
    assert(g(f(4), f(5), f(6)) == 15)
  end]],"1\n2\n3\n4\n5\n6")

  expect.run_c([[
    local R = @record{x: integer, y: integer, z: integer}
    local function f(x: integer): integer
      print(x)
      return x
    end
    local a: R = {f(1), f(2)}
  ]], "1\n2")
end)

it("unary operator `not`", function()
  expect.generate_c("local x = not true", "x = false;")
  expect.generate_c("local x = not false", "x = true;")
  expect.generate_c("local x = not nil", "x = (!false);")
  expect.generate_c("local x = not nilptr", "x = (!false);")
  expect.generate_c("local x = not 'a'", "x = false;")
  expect.generate_c("local a = true; local x = not a", "x = (!a);")
  --expect.generate_c("local a = nil; local x = not a", "x = true;")
  --expect.generate_c("local a = nilptr; local x = not a", "x = !a;")
end)

it("unary operator `ref`", function()
  expect.generate_c("local a = 1; local x = &a", "x = (&a);")
end)

it("unary operator `unm`", function()
  expect.generate_c("local a = 1; local x = -a", "(-a);")
end)

it("unary operator `deref`", function()
  expect.generate_c("local a: *integer; local x = $a", "x = (*(int64_t*)nelua_assert_deref(a));")
  config.pragmas.nochecks = true
  expect.generate_c("local a: *integer; local x = $a", "x = (*a);")
  expect.generate_c([[
    local UnchekedByteArray = @[0]byte
    local x: UnchekedByteArray = $(@*UnchekedByteArray)(''_cstring)
    local y = &x
  ]], 'static nluint8_arr0 x;')
  expect.generate_c([[
    local R = @record{}
    local r = R()
    local x = &r
    local function f(a: R): void end
    f(x)
  ]], {"R r = {};", "x = (&r)", "f((*x))"})
  expect.generate_c([[
    local R = @record{}
    function R:foo(alloc: auto) end
    local r = R()
    r:foo()
  ]], {"R r = {};", "((&r), NELUA_NIL)"})
  expect.generate_c([[
    local a: *[0]integer
    local function f(x: [0]integer) end
    f($a)
  ]], {"f((*(nlint64_arr0*)a));"})
  config.pragmas.nochecks = nil
end)

it("unary operator `bnot`", function()
  expect.generate_c("local a = 1; local x = ~a", "x = (~a);")
  expect.generate_c("local x = ~1", "x = -2;")
  expect.generate_c("local x = ~-2", "x = 1;")
  expect.generate_c("local x = ~0x2_u8", "x = 253U;")
end)

it("unary operator `len`", function()
  expect.generate_c("local x = #@integer", "x = 8;")
  expect.generate_c("local x = #'asd'", "x = 3;")
  expect.generate_c("local x = #@[4]integer", "x = 32;")
  --expect.generate_c("a = 'asd'; local x = #a", "x = 3;")
end)

it("unary operator `lt`", function()
  expect.generate_c("local a, b = 1, 2; local x = a < b", "a < b")
  expect.generate_c("local x = 1 < 1", "x = false;")
  expect.generate_c("local x = 1 < 2", "x = true;")
  expect.generate_c("local x = 2 < 1", "x = false;")
  expect.generate_c("local x = 'a' < 'a'", "x = false;")
  expect.generate_c("local x = 'a' < 'b'", "x = true;")
  expect.generate_c("local x = 'b' < 'a'", "x = false;")
end)

it("unary operator `le`", function()
  expect.generate_c("local a, b = 1, 2; local x = a <= b", "a <= b")
  expect.generate_c("local x = 1 <= 1", "x = true;")
  expect.generate_c("local x = 1 <= 2", "x = true;")
  expect.generate_c("local x = 2 <= 1", "x = false;")
  expect.generate_c("local x = 'a' <= 'a'", "x = true;")
  expect.generate_c("local x = 'a' <= 'b'", "x = true;")
  expect.generate_c("local x = 'b' <= 'a'", "x = false;")
end)

it("unary operator `gt`", function()
  expect.generate_c("local a, b = 1, 2; local x = a > b", "a > b")
  expect.generate_c("local x = 1 > 1", "x = false;")
  expect.generate_c("local x = 1 > 2", "x = false;")
  expect.generate_c("local x = 2 > 1", "x = true;")
  expect.generate_c("local x = 'a' > 'a'", "x = false;")
  expect.generate_c("local x = 'a' > 'b'", "x = false;")
  expect.generate_c("local x = 'b' > 'a'", "x = true;")
end)

it("unary operator `ge`", function()
  expect.generate_c("local a, b = 1, 2; local x = a >= b", "a >= b")
  expect.generate_c("local x = 1 >= 1", "x = true;")
  expect.generate_c("local x = 1 >= 2", "x = false;")
  expect.generate_c("local x = 2 >= 1", "x = true;")
  expect.generate_c("local x = 'a' >= 'a'", "x = true;")
  expect.generate_c("local x = 'a' >= 'b'", "x = false;")
  expect.generate_c("local x = 'b' >= 'a'", "x = true;")
end)

it("binary operator `eq`", function()
  expect.generate_c("local a, b = 1, 2; local x = a == b", "a == b")
  expect.generate_c("local x = 1 == 1", "x = true;")
  expect.generate_c("local x = 1 == 2", "x = false;")
  expect.generate_c("local x = 1 == '1'", "x = false;")
  expect.generate_c("local x = '1' == 1", "x = false;")
  expect.generate_c("local x = '1' == '1'", "x = true;")
  expect.generate_c("local a,b = 1,2; local x = a == b", "x = (a == b);")
  expect.generate_c("local a: pointer, b: *boolean; local x = a == b", "x = (a == (void*)b);")
  expect.generate_c("local x = 0e12 == 0", "x = true;")
end)

it("binary operator `ne`", function()
  expect.generate_c("local a, b = 1, 2; local x = a ~= b", "a != b")
  expect.generate_c("local x = 1 ~= 1", "x = false;")
  expect.generate_c("local x = 1 ~= 2", "x = true;")
  expect.generate_c("local x = 1 ~= 's'", "x = true;")
  expect.generate_c("local x = 's' ~= 1", "x = true;")
  expect.generate_c("local a,b = 1,2; local x = a ~= b", "x = (a != b);")
end)

it("binary operator `add`", function()
  expect.generate_c("local a, b = 1, 2; local x = a + b",       "a + b")
  expect.generate_c("local x = 3 + 2",       "x = 5;")
  expect.generate_c("local x = 3.0 + 2.0",   "x = 5.0;")
end)

it("binary operator `sub`", function()
  expect.generate_c("local a, b = 1, 2; local x = a - b",       "a - b")
  expect.generate_c("local x = 3 - 2",       "x = 1;")
  expect.generate_c("local x = 3.0 - 2.0",   "x = 1.0;")
end)

it("binary operator `mul`", function()
  expect.generate_c("local a, b = 1, 2; local x = a * b",       "a * b")
  expect.generate_c("local x = 3 * 2",       "x = 6;")
  expect.generate_c("local x = 3.0 * 2.0",   "x = 6.0;")
end)

it("binary operator `div`", function()
  expect.generate_c("local x = 3 / 2",                   "x = 1.5;")
  expect.generate_c("local x = (@float64)(3 / 2)",       "x = 1.5;")
  expect.generate_c("local x = 3 / 2_int64",             "x = 1.5;")
  expect.generate_c("local x = 3.0 / 2",                 "x = 1.5;")
  expect.generate_c("local x = (@integer)(3_i / 2_i)",   "x = (int64_t)1.5;")
  expect.generate_c("local x = (@integer)(3 / 2_int64)", "x = (int64_t)1.5;")
  expect.generate_c("local x =  3 /  4",                 "x = 0.75;")
  expect.generate_c("local x = -3 /  4",                 "x = -0.75;")
  expect.generate_c("local x =  3 / -4",                 "x = -0.75;")
  expect.generate_c("local x = -3 / -4",                 "x = 0.75;")
  expect.generate_c("local a,b = 1,2; local x=a/b",      "x = (a / (double)b);")
  expect.generate_c("local a,b = 1.0,2.0; local x=a/b",  "x = (a / b);")
end)

it("binary operator `idiv`", function()
  expect.generate_c("local x = 3 // 2",      "x = 1;")
  expect.generate_c("local x = 3 // 2.0",    "x = 1.0;")
  expect.generate_c("local x = 3.0 // 2.0",  "x = 1.0;")
  expect.generate_c("local x = 3.0 // 2",    "x = 1.0;")
  expect.generate_c("local x =  7 //  3",    "x = 2;")
  expect.generate_c("local x = -7 //  3",    "x = -3;")
  expect.generate_c("local x =  7 // -3",    "x = -3;")
  expect.generate_c("local x = -7 // -3",    "x = 2;")
  expect.generate_c("local x =  7 //  3.0",  "x = 2.0;")
  expect.generate_c("local x = -7 //  3.0",  "x = -3.0;")
  expect.generate_c("local x =  7 // -3.0",  "x = -3.0;")
  expect.generate_c("local x = -7 // -3.0",  "x = 2.0;")
  expect.generate_c("local a,b = 1_u,2_u; local x=a//b",      "x = (a / b);")
  expect.generate_c("local a,b = 1,2; local x=a//b",      "x = nelua_assert_idiv_nlint64(a, b);")
  expect.generate_c("local a,b = 1.0,2.0; local x=a//b",  "x = floor(a / b);")
  expect.generate_c("local a,b = 1.0_f32,2.0_f32; local x=a//b",  "x = floorf(a / b);")
  expect.generate_c("local a,b = 1.0_f128,2.0_f128; local x=a//b",  "x = floorq(a / b);")
  expect.run_c([[
    do
      local a, b = 7, 3
      assert(a // b == 2)
      assert(-a // b == -3)
      assert(a // -b == -3)
      assert(-a // -b == 2)
      assert(a // a == 1)
    end
    do
      local a, b = 7.0, 3.0
      assert(a // b == 2.0)
      assert(-a // b == -3.0)
      assert(a // -b == -3.0)
      assert(-a // -b == 2.0)
      assert(a // a == 1.0)
    end
    do
      local a: int64, b: int64 = (@int64)(0x8000000000000000), -1
      assert(a // b == a)
      assert(a % b == 0)
    end
  ]])
  config.pragmas.nochecks = true
  expect.generate_c("local a,b = 1,2; local x=a//b",      "x = nelua_idiv_nlint64(a, b);")
  config.pragmas.nochecks = nil
end)

it("binary operator `tdiv`", function()
  expect.generate_c("local x = 3 /// 2",      "x = 1;")
  expect.generate_c("local x = 3 /// 2.0",    "x = 1.0;")
  expect.generate_c("local x = 3.0 /// 2.0",  "x = 1.0;")
  expect.generate_c("local x = 3.0 /// 2",    "x = 1.0;")
  expect.generate_c("local x =  7 ///  3",    "x = 2;")
  expect.generate_c("local x = -7 ///  3",    "x = -2;")
  expect.generate_c("local x =  7 /// -3",    "x = -2;")
  expect.generate_c("local x = -7 /// -3",    "x = 2;")
  expect.generate_c("local x =  7 ///  3.0",  "x = 2.0;")
  expect.generate_c("local x = -7 ///  3.0",  "x = -2.0;")
  expect.generate_c("local x =  7 /// -3.0",  "x = -2.0;")
  expect.generate_c("local x = -7 /// -3.0",  "x = 2.0;")
  expect.generate_c("local x =  7.0 ///  3.0",  "x = 2.0;")
  expect.generate_c("local x = -7.0 ///  3.0",  "x = -2.0;")
  expect.generate_c("local x =  7.0 /// -3.0",  "x = -2.0;")
  expect.generate_c("local x = -7.0 /// -3.0",  "x = 2.0;")
  expect.generate_c("local a,b = 1,2; local x=a///b",      "x = (a / b);")
  expect.generate_c("local a,b = 1.0,2.0; local x=a///b",  "x = trunc(a / b);")
  expect.run_c([[
    do
      local a, b = 7, 3
      assert(a /// b == 2)
      assert(-a /// b == -2)
      assert(a /// -b == -2)
      assert(-a /// -b == 2)
      assert(a /// a == 1)
    end
    do
      local a, b = 7.0, 3.0
      assert(a /// b == 2.0)
      assert(-a /// b == -2.0)
      assert(a /// -b == -2.0)
      assert(-a /// -b == 2.0)
      assert(a /// a == 1.0)
    end
  ]])
end)

it("binary operator `mod`", function()
  --expect.generate_c("local x = a % b")
  expect.generate_c("local x = 3 % 2",       "x = 1;")
  expect.generate_c("local x = 3.0 % 2.0",   "x = 1.0;")
  expect.generate_c("local x = 3.0 % 2",     "x = 1.0;")
  expect.generate_c("local x = 3 % 2.0",     "x = 1.0;")
  expect.generate_c("local x =  7 %  3",     "x = 1;")
  expect.generate_c("local x = -7 %  3",     "x = 2;")
  expect.generate_c("local x =  7 % -3",     "x = -2;")
  expect.generate_c("local x = -7 % -3",     "x = -1;")
  expect.generate_c("local x =  7 %  3.0",   "x = 1.0;")
  expect.generate_c("local x = -7 %  3.0",   "x = 2.0;")
  expect.generate_c("local x =  7 % -3.0",   "x = -2.0;")
  expect.generate_c("local x = -7 % -3.0",   "x = -1.0;")
  expect.generate_c("local x = -7.0 % 3.0",  "x = 2.0;")
  expect.generate_c("local a, b = 3, 2;     local x = a % b", "x = nelua_assert_imod_nlint64(a, b);")
  expect.generate_c("local a, b = 3_u, 2_u; local x = a % b", "x = (a % b);")
  expect.generate_c("local a, b = 3.0, 2;   local x = a % b", "x = nelua_fmod(a, b);")
  expect.generate_c("local a, b = 3, 2.0;   local x = a % b", "x = nelua_fmod(a, b);")
  expect.generate_c("local a, b = 3.0, 2.0; local x = a % b", "x = nelua_fmod(a, b);")
  expect.run_c([[
    do
      local a, b = 7, 3
      assert(a % b == 1)
      assert(-a % b == 2)
      assert(a % -b == -2)
      assert(-a % -b == -1)
      assert(a % a == 0)
    end
    do
      local a, b = 7.0, 3.0
      assert(a % b == 1.0)
      assert(-a % b == 2.0)
      assert(a % -b == -2.0)
      assert(-a % -b == -1.0)
      assert(a % a == 0.0)
    end
  ]])
  config.pragmas.nochecks = true
  expect.generate_c("local a, b = 3, 2;     local x = a % b", "x = nelua_imod_nlint64(a, b);")
  config.pragmas.nochecks = nil
end)

it("binary operator `tmod`", function()
  expect.generate_c("local x = 3 %%% 2",       "x = 1;")
  expect.generate_c("local x = 3.0 %%% 2.0",   "x = 1.0;")
  expect.generate_c("local x = 3.0 %%% 2",     "x = 1.0;")
  expect.generate_c("local x = 3 %%% 2.0",     "x = 1.0;")
  expect.generate_c("local x =  7 %%%  3",     "x = 1;")
  expect.generate_c("local x = -7 %%%  3",     "x = -1;")
  expect.generate_c("local x =  7 %%% -3",     "x = 1;")
  expect.generate_c("local x = -7 %%% -3",     "x = -1;")
  expect.generate_c("local x =  7 %%%  3.0",   "x = 1.0;")
  expect.generate_c("local x = -7 %%%  3.0",   "x = -1.0;")
  expect.generate_c("local x =  7 %%% -3.0",   "x = 1.0;")
  expect.generate_c("local x = -7 %%% -3.0",   "x = -1.0;")
  expect.generate_c("local x = -7.0 %%% 3.0",  "x = -1.0;")
  expect.generate_c("local a, b = 3, 2;     local x = a %%% b", "x = (a % b);")
  expect.generate_c("local a, b = 3_u, 2_u; local x = a %%% b", "x = (a % b);")
  expect.generate_c("local a, b = 3.0, 2;   local x = a %%% b", "x = fmod(a, b);")
  expect.generate_c("local a, b = 3, 2.0;   local x = a %%% b", "x = fmod(a, b);")
  expect.generate_c("local a, b = 3.0, 2.0; local x = a %%% b", "x = fmod(a, b);")
  expect.run_c([[
    do
      local a, b = 7, 3
      assert(a %%% b == 1)
      assert(-a %%% b == -1)
      assert(a %%% -b == 1)
      assert(-a %%% -b == -1)
      assert(a %%% a == 0)
    end
    do
      local a, b = 7.0, 3.0
      assert(a %%% b == 1.0)
      assert(-a %%% b == -1.0)
      assert(a %%% -b == 1.0)
      assert(-a %%% -b == -1.0)
      assert(a %%% a == 0.0)
    end
  ]])
end)


it("binary operator `pow`", function()
  --expect.generate_c("local x = a ^ b")
  expect.generate_c("local a,b = 2,2; local x = a ^ b", "x = pow(a, b);")
  expect.generate_c("local x = 2 ^ 2", "x = 4.0;")
  expect.generate_c("local x = 2_f32 ^ 2_f32", "x = 4.0f;")
  expect.generate_c("local a,b = 2_f32,2_f32; local x = a ^ b", "x = powf(a, b);")
  expect.generate_c("local a,b = 2_f64,2_f64; local x = a ^ b", "x = pow(a, b);")
  expect.generate_c("local a,b = 2_cld,2_cld; local x = a ^ b", "x = powl(a, b);")
end)

it("binary operator `band`", function()
  expect.generate_c("local x = 3 & 5",                   "x = 1;")
  expect.generate_c("local x = -0xfffffffd & 5",         "x = 1;")
  expect.generate_c("local x = -3 & -5",                 "x = -7;")
  expect.generate_c("local x = -3_i32 & 0xfffffffb_u32", "x = -7;")
end)

it("binary operator `bor`", function()
  expect.generate_c("local a,b = 1,2; local x = a | b", "(a | b);")
  expect.generate_c("local x = 3 | 5", "x = 7;")
  expect.generate_c("local x = 3 | -5", "x = -5;")
  expect.generate_c("local x = -0xfffffffffffffffd | 5", "x = 7;")
  expect.generate_c("local x = -3 | -5", "x = -1;")
end)

it("binary operator `bxor`", function()
  expect.generate_c("local a,b = 1,2; local x = a ~ b", "(a ^ b);")
  expect.generate_c("local x = 3 ~ 5", "x = 6;")
  expect.generate_c("local x = 3 ~ -5", "x = -8;")
  expect.generate_c("local x = -3 ~ -5", "x = 6;")
end)

it("binary operator `shl`", function()
  expect.generate_c("local a,b = 1,2; local x = a << b", "nelua_shl_nlint64(a, b)")
  expect.generate_c("local x = 6 << 1", "x = 12;")
  expect.generate_c("local x = 6 << 0", "x = 6;")
  expect.generate_c("local x = 6 << -1", "x = 3;")
end)

it("binary operator `shr`", function()
  expect.generate_c("local a,b = 1,2; local x = a >> b", "nelua_shr_nlint64(a, b)")
  expect.generate_c("local x = 6 >> 1", "x = 3;")
  expect.generate_c("local x = 6 >> 0", "x = 6;")
  expect.generate_c("local x = 6 >> -1", "x = 12;")
end)

it("binary operator `asr`", function()
  expect.generate_c("local a,b = 1,2; local x = a >>> b", "nelua_asr_nlint64(a, b)")
  expect.generate_c("local x = 6 >>> 1", "x = 3;")
  expect.generate_c("local x = 6 >>> 0", "x = 6;")
  expect.generate_c("local x = 6 >>> -1", "x = 12;")
  expect.generate_c("local x = -5 >>> 1", "x = -3;")
end)

it("binary shifting", function()
  expect.run_c([[
    local a: int64 = 6
    assert((a << 64) == 0)
    assert((a >> 64) == 0)
    assert((a << -64) == 0)
    assert((a >> -64) == 0)
    assert((a >> 1) == 3)
    assert((a >> 63) == 0)
    assert((a << 63) == 0)
    assert((a << 62) == -9223372036854775807-1)
    assert((a >> -1) == 12)
    assert((a << 1) == 12)
    assert((a << -1) == 3)

    do
      local a: int64, b: int64 = -8, 32
      assert((a >> b) == 0xffffffff)
      assert((a >> 32) == 0xffffffff)
      assert((-8 >> 32) == 0xffffffff)
      assert((-8 >> b) == 0xffffffff)
    end

    do
      local a: int64, b: int64 = 0x4000000000000000, 1
      assert((a << b) == (@int64)(0x8000000000000000))
      assert((a << 1) == (@int64)(0x8000000000000000))
      assert((0x4000000000000000 << b) == (@int64)(0x8000000000000000))
      assert((0x4000000000000000 << 1) == (@int64)(0x8000000000000000))
    end

    do
      local a = -0x4d
      local i: [10]integer = {0,1,2,3,4,5,6,7,8,65}

      assert(-0x4d >>> 0 == -77)
      assert(-0x4d >>> 1 == -39)
      assert(-0x4d >>> 2 == -20)
      assert(-0x4d >>> 3 == -10)
      assert(-0x4d >>> 4 == -5)
      assert(-0x4d >>> 5 == -3)
      assert(-0x4d >>> 6 == -2)
      assert(-0x4d >>> 7 == -1)
      assert(-0x4d >>> 8 == -1)
      assert(-0x4d >>> 65 == -1)

      assert(a >>> i[0] == -77) assert(-0x4d >>> i[0] == -77) assert(a >>> 0 == -77)
      assert(a >>> i[1] == -39) assert(-0x4d >>> i[1] == -39) assert(a >>> 1 == -39)
      assert(a >>> i[2] == -20) assert(-0x4d >>> i[2] == -20) assert(a >>> 2 == -20)
      assert(a >>> i[3] == -10) assert(-0x4d >>> i[3] == -10) assert(a >>> 3 == -10)
      assert(a >>> i[4] == -5) assert(-0x4d >>> i[4] == -5) assert(a >>> 4 == -5)
      assert(a >>> i[5] == -3) assert(-0x4d >>> i[5] == -3) assert(a >>> 5 == -3)
      assert(a >>> i[6] == -2) assert(-0x4d >>> i[6] == -2) assert(a >>> 6 == -2)
      assert(a >>> i[7] == -1) assert(-0x4d >>> i[7] == -1) assert(a >>> 7 == -1)
      assert(a >>> i[8] == -1) assert(-0x4d >>> i[8] == -1) assert(a >>> 8 == -1)
      assert(a >>> i[9] == -1) assert(-0x4d >>> i[9] == -1) assert(a >>> 65 == -1)
    end
  ]])
end)

it("binary operator `concat`", function()
  expect.generate_c("local x = 'a' .. 'b'", [["ab"]])
end)

it("string comparisons", function()
  expect.generate_c("local a,b = 'a','b'; local x = a == b", "nelua_eq_string(a, b)")
  expect.generate_c("local a,b = 'a','b'; local x = a ~= b", "!nelua_eq_string(a, b)")
  -- array fields compare by the field size, not the record size
  expect.generate_c([[
    local R = @record{x: integer, arr: [2]int8}
    local a: R, b: R
    local x = a == b
  ]], "return a.x == b.x && memcmp(a.arr, b.arr, sizeof(a.arr)) == 0;")
  expect.run_c([[
    local R = @record{arr: [2]int8, x: integer}
    local U = @union{a: integer, b: [10]int8}
    local S = @record{u: U, c: int8}
    local a: R = {arr = {1, 2}, x = 3}
    local b: R = {arr = {1, 2}, x = 3}
    assert(a == b)
    b.arr[1] = 9
    assert(a ~= b)
    assert(#U == 16 and #S == 24)
    local s: S = {c = 1}
    local t: S = {c = 1}
    assert(s == t)
    t.u.b[9] = 1
    assert(s ~= t)
  ]])
  expect.run_c([[
    assert('a' == 'a')
    assert(not ('a' ~= 'a'))
    assert('a' ~= 'b')
    assert(not ('a' == 'b'))
    local a = 'a'
    local b = 'b'
    assert(a == a)
    assert(not (a ~= a))
    assert(a ~= b)
    assert(not (a == b))
  ]])
end)

it("array comparisons", function()
  expect.run_c([[
    local A = @[4]integer
    local a: A = {1,2,3,4}
    local b: A = {1,2,3,4}
    local c: A = {1,2,3,5}
    assert(a == a)
    assert(a == (@[4]integer){1,2,3,4})
    assert(a ~= (@[4]integer){1,2,3,5})
    assert(a == b)
    assert(not (a ~= b))
    assert(not (a == c))
    assert(a ~= c)
]])
end)

it("number comparisons", function()
  expect.run_c([[
    local a: int32 = -1
    local b: uint32 = 0xffffffff
    assert(not (@uint32)(a) ~= b)
    assert((@uint32)(a) == b)
    assert((@uint32)(a) <= b)
    assert((@uint32)(a) >= b)
    assert(not ((@uint32)(a) < b))
    assert(not (b > (@uint32)(a)))
    assert(not (a == b)) assert(not (b == a))
    assert(a ~= b) assert(b ~= a)
    assert(a <= b) assert(b >= a)
    assert(a < b) assert(b > a)

    do
      local a: usize, b: isize, c: isize
      local d = a - b
      assert(a - b >= c)
    end

    do
      local a: integer = 2
      local b: number = 2.1
      local c: number = 2.0
      assert(a ~= b)
      assert(a == c)
    end

    do
      local i: int8 = -1
      assert(i < '0'_byte)
    end

    do
      local a: uinteger = 2
      assert(not (a < -1))
      assert(not (a <= -1))
      assert(not (a == -1))
    end
]])
end)

it("record comparisons", function()
  expect.run_c([[
    local R = @record{x: integer, y: integer}
    local a: R = {1,1}
    local b: R = {1,1}
    local c: R = {2,2}

    assert(a == a)
    assert(a == R{1,1})
    assert(a == b)
    assert(not (a ~= b))
    assert(not (a == c))
    assert(a ~= c)


    local P = @record{x: R}
    local a: P = {{1}}
    local b: P = {{1}}
    local c: P = {{2}}
    assert(a == a)
    assert(a == b)
    assert(not (a ~= b))
    assert(not (a == c))
    assert(a ~= c)


    local Q = @record{x: [2]integer}
    local a: Q = {{1,2}}
    local b: Q = {{1,2}}
    local c: Q = {{1,3}}
    assert(a == a)
    assert(a == b)
    assert(not (a ~= b))
    assert(not (a == c))
    assert(a ~= c)

    local r: record{}
    assert(r == r)

    local pq: *Q = &a
    assert(($pq == 0) == false)
    assert(($pq ~= 0) == true)
]])
end)
it("record comparisons with field metamethods", function()
  -- a field type's `__eq` is called instead of comparing its bytes
  expect.generate_c([[
    local P = @record{x: number}
    function P.__eq(a: P, b: P): boolean return a.x == b.x end
    local R = @record{p: P, n: integer}
    local a: R, b: R
    local x = a == b
  ]], "return P___eq(a.p, b.p) && a.n == b.n;")
  -- arrays of such types loop over the elements, arrays of scalars keep the memcmp fast path
  expect.generate_c([[
    local P = @record{x: number}
    function P.__eq(a: P, b: P): boolean return a.x == b.x end
    local R = @record{ps: [2]P, ns: [2]integer}
    local a: R, b: R
    local x = a == b
  ]], {"if(!P___eq(a[i], b[i])) return false;",
       "return nelua_eq_P_arr2((P_ptr)a.ps, (P_ptr)b.ps) && memcmp(a.ns, b.ns, sizeof(a.ns)) == 0;"})
  -- an `__eq` taking pointers gets the fields (and array elements) referenced
  expect.generate_c([[
    local P = @record{x: number}
    function P.__eq(a: *P, b: *P): boolean return a.x == b.x end
    local R = @record{p: P, ps: [2]P}
    local a: R, b: R
    local x = a == b
  ]], {"if(!P___eq(&a[i], &b[i])) return false;",
       "return P___eq(&a.p, &b.p) && nelua_eq_P_arr2((P_ptr)a.ps, (P_ptr)b.ps);"})
  -- string fields compare by content like a direct `==`, without requiring 'string'
  expect.generate_c([[
    local R = @record{s: string, ss: [2]string, n: integer}
    local a: R, b: R
    local x = a == b
  ]], {"if(!nelua_eq_string(a[i], b[i])) return false;",
       "return nelua_eq_string(a.s, b.s) && nelua_eq_nlstring_arr2((nlstring_ptr)a.ss, (nlstring_ptr)b.ss) && a.n == b.n;"})
  expect.generate_c([[
    require 'string'
    local R = @record{s: string}
    local a: R, b: R
    local x = a == b
  ]], "return nelua_eq_string(a.s, b.s);")
  -- comparing pointers to such records compares the pointers
  expect.generate_c([[
    local P = @record{x: number}
    function P.__eq(a: P, b: P): boolean return a.x == b.x end
    local R = @record{p: P}
    local a: R, b: R
    local pa: *R, pb: *R = &a, &b
    local x = pa == pb
  ]], "x = (pa == pb);")
  -- a custom `__eq` on a field (tolerance compare) decides the record equality
  expect.run_c([[
    require 'math'
    local Point = @record{x: number, y: number}
    function Point.__eq(a: Point, b: Point): boolean
      return math.abs(a.x - b.x) < 0.01 and math.abs(a.y - b.y) < 0.01
    end
    local S = @record{p: Point, n: integer}
    local s1: S = {p = {1.0, 2.0}, n = 1}
    local s2: S = {p = {1.001, 2.0}, n = 1}
    assert(s1.p == s2.p)
    assert(s1 == s2) assert(not (s1 ~= s2))
    s2.n = 2
    assert(s1 ~= s2) assert(not (s1 == s2))
    s2.n = 1
    s2.p.x = 1.5
    assert(s1 ~= s2)

    -- arrays of such records, nested arrays, plain arrays and nested plain records
    local Inner = @record{p: Point, k: integer}
    local A = @record{ps: [2]Point, grid: [2][2]Point, ns: [3]integer, inner: Inner}
    local a1: A = {ps = {{1,2},{3,4}}, grid = {{{1,2},{3,4}},{{5,6},{7,8}}}, ns = {1,2,3}, inner = {{1,1}, 1}}
    local a2: A = {ps = {{1.001,2},{3,4}}, grid = {{{1,2},{3,4}},{{5,6},{7,8.001}}}, ns = {1,2,3}, inner = {{1,1.001}, 1}}
    assert(a1 == a2) assert(not (a1 ~= a2))
    a2.ns[2] = 4
    assert(a1 ~= a2)
    a2.ns[2] = 3
    a2.grid[1][1].y = 9
    assert(a1 ~= a2)
    a2.grid[1][1].y = 8
    a2.inner.p.x = 2
    assert(a1 ~= a2)

    -- an `__eq` with `auto` arguments is instantiated for the field type
    local Int = @record{x: integer, junk: integer}
    function Int.__eq(a: auto, b: auto): boolean return a.x == b.x end
    local Z = @record{i: Int}
    local z1: Z = {i = {1, 10}}
    local z2: Z = {i = {1, 20}}
    assert(z1 == z2)
    z2.i.x = 2
    assert(z1 ~= z2)

    -- an `__eq` that cannot compare two values of the field type is not used
    local Odd = @record{x: integer}
    function Odd.__eq(a: Odd, b: integer): boolean return a.x == b end
    local W = @record{o: Odd}
    local function same(a: W, b: W): boolean return a == b end
    assert(same({{1}}, {{1}}))
    assert(not same({{1}}, {{2}}))

    -- an `__eq` taking its arguments by pointer agrees with the direct field compare
    local Q = @record{x: integer, junk: integer}
    function Q.__eq(a: *Q, b: *Q): boolean return a.x == b.x end
    local QR = @record{q: Q, qs: [2]Q}
    local qr1: QR = {q = {1, 10}, qs = {{1, 10}, {2, 20}}}
    local qr2: QR = {q = {1, 20}, qs = {{1, 11}, {2, 21}}}
    assert(qr1.q == qr2.q)
    assert(qr1 == qr2) assert(not (qr1 ~= qr2))
    qr2.qs[1].x = 3
    assert(qr1 ~= qr2)

    -- pointers to such records are compared as pointers
    local pz1: *Z, pz2: *Z = &z1, &z2
    assert(pz1 ~= pz2) assert(not (pz1 == pz2))
    assert(pz1 == &z1)
  ]])
  -- an error instantiating a field `__eq` points at the `==`
  expect.run_error_c([[
    local P = @record{x: integer}
    function P.__eq(a: auto, b: auto): boolean return a.x == b.nope end
    local R = @record{p: P}
    local r1: R, r2: R
    local x = r1 == r2
  ]], {"cannot index field 'nope'", ":5:18: from: polymorphic function instantiation"})
  -- string fields compare by content, with or without the 'string' module
  expect.run_c([[
    local R = @record{s: string, ss: [2]string, n: integer}
    local buf: [4]cchar = {97, 98, 99, 0}
    local s1: string = "abc"
    local s2: string = {data = (@*[0]byte)(&buf[0]), size = 3}
    assert(s1 == s2 and s1.data ~= s2.data)
    local r1: R = {s = s1, ss = {s1, "x"}, n = 1}
    local r2: R = {s = s2, ss = {s2, "x"}, n = 1}
    assert(r1 == r2) assert(not (r1 ~= r2))
    r2.ss[1] = "y"
    assert(r1 ~= r2)
    r2.ss[1] = "x"
    r2.s = "abd"
    assert(r1 ~= r2)
  ]])
  expect.run_c([[
    require 'string'
    local R = @record{s: string, n: integer}
    local s1: string = "abc"
    local s2: string = string.copy("abc")
    assert(s1 == s2 and s1.data ~= s2.data)
    local r1: R = {s = s1, n = 1}
    local r2: R = {s = s2, n = 1}
    assert(r1 == r2) assert(not (r1 ~= r2))
    r2.n = 2
    assert(r1 ~= r2)
  ]])
  -- a variant field compares through its `__eq`, the unused union bytes are ignored
  expect.run_c([[
    require 'variant'
    local V = @variant(integer, string)
    local R = @record{v: V, n: integer}
    local a: R, b: R
    a.v:set("hello world, a long string")
    a.v:set(1)
    b.v:set(1)
    assert(a.v == b.v)
    assert(a == b) assert(not (a ~= b))
    b.v:set(2)
    assert(a ~= b) assert(not (a == b))
    b.v:set("hello world, a long string")
    assert(a ~= b)
    a.v:set("hello world, a long string")
    assert(a == b)
    a.v:clear()
    assert(a ~= b)
    b.v:clear()
    assert(a == b)
    local vs1: [2]V, vs2: [2]V
    vs1[0]:set("padding") vs1[0]:set(3) vs2[0]:set(3)
    local AV = @record{vs: [2]V}
    assert((@AV){vs1} == (@AV){vs2})
    vs2[1]:set(4)
    assert((@AV){vs1} ~= (@AV){vs2})
  ]])
end)

it("binary conditional operators", function()
  expect.generate_c("local a: pointer, b: pointer; local x = a or b",  [[({
    void* t1_ = a;
    void* t2_ = NULL;
    bool cond_ = (t1_ != NULL);
    if(!cond_) {
      t2_ = b;
    }
    cond_ ? t1_ : t2_;
  })]])
  expect.generate_c("local a: pointer, b: pointer; local x = a and b",  [[({
    void* t1_ = a;
    void* t2_ = NULL;
    bool cond_ = (t1_ != NULL);
    if(cond_) {
      t2_ = b;
      cond_ = (t2_ != NULL);
    }
    cond_ ? t2_ : NULL;
  })]])
  expect.generate_c([[
    local a: boolean, b: integer, c: number
    local x = a and b or c
  ]], "x = (a ? (double)b : c);")
  expect.generate_c([[
    local p: pointer
    local i: integer = 1
    local b: boolean = i == 0 or p
    local b2 = (@boolean)(i == 0 or p)
  ]], {
    "b = ((i == 0) || (p != NULL));",
    "b2 = ((i == 0) || (p != NULL));"
  })
  expect.generate_c([[
    local p: *integer
    local a: pointer, b: pointer
    if p and a == b then end
    while p and a == b do end
  ]], {
    "if(((p != NULL) && (a == b)))",
    "while(((p != NULL) && (a == b)))"
  })
  expect.run_c([[
    local a = 2 or 3
    assert(a == 2)
    assert((2 and 3) == 3)
    assert((0 or 1) == 0)
    --assert(nilptr or 1)
    --assert(1 or 's')

    assert((false or false) == false)
    assert((false or true) == true)
    assert((true or false) == true)
    assert((false and false) == false)
    assert((false and true) == false)
    assert((true and false) == false)

    assert((true and true or true) == true)
    assert((true and true or false) == true)
    assert((true and false or true) == true)
    assert((true and false or false) == false)
    assert((false and true or true) == true)
    assert((false and true or false) == false)
    assert((false and false or true) == true)
    assert((false and false or false) == false)

    assert(('' and true or false) == true)
    assert((0 and true or false) == true)
    assert((false and true or false) == false)
    assert((true and false or true) == true)
    assert((nil and false or true) == true)
    assert((niltype and false or true) == true)
    assert((niltype and 'true' or 'false') == 'true')

    assert((false and 1 or 2) == 2)
    assert((true and 1 or 2) == 1)
    -- assert((true and 1 and 2 or 3) == 2)
    -- assert((false and 1 and 2 or 3) == 3)
    assert((false and 0xff_uint8 or 0xffff_uint16) == 0xffff)

    local p: pointer = nilptr
    local pa: pointer = &a
    assert((p and p or pa) == pa)
    assert((pa and pa or p) == pa)

    local t1, t2 = false, false
    if (2 or 1) == 2 then t1 = true end
    if (2 and 0) == 0 then t2 = true end
    assert(t1)
    assert(t2)

    do
      local a: auto = -1_i16
      local b: auto = 1_u32
      assert(a < b == true)   assert(a < a == false)
      assert(b < a == false)  assert(b < b == false)
      assert(a <= b == true)  assert(a <= a == true)
      assert(b <= a == false) assert(b <= b == true)
      assert(a > b == false)  assert(a > a == false)
      assert(b > a == true)   assert(b > b == false)
      assert(a >= b == false) assert(a >= a == true)
      assert(b >= a == true)  assert(b >= b == true)
      assert(a == b == false) assert(a == a == true)
      assert(b == a == false) assert(b == b == true)
    end

    do
      local p: pointer
      local b: boolean = true
      assert(not (p or b) == false)
      assert(not (b and p) == true)
    end

    do
      assert(not (true == 1))
      assert(not (false == 1))
      assert(true ~= 1)
      assert(false ~= 1)
    end

    do
      local btrue: boolean = true
      local bfalse: boolean = false
      local one: integer = 1
      assert(not (btrue == one))
      assert(not (bfalse == one))
      assert(btrue ~= one)
      assert(bfalse ~= one)
    end
  ]])
end)

it("expressions with side effects", function()
  expect.generate_c([[do
    local function f() return 1 end
    local a = f() + 1
  end]],  "int64_t a = (f() + 1)")
  expect.generate_c([[do
    local function f() return 1 end
    local function g() return 1 end
    local a = f() + g()
  end]],  [[int64_t a = (f() + g());]])
  expect.run_c([[
    local function f() return 1 end
    local function g() return 2 end
    local a = f() + g()
    assert(a == 3)
  ]])
end)

it("statement expressions", function()
  expect.run_c([[
    do
      local x = 1
      local a = (do in x end)
      assert(a == 1)
      assert((do in (1+4)*2 end) == 10)

      local function f(cond1: boolean, cond2: boolean)
        return (do
          if cond1 and cond2 then
            in 12
          elseif cond1 then
            in 1
          elseif cond2 then
            in 2
          else
            in 0
          end
        end)
      end

      assert(f(true, true) == 12)
      assert(f(true, false) == 1)
      assert(f(false, true) == 2)
      assert(f(false, false) == 0)
    end

    do
      ## local function f(x, a, b)
        local r = (#[x]# << #[a]#) >> #[b]#
        r = r + 4
        in r
      ## end

      local x = 0xff
      local y = #[f]#(x, 2, 3)
      assert(y == 131)
    end

    do
      local x = (do
        if true then
          in 10
        else
          in 20
        end
        in 30
      end)
      assert(x == 10)
    end
  ]])
end)

it("replacement macros" ,function()
  expect.run_c([[
    do -- statements
      ## local function statmul(res, a, b)
        #[res]# = #[a]# * #[b]#
      ## end

      local a, b = 2, 3
      local res
      #[statmul]#(res, a, b)
      assert(res == 6)
    end

    do -- expressions
      ## local function mul(a, b)
        in #[a]# * #[b]#
      ## end
      local a, b = 2, 3
      assert(#[mul]#(a, b) == 6)
      #[mul]#(a, b)
    end
  ]])
end)

it("c types", function()
  expect.generate_c("local a: integer", "int64_t a;")
  expect.generate_c("local a: number", "double a;")
  expect.generate_c("local a: byte", "uint8_t a;")
  expect.generate_c("local a: float128", "__float128 a;")
  expect.generate_c("local a: float64", "double a;")
  expect.generate_c("local a: float32", "float a;")
  expect.generate_c("local a: pointer", "void* a;")
  expect.generate_c("local a: int128", "__int128 a;")
  expect.generate_c("local a: int64", "int64_t a;")
  expect.generate_c("local a: int32", "int32_t a;")
  expect.generate_c("local a: int16", "int16_t a;")
  expect.generate_c("local a: int8", "int8_t a;")
  expect.generate_c("local a: isize", "intptr_t a;")
  expect.generate_c("local a: uint128", "unsigned __int128 a;")
  expect.generate_c("local a: uint64", "uint64_t a;")
  expect.generate_c("local a: uint32", "uint32_t a;")
  expect.generate_c("local a: uint16", "uint16_t a;")
  expect.generate_c("local a: uint8", "uint8_t a;")
  expect.generate_c("local a: usize", "uintptr_t a;")
  expect.generate_c("local a: boolean", "bool a;")

  expect.generate_c("local a: clongdouble", "long double a;")
  expect.generate_c("local a: cdouble", "double a;")
  expect.generate_c("local a: cfloat", "float a;")
  expect.generate_c("local a: cschar", "signed char a;")
  expect.generate_c("local a: cchar", "char a;")
  expect.generate_c("local a: cshort", "short a;")
  expect.generate_c("local a: cint", "int a;")
  expect.generate_c("local a: clong", "long a;")
  expect.generate_c("local a: clonglong", "long long a;")
  expect.generate_c("local a: cptrdiff", "ptrdiff_t a;")
  expect.generate_c("local a: cuchar", "unsigned char a;")
  expect.generate_c("local a: cushort", "unsigned short a;")
  expect.generate_c("local a: cuint", "unsigned int a;")
  expect.generate_c("local a: culong", "unsigned long a;")
  expect.generate_c("local a: culonglong", "unsigned long long a;")
  expect.generate_c("local a: csize", "size_t a;")

  expect.generate_c("do local a: float128 end", "__float128 a = 0.0q;")
  expect.generate_c("do local a: float64 end", "double a = 0.0;")
  expect.generate_c("do local a: float32 end", "float a = 0.0f;")
  expect.generate_c("do local a: clongdouble end", "long double a = 0.0l;")
  expect.generate_c("do local a: cdouble end", "double a = 0.0;")
  expect.generate_c("do local a: cfloat end", "float a = 0.0f;")
end)

it("reserved names quoting", function()
  expect.config.srcname = 'mymod'
  expect.generate_c("local default: integer", "int64_t mymod_default;")
  expect.generate_c("local NULL: integer = 0", "int64_t mymod_NULL = 0;")
  expect.generate_c("do local default: integer end", "int64_t default_ = 0;")
  expect.generate_c("do local NULL: integer = 0 end", "int64_t NULL_ = 0;")
  expect.config.srcname = nil
  expect.generate_c([[
    local R = @record{default: integer}
    local r = R{default = 5}
    assert(r.default == 5)
    local U = @union{default: integer, value: integer}
    local u = U{default = 7}
    assert(u.default == 7)
  ]], {
    'int64_t default_;',
    '.default_ = 5',
    'r.default_ == 5',
    '.default_ = 7',
    'u.default_ == 7',
  })
  expect.run_c([[
    local function struct(double: integer)
      local default: integer
      default = 1
      return default + double
    end
    print(struct(1))
  ]], "2")
end)

it("variable shadowing", function()
  expect.run_c([[
    local a = 1
    assert(a == 1)
    local a = 2
    assert(a == 2)
    local a = 3
    assert(a == 3)

    local function f() return 1 end
    assert(f() == 1)
    local function f() return 2 end
    assert(f() == 2)

    local a2 = 4
    assert(a2 == 4)

    local x, y = 1, 2
    local x = x + y
    assert(x == 3)

    local function exit(code: cint) <cimport> end
    local function exit(code: cint) <cimport> end
    exit(0)

    do -- issue #243
      local function time(timer: *ctime_t): ctime_t <cimport,cinclude'<time.h>',nodecl> end
      local time = time(nilptr)
      assert(time > 0)
    end
  ]])
end)

it("any type", function()
  expect.run_error_c([[
    local row_pix: integer = (true and 1) * 2
  ]], "not supported yet")
  expect.run_error_c([[
    local row_pix: integer = -(true and 1)
  ]], "not supported yet")
  expect.run_error_c("local a: any", "not supported yet")
  expect.run_error_c([[
    local function f(...) return ... end
  ]], "not supported yet")
  expect.run_error_c([[
    local function f(...) return 1 end
  ]], "not supported yet")
end)

it("table type", function()
  expect.run_error_c("local a = {}", "not supported yet")
end)

it("cstring and string", function()
  expect.run_c([[
    local a = 'hello'
    print(a)
    local b: cstring = a
    print(b)

    do
      local c: cstring = 'hello'
      local s: string = (@string)(c)
      assert(#s == 5)
      assert(#c == 5)
    end

    do
      local s: string = 'hello'
      local c: cstring = (@cstring)(s)
      assert(#s == 5)
      assert(#c == 5)
    end

    do
      local s: [4]byte = {'a'_byte,'b'_byte,0}
      local c: cstring = &s
      assert(#c == 2)
      assert(c == 'ab')
    end
    assert(#(@cstring)('hello') == 5)
  ]], "hello\nhello")
end)

it("arrays", function()
  expect.generate_c(
    "local a: array(boolean, 10)",
    {"v[10];} nlboolean_arr10"})
  expect.generate_c([[
    local Range = @record{ptr: pointer, size: usize}
    local ImageData = @record{subimage: [8][4]Range}
    local ImageDesc = @record{data: ImageData}
    local imgdesc: ImageDesc
    imgdesc.data.subimage[0][0] = {ptr=nilptr, size = 0}
  ]], {
    [[Range subimage[8][4];]],
    [[imgdesc.data.subimage[0][0] = ]],
  })
  expect.run_c([[
    do
      local a: array(boolean, 1)
      assert(a[0] == false)
      assert(#a == 1)
      a[0] = true
      assert(a[0] == true)
      a = {}
      assert(a[0] == false)
    end

    do
      local a: []integer = {1,2,3,4}
      local b: array(integer, 4) = a
      local c: auto = (@[]integer){1,2,3,4}

      assert(b[0] == 1 and b[1] == 2 and b[2] == 3 and b[3] == 4)
      assert(#b == 4)
      assert(#c == 4)
    end

    do
      local words: [2]cstring = {
        "hello",
        "world",
      }
      assert(words[0] == "hello")
      local i: usize = 1
      assert(words[i] == "world")
      assert(#words == 2)
    end

    do
      local cs: cstring = 'a'
      local a: [4]string = {cs, 'b'_cstring, 'c'}
      assert(a[0] == 'a' and a[1] == 'b' and a[2] == 'c' and a[3] == '')
    end

    do
      local message: [4]string = {'hello'_cstring}
      assert(message[0] == 'hello')
    end
  ]])
  expect.run_c([[
    local INT4: [4]integer <comptime> = {1,2,3,4}
    local a: [4]integer = INT4
    assert(a[0] == 1)

    local R: [3]byte <comptime> = {0xff,0x00,0x00}
    local G: [3]byte <comptime> = {0x00,0xff,0x00}
    local B: [3]byte <comptime> = {0x00,0x00,0xff}
    local Colors: [3][3]byte = {R,G,B}
    assert(Colors[0] == R)
    assert(Colors[1] == G)
    assert(Colors[2] == B)


    do
      local a: [4]integer = INT4
      assert(a[0] == 1)
      local colors: [3][3]byte = {R,G,B}
      assert(colors[0] == R)
      assert(colors[1] == G)
      assert(colors[2] == B)
    end
    do
      local function gR() return (@[3]byte){0xff,0x00,0x00} end
      local function gG() return (@[3]byte){0x00,0xff,0x00} end
      local function gB() return (@[3]byte){0x00,0x00,0xff} end
      local colors: [3][3]byte = {gR(),gG(),gB()}
      assert(colors[0] == R)
      assert(colors[1] == G)
      assert(colors[2] == B)
    end
  ]])
end)

it("array bounds checking", function()
  expect.run_error_c([[
    local a: [4]integer
    local i = 4
    print(a[i])
  ]], "array index: position out of bounds")
  expect.run_error_c([[
    local a: [4]integer
    local i = -1
    print(a[i])
  ]], "array index: position out of bounds")
end)

it("arrays inside records", function()
  expect.generate_c([[
    local R = @record{a: [4]integer}
    local r: R
    local pr: *R = &r
    local x = pr.a[0]
  ]], [[x = pr->a[0];]])
  expect.run_c([[
    local R = @record{v: [4]integer}
    local a: R
    a.v[0]=1 a.v[1]=2 a.v[2]=3 a.v[3]=4
    assert(a.v[0]==1 and a.v[1]==2 and a.v[2]==3 and a.v[3]==4)
    a.v = {5,6,7,8}
    assert(a.v[0]==5 and a.v[1]==6 and a.v[2]==7 and a.v[3]==8)

    local b: R = {v = {1,2,3,4}}
    assert(b.v[0]==1 and b.v[1]==2 and b.v[2]==3 and b.v[3]==4)

    local function f(): [2][2]integer
      local a: [2][2]integer
      a[0][0] = 1
      a[0][1] = 2
      a[1][0] = 3
      a[1][1] = 4
      return a
    end
    assert(f()[0][0] == 1)
    assert(f()[0][1] == 2)
    assert(f()[1][0] == 3)
    assert(f()[1][1] == 4)

    local function g(): [2][2]integer
      return (@[2][2]integer){{1,2},{3,4}}
    end
    assert(g()[0][0] == 1)
    assert(g()[0][1] == 2)
    assert(g()[1][0] == 3)
    assert(g()[1][1] == 4)

    local R = @record{v: [4]integer}
    local v = (@[4]integer){1,2,3,4}
    local a: R = {v=v}
    assert(a.v[0] == 1 and a.v[1] == 2 and a.v[2] == 3 and a.v[3] == 4)

    do
      local obj: record{m: [8][8]int32, pm: *[8][8]int32}
      obj.pm = &obj.m
      assert(obj.pm[0][0] == 0)
      assert(&obj.m[0][0] == &obj.pm[0][0])
    end

    do
      local obj: record{v: [8]int32, pv: *[8]int32}
      obj.pv = &obj.v
      assert(obj.pv[0] == 0)
      assert(&obj.v[0] == &obj.pv[0])
    end
  ]])
end)

it("multi dimensional arrays", function()
  expect.run_c([[
    local function f(): [2][2]integer
      local a: [2][2]integer
      a[0][0] = 1
      a[0][1] = 2
      a[1][0] = 3
      a[1][1] = 4
      return a
    end
    assert(f()[0][0] == 1)
    assert(f()[0][1] == 2)
    assert(f()[1][0] == 3)
    assert(f()[1][1] == 4)

    local function g(): [2][2]integer
      return (@[2][2]integer){{1,2},{3,4}}
    end
    print(g()[0][0])
    print(g()[0][1])
    print(g()[1][0])
    print(g()[1][1])

    do
      local Object = @record{
        values: *[0]*[0]integer
      }
      local b: [4]integer = {1,2,3,4}
      local a: [4]*[0]integer = {&b, &b, &b, &b}
      local o: Object
      o.values = &a
      assert(o.values[0][0] == 1)
      assert(o.values[0][1] == 2)
      assert(o.values[2][2] == 3)
      assert(o.values[3][3] == 4)
    end

    do
      local Map = @[0][0]integer
      local a: Map
      local b: Map
      a = $(&b)
    end

    do
      local vec2 = @record{x: int32, y: int32}
      local rotvecs: [3][2]vec2 = {
        {
          {1,2},
          {3,4},
        },
        {
          {5,6},
          {7,8},
        },
        {
          {9,10},
          {11,12},
        }
      }
      for i=0,<6 do
        assert(rotvecs[i // 2][i % 2].x == 2*i+1)
        assert(rotvecs[i // 2][i % 2].y == 2*i+2)
      end
    end
  ]])
end)

it("records", function()
  expect.generate_c(
    "local t: record{}",
    "typedef struct record_%w+ record_%w+;", true)
  expect.generate_c(
    "local t: record{a: boolean}",
    [[struct record_%w+ {
  bool a;
};]], true)
  expect.run_c([[
    local p: record{
      x: integer,
      y: integer
    }
    assert(p.x == 0 and p.y == 0)
    p.x, p.y = 1, 2
    assert(p.x == 1 and p.y == 2)
  ]])
  expect.run_c([[
    local Point = @record{x: integer, y: integer}
    local p: Point
    local pptr = &p
    p.x = 1
    assert(p.x == 1 and p.y == 0)
    assert(pptr.x == 1 and pptr.y == 0)
    pptr.x = 2
    assert(p.x == 2 and p.y == 0)
    assert(pptr.x == 2 and pptr.y == 0)
    p = Point{}
    assert(p.x == 0 and p.y == 0)
    assert(Point({1,2}).x == 1)
    assert(Point({1,2}).y == 2)
    assert(Point({x=1,2}).y == 2)
    assert(Point({1,y=2}).x == 1)
    local x, y = 1, 2
    assert(Point({=x,=y}).y == 2)
  ]])
  expect.run_c([[
    local Point = @record{x: integer, y: integer}
    do
      local p = Point{x=1, y=2}
      assert(p.x == 1 and p.y == 2)
    end
    do
      local p: Point = {x=1, y=2}
      assert(p.x == 1 and p.y == 2)
    end
    do
      local V <comptime> = 2
      local p: Point = {V, V}
      assert(p.x == 2 and p.y == 2)
    end
  ]])
  expect.run_c([[
    local P = @record{x: byte, y: byte}
    local p <const> = P{x=1,y=2}
    assert(p.x == 1 and p.y == 2)

    local r: record {x: array(integer, 1)} =  {x={1}}
    assert(r.x[0] == 1)

    local R0 = @record{}
    local R = @record{a: R0, b: byte}
    local r: R
    assert(r.b == 0)
    do
      local r: R
      assert(r.b == 0)
    end
  ]])
end)

it("records size", function()
  expect.run_c([=[
    require 'span'
    do
      local R = @record{ a: usize, b: span(integer) }
      local r: R, s: integer ##[[cemit('s = sizeof(r);')]]
      assert(#R == s)
    end

    do
      local R = @record{ a: cint, b: cchar }
      local r: R, s: integer ##[[cemit('s = sizeof(r);')]]
      assert(#R == s)
    end

    do
      local R = @record{ a: cint, b: float64, c: cchar }
      local r: R, s: integer ##[[cemit('s = sizeof(r);')]]
      assert(#R == s)
    end

    do
      local R = @record{ a: [64][64]float64, c: cchar }
      local r: R, s: integer ##[[cemit('s = sizeof(r);')]]
      assert(#R == s)
    end

    do
      local R1 = @record{ a: int32 }
      local R2 = @record{ a: number, b: number }
      local R = @record{ s: R1, a: R2 }
      local r: R, s: integer ##[[cemit('s = sizeof(r);')]]
      assert(#R == s)
    end

    do
      local R = @record{a: int32, b: boolean, c: pointer, d: pointer}
      local r: R, s: integer ##[[cemit('s = sizeof(r);')]]
      assert(#R == s)
    end
  ]=])
end)

it("record alignment", function()
  expect.run_c([[
    local CacheLine <aligned(64)> = @record{value: uint64}
    local slots: [2]CacheLine
    assert(#CacheLine == 64)
    assert(#@[2]CacheLine == 128)
    assert((@usize)(&slots[0]) % 64 == 0)
    assert((@usize)(&slots[1]) - (@usize)(&slots[0]) == 64)

    local Outer = @record{prefix: byte, slot: CacheLine}
    local outer: Outer
    assert(#Outer == 128)
    assert((@usize)(&outer.slot) - (@usize)(&outer) == 64)

    local Empty <aligned(64)> = @record{}
    local empty: Empty = {}
    assert(#Empty == 64)
    assert((@usize)(&empty) % 64 == 0)

    local EmptyUnion <aligned(64)> = @union{}
    local empty_union: EmptyUnion = {}
    assert(#EmptyUnion == 64)
    assert((@usize)(&empty_union) % 64 == 0)

    local AlignedUnion <aligned(64)> = @union{value: uint64}
    local aligned_union: AlignedUnion
    assert(#AlignedUnion == 64)
    assert((@usize)(&aligned_union) % 64 == 0)

    local naturally_aligned: uint64 <aligned(64)>
    assert((@usize)(&naturally_aligned) % 64 == 0)

    local function check_stack_alignment()
      local stack_slot: CacheLine
      assert((@usize)(&stack_slot) % 64 == 0)
    end
    check_stack_alignment()

    local Natural <aligned(1)> = @record{value: uint64}
    assert(#Natural == 8)
  ]])
end)

it("record methods", function()
  expect.run_c([[
    local vec2 = @record{x: integer, y: integer}
    function vec2.create(x: integer, y: integer) return vec2{x,y} end
    local v = vec2.create(1,2)
    assert(v.x == 1 and v.y == 2)

    function vec2:length() return self.x + self.y end
    assert(v:length() == 3)
    assert(vec2.length(v) == 3)
    local vp = &v
    assert(vp:length() == 3)
    assert(vec2.length(vp) == 3)

    function vec2.length2(self: vec2) return self:length() end
    assert(v:length2() == 3)
    assert(vec2.length2(v) == 3)

    function vec2:length3() return self:length() end
    assert(v:length3() == 3)

    function vec2.length4(self: *vec2) return self:length() end
    assert(v:length4() == 3)
    assert(vec2.length4(v) == 3)

    function vec2:lenmul(a: integer, b: integer) return (self.x + self.y)*a*b end
    assert(v:lenmul(2,3) == 18)

    local vec2pointer = @*vec2
    function vec2pointer:len() return self.x + self.y end
    assert(v:len() == 3)

    local Str = @record{}
    function Str.len(x: cstring): cint <cimport'strlen',cinclude'<string.h>'> end
    assert(Str.len('hello') == 5)

    local Foo = @record{x: integer, f: function(*Foo): integer}
    local foo: Foo = {1}
    foo.f = function(foo: *Foo): integer return foo.x end
    assert(foo:f() == 1)

    local R = @record{f: function(*R, x: integer): integer}
    local r = R{}
    function r:f(x: integer) return x end
    assert(r:f(1) == 1)
  ]])

  expect.run_c([[
    local Foo = @record{x: integer, g: function(*Foo): integer}
    local foo: Foo
    function foo:g() return self.x end
    assert(foo:g() == 0)
    local pfoo: *Foo = &foo
    function pfoo:g() return self.x end
    assert(pfoo:g() == 0)
    local function f() foo.x = foo.x + 1 return &foo end

    assert(foo.x == 0)
    f():g()
    assert(foo.x == 1)
  ]])
end)

it("record metametods", function()
  expect.run_c([[
    local intarray = @record{
      data: [100]integer
    }
    function intarray:__atindex(i: usize): *integer <inline>
      return &self.data[i]
    end
    function intarray:__len(): isize <inline>
      return #self.data
    end
    ## intarray.value.is_contiguous = true
    ## assert(intarray.value:is_contiguous_of(symbols.integer.value))
    ## assert(not intarray.value:is_contiguous_of(symbols.number.value))
    local a: intarray
    assert(a[0] == 0 and a[1] == 0)
    a[0] = 1 a[1] = 2
    assert(a:__atindex(0) == &a.data[0])
    assert(a[0] == 1 and a[1] == 2)
    assert(#a == 100)
    assert(a:__len() == 100)
    local pa = &a
    assert(#$pa == 100)
    assert(#pa == 100)

    local R = @record{
      x: integer
    }
    function R.__convert(x: integer): R
      local self: R
      self.x = x
      return self
    end
    local r: R = 1
    assert(r.x == 1)
    r = R.__convert(2)
    assert(r.x == 2)
    r = 3
    assert(r.x == 3)
    local function f()
      local r: R = 1
      assert(r.x == 1)
      r = R.__convert(2)
      assert(r.x == 2)
      r = 3
      assert(r.x == 3)
    end
    f()
    local function g(r: R)
      return r.x
    end
    assert(g(r) == 3)
    assert(g(4) == 4)

    local R = @record{
      x: [2]integer
    }
    local R_convertible_concept = #[concept(function(x)
      return true
    end, function()
      return types.ArrayType(primtypes.integer, 2)
    end
    )]#
    function R.__convert(x: R_convertible_concept): R
      local self: R
      self.x = x
      return self
    end
    local r: R = {1,2}
    assert(r.x[0] == 1 and r.x[1] == 2)
  ]])

  expect.run_c([[
    local R = @record{x: integer, diff: boolean}
    function R.__eq(a: R, b: R): boolean
      if a.diff or b.diff then return false end
      return a.x == b.x
    end
    function R.__lt(a: R, b: R): boolean
      return a.x < b.x
    end
    function R.__le(a: R, b: R): boolean
      return a.x <= b.x
    end

    local a: R, b: R = {1}, {2}
    assert(not (a == b)) assert(a ~= b)
    assert(a <= b) assert(a < b)
    assert(b >= a) assert(b > a)
    assert(not (a >= b)) assert(not (a > b))

    assert(a == a) assert(not (a ~= a))
    assert(a <= a) assert(not (a < a))
    assert(a >= a) assert(not (a > a))

    a.diff = true
    assert(not (a == a)) assert(a ~= a)
  ]])

  expect.run_c([[
    local Integer = @record{x: integer}
    function Integer.__eq(a: auto, b: auto): boolean
      ## if a.type.nickname == 'Integer' then
      local a: integer = a.x
      ## end
      ## if b.type.nickname == 'Integer' then
      local b: integer = b.x
      ## end
      return a == b
    end

    local a: Integer = {x=3}
    assert(a == 3)
    assert(a ~= 0)
    assert(3 == a)
    assert(0 ~= a)
  ]])

  expect.run_c([[
    local Foo = @record{value: number}
    function Foo:__call(a: number, b: number): number return a + b + self.value end
    local foo: Foo = {1}
    assert(foo(2, 3) == 6)
  ]])
end)

it("record operator overloading", function()
  expect.run_c([[
    local R = @record{x: integer}
    function R:__eq(r: R): boolean return false end
    function R:__lt(r: R): boolean return true end
    function R:__le(r: R): boolean return false end
    function R:__bor(r: R): R return R{1} end
    function R:__bxor(r: R): R return R{2} end
    function R:__band(r: R): R return R{3} end
    function R:__shl(r: R): R return R{4} end
    function R:__shr(r: R): R return R{5} end
    function R:__concat(r: R): R return R{6} end
    function R:__add(r: R): R return R{7} end
    function R:__sub(r: R): R return R{8} end
    function R:__mul(r: R): R return R{9} end
    function R:__tdiv(r: R): R return R{16} end
    function R:__idiv(r: R): R return R{10} end
    function R:__div(r: R): R return R{11} end
    function R:__pow(r: R): R return R{12} end
    function R:__mod(r: R): R return R{13} end
    function R:__tmod(r: R): R return R{17} end
    function R:__len(): R return R{14} end
    function R:__unm(): R return R{15} end
    local r: R
    assert((r == r) == false)
    assert((r <= r) == false)
    assert((r < r) == true)
    assert((r | r).x == 1)
    assert((r ~ r).x == 2)
    assert((r & r).x == 3)
    assert((r << r).x == 4)
    assert((r >> r).x == 5)
    assert((r .. r).x == 6)
    assert((r + r).x == 7)
    assert((r - r).x == 8)
    assert((r * r).x == 9)
    assert((r /// r).x == 16)
    assert((r // r).x == 10)
    assert((r / r).x == 11)
    assert((r ^ r).x == 12)
    assert((r % r).x == 13)
    assert((r %%% r).x == 17)
    assert((#r).x == 14)
    assert((-r).x == 15)

    local vec2 = @record{x: number, y: number}
    local is_vec2_or_scalar = #[concept(function(b)
      return b.type.nickname == 'vec2' or b.type.is_scalar
    end)]#
    function vec2.__mul(a: is_vec2_or_scalar, b: is_vec2_or_scalar): vec2
      ## if b.type.is_scalar then
        return vec2{a.x * b, a.y * b}
      ## elseif a.type.is_scalar then
        return vec2{a * b.x, a * b.y}
      ## else
        return vec2{a.x * b.x, a.y * b.y}
      ## end
    end
    function vec2.__eq(a: vec2, b: vec2): boolean
      return a.x == b.x and a.y == b.y
    end
    local v: vec2 = {1,2}
    assert((v*2) == vec2{2,4})
    assert((2*v) == vec2{2,4})
    assert((v*v) == vec2{1,4})
    assert((v*v) == vec2{1,4})
  ]])
end)

it("record globals", function()
  expect.generate_c([[
    local Math = @record{}
    global Math.PI: number <const> = 3.14
    global Math.E <const> = 2.7

    global Math.Number = @number
    local MathNumber = Math.Number
    local a: MathNumber = 1
    assert(a == 1)
  ]], "double Math_PI = 3.14")
  expect.run_c([[
    local Math = @record{}
    global Math.PI = 3.14
    assert(Math.PI == 3.14)
    Math.PI = 3
    assert(Math.PI == 3)

    local R = @record{x: integer}
    global R.values: [4]integer = {1,2,3,4}
    assert(R.values[0] == 1)
    assert(R.values[1] == 2)
    assert(R.values[2] == 3)
    assert(R.values[3] == 4)
  ]])
end)

it("records referencing itself", function()
  expect.run_c([[
    local NodeA = @record{next: *NodeA}
    local ap: *NodeA
    local a: NodeA
    assert(ap == nilptr and a.next == nilptr)

    local NodeB = @record{next: *NodeB}
    local b: NodeB
    local bp: *NodeB
    assert(bp == nilptr and b.next == nilptr)
  ]])
end)

it("enums", function()
  expect.generate_c(
    "local e: enum{A=0}",
    [[typedef int64_t enum_]])
  expect.generate_c([[
    local E = @enum{A=1, B=2}
    local i: E = 1
    local E = @enum{A=1, B=2}
    local i: E = 1
  ]], {"typedef int64_t E", "typedef int64_t E_1"})
  expect.run_c([[
    local Enum = @enum{A=0,B=1,C}
    local e: Enum; assert(e == 0)
    e = Enum.B; assert(e == 1)
    e = Enum.C; assert(e == 2)
    assert(Enum.B | Enum.C == 3)
    print(Enum.C)
  ]], "2")
end)

it("freestanding pragma", function()
  expect.generate_c([[
    ## pragmas.freestanding = true
    ## pragmas.abort = 'trap' -- the test suite forces abort='exit' through the config
    ## static_assert(pragmas.nogc and pragmas.noentrypoint)
    ## static_assert(pragmas.writestderr == 'none')
    local function add(a: int64, b: int64): int64 <cexport, codename 'add'>
      return a + b
    end
    local function at(p: *[4]int64, i: usize): int64 <cexport, codename 'at'>
      return p[i] -- bounds checked, so the panic path must trap instead of calling abort()
    end
  ]], {"int64_t add(int64_t a, int64_t b)", "__builtin_trap();"})
  do -- no entry point and no stdlib/stdio includes are emitted
    local _, context = expect.analyze_ast([[
      ## pragmas.freestanding = true
      ## pragmas.abort = 'trap'
      local function f(): int64 <cexport, codename 'f'> return 1 end
    ]], nil, 'c')
    local code = assert(require('nelua.cgenerator').generate(context))
    assert(not code:find('int main(', 1, true), 'unexpected main')
    assert(not code:find('nelua_main', 1, true), 'unexpected nelua_main')
    assert(not code:find('<stdlib.h>', 1, true), 'unexpected stdlib.h')
    assert(not code:find('<stdio.h>', 1, true), 'unexpected stdio.h')
  end
  expect.run_error_c([[
    ## pragmas.freestanding = true
    ## pragmas.abort = 'trap'
    local function malloc(size: csize): pointer <cimport,cinclude'<stdlib.h>',nodecl> end
    local function f(): pointer <cexport, codename 'f'> return malloc(1) end
  ]], "C symbol 'malloc' is not allowed under pragma 'freestanding'")
  expect.run_error_c([[
    ## pragmas.freestanding = true
    ## pragmas.abort = 'trap'
    require 'allocators.general'
    local function f(): pointer <cexport, codename 'f'> return general_allocator:alloc(1) end
  ]], "not allowed under pragma 'freestanding'")
  expect.run_error_c([[
    ## pragmas.freestanding = true
    ## pragmas.abort = 'abort'
    local function f(a: int64): int64 <cexport, codename 'f'> assert(a > 0) return a end
  ]], "C symbol 'abort' is not allowed under pragma 'freestanding'")
  expect.run_error_c([[
    ## pragmas.freestanding = true
    ## pragmas.abort = 'trap'
    local function main(): cint <cexport, codename 'main'> return 0 end
  ]], "C symbol 'main' is not allowed under pragma 'freestanding'")
  expect.run_error_c([[
    ## pragmas.freestanding = true
    ## pragmas.abort = 'trap'
    local global_cb: function(): int64
    local function cb(): int64 return 1 end
    global_cb = cb
    local function f(): int64 <cexport, codename 'f'> return global_cb() end
  ]], "top scope statements are emitted into `nelua_main`, but nothing calls it")
end)

it("variant under freestanding", function()
  -- `__tostring` needs the string library, so it is left out and the rest still works
  local _, context = expect.analyze_ast([[
    ## pragmas.freestanding = true
    ## pragmas.abort = 'trap'
    require 'variant'
    local V = @variant(int64, boolean)
    ## static_assert(V.value.metafields.__eq and V.value.metafields.visit)
    ## static_assert(not V.value.metafields.__tostring)
    local function seven(v: auto): int64 return 7 end
    local function same(a: int64, b: int64): boolean <cexport, codename 'same'>
      local x: V = a
      local y: V = b
      return x == y and x:visit(seven) == 7 -- visiting an empty variant traps
    end
  ]], nil, 'c')
  local code = assert(require('nelua.cgenerator').generate(context))
  assert(code:find('bool same(int64_t a, int64_t b)', 1, true), 'missing same')
  assert(code:find('__builtin_trap();', 1, true), 'missing trap')
  assert(not code:find('<stdlib.h>', 1, true), 'unexpected stdlib.h')
  assert(not code:find('<stdio.h>', 1, true), 'unexpected stdio.h')
  assert(not code:find('int main(', 1, true), 'unexpected main')
end)

it("optional types", function()
  expect.generate_c([[
    require 'optional'
    local x: integer? = 3
    local p: *integer? = nilptr
    if x then end
    if p then end
    while not x do break end
  ]], {"bool some;\n  int64_t v;", "nlint64_ptr v;", "if((x).some)", "if(((p).v != NULL))", "while((!(x).some))"})
  expect.run_c([[
    require 'optional'
    local function find(k: integer): integer?
      if k == 1 then return 10 end
      return nil
    end
    assert(find(1):get() == 10)
    assert(find(2) == nil)
    assert(find(1) ~= nil)
    assert(find(1) == 10)
    assert(10 == find(1))
    assert(not (find(2) == 10))
    assert(find(2) ~= 10)
    assert(find(1) == find(1) and find(2) == find(2) and find(1) ~= find(2))
    local hit = 0
    if find(1) then hit = hit + 1 end
    if find(2) then hit = hit + 10 end
    if not find(2) then hit = hit + 100 end
    assert(hit == 101)
    local x = find(1)
    assert(x and x:get() == 10)

    local function twice(k: integer): integer?
      local v = find(k)?
      return v * 2
    end
    assert(twice(1):get() == 20)
    assert(twice(2) == nil)
    assert(twice(1) == 20)
  ]])
  expect.run_c([[
    require 'optional'
    local Node = @record{v: integer}
    local a: Node = {v = 7}
    local function raw(k: integer): *Node
      if k == 1 then return &a end
      return nilptr
    end
    local function lookup(k: integer): *Node?
      return raw(k) -- a null `*Node` converts to empty
    end
    assert(lookup(1) ~= nil and lookup(1):get().v == 7)
    assert(lookup(1) == &a and lookup(1) ~= nilptr)
    assert(lookup(2) == nil and lookup(2) == nilptr)
    local function none(): *Node?
      return nilptr
    end
    assert(none() == nil)
    local function bump(k: integer): *Node?
      local p = raw(k)? -- `?` on a raw pointer
      p.v = p.v + 1
      return p
    end
    assert(bump(1):get().v == 8)
    assert(bump(2) == nil)
    local function unwrap(k: integer): *Node -- `?` on an optional in a pointer returning function
      local p = lookup(k)?
      return p
    end
    assert(unwrap(1) == &a and unwrap(2) == nilptr)
    assert(#@*Node? == #@*Node)
    local o: *Node? = &a
    o:clear()
    assert(o == nil and o:getptr() == nilptr)
  ]])
  expect.run_c([[
    require 'optional'
    local function find(k: integer): integer?
      if k == 1 then return 10 end
      return nil
    end
    local function g(k: integer): (integer?, integer, *integer)
      local v = find(k)?
      local n: integer = 1
      return v, 1, &n
    end
    local a, b, c = g(1)
    assert(a == 10 and b == 1 and c ~= nilptr)
    local d, e, f = g(2)
    assert(d == nil and e == 0 and f == nilptr)
  ]])
  expect.run_c([[
    require 'optional'
    local function find(k: integer): integer?
      if k == 1 then return 10 end
      return nil
    end
    local function outer(k: integer): integer
      local n = 100
      local inner = function(j: integer): integer?
        local v = find(j)? -- returns empty from the closure, not from `outer`
        return v + n
      end
      local r = inner(k)
      if r == nil then return -1 end
      return r:get()
    end
    assert(outer(1) == 110 and outer(2) == -1)
    local function outer2(k: integer): integer
      local function inner(j: integer): integer? <byref>
        local v = find(j)?
        k = k + v
        return v
      end
      if inner(k) == nil then return k end
      return k
    end
    assert(outer2(1) == 11 and outer2(2) == 2)
  ]])
  expect.run_c([[
    require 'optional'
    local counter = 0
    local function find(k: integer): integer?
      if k == 1 then return 10 end
      return nil
    end
    local function withdefer(k: integer): integer?
      defer counter = counter + 1 end
      local v = find(k)?
      return v
    end
    assert(withdefer(2) == nil and counter == 1)
    assert(withdefer(1) == 10 and counter == 2)
    local function nested(k: integer): integer?
      defer counter = counter + 100 end
      do
        defer counter = counter + 10 end
        local v = find(k)?
        counter = counter + v
      end
      return 1
    end
    counter = 0
    assert(nested(2) == nil and counter == 110)
    counter = 0
    assert(nested(1) == 1 and counter == 120)
  ]])
  expect.run_error_c([[
    require 'optional'
    local function find(k: integer): integer?
      if k == 1 then return 10 end
      return nil
    end
    print(find(2):get())
  ]], "attempt to get the value of an empty optional")
  expect.run_c([[
    ## pragmas.nogc = true
    ## pragmas.abort = 'trap'
    require 'optional'
    local function find(k: integer): integer?
      if k == 1 then return 10 end
      return nil
    end
    local function twice(k: integer): integer?
      local v = find(k)?
      return v * 2
    end
    assert(find(1):get() == 10 and find(2) == nil)
    assert(twice(1):get() == 20 and twice(2) == nil)
  ]])
  expect.run_c([[
    require 'optional'
    local function find(k: integer): integer?
      if k == 1 then return 10 end
      return nil
    end
    local function wrap(v: integer): integer? return v + 1 end
    local function nested(k: integer): integer? return wrap(find(k)?)? end
    assert(nested(1) == 11 and nested(2) == nil)
    local function twiceover(k: integer): integer? return find(find(k)? - 9)? end
    assert(twiceover(1) == 10 and twiceover(2) == nil)
    local Node = @record{n: integer, next: *Node}
    local function second(n: *Node): *Node? return n?.next? end
    local n2: Node = {n=2}
    local n1: Node = {n=1, next=&n2}
    assert(second(&n1):get().n == 2 and second(&n2) == nil and second(nilptr) == nil)
    local R = @record{b: integer}
    -- Read the temporary record during the method call. Returning self here
    -- would let a pointer to mk(k)'s copied temporary escape look's lifetime.
    function R:look(): integer? return self.b end
    local function mk(k: integer): R?
      if k == 1 then return R{b=5} end
      return nil
    end
    local function look(k: integer): integer? return mk(k)?:look()? end
    assert(look(1):get() == 5 and look(2) == nil)
    local function viaclosure(k: integer): integer?
      local v = (function(j: integer): integer? return find(j) end)(k)?
      return v
    end
    assert(viaclosure(1) == 10 and viaclosure(2) == nil)
    local function viadoexpr(k: integer): integer?
      return (do in find(k)? end)
    end
    assert(viadoexpr(1) == 10 and viadoexpr(2) == nil)
  ]])
  do -- a pointer yielded by `expr?:method()?` stays valid for the enclosing block, as without `?`
    local code = [[
      require 'optional'
      local R = @record{b: integer}
      function R:look(): *R? return self end
      local function mk(k: integer): R?
        if k >= 1 then return R{b=k*5} end
        return nil
      end
      local function id(r: *R): *R? return r end
      local function look(k: integer): integer?
        local p = mk(k)?:look()? -- points at the receiver temporary
        return p.b
      end
      local function both(k: integer): integer?
        local p = mk(k)?:look()?
        local q = id(&R{b=k})? -- reference of a literal inside `?`
        return p.b * 100 + q.b
      end
      print(look(1):get(), look(2):get(), look(0) == nil, both(1):get(), both(0) == nil)
    ]]
    -- the receiver temporary is declared in the enclosing block,
    -- not as a compound literal dying with the `?` statement expression
    expect.generate_c(code, {"R __ref_1;\n%s*[%w_]+ p = %({", "%(__ref_1 = %("}, true)
    expect.run_c(code, '5\t10\ttrue\t501\ttrue')
    expect.run({'--generator', 'c', '--release', '--eval', code}, '5\t10\ttrue\t501\ttrue')
  end
  expect.run_c([[
    require 'optional'
    local e: *integer?
    local i: integer = 3
    local s: *integer? = &i
    local np: *integer = nilptr
    assert(not (e == np) and e ~= np) -- `opt == v` is false when empty, even for a null `v`
    assert(e == nilptr and s ~= nilptr)
    assert(s == &i and not (s == np))
  ]])
  expect.run_c([[
    require 'variant'
    require 'optional'
    local V = @variant(integer, string)
    local ov: V? = 'x' -- converts through `V.__convert`
    assert(ov:get():is(@string) and ov:get():get(@string) == 'x')
    assert(ov == (@V)('x') and ov ~= (@V)('y'))
    ov = 3
    assert(ov:get():is(@integer) and ov:get():get(@integer) == 3)
    local w: integer|string? = 'y' -- converts through `optional(string).__convert`
    assert(w:is(@string?) and w:get(@string?):get() == 'y')
    w = 2
    assert(w:is(@integer) and w:get(@integer) == 2)
  ]])
end)

it("optional orelse", function()
  expect.run_c([[
    require 'optional'
    local calls = 0
    local function dflt(): integer calls = calls + 1 return 7 end
    local function find(k: integer): integer?
      if k == 1 then return 10 end
      return nil
    end
    -- the default is evaluated only when the optional is empty
    assert((find(1) orelse dflt()) == 10 and calls == 0)
    assert((find(2) orelse dflt()) == 7 and calls == 1)
    assert((find(2) orelse 3) == 3)
    -- chaining keeps the optional, the first value wins
    local c: integer? = find(2) orelse find(1)
    assert(c == 10)
    local d: integer? = find(2) orelse find(2)
    assert(d == nil)
    assert((find(2) orelse find(2) orelse dflt()) == 7 and calls == 2)
    assert((find(2) orelse find(1) orelse dflt()) == 10 and calls == 2)
    assert((find(1) orelse find(2) orelse dflt()) == 10 and calls == 2)
    -- precedence: `orelse` binds tighter than comparison and looser than `|`
    assert(find(2) orelse 1 | 2 == 3)
    assert((find(1) orelse 2) + 1 == 11)
    -- a niche optional yields the pointer
    local n = 4
    local p: *integer? = nilptr
    local q = p orelse &n
    assert($q == 4)
    p = &n
    local m = 5
    assert($(p orelse &m) == 4)
    -- typed defaults and records
    local u: uint8? = nil
    local v = u orelse 2
    assert(v == 2)
    local s: string? = nil
    assert((s orelse 'none') == 'none')
    s = 'some'
    assert((s orelse 'none') == 'some')
    local R = @record{x: integer}
    local r: R? = nil
    local rr = r orelse {x = 1}
    assert(rr.x == 1)
    r = R{x = 2}
    assert((r orelse {x = 1}).x == 2)
    local bo: boolean? = false
    assert((bo orelse true) == false)
    bo = nil
    assert((bo orelse true) == true)
    -- `orelse` inside a closure and in a loop
    local sum = 0
    local acc = function(k: integer): integer return find(k) orelse 1 end
    for k=1,3 do sum = sum + acc(k) end
    assert(sum == 12)
    -- the ternary idiom keeps testing the optional
    assert((find(1) and 1 or 2) == 1 and (find(2) and 1 or 2) == 2)
    -- `or` between the same optionals
    local z: integer? = find(2) or find(1)
    assert(z == 10)
    -- as a numeric `for` range bound (the rewrite owns a scope outside the loop scope)
    local cnt = 0
    for i=1, find(2) orelse 3 do cnt = cnt + i end
    assert(cnt == 6)
    cnt = 0
    for i=find(2) orelse 2, find(1) orelse 0, find(2) orelse 2 do cnt = cnt + i end
    assert(cnt == 30)
    cnt = 0
    for i=1, (do local o = find(2) if o:has() then in o.v end local r: integer = 3 in r end) do cnt = cnt + i end
    assert(cnt == 6)
    local function tried(): integer?
      local t = 0
      for i=1, find(1)? do t = t + i end
      return t
    end
    assert(tried() == 55)
  ]])
  expect.generate_c([[
    require 'optional'
    local x: integer? = 3
    local y = x orelse 4
  ]], {"int64_t _expr;", "__orelse_1.v;", "int64_t __orelsed_1 = 4;"})
end)

it("optional and/or with a boolean", function()
  expect.run_c([[
    require 'optional'
    local x: integer? = 1
    local e: integer? = nil
    local n = 3
    local p: *integer? = &n
    local q: *integer? = nilptr
    local calls = 0
    local function t(): boolean calls = calls + 1 return true end
    local function f(): boolean calls = calls + 1 return false end
    local a = x and true   assert(a == true)
    local b = e and true   assert(b == false)
    local c = x or false   assert(c == true)
    local d = e or false   assert(d == false)
    local g = e or true    assert(g == true)
    local h = true and x   assert(h == true)
    local i = true and e   assert(i == false)
    local j = false and x  assert(j == false)
    local k = false or x   assert(k == true)
    local l = false or e   assert(l == false)
    local m = p and true   assert(m == true)
    local o = q or false   assert(o == false)
    local r = x and f()    assert(r == false)
    -- the right side is evaluated only when the optional decides nothing
    assert((x or t()) == true and calls == 1)
    assert((e and t()) == false and calls == 1)
    assert((e or t()) == true and calls == 2)
    assert((x and t()) == true and calls == 3)
    assert((e or f()) == false and calls == 4)
    assert((x and f()) == false and calls == 5)
    assert((e and f()) == false and calls == 5)
    -- the ternary idiom keeps testing the optional
    assert((x and true or false) == true)
    assert((e and true or false) == false)
    local s: integer? = x or e
    assert(s == 1)
  ]])
end)

it("optional if local", function()
  expect.run_c([[
    require 'optional'
    local trace: [16]integer
    local n = 0
    local function find(k: integer): integer?
      n = n + 1
      trace[n] = k
      if k == 1 then return 10 end
      return nil
    end
    local function classify(a: integer, b: integer, c: integer): integer
      if local x = find(a) then
        return x
      elseif local y: float64 = find(b) then
        return (@integer)(y) + 1
      elseif c == 1 then
        return 100
      elseif local z = find(c) then
        return z + 2
      else
        return -1
      end
    end
    assert(classify(1, 1, 1) == 10 and n == 1 and trace[1] == 1)
    n = 0
    assert(classify(2, 1, 1) == 11 and n == 2 and trace[1] == 2 and trace[2] == 1)
    n = 0
    assert(classify(2, 2, 1) == 100 and n == 2)
    n = 0
    assert(classify(2, 2, 1) == 100 and n == 2)
    n = 0
    assert(classify(2, 2, 3) == -1 and n == 3 and trace[3] == 3)
    n = 0
    assert(classify(2, 2, 1) == 100 and n == 2)
    -- inside a closure
    local f = function(k: integer): integer
      if local x = find(k) then return x * 2 end
      return 0
    end
    assert(f(1) == 20 and f(2) == 0)
    -- a capturing closure as the operand and inside the then block
    local function viaclosures(k: integer): integer
      local base = 100
      if local x = (function(): integer? return find(k) end)() then
        return (function(): integer return x + base end)()
      end
      return 0
    end
    assert(viaclosures(1) == 110 and viaclosures(2) == 0)
    -- inside a loop with break and continue
    local hits, misses = 0, 0
    for k=1,5 do
      if local x = find(k % 2) then
        hits = hits + x
        if hits > 20 then break end
        continue
      else
        misses = misses + 1
      end
      misses = misses + 10
    end
    assert(hits == 30 and misses == 22)
    -- with a `?` inside the operand, the early return leaves the function
    local function wrap(k: integer): integer?
      if k < 3 then return k end
      return nil
    end
    local function g(k: integer): integer?
      if local v = find(wrap(k)?) then return v + 1 end
      return -1
    end
    assert(g(1) == 11 and g(2) == -1 and g(3) == nil)
    -- the bound variable shadows and is scoped to the then block
    local x = 1
    if local x = find(1) then assert(x == 10) end
    assert(x == 1)
    -- niche optional
    local p: *integer? = &x
    if local q = p then assert($q == 1) else assert(false) end
    p = nilptr
    if local q = p then assert(false) end
    -- defer in scope runs when leaving the block
    local closed = 0
    do
      if local v = find(1) then
        defer closed = closed + v end
        assert(closed == 0)
      end
      assert(closed == 10)
    end
  ]])
  expect.generate_c([[
    require 'optional'
    local x: integer? = 3
    if local y = x then end
  ]], {"__iflocal_1 = x;", "if(nelua_optional_int64__has((&__iflocal_1)))", "int64_t y = __iflocal_1.v;"})
end)

it("match statement", function()
  expect.run_c([[
    require 'variant'
    require 'optional'
    local V = @variant(integer, string, boolean)
    local function classify(v: V): integer
      match v do
      case local n: integer then return n
      case local s: string then return #s + 100
      case boolean then return 200
      case nil then return -1
      end
      return -2
    end
    assert(classify(5) == 5 and classify('abc') == 103 and classify(true) == 200 and classify((@V)()) == -1)
    -- several types in one case and an else block
    local function kind(v: V): string
      match v do
      case integer, boolean then return 'scalar'
      else return 'other'
      end
      return ''
    end
    assert(kind(1) == 'scalar' and kind(false) == 'scalar' and kind('s') == 'other' and kind((@V)()) == 'other')
    -- the subject is evaluated once
    local evals = 0
    local function make(k: integer): V
      evals = evals + 1
      if k == 1 then return 1 elseif k == 2 then return 'x' end
      return (@V)()
    end
    local hits = 0
    match make(1) do
    case local n: integer then hits = hits + n
    case string then case boolean then case nil then
    end
    assert(evals == 1 and hits == 1)
    -- binds by value, the subject is left alone
    local v: V = 7
    match v do
    case local n: integer then n = n + 1 assert(n == 8)
    else assert(false)
    end
    assert(v == 7)
    -- the binding is scoped to its case and shadows outer names, `match` is still a name
    local n = 1
    match v do case local n: integer then assert(n == 7) else end
    assert(n == 1)
    local match = 3
    assert(match == 3)
    -- inside a loop with break and continue
    local sum, skipped = 0, 0
    for i=1,6 do
      local w: V
      if i % 3 == 0 then w = true elseif i % 2 == 0 then w = i else w = 'odd' end
      match w do
      case local k: integer then sum = sum + k
      case string then skipped = skipped + 1 continue
      case boolean then if i == 6 then break end
      case nil then assert(false)
      end
      sum = sum + 100
    end
    assert(sum == 306 and skipped == 2)
    -- optional subjects
    local function find(k: integer): integer?
      if k == 1 then return 10 end
      return nil
    end
    local function describe(k: integer): integer
      match find(k) do
      case local x: integer then return x * 2
      case nil then return -1
      end
      return 0
    end
    assert(describe(1) == 20 and describe(2) == -1)
    local function only(k: integer): integer
      match find(k) do
      case local x: integer then return x
      else return 0
      end
      return -5
    end
    assert(only(1) == 10 and only(2) == 0)
    local function either(k: integer): integer
      match find(k) do
      case integer, nil then return 1
      end
      return 2
    end
    assert(either(1) == 1 and either(2) == 1)
    local function nilfirst(k: integer): integer
      match find(k) do
      case nil then return 0
      case local x: integer then return x
      end
      return -1
    end
    assert(nilfirst(1) == 10 and nilfirst(2) == 0)
    -- niche optional
    local g = 4
    local p: *integer? = &g
    match p do
    case local q: *integer then assert($q == 4)
    case nil then assert(false)
    end
    -- `case local x: *T` binds a reference into the subject, which is read in place
    local m: V = 7
    match m do
    case local n: *integer then $n = $n + 1
    else assert(false)
    end
    assert(m == 8)
    match m do case local n: *const integer then assert($n == 8) else assert(false) end
    -- any lvalue works as the subject: record fields, array elements, pointer dereferences
    local Holder = @record{v: V, vs: [2]V}
    local h: Holder = {v = 'ab', vs = {1, 2}}
    match h.v do case local s: *string then assert($s == 'ab') $s = 'abc' else assert(false) end
    assert(h.v == 'abc')
    match h.vs[1] do case local n: *integer then $n = 20 else assert(false) end
    assert(h.vs[1] == 20)
    -- a pointer to a variant is matched through
    local hp = &h
    match &h.v do case local s: *string then assert($s == 'abc') else assert(false) end
    match hp.vs[0] do case local n: *integer then $n = 10 else assert(false) end
    assert(h.vs[0] == 10)
    -- an rvalue subject lives in the hidden local, references point into that copy
    match make(1) do
    case local n: *integer then $n = $n * 5 assert($n == 5)
    else assert(false)
    end
    -- optionals bind by reference too
    local o: integer? = 5
    match o do case local x: *integer then $x = 6 case nil then assert(false) end
    assert(o:get() == 6)
    local op = &o
    match op do case local x: *integer then $x = $x + 1 case nil then assert(false) end
    assert(o:get() == 7)
    -- a pointer member type is matched exactly before it is read as a reference pattern
    local W = @variant(*integer, string)
    local w: W = &g
    match w do
    case local q: *integer then assert(q == &g and $q == 4)
    case string, nil then assert(false)
    end
    p = nilptr
    match p do case *integer then assert(false) case nil then end
    -- inside a closure
    local f = function(k: integer): integer
      match find(k) do case local x: integer then return x + 1 case nil then return 0 end
      return -1
    end
    assert(f(1) == 11 and f(2) == 0)
    -- a defer in a case runs when leaving it
    local closed = 0
    do
      match find(1) do
      case local x: integer then defer closed = closed + x end assert(closed == 0)
      case nil then
      end
      assert(closed == 10)
    end
  ]])
  expect.generate_c([[
    require 'variant'
    local v: integer|string = 1
    match v do
    case local n: integer then n = n + 1
    case string, nil then
    end
  ]], {"__match_1 = (&v);", "switch(__match_1->tag) {", "case 1: {", "int64_t n = __match_1->u.v1;", "case 2:", "case 0: {"})
  expect.generate_c([[
    require 'variant'
    local v: integer|string = 1
    match v do
    case local n: *integer then $n = 2
    case string, nil then
    end
  ]], {"__match_1 = (&v);", "nlint64_ptr n = (&__match_1->u.v1);"})
  expect.generate_c([[
    require 'variant'
    local function get(): integer|string return 1 end
    match get() do
    case local n: *integer then $n = 2
    case string, nil then
    end
  ]], {"__match_1 = get();", "switch(__match_1.tag) {", "nlint64_ptr n = (&__match_1.u.v1);"})
  expect.generate_c([[
    require 'optional'
    local o: integer? = 1
    match o do
    case local n: integer then n = n + 1
    case nil then
    end
  ]], {"__match_1 = (&o);", "if(nelua_optional_int64__has(__match_1))", "int64_t n = __match_1->v;"})
end)

it("optional try kinds", function()
  expect.run_c([[
    require 'optional'
    local function open(k: integer): (integer, string, integer)
      if k == 1 then return 10, (@string){}, 0 end
      return 0, 'open failed', 7
    end
    local function okmsg(k: integer): (boolean, string, integer)
      if k == 1 then return true, (@string){}, 0 end
      return false, 'okmsg failed', 8
    end
    local calls = 0
    local function only(k: integer): boolean
      calls = calls + 1
      return k == 1
    end
    -- errmsg -> empty
    local function a(k: integer): integer?
      local v = open(k)?
      return v + 1
    end
    assert(a(1) == 11 and a(2) == nil)
    -- errmsg -> errmsg keeps the message, zero fills the value and the errcode
    local function b(k: integer): (integer, string, integer)
      local v = open(k)?
      return v + 2, (@string){}, 0
    end
    local v, e, c = b(1)
    assert(v == 12 and #e == 0 and c == 0)
    v, e, c = b(2)
    local _, emsg, ecode = open(2)
    assert(v == 0 and e == emsg and e == 'open failed' and c == 0 and ecode == 7)
    -- errmsg (boolean value) -> errmsg, statement form
    local function s(k: integer): (boolean, string)
      okmsg(k)?
      return true, (@string){}
    end
    local ok, err = s(1)
    assert(ok == true and #err == 0)
    ok, err = s(2)
    assert(ok == false and err == 'okmsg failed')
    -- errmsg -> ok drops the message, ok -> ok
    local function d(k: integer): boolean
      okmsg(k)?
      only(k)?
      return true
    end
    calls = 0
    assert(d(1) == true and calls == 1)
    calls = 0
    assert(d(2) == false and calls == 0)
    local function d2(k: integer): boolean
      only(k)?
      only(1)?
      return true
    end
    calls = 0
    assert(d2(1) == true and calls == 2)
    calls = 0
    assert(d2(2) == false and calls == 1)
    -- ok -> (ok, ...) and ok -> empty
    local function e1(k: integer): (boolean, integer)
      only(k)?
      return true, 5
    end
    local x, y = e1(1)
    assert(x == true and y == 5)
    x, y = e1(2)
    assert(x == false and y == 0)
    local function e2(k: integer): integer?
      only(k)?
      return k
    end
    assert(e2(1) == 1 and e2(2) == nil)
    -- optional kind in statement form and errmsg value through an expression
    local function g(k: integer): integer?
      a(k)?
      return open(k)? * 3
    end
    assert(g(1) == 30 and g(2) == nil)
    -- defer runs on the early return
    local counter = 0
    local function withdefer(k: integer): (integer, string, integer)
      defer counter = counter + 1 end
      local v = open(k)?
      return v, (@string){}, 0
    end
    counter = 0
    local _, derr = withdefer(2)
    assert(derr == 'open failed' and counter == 1)
    assert(withdefer(1) == 10 and counter == 2)
    -- `?` on an errmsg call inside a closure returns from the closure
    local function outer(k: integer): integer
      local inner = function(j: integer): (integer, string, integer)
        local v = open(j)?
        return v * 2, (@string){}, 0
      end
      local iv, ie = inner(k)
      if #ie ~= 0 then return -1 end
      return iv
    end
    assert(outer(1) == 20 and outer(2) == -1)
    -- the operand type wins over the call shape: a `(T?, string)` call is the optional kind
    -- and a `(*T, string)` call is the pointer kind, their message is never read
    local msgs = 0
    local function both(k: integer): (integer?, string)
      msgs = msgs + 1
      if k == 1 then return 5, 'ignored' end
      return nil, (@string){}
    end
    local cell: integer = 7
    local function pboth(k: integer): (*integer, string)
      if k == 1 then return &cell, 'ignored' end
      return nilptr, (@string){}
    end
    local function h(k: integer): integer?
      local v = both(k)?
      local p = pboth(k)?
      return v + $p
    end
    assert(h(1) == 12 and h(2) == nil and msgs == 2)
    local function hok(k: integer): boolean
      both(k)?
      return true
    end
    assert(hok(1) == true and hok(2) == false)
    -- the errmsg kind is decided by the shape alone: a `(string, string)` pair fails on a
    -- non-empty second string even when it is not an error convention
    local function nameext(k: integer): (string, string)
      if k == 1 then return 'readme', (@string){} end
      return 'readme', 'md'
    end
    local function stem(k: integer): string?
      return nameext(k)?
    end
    assert(stem(1) == 'readme' and stem(2) == nil)
    local function stem_msg(k: integer): (string, string)
      local s = nameext(k)?
      return s, (@string){}
    end
    local sv, se = stem_msg(2)
    assert(#sv == 0 and se == 'md')
  ]])
  expect.run_c([[
    require 'optional'
    require 'io'
    require 'os'
    local path = os.tmpname()
    local function first_line(p: string): string? -- errmsg -> empty
      local f = io.open(p)?
      defer f:close() end
      return f:read('l')?
    end
    local function first_line_msg(p: string): (string, string, integer) -- errmsg -> errmsg
      local f = io.open(p)?
      defer f:close() end
      local l = f:read('l')?
      return l, (@string){}, 0
    end
    local function append(p: string, s: string): (boolean, string, integer) -- statement form
      local f = io.open(p, 'a')?
      f:write(s)?
      f:close()?
      return true, (@string){}, 0
    end
    local function append_ok(p: string, s: string): boolean -- errmsg -> ok drops the message
      local f = io.open(p, 'a')?
      f:write(s)?
      f:close()?
      return true
    end
    local missing = path .. '.missing'
    local ok, err, code = append(path, 'first\n')
    assert(ok == true and #err == 0 and code == 0)
    assert(append_ok(path, 'second\n') == true)
    assert(first_line(path) == 'first')
    assert(first_line(missing) == nil)
    local l, e, c = first_line_msg(path)
    assert(l == 'first' and #e == 0 and c == 0)
    local _, emsg, ecode = io.open(missing)
    l, e, c = first_line_msg(missing)
    assert(#l == 0 and e == emsg and #e > 0 and c == 0 and ecode ~= 0)
    ok, err, code = append('/nonexistent/dir/x', 'x')
    assert(ok == false and #err > 0 and code == 0)
    assert(append_ok('/nonexistent/dir/x', 'x') == false)
    local f = io.open(path)
    assert(f:read('a') == 'first\nsecond\n')
    f:close()
    assert(os.remove(path))
  ]])
  do -- freestanding: the rewrite tests `.size` and uses no string function
    local _, context = expect.analyze_ast([[
      ## pragmas.freestanding = true
      ## pragmas.abort = 'trap'
      require 'optional'
      local function open(k: int64): (int64, string, int64)
        if k == 1 then return 10, (@string){}, 0 end
        return 0, 'fail', 1
      end
      local function twice(k: int64): (int64, string, int64) <cexport, codename 'twice'>
        local v = open(k)?
        return v * 2, (@string){}, 0
      end
      local function maybe(k: int64): int64? <cexport, codename 'maybe'>
        local v = open(k)?
        return v
      end
    ]], nil, 'c')
    local code = assert(require('nelua.cgenerator').generate(context))
    assert(code:find('.size != 0', 1, true), 'missing size test')
    assert(not code:find('nelua_string', 1, true), 'unexpected string function')
    assert(not code:find('<stdlib.h>', 1, true), 'unexpected stdlib.h')
  end
end)

it("optional under freestanding", function()
  local _, context = expect.analyze_ast([[
    ## pragmas.freestanding = true
    ## pragmas.abort = 'trap'
    ## pragmas.nogc = true
    require 'optional'
    local function find(k: int64): int64?
      if k == 1 then return 10 end
      return nil
    end
    local function twice(k: int64): int64? <cexport, codename 'twice'>
      local v = find(k)?
      return v * 2
    end
    local function get(k: int64): int64 <cexport, codename 'get'>
      return twice(k):get() -- traps when empty
    end
    local function get_or(k: int64, d: int64): int64 <cexport, codename 'get_or'>
      return twice(k) orelse d
    end
    local function get_if(k: int64): int64 <cexport, codename 'get_if'>
      if local v = twice(k) then return v end
      return -1
    end
  ]], nil, 'c')
  local code = assert(require('nelua.cgenerator').generate(context))
  assert(code:find('int64_t get(int64_t k)', 1, true), 'missing get')
  assert(code:find('int64_t get_or(int64_t k, int64_t d)', 1, true), 'missing get_or')
  assert(code:find('int64_t get_if(int64_t k)', 1, true), 'missing get_if')
  assert(code:find('__builtin_trap();', 1, true), 'missing trap')
  assert(not code:find('<stdlib.h>', 1, true), 'unexpected stdlib.h')
  assert(not code:find('<stdio.h>', 1, true), 'unexpected stdio.h')
  assert(not code:find('int main(', 1, true), 'unexpected main')
end)

it("optional static initializers", function()
  -- constant optionals are built as initializer lists, so at the top scope they are C static initializers
  expect.generate_c([[
    require 'optional'
    local R = @record{x: integer}
    local g: R = {x = 1}
    local x: integer? = 3
    local y: integer? = nil
    local p: *R? = nilptr
    local q: *R? = &g
    local s: string? = 'abc'
    local b: boolean? = false
    local c: cstring? = 'xyz'
    local S <comptime> = 'uvw'
    local d: cstring? = S
    local P = @record{x: integer}
    local pa: P? = {x = 1}
    local pb: [2]integer? = {1, 2}
    local pe: P? = {}
    local Q = @record{o: P?, a: [2]integer?}
    local qq: Q = {o = {x = 5}, a = {5, 6}}
  ]], {
    "static nelua_optional_int64_ x = {.some = true, .v = 3};",
    "static nelua_optional_P_ pa = {.some = true, .v = {.x = 1}};",
    "static nelua_optional_array_int64__2__ pb = {.some = true, .v = {1, 2}};",
    "static nelua_optional_P_ pe = {0};",
    "static Q qq = {.o = {.some = true, .v = {.x = 5}}, .a = {.some = true, .v = {5, 6}}};",
    "static nelua_optional_int64_ y = {0};",
    "static nelua_optional_pointer_R__ p = {0};",
    "static nelua_optional_pointer_R__ q = {.v = (&g)};",
    "static nelua_optional_string_ s = {.some = true, .v = {(uint8_t*)\"abc\", 3}};",
    "static nelua_optional_boolean_ b = {.some = true, .v = false};",
    "static nelua_optional_cstring_ c = {.v = (char*)\"xyz\"};",
    "static nelua_optional_cstring_ d = {.v = (char*)\"uvw\"};",
  })
  do -- nothing is left for `nelua_main` under `noentrypoint`, unused constant optionals included
    local _, context = expect.analyze_ast([[
      ## pragmas.noentrypoint = true
      require 'optional'
      local R = @record{x: integer}
      local g: R = {x = 1}
      local x: integer? = 3
      local y: integer? = nil
      local p: *R? = nilptr
      local q: *R? = &g
      local u1: integer? = 3
      local u2: *R? = &g
      local u3: integer? = #'abcd'
      local u4: cstring? = 'xyz'
      local u5: *R = &g
      local function f(): integer? <cexport, codename 'f'> return x end
      local function h(): *R? <cexport, codename 'h'> if y or p then return p end return q end
    ]], nil, 'c')
    local code = assert(require('nelua.cgenerator').generate(context))
    assert(not code:find('nelua_main', 1, true), 'unexpected nelua_main')
    assert(not code:find('__convert', 1, true), 'unexpected __convert')
    assert(code:find('static nelua_optional_int64_ x = {.some = true, .v = 3};', 1, true), 'missing x')
    assert(code:find('static nelua_optional_int64_ y = {0};', 1, true), 'missing y')
    assert(code:find('static nelua_optional_pointer_R__ p = {0};', 1, true), 'missing p')
    assert(code:find('static nelua_optional_pointer_R__ q = {.v = (&g)};', 1, true), 'missing q')
  end
  -- runtime values still convert in `nelua_main`
  expect.generate_c([[
    require 'optional'
    local function f(): integer return 1 end
    local n: integer = 2
    local pn: *integer = &n
    local y: integer? = f()
    local z: integer? = n
    local w: *integer? = pn
    local P = @record{x: integer}
    local pr: P? = {x = f()}
    local pv: P? = {x = n}
  ]], {
    "static nelua_optional_int64_ y;",
    "y = nelua_optional_int64____convert_1(f());",
    "z = nelua_optional_int64____convert_1(n);",
    "w = nelua_optional_pointer_int64_____convert_1(pn);",
    "pr = nelua_optional_P____convert_1((P){.x = f()});",
    "pv = nelua_optional_P____convert_1((P){.x = n});",
  })
  expect.run_c([[
    require 'optional'
    local R = @record{x: integer}
    local g: R = {x = 1}
    local x: integer? = 3
    local y: integer? = nil
    local p: *R? = nilptr
    local q: *R? = &g
    local s: string? = 'abc'
    local c: cstring? = 'xyz'
    local n: integer = 2
    local z: integer? = n
    assert(x == 3 and x:get() == 3 and x ~= nil)
    local cs: string = c:get()
    assert(c ~= nil and cs == 'xyz')
    assert(y == nil and not y)
    assert(p == nil and p == nilptr and not p)
    assert(q ~= nil and q:get() == &g and q:get().x == 1)
    assert(s == 'abc' and #s:get() == 3)
    assert(z == 2)
    -- the same conversions inside a function
    local function f(k: integer): integer?
      local a: integer? = 3
      local b: integer? = nil
      local c: *R? = nilptr
      local d: *R? = &g
      if k == 1 then return a end
      if k == 2 then return b end
      assert(c == nil and d:get() == &g)
      return k
    end
    assert(f(1) == 3 and f(2) == nil and f(5) == 5)
    -- comptime wrapping in call arguments, init lists, assignments and returns
    local function opt(v: integer?): integer? return v end
    assert(opt(4) == 4 and opt(nil) == nil)
    local P = @record{o: integer?, r: *R?}
    local pr: P = {o = 5, r = nilptr}
    assert(pr.o == 5 and pr.r == nil)
    x = nil
    assert(x == nil)
    x = 6
    assert(x == 6)
  ]])
  -- an init list into `T?` is typed against `T` and wrapped
  expect.run_c([[
    require 'optional'
    local P = @record{x: integer, y: integer}
    local p: P? = {x = 1}
    local a: [2]integer? = {1, 2}
    local e: P? = {}
    local own: [2]integer? = {some = true, v = {3, 4}}
    local function f(): integer return 7 end
    local r: P? = {x = f()}
    local Q = @record{o: P?, a: [2]integer?}
    local q: Q = {o = {x = 5}, a = {5, 6}}
    assert(p:get().x == 1 and p:get().y == 0 and a:get()[1] == 2 and e == nil)
    assert(own:get()[0] == 3 and r:get().x == 7)
    assert(q.o:get().x == 5 and q.a:get()[1] == 6)
    local function g(o: P?): integer return o:get().x end
    local function empty(o: P?): boolean return o == nil end
    assert(g({x = 9}) == 9 and not empty({x = 9}) and empty({}))
    p = {x = 3}
    assert(p == P{x = 3})
    local function h(k: integer): P?
      if k == 1 then return {x = k} end
      return {x = f()}
    end
    assert(h(1):get().x == 1 and h(2):get().x == 7)
    do
      local lp: P? = {x = 2}
      local la: [2]integer? = {f(), 2}
      assert(lp:get().x == 2 and la:get()[0] == 7)
    end
    -- runtime fields that are plain variables (the list is not `done` after its first typing)
    local n = 5
    local c <const> = 6
    local pn: P? = {x = n}
    local pc: P? = {x = c}
    local an: [2]integer? = {n, 2}
    local af: [2]integer? = {n, f()}
    local qn: Q = {o = {x = n}, a = {n, 2}}
    pn = {x = n + 1}
    assert(pn:get().x == 6 and pc:get().x == 6 and an:get()[0] == 5 and af:get()[1] == 7)
    assert(qn.o:get().x == 5 and qn.a:get()[0] == 5 and g({x = n}) == 5 and not empty({x = n}))
    do
      local m = 8
      local dn: P? = {x = m}
      local da: [2]integer? = {m, f()}
      dn = {x = m}
      assert(dn:get().x == 8 and da:get()[1] == 7 and g({x = m}) == 8)
    end
  ]])
end)

it("static initializers at top scope", function()
  -- constant initializers become C static initializers instead of statements in `nelua_main`
  expect.generate_c([[
    local R: type = @record{x: integer, p: pointer, q: *[0]cchar}
    local buf: [4]cchar
    local r: R = {x = 1, p = nilptr}
    local pr: *R = &r
    local pc: *[0]cchar = (@*[0]cchar)(&buf[1])
    local np: *[0]cchar = nilptr
    local tab: [2]*[0]cchar = {(@*[0]cchar)(&buf[0]), nilptr}
    local px: *int64 = &r.x
    local rr: R = {x = 2, p = &r, q = (@*[0]cchar)(&buf[0])}
    local S = @record{c: cstring, k: *[0]cchar}
    local N <comptime> = 'uvw'
    local sr: S = {c = 'xyz', k = N}
  ]], {
    "static R r = {.x = 1, .p = (void*)NULL};",
    "static R_ptr pr = (&r);",
    "static nlcchar_arr0_ptr pc = ((nlcchar_arr0_ptr)(&buf.v[1]));",
    "static nlcchar_arr0_ptr np = ((nlcchar_arr0_ptr)NULL);",
    "static nlcchar_arr0_ptr_arr2 tab = {.v = {((nlcchar_arr0_ptr)(&buf.v[0])), ((nlcchar_arr0_ptr)NULL)}};",
    "static nlint64_ptr px = (&r.x);",
    "static R rr = {.x = 2, .p = (void*)(&r), .q = ((nlcchar_arr0_ptr)(&buf.v[0]))};",
    "static S sr = {.c = (char*)\"xyz\", .k = (nlcchar_arr0_ptr)(char*)\"uvw\"};",
  })
  do -- nothing is left for `nelua_main` under `noentrypoint`
    local _, context = expect.analyze_ast([[
      ## pragmas.noentrypoint = true
      local R: type = @record{x: integer, next: *R}
      local a: R = {x = 1, next = nilptr}
      local head: *R = &a
      local function f(): *R <cexport, codename 'f'> return head end
    ]], nil, 'c')
    local code = assert(require('nelua.cgenerator').generate(context))
    assert(not code:find('nelua_main', 1, true), 'unexpected nelua_main')
    assert(code:find('static R_ptr head = (&a);', 1, true), 'missing static initializer')
  end
  -- runtime values still initialize in `nelua_main`
  expect.generate_c([[
    local function f(): integer return 1 end
    local v: integer = f()
    local x: integer = 3
    local px: *integer = &x
    local pv: integer = $px
  ]], {
    "v = f();",
    "pv = (*(int64_t*)nelua_assert_deref(px));",
  })
end)

it("closures", function()
  expect.run_c([[
    require 'string'
    local function make_adder(n: integer)
      return function(x: integer): integer return x + n end
    end
    local add2 = make_adder(2)
    local add10 = make_adder(10)
    assert(add2(1) == 3 and add10(1) == 11)

    local function counter_from(start: integer, step: integer)
      local total = start
      return function(): integer
        total = total + step -- mutates the closure's own copy
        return total
      end
    end
    local c = counter_from(5, 2)
    assert(c() == 7 and c() == 7) -- captured values are copied, not shared

    local function shared(acc: *integer)
      return function(v: integer) $acc = $acc + v end
    end
    local sum = 0
    local addto = shared(&sum)
    addto(3) addto(4)
    assert(sum == 7)

    local R = @record{name: string}
    local function greeter(r: R, greeting: string)
      return function(): string return greeting .. ' ' .. r.name end
    end
    assert(greeter({name='nelua'}, 'hi')() == 'hi nelua')

    local function apply(f: auto, x: integer): integer return f(x) end
    local k = 4
    local function outer(): integer
      local m = 3
      return apply(function(x: integer): integer return x * m + k end, 2)
    end
    assert(outer() == 10)
    -- an immediately invoked capturing closure, in a function body and in nested blocks
    local function iife(): integer
      local a = 5
      local r = (function(): integer return a + 1 end)()
      do r = r + (function(): integer return a end)() end
      if (function(): integer return a end)() == 5 then r = r + 100 end
      return r
    end
    assert(iife() == 111)
    print('closures ok')
  ]], 'closures ok')
end)

it("named nested closures", function()
  expect.run_c([[
    local function apply(f: auto, x: integer): integer return f(x) end

    local function f(n: integer): integer
      local function g(x: integer): integer return x + n end -- captures n by value
      n = n + 100 -- g keeps its own copy
      return g(1) + apply(g, 2)
    end
    assert(f(10) == 23)

    local function count_to(limit: integer): integer
      local hits = 0
      local function hit(step: integer) hits = hits + step end -- copies hits
      hit(5)
      return hits
    end
    assert(count_to(3) == 0)

    local function nested(a: integer): integer
      local b = a * 2
      local function outer(c: integer): integer
        local function inner(d: integer): integer -- two levels deep, captures a and b through outer
          return a + b + c + d
        end
        return inner(c) + apply(inner, 1)
      end
      return outer(3)
    end
    assert(nested(1) == (1+2+3+3) + (1+2+3+1))

    local function fact(n: integer): integer
      local function rec(x: integer): integer -- captures nothing, stays static and recurses
        if x <= 1 then return 1 end
        return x * rec(x - 1)
      end
      return rec(n)
    end
    assert(fact(5) == 120)
    print('named closures ok')
  ]], 'named closures ok')
end)

it("byref closures", function()
  expect.run_c([[
    local function apply(f: auto, x: integer): integer return f(x) end

    local function counter(): integer
      local total = 0
      local function add(v: integer) <byref> total = total + v end
      add(3) add(4)
      apply(function(v: integer): integer <byref> total = total * v return total end, 10)
      return total
    end
    assert(counter() == 70)

    local R = @record{x: integer, y: integer}
    local function swap_fields(): integer
      local r: R = {x = 1, y = 2}
      local arr: [3]integer = {1, 2, 3}
      local function mutate() <byref>
        r.x, r.y = r.y, r.x
        arr[0] = 10
        local p = &r
        p.x = p.x * 10
      end
      mutate()
      return r.x * 100 + r.y * 10 + arr[0]
    end
    assert(swap_fields() == 2000 + 10 + 10)

    local function twolevels(): integer
      local n = 1
      local function outer() <byref>
        local function inner() <byref> n = n + 10 end -- shares n through outer
        inner() inner()
        local copy = function(): integer n = n + 1000 return n end -- copies the reference, so it still shares n
        assert(copy() == 1021)
        n = n + 100
      end
      outer()
      return n
    end
    assert(twolevels() == 1121)

    local function mixed(a: integer): integer
      local b = 1
      local function bump() <byref> b = b + a end -- b by pointer, a too
      bump() bump()
      return b
    end
    assert(mixed(5) == 11)

    local function readonly(n: integer <const>): integer
      local x <const> = 10
      local function g(): integer <byref> return x + n end -- const captures are shared read-only
      return g()
    end
    assert(readonly(5) == 15)

    local function inlined(): integer
      local v = 1
      local function bump() <byref, inline> v = v + 1 end
      bump() bump()
      return v
    end
    assert(inlined() == 3)

    do -- a block at the top scope keeps its locals on the stack, byref shares them
      local x = 1
      local function g() <byref> x = x + 1 end
      g()
      assert(x == 2)
      print(x)
    end
    print('byref closures ok')
  ]], '2\nbyref closures ok')
end)

it("closure call receives the record by value", function()
  expect.run_c([[
    local function f(): integer
      local c = 0
      local function inc(): integer c = c + 1 return c end
      inc()
      return inc() -- the copy written by the first call is gone
    end
    assert(f() == 1)

    local function shadow(n: integer): integer
      local function g(x: integer): integer local g = 10 return x + n + g end
      return g(1)
    end
    assert(shadow(1) == 12)
    print('closure copies ok')
  ]], 'closure copies ok')
end)

it("const pointers", function()
  expect.generate_c([[
    local a: integer = 1
    local p: *const integer = &a
    local s: *const cchar = 'hi'
    local v: *const void = p
    local R = @record{x: integer}
    local r: R
    local pr: *const R = &r
    local pa: *const [0]integer = &(@[2]integer){1,2}
    local function f(x: *const integer <const>): integer return $x end
  ]], {
    "typedef const int64_t* nlint64_cptr;",
    "const char* s",
    "const void* v",
    "typedef const R* R_cptr;",
    "typedef const int64_t* nlint64_arr0_cptr;",
    "const nlint64_cptr x",
  })
  expect.run_c([[
    local a: integer = 7
    local p: *const integer = &a
    assert($p == 7)
    a = 8
    assert($p == 8)
    local R = @record{x: integer}
    local r: R = {x=3}
    local q: *const R = &r
    assert(q.x == 3)
    local function f(x: *const integer): integer return $x end
    assert(f(&a) == 8)
    assert(f(p) == 8)
    local function g(x: *const R): integer return x.x end
    assert(g(r) == 3)
    assert(g(q) == 3)
    local cs: *const cchar = 'hi'
    assert(#cs == 2)
    local str: string = cs
    assert(str == 'hi')
    local arr: [3]integer = {1,2,3}
    local pa: *const [0]integer = &arr
    assert(pa[2] == 3)
    local pv: *const void = pa
    assert(pv ~= nilptr)
  ]])
end)

it("pointers", function()
  expect.generate_c("local p: pointer(float32)", "float*")
  expect.generate_c("do local p: pointer end", "void* p")
  expect.generate_c("local p: pointer(record{x:integer}); p.x = 0", "->x = ")
  expect.run_c([[
    local function f(a: pointer): pointer return a end
    local i: integer = 1
    local p: pointer(integer) = &i
    assert($p == 1)
    p = (@pointer(int64))(f(p))
    i = 2
    assert($p == 2)
    $p = 3
    assert(i == 3)
    $&i = 4
    assert(i == 4)

    do
      local x: usize = 0xffffffff
      local p: pointer = (@pointer)(x)
      x = (@usize)(p)
      assert(x == 0xffffffff)
    end

    do
      local x: isize = -1
      local p: pointer = (@pointer)(x)
      x = (@isize)(p)
      assert(x == -1)
    end
  ]])
end)

it("function pointers", function()
  expect.run_c([[
    local function f() return 1 end
    assert((&f)() == 1)
    assert(f() == 1)
    local g = &f
    assert(g() == 1)
    local pg = &g
    assert(($pg)() == 1)
  ]])
end)

it("automatic reference", function()
  expect.run_c([[
    local R = @record{x: integer}
    local r: R = R{1}
    local function f(x: *R) assert(x == &r) return $x end
    assert(f(r).x == 1)

    local A = @[4]integer
    local a: A = A{1}
    local function f(x: *A) assert(x == &a) return $x end
    assert(f(a)[0] == 1)

    local vec2 = @record{x: number, y: number}
    function vec2:add(a: vec2): vec2
      return vec2{self.x + a.x, self.y + a.y}
    end
    local a, b = vec2{1,2}, vec2{3,4}
    assert(a:add(b) == vec2{4,6})

    local u: union{x: integer, y: number} = {y=1.0}
    local pu = &u
    assert(pu.x == u.x)
    assert(pu.y == u.y)

    do
      local R = @record{x: integer}
      local function foo(r: *R)
        print(r.x)
      end
      local r = R()
      foo(r)
    end

    do
      local function f(ap: *[4]integer): integer return ap[0] end
      local function g(ap: *[0]integer): integer return ap[1] end
      local a: [4]integer = {1}
      assert(f(a) == 1)
      assert(f(a) == 1)
    end

    do
      local R = @record{x: integer}
      local function f(r: *R) return r.x end
      assert(f(R{2}) == 2)
    end
  ]])

  expect.run_c([[
    local R: type = @record{x: integer, y: integer}
    local sideeffect: integer = 0
    local function f(x: integer): integer sideeffect = x return x end
    local function g(r: *R): integer return r.x + r.y end

    local r: R = {1}
    assert(g(&(@R){f(1), f(2)}) == 3)
    assert(g(R{f(2), f(3)}) == 5)
    assert(sideeffect == 3)
  ]])
end)

it("automatic dereference", function()
  expect.run_c([[
    local R = @record{x: integer}
    local r: R = R{1}
    local pr: *R = &r
    local function f(x: R) assert(x == r) return x end
    assert(f(pr).x == 1)

    local A = @[4]integer
    local a: A = A{1}
    local pa: *A = &a
    local function f(x: A) assert(x == a) return x end
    assert(f(pa)[0] == 1)

    local vec2 = @record{x: number, y: number}
    function vec2.add(self: vec2, a: vec2): vec2
      return vec2{self.x + a.x, self.y + a.y}
    end
    local a, b = vec2{1,2}, vec2{3,4}
    assert((&a):add(&b) == vec2{4,6})
  ]])
end)

it("automatic casting", function()
  expect.generate_c([[
    local a = (@uint8)(-1)
    local b: uint8 = (@uint8)(-1)
  ]], {"a = 0xffU", "b = 0xffU"})
  expect.run_c([[
    do
      local i8: int8
      local u8: uint8 = 255
      i8 = (@int8)(u8)
      assert(i8 == -1)
    end
    do
      local i8: int8 = -1
      local u8: uint8
      u8 = (@uint8)(i8)
      assert(u8 == 255)
    end

    local function f(x: uint8)
      return x
    end
    local function g(x: int8)
      return x
    end

    local i: int8 = -1
    local u: uint8 = 255
    assert(f((@uint8)(i)) == 255)
    assert(g((@int8)(u)) == -1)
  ]])
end)

it("narrow casting", function()
  expect.run_c([[
    do
      local a: float64 = -15
      local b: int64 = a
      assert(b == -15)
    end
    do
      local a: int64 = 0xffff
      local b: int32 = a
      assert(b == 0xffff)
    end
    do
      local a: uint32 = 0xffff
      local b: int32 = a
      assert(b == 0xffff)
    end
    do
      local a: int32 = 0xffff
      local b: uint32 = a
      assert(b == 0xffff)
    end
    do
      local a: int64 = 0xffff
      local b: uint32 = a
      assert(b == 0xffff)
    end
    do
      local a: number = 3.0
      local b: uint32 = a
      assert(b == 3)
    end
  ]])
  expect.run_error_c([[
    ## pragmas.warnnarrow = true
    local a: float64 = -15
    local b: int64 = a
  ]], "implicit narrow casting", true)
  expect.run_error_c([[
    local a: float64 = 1.5
    local b: int64 = a
  ]], "narrow casting")
  expect.run_error_c([[
    local a: int64 = 0xffffffff
    local b: int32 = a
  ]], "narrow casting")
  expect.run_error_c([[
    local a: uint32 = 0xffffffff
    local b: int32 = a
  ]], "narrow casting")
  expect.run_error_c([[
    local a: int32 = -10
    local b: uint32 = a
  ]], "narrow casting")
end)

it("implicit casting for unbounded arrays", function()
  expect.run_c([[
    local i: integer = 1
    local p: *integer = &i
    local a4: [4]integer
    local a: *[0]integer
    a = p
    p = a
    assert(i == 1)
    assert(a[0] == 1)
    assert($p == 1)
    a = &a4
    assert(a == &a4)
  ]])
end)

it("nilptr", function()
  expect.generate_c("local p: pointer = nilptr", "static void* p = (void*)NULL;")
  expect.generate_c("do local p: pointer = nilptr end", "void* p = (void*)NULL;")
  expect.run_c([[
    local p: pointer = nilptr
    assert(p == nilptr)

    local function f(x: auto): auto x = nilptr return x end
    f(nilptr)
  ]])
end)

it("manual memory managment", function()
  expect.run_c([=[
    local function malloc(size: usize): pointer <cimport'malloc',cinclude'<stdlib.h>',nodecl> end
    local function memset(s: pointer, c: int32, n: usize): pointer <cimport'memset',cinclude'<string.h>',nodecl> end
    local function free(ptr: pointer) <cimport'free',cinclude'<stdlib.h>',nodecl> end
    local p = malloc(10 * 8)
    if p then
      local a = (@pointer(array(int64, 10)))(p)
      memset(a, 0, 10*8)
      assert(a[0] == 0)
      a[0] = 1
      assert(a[0] == 1)
      free(a)
    end
  ]=])
end)

it("C varargs", function()
  expect.generate_c(
    "local function scanf(format: cstring <const>, ...: cvarargs): cint <cimport> end scanf('')",
    "int scanf(const char* format, ...);")

  expect.generate_c(
    [[local function printf(format: cstring, ...: cvarargs): cint <cimport> end printf('hello')]],
    [[printf((char*)"hello");]])

  expect.generate_c(
    [[local F = @function(cint, cvarargs); local f: F]],
    [[typedef void (*F)(int, ...);]])

  expect.run_c([=[
    local function snprintf(str: cstring, size: csize, format: cstring, ...: cvarargs): cint
      <cimport,nodecl,cinclude'<stdio.h>'>
    end

    local buf: [1024]cchar
    snprintf(&buf[0], #buf, "%s %d %.2f", 'hi'_cstring, 2, 3.14)
    assert(&buf[0] == 'hi 2 3.14')
    snprintf(&buf[0], #buf, "%d %.2f %s", 2, 3.14, 'hi'_cstring)
    assert(&buf[0] == '2 3.14 hi')

    snprintf(&buf[0], #buf, "%s %s", 'hello', 'world')
    assert(&buf[0] == 'hello world')

    local a = 'hello'
    local i = 1
    snprintf(&buf[0], #buf, '%s %d', a, (@cint)(i))
    assert(&buf[0] == 'hello 1')
  ]=])
end)

it("call pragmas", function()
  expect.generate_c([[## cinclude '<myheader.h>']], [[#include <myheader.h>]])
  expect.generate_c([[## cinclude '"myheader.h"']], [[#include "myheader.h"]])
  expect.generate_c([[## cinclude 'myfile.h'; cfile 'myfile.h']], [[#include <myfile.h>]])
  expect.generate_c([[## cinclude 'myfile.h'; cincdir '.']], [[#include <myfile.h>]])
  expect.generate_c([[## linklib 'mylib'; linkdir '.']], 'main')
  expect.generate_c("## cemit '#define SOMETHING'", "#define SOMETHING")
  expect.generate_c("## cemitdecl('#define SOMETHING')", "#define SOMETHING")
  expect.generate_c("## cemitdefn('#define SOMETHING')", "#define SOMETHING")
  expect.generate_c("## cdefine 'SOMETHING'", "#define SOMETHING")
  expect.generate_c([==[
    do ##[[cemit(function(e) e:add_ln('#define SOMETHING') end)]] end
  ]==], "#define SOMETHING")
  expect.generate_c([==[
    do ##[[cemitdecl(function(e) e:add_ln('#define SOMETHING') end)]] end
  ]==], "#define SOMETHING")
  expect.generate_c([==[
    do ##[[cemitdefn(function(e) e:add_ln('#define SOMETHING') end)]] end
  ]==], "#define SOMETHING")
end)

it("annotations", function()
  expect.generate_c("local huge: number <cimport'HUGE_VAL',cinclude'<math.h>',nodecl>", "include <math.h>")
  expect.generate_c("local a: int64 <volatile, codename 'a'>", "volatile int64_t a")
  expect.generate_c("local R <nickname 'RR'> = @record{x:integer} local r: R", "struct RR {")
  expect.generate_c("do local a: int64 <register> end", "NELUA_REGISTER int64_t a")
  expect.generate_c("do local a: int64 <register'r12',noinit> end", [[register int64_t a asm("r12");]])
  expect.generate_c("local a: pointer <restrict>", "void* __restrict a")
  expect.generate_c("local a: int64 <atomic>", "NELUA_ATOMIC(int64_t) a")
  expect.generate_c("local a: int64 <threadlocal>", "NELUA_THREAD_LOCAL int64_t a")
  expect.generate_c("local a: int64 <nodecl>", "")
  expect.generate_c("local a: cint <cimport>", "NELUA_CIMPORT int a;")
  expect.generate_c("local a: int64 <noinit>; a = 2", {"a;", "a = 2;"})
  expect.generate_c("local a: int64 <cexport>", "NELUA_CEXPORT int64_t a;")
  expect.generate_c("local a: int64 <cexport'myvar'>", "NELUA_CEXPORT int64_t myvar;")
  expect.generate_c("do local a <static> = 1 end", "static int64_t a = 1;", true)
  expect.generate_c("local a: int64 <cattribute 'vector_size(16)'>", "int64_t __attribute__((vector_size(16))) a")
  expect.generate_c("local a: number <cqualifier 'in'> = 1", "in double a = 1.0;")
  expect.generate_c("local a: number <cpostqualifier 'in'> = 1", "double in a = 1.0;")
  expect.generate_c(
    "local R <aligned(64)> = @record{x: integer}; local rs: [2]R",
    {"struct NELUA_ALIGNED(64) R", "sizeof(R) == 64", "sizeof(R_arr2) == 128"})
  expect.generate_c("local R <packed> = @record{x: integer, y: byte}; local r: R",
    {"struct NELUA_PACKED R", "sizeof(R) == 9"})
  expect.generate_c("local a: int64 <aligned(16)>",
    "NELUA_ALIGNAS(16) static int64_t a")
  expect.generate_c("local function f() <inline> end", "NELUA_INLINE void")
  expect.generate_c("local function f() <noreturn> end", "NELUA_NORETURN void")
  expect.generate_c("local function f() <noinline> end", "NELUA_NOINLINE void")
  expect.generate_c("local function f() <volatile> end", "volatile void")
  expect.generate_c("local function f() <nodecl> end", "")
  expect.generate_c("local function f() <nosideeffect> end", "")
  expect.generate_c("local function f() <cqualifier 'volatile'> end", "volatile void")
  expect.generate_c("local function f() <cattribute 'noinline'> end", "void __attribute__((noinline))")
  expect.generate_c(
    "local function puts(s: cstring): int32 <cimport'puts'> end puts('')",
    "int32_t puts(char* s);")
  expect.generate_c(
    "local SIG_DFL: function(cint) <const,cimport,cinclude'<signal.h>',nodecl> SIG_DFL(0)",
    "SIG_DFL(0);")
  expect.generate_c([[
    global timespec: type <cimport,cinclude'<time.h>',nodecl,ctypedef> = @record{tv_sec: clong, tv_nsec: clong}
    local t: timespec
  ]], "typedef struct timespec timespec;")
  expect.generate_c([[
    global sigval: type <cimport,cinclude'<signal.h>',nodecl,ctypedef> = @union{sival_int: cint, sival_ptr: pointer}
    local s: sigval
  ]], "typedef union sigval sigval;")
  expect.generate_c([[
    ## cemitdecl "enum MyEnum {MyEnumA, MyEnumB};"
    global MyEnum: type <cimport,nodecl,ctypedef,using> = @enum(cint){MyEnumA=0,MyEnumB=1}
    local e: MyEnum = MyEnumB
  ]], "typedef enum MyEnum MyEnum;")
  expect.generate_c(
    "local function cos(x: number): number <cimport'myfunc',cinclude'<myheader.h>',nodecl> end cos(0)",
    "#include <myheader.h>")
  expect.run_c([[
    local function exit(x: int32) <cimport'exit',cinclude'<stdlib.h>',nodecl> end
    local function puts(s: cstring): int32 <cimport'puts',cinclude'<stdio.h>',nodecl> end
    local function perror(s: cstring): void <cimport,nodecl> end
    local function f() <noinline, noreturn>
      local i: int32 <register, volatile, codename 'i'> = 0
      exit(i)
    end
    puts('msg stdout\n')
    perror('msg stderr\n')
    f()
  ]], "msg stdout", "msg stderr")
  expect.run_c([[
    ## cinclude '<stdlib.h>'
    local div_t <cimport,nodecl> = @record{quot: cint, rem: cint}
    local function div(numer: cint, denom: cint): div_t <cimport,nodecl> end
    local r = div(38,5)
    assert(r.quot == 7 and r.rem == 3)

    local function f() return 1, 2 end
    local a <noinit>, b <noinit>
    a, b = f()
    assert(a == 1 and b == 2)
  ]])
end)

it("type codenames", function()
  expect.generate_c([[
    local myrecord <codename 'myrecord'> = @record{x: integer}
    function myrecord:foo() return self.x end
    local r = myrecord{}
    return r:foo()
  ]], {
    "typedef struct myrecord myrecord;",
    "struct myrecord {\n  int64_t x;\n};",
    "static int64_t myrecord_foo(myrecord_ptr self);"
  })
end)

it("Microsoft x64 function types", function()
  local target = require 'nelua.ccompiler'.get_cc_info()
  if not target.is_x86_64 then return end
  local source = [[
    local Callback = @function<ms_abi>(cint, cint, cint, cint, cint): cint
    local Protocol = @record{run: Callback}
    local function add(a: cint, b: cint, c: cint, d: cint, e: cint): cint <ms_abi>
      return a+b+c+d+e
    end
    local function invoke(p: *Protocol): cint <cexport 'invoke', ms_abi>
      return p.run(1, 2, 3, 4, 5)
    end
    local p: Protocol = {run = add}
    assert(invoke(&p) == 15)
    p.run = function(a: cint, b: cint, c: cint, d: cint, e: cint): cint <ms_abi>
      return a*b*c*d*e
    end
    assert(invoke(&p) == 120)
  ]]
  expect.run_c(source)
  if not target.is_msc or target.is_clang then
    expect.generate_c(source, {'(__attribute__((ms_abi)) *', '__attribute__((ms_abi)) invoke('})
    expect.generate_c([[
      local function imported(a: cint): cint <cimport, ms_abi> end
    ]], '__attribute__((ms_abi)) imported(')
  end
end)

it("entrypoint", function()
  expect.run_c([[
    print 'hello'
    local function main(): cint <entrypoint>
      print 'world'
      return 0
    end
    print 'wonderful'
  ]], "hello\nwonderful\nworld")
end)

it("hook main", function()
  expect.generate_c([[
    local function nelua_main(argc: cint, nelua_argv: *cstring): cint <cimport,nodecl,noinline> end
    nelua_main(0, nilptr)
  ]], "NELUA_NOINLINE static int nelua_main(int argc, char** argv);")
  expect.run_c([[
    local function nelua_main(argc: cint, nelua_argv: *cstring): cint <cimport,nodecl> end
    local function main(argc: cint, argv: *cstring): cint <entrypoint>
      print 'before'
      local ret = nelua_main(argc, argv)
      print 'after'
      return ret
    end
    print 'inside'
  ]], "before\ninside\nafter")
end)

it("print builtin", function()
  expect.run_c([[
    print(0, 1, 0.0, 1.0, 1_uinteger)
    print(1,0.2,1e2,0xf,0b01,nilptr)
    local i: integer, s: string, n: niltype, p: pointer
    print(i, s, n, p)
    local function f()
      return 'a', 1
    end
    print(f())
    local g: function()
    print(g)

    local Person = @record{name: string}
    function Person:__tostring(): string
      return self.name
    end
    local p: Person = {name='John'}
    print(p)
  ]],
    '0\t1\t0.0\t1.0\t1\n'..
    '1\t0.2\t100.0\t15\t1\t(null)\n' ..
    '0\t\tnil\t(null)\n'..
    'a\t1\n'..
    'function: (null)\n'..
    'John\n')

  expect.run_error_c([[local r: record{x: integer} print(r)]], "you could implement `__tostring`")
end)

it("sizeof builtin", function()
  expect.run_c([[
    assert(#@int8 == 1)
    assert(#@int16 == 2)
    assert(#@int32 == 4)
    assert(#@int64 == 8)
    assert(#@[4]int32 == 16)

    local A = @record{
      s: int16,   -- 2
                  -- 2 pad
      i: int32,   -- 4
      c: boolean, -- 1
                  -- 3 pad
    }
    assert(#A == 12)
    assert(#@[8]A == 96)

    local B = @record{
      i: int32,   -- 4
      c: cchar,   -- 1
                  -- 1 pad
      s: int16,   -- 2
    }
    assert(#B == 8)

    local C = @record{
      i: int32,   -- 4
      c: cchar,   -- 1
    }
    assert(#C == 8)

    local D = @record{
      i: int32,   -- 4
      c: cchar,   -- 1
    }
    assert(#D == 8)
  ]])
end)

it("error builtin", function()
  local noerrorloc = config.pragmas.noerrorloc
  config.pragmas.noerrorloc = true
  expect.generate_c(
    "error()",
    "nelua_error()")
  expect.generate_c(
    "error'ERROR'",
    [[nelua_error_string(((nlstring){(uint8_t*)"ERROR", 5}))]])
  config.pragmas.noerrorloc = noerrorloc

  expect.run_error_c([[error()]], {'1:6:', 'runtime error', 'error!'})
  expect.run_error_c([[error'FAILED']], {'1:6:', 'runtime error', 'FAILED'})
end)

it("assert builtin", function()
  local abort = config.pragmas.abort
  config.pragmas.abort = nil
  expect.generate_c(
    "assert(true)",
    "nelua_assert_line_1(true)")
  expect.generate_c(
    "assert(true, 'assertion')",
    'nelua_assert_line_1(true, ')
  expect.run_c([[
    assert(true)
    assert(true, 'assertion')
    assert(1)
    assert(0)
    assert(assert(true) == true)
    assert(assert(1) == 1)

    local function f()
      return true, 'assertion!'
    end
    assert(f())

    local f
    local function g()
      assert(f())
    end
    function f()
      return true, 'asd'
    end
    g()
  ]])
  config.pragmas.abort = 'hooked'
  expect.generate_c(
    "assert(true)",
    "nelua_abort()")
  config.pragmas.abort = 'trap'
  expect.generate_c(
    "assert(true)",
    "__builtin_trap")
  config.pragmas.abort = abort
  expect.run_error_c([[
    assert()
  ]], "assertion failed!")
  expect.run_error_c([[
    assert(false)
  ]], "assertion failed!")
  expect.run_error_c([[
    assert(false, 'assertion!')
  ]], "assertion!")
  expect.run_error_c([[
    local function f()
      return false, 'assertion!'
    end
    assert(f())
  ]], "assertion!")
end)

it("runtime diagnostics are plain and reproducible", function()
  local console = require 'nelua.utils.console'
  local c_generator = require 'nelua.cgenerator'
  local old_colors = console.colors.enabled
  local old_srcname = expect.config.srcname
  expect.config.srcname = '/tmp/native-build-check/runtime-diagnostic.nelua'

  local function generate(colors_enabled)
    console.set_colors_enabled(colors_enabled)
    local _, context = expect.analyze_ast("assert(false)\nerror()", nil, 'c')
    return c_generator.generate(context)
  end

  local colored = generate(true) -- simulate a terminal-enabled compiler
  local uncolored = generate(false)
  console.set_colors_enabled(old_colors)
  expect.config.srcname = old_srcname

  expect.same_string(uncolored, colored)
  assert(colored:find('runtime%-diagnostic%.nelua'))
  assert(not colored:find('/tmp/', 1, true))
  assert(not colored:find(string.char(27), 1, true))

  -- Compile-time diagnostics still follow the interactive console settings.
  local errorer = require 'nelua.utils.errorer'
  local loc = {srcname = '/tmp/native-build-check/runtime-diagnostic.nelua', lineno = 1}
  console.set_colors_enabled(true)
  local interactive = errorer.get_pretty_source_pos_errmsg(loc, 'failure', 'error')
  console.set_colors_enabled(old_colors)
  assert(interactive:find('/tmp/native-build-check/runtime-diagnostic.nelua', 1, true))
  assert(interactive:find(string.char(27), 1, true))
end)

it("check builtin", function()
  expect.run_c([[
    local count = 0
    local function f(): boolean
      count = count + 1
      return true
    end
    check(f(), 'check1')
    ## pragmapush{nochecks=true}
    check(false, 'check2')
    ## pragmapop()
    check(f(), 'check3')
    assert(count == 2)
  ]])
  expect.run_error_c([[
    check(false, "check failed!")
  ]], "check failed!")
end)


it("error builtin", function()
  expect.run_error_c([[
    error 'got an error!'
  ]], 'got an error!')
  expect.run_error_c([[
    panic 'got an panic!'
  ]], 'got an panic!')
end)

it("warn builtin", function()
  expect.run_error_c([[
    warn 'got an warn!'
    return -1
  ]], 'got an warn!')
end)

it("likely builtin", function()
  expect.generate_c([[do
    local a = likely(true)
    local b = unlikely(false)
  end]], {
    "bool a = NELUA_LIKELY(true)",
    "b = NELUA_UNLIKELY(false)"
  })
  expect.run_c([[
    assert(likely(true))
    assert(not unlikely(false))
  ]])
end)

it("context pragmas", function()
  expect.generate_c([[
    do
      ## pragmapush{noinit = true}
      local a: integer
      ## pragmapop()
      local b: integer
    end
  ]], {
    "int64_t a;\n",
    "int64_t b = 0;\n"
  })

  expect.generate_c([[
    do
      ## pragma{noinit = true}
      local a: integer
      ## pragma{noinit = false}
      local b: integer
    end
  ]], {
    "int64_t a;\n",
    "int64_t b = 0;\n"
  })

  expect.generate_c([[
    ## pragmapush{nocstatic = true}
    local a: integer
    local function f() end
    ## pragmapop()
    local b: integer
    local function g() end
  ]], {
    "\nint64_t a;\n",
    "\nstatic int64_t b;\n",
    "\nvoid f(void)",
    "\nstatic void g(void)",
  })

  config.pragmas.nocfloatsuffix = true
  expect.generate_c([[
    local a: float32 = 0
  ]], {
    "a = 0.0;",
  })
  config.pragmas.nocfloatsuffix = nil

  expect.generate_c([[
    ## context.pragmas.unitname = 'mylib'
    local function foo() <cexport> end
    local function foo2() <cexport'myfunc'> end
  ]], {
    "NELUA_CEXPORT void mylib_foo(void);",
    "NELUA_CEXPORT void myfunc(void);"
  })
end)

it("pragma writestderr", function()
  config.pragmas.writestderr = 'none'
  expect.generate_c("panic('aborted')", "/* NO OP */")
  config.pragmas.writestderr = 'hooked'
  expect.generate_c([[
    warn('test')
    local function nelua_write_stderr(msg: cstring <const>, len: usize, flush: boolean) <codename'nelua_write_stderr'>
      print(msg)
    end
  ]], [[
void nelua_write_stderr(const char* msg, uintptr_t len, bool flush) {
  nelua_print_1(msg);
}]])
  config.pragmas.writestderr = 'stdout'
  expect.generate_c("panic('aborted')", "fflush(stdout)")
  config.pragmas.writestderr = nil
end)

it("require builtin", function()
  expect.generate_c([[
    require '~examples.helloworld'
  ]], "hello world")
  expect.generate_c([[
    require 'examples.helloworld'
  ]], "hello world")
  expect.generate_c([[
    require 'examples/helloworld'
  ]], "hello world")
  expect.run_c([[
    require 'examples.helloworld'
  ]], "hello world")
  expect.c_gencode_equals([[
    require 'examples.helloworld'
  ]], [[
    require 'examples/helloworld'
  ]])
  expect.run_error_c([[
    local a = 'mylib'
    require(a)
  ]], "runtime require unsupported")
  expect.run_error_c([[
    require 'invalid_file'
  ]], "module 'invalid_file' not found")
end)

it("require returns", function()
  fs.writefile('require_tmp.nelua', [[
    local counter = 0
    counter = counter + 1
    return counter
  ]])
  expect.run_c([[
    local a1 = require 'require_tmp'
    assert(a1 == 1)
    do
      local a2 = require 'require_tmp'
      assert(a2 == 1)
    end
  ]])

  fs.writefile('require_tmp.nelua', [[return 1, 'hello']])
  expect.run_c([[
    local a, b = require 'require_tmp'
    assert(a == 1 and b == 'hello')
    a, b = require 'require_tmp'
    assert(a == 1 and b == 'hello')
  ]])

  fs.writefile('require_tmp.nelua', [[return @record{x: integer}]])
  expect.run_c([[
    local R1: type = require 'require_tmp'
    local r1: R1 = {x = 1}
    assert(r1.x == 1)

    local R2: type = require 'require_tmp'
    local r2: R2 = {x = 2}
    assert(r2.x == 2)
  ]])

  fs.writefile('require_tmp.nelua', [[
    local M = @record{}
    function M.foo() return 'foo' end
    return M
  ]])
  expect.run_c([[
    assert(require'require_tmp'.foo() == 'foo')
  ]])

  fs.writefile('require_tmp.nelua', [[
    return function() return 'foo' end
  ]])
  expect.run_c([[
    assert(require'require_tmp'() == 'foo')
  ]])

  fs.deletefile('require_tmp.nelua')
end)

it("name collision", function()
  expect.run_c([[
    local function hello() print 'a' end
    hello()
    local function hello() print 'b' end
    hello()
    do
      hello()
      local function hello() print 'c' end
      hello()
      local function hello() print 'd' end
      hello()
    end
    hello()
    do
      hello()
      local function hello() print 'e' end
      hello()
      local function hello() print 'f' end
      hello()
    end
    hello()
  ]], "a\nb\nb\nc\nd\nb\nb\ne\nf\nb\n")
  expect.run_c([[
    local s = 'a'
    print(s)
    local s = 'b'
    print(s)
    do
      print(s)
      local s = 'c'
      print(s)
      local s = 'd'
      print(s)
    end
    print(s)
    do
      print(s)
      local s = 'e'
      print(s)
      local s = 'f'
      print(s)
    end
    print(s)
  ]], "a\nb\nb\nc\nd\nb\nb\ne\nf\nb\n")
  expect.run_c([[
    do
      local function foo() print 'a' end
      foo()
    end
    do
      local function foo() print 'b' end
      foo()
    end
    local function foo() print 'c' end
    foo()
  ]], "a\nb\nc\n")
end)

it("top scope variables prefix", function()
  expect.config.srcname = 'mymod'
  expect.generate_c("local a = 1", "int64_t mymod_a = 1;")
  expect.generate_c("global a = 1", "static int64_t mymod_a = 1;\n")
  expect.generate_c("global a = 1", "static int64_t mymod_a = 1;\n")
  expect.generate_c("local function f() end", "void mymod_f(void) {\n}")
  expect.config.srcname = nil
end)

it("GC requirements", function()
  expect.generate_c([=[
    global gp: pointer
    global gr: record{x: pointer}
    global ga: [4]*integer
    global gs: string
    local p: pointer
    local r: record{x: pointer}
    local a: [4]*integer
    local s: string

    local function markp(what: pointer)
    end

    local function mark()
      ## emit_mark_static = hygienize(function(sym)
        markp(&#[sym]#)
      ## end)

      ##[[
      after_analyze(function()
        local function search_scope(scope)
          for i=1,#scope.symbols do
            local sym = scope.symbols[i]
            local symtype = sym.type or primtypes.any
            if sym:is_on_static_storage() and symtype:has_pointer() then
              emit_mark_static(sym, symtype)
            end
          end
        end
        search_scope(context.rootscope)
        for _,childscope in ipairs(context.rootscope.children) do
          search_scope(childscope)
        end
      end)
      ]]
    end

    mark()
  ]=], [[void mark(void) {
  markp((void*)(&gp));
  markp((void*)(&gr));
  markp((void*)(&ga));
  markp((void*)(&gs));
  markp((void*)(&p));
  markp((void*)(&r));
  markp((void*)(&a));
  markp((void*)(&s));
}]])
end)

it("concepts", function()
  expect.run_c([=[
    local an_array = #[concept(function(attr)
      if attr.type and attr.type.is_array then
        return true
      end
    end)]#
    local an_scalar = #[concept(function(attr)
      if attr.type.is_scalar then
        return true
      end
    end)]#
    local function f(a: an_array, x: an_scalar, len: integer)
      ## print(a.type)
      assert(a[0] == x)
    end
    local a: [4]integer = {1,2,3,4}
    local b: [3]number = {5,6,7}
    f(a, a[0], #a)
    f(b, b[0], #b)

    local R = @record{
      x: integer
    }
    function R:__convert(x: an_scalar)
      self.x = x
    end
    local r: R
    R.__convert(&r, 1)
    assert(r.x == 1)
    r:__convert(2)
    assert(r.x == 2)
  ]=])
  expect.run_c([=[
    local is_optional_integer = #[concept(function(x)
      if x.type.is_niltype then return true end
      return primtypes.integer
    end)]#
    local function g(a: integer, b: is_optional_integer): integer
      ## if b.type.is_niltype then
      return a
      ## else
      return a*a
      ## end
    end
    local function f(a: integer): integer
      return a
    end
    local R = @record{
      x: integer
    }
    assert(g(f(2)) == 2)
    assert(g(f(2), 10) == 4)
  ]=])
  expect.run_c([=[
    local R = @record{x: integer}
    function R.__convert(x: integer): R
      return R{x=x}
    end
    local is_optional_R = #[concept(function(x)
      if x.type.is_niltype then return true end
      return R
    end)]#
    local function f(x: is_optional_R): integer
      ## if x.type.is_niltype then
      return a
      ## else
      return x.x
      ## end
    end
    print(f(R{x=1}))
  ]=])
  expect.run_c([=[
    -- Concept to check whether a type is indexable.
    local indexable_concept = #[concept(function(symbol)
      local type = symbol.type
      if type.is_pointer then
        type = type.subtype
      end
      if type.is_array then
        return true
      end
      if not type.is_record then
        return false, 'the container is not a record'
      end
      if not type.metafields.__index then
        return false, 'the container must have the __index metamethod'
      end
      if not type.metafields.__len then
        return false, 'the container must have the __len metamethod'
      end
      return true
    end)]#

    local function sum_container(container: indexable_concept)
      local v: integer = 0
      for i=0,<#container do
        v = v + container[i]
      end
      return v
    end

    local MyArray = @record{data: [10]integer}

    function MyArray:__index(i: integer)
      return self.data[i]
    end

    function MyArray:__len()
      return #self.data
    end

    local a: [10]integer = {1,2,3,4,5,6,7,8,9,10}
    local b: MyArray = {data = a}

    assert(sum_container(&a) == 55)
    assert(sum_container(&b) == 55)
  ]=])
  expect.run_c([=[
    local Foo = @record{x: integer}
    function Foo.f(self: auto)
      return self.x
    end
    function Foo.g(self: #[concept(function(x) return true end)]#)
      return self.x
    end
    local foo = Foo{1}
    assert(Foo.f(foo) == 1)
    assert(Foo.g(foo) == 1)
    assert(foo:f() == 1)
    assert(foo:g() == 1)
  ]=])
  expect.run_c([=[
    local NumR = @record{v: int32}
    local Num = @*NumR
    function Num.__add(a: Num, b: Num)
      return a.v + b.v
    end
    function Num.__unm(a: Num)
      return -a.v
    end
    local ar, br = NumR{1}, NumR{2}
    local a, b = &ar, &br
    assert(a + b == 3)
    assert(-a == -1)
  ]=])
end)

it("generics", function()
  expect.run_c([=[
    local arrayproxy = #[generalize(function(T, size)
      return types.ArrayType(T, size)
    end)]#

    local intarray = @arrayproxy(integer, 4)
    local j: arrayproxy(integer, 4) = {1,2,3,4}
    assert(j[0] == 1)
    local i = (@arrayproxy(integer, 4)){1,2,3,4}
    assert(i[0] == 1)

    local function f(x: arrayproxy(integer, 4))
      assert(x[0] == 1)
    end

    function arrayproxy.g()
      return 1
    end

    f(i)
    f(j)
    assert(arrayproxy.g() == 1)
  ]=])
end)

it("deprecated", function()
  expect.run_error_c([=[
    local function f() <deprecated> end
    f()

    local a: integer <deprecated>
    a = 1

    local b <deprecated>
    b = 2

    local Rec = @record{}
    function Rec:m() <deprecated> end
    local r: Rec
    r:m()

    Rec.m(r)
  ]=], {
    "use of deprecated symbol 'f'",
    "use of deprecated symbol 'a'",
    "use of deprecated symbol 'b'",
    "use of deprecated method 'm'",
    "use of deprecated metafield 'm'"
  }, 0)
end)

it("forward type declaration", function()
  expect.run_c([=[
    local Level <forwarddecl> = @record{}
    local Entity = @record{level: *Level}
    Level = @record{n: integer}
    local level: Level = {n=1}
    local entity: Entity = {level = &level}
    assert(entity.level.n == 1)
    level.n = 2
    assert(entity.level.n == 2)

    local Union <forwarddecl> = @union{}
    local Union = @union{i: integer, n: number}

    do
      ## local function make_boxT(T)
        local boxT: type = @record{
          x: #[T]#,
        }
        ## return boxT
      ## end

      local box: type = #[generalize(make_boxT)]#
      local A <forwarddecl> = @record{}
      local pa: *A
      A = @box(integer)
      local a: A = {1}
      pa = &a
      assert(a.x == 1)
    end
  ]=])
  expect.run_c([=[
    local function f(x: integer): integer <forwarddecl> end
    assert(f(1) == 1)
    function f(x: integer): integer return x end

    local Foo = @record{x: integer}
    function Foo.f(x: integer): integer <forwarddecl> end
    function Foo:g(x: integer): integer <forwarddecl> end
    assert(Foo.f(1) == 1)
    local foo: Foo = {1}
    assert(foo:g(1) == 2)
    function Foo.f(x: integer): integer return x end
    function Foo:g(x: integer): integer return self.x + x end

    local S <forwarddecl> = @record{}
    local F = @function(integer): S
    S = @record{ x: integer, f: F }
    local s: S
    s.f = function(x: integer): S
      return {x=x}
    end
    local s2 = s.f(1)
    assert(s2.x == 1)
  ]=])
  expect.run_error_c([=[
    local function f(x: integer): integer <forwarddecl> end
    assert(f(1) == 1)
  ]=], "marked as forward declaration but was never defined")
end)

it("function assignment", function()
  expect.run_c([=[
    local f
    local function g(x: integer)
      return f(x)
    end
    function f(x: integer): integer
      return x+1
    end
    assert(f(1) == 2)
    assert(g(1) == 2)

    local r: record{
      f: function(x: integer): integer
    }
    function r.f(x: integer): integer
      return x+1
    end
    assert(r.f(1) == 2)

    do
      local function f() return 1 end
      assert(f() == 1)
      function f() return 2 end
      assert(f() == 2)
    end
  ]=])
end)

it("importing type of unknown sizes", function()
  expect.run_c([=[
    ## cemitdecl[[typedef struct DUMMY_FILE {unsigned char fd;} DUMMY_FILE;]]
    local DUMMY_FILE <cimport,nodecl,cincomplete> = @record{}
    local f: DUMMY_FILE
    assert(#DUMMY_FILE == 1)
    local FileRec = @record{f: DUMMY_FILE}
    assert(#FileRec == #DUMMY_FILE)
    local FileUn = @union{f: DUMMY_FILE, b: byte}
    assert(#FileUn == #DUMMY_FILE)

    local DUMMY_FILE <cimport,nodecl,cincomplete,forwarddecl> = @record{}
    DUMMY_FILE = @record{
      x: byte
    }
    assert(#DUMMY_FILE == 1 and #DUMMY_FILE > 0)
  ]=])
end)

it("importing type declaration", function()
  expect.run_c([=[
    local Level <forwarddecl> = @record{}
    local Entity = @record{level: *Level}
    Level = @record{n: integer}
    local level: Level = {n=1}
    local entity: Entity = {level = &level}
    assert(entity.level.n == 1)
    level.n = 2
    assert(entity.level.n == 2)

    local Union <forwarddecl> = @union{}
    local Union = @union{i: integer, n: number}
  ]=])
end)

it("unions", function()
  expect.run_c([=[
    local Union = @union{
      b: boolean,
      i: int64,
      s: cstring
    }
    local u: Union
    assert(u.b == false and u.i == 0 and u.s == nilptr)
    u.b = true
    assert(u.b == true and u.i ~= 0 and u.s ~= nilptr)
    u.i = 15
    assert(u.i == 15 and u.s ~= nilptr)
    local s: cstring = 'hello'_cstring
    u.s = s
    assert(u.i == (@int64)(s) and u.s == s)
    local v = u
    assert(v.i == u.i and v.s == u.s)
    assert(v == u)

    do
      local U2 = @union{x: integer, a: [4]integer}
      local u: U2 = {}
      local u: U2 = {x = 1}
      local u: U2 = {a = {1,2,3,4}}
      local x = 1
      local a: [4]integer = {1,2,3,4}
      local u: U2 = {x = x} assert(u.x == x)
      u.x = 2 assert(u.x == 2)
      u = {x=3} assert(u.x == 3)
      local x2 = 4.0
      u = {x=x2} assert(u.x == 4)
      local u: U2 = {a = a} assert(u.a[2] == 3)
      u.a = (@[4]integer){2,3,4,5} assert(u.a[2] == 4)
      u = {a = {3,4,5,6}} assert(u.a[2] == 5)
    end
  ]=])
end)

it("facultative", function()
  expect.run_c([=[
    do
      local X = @record{y: integer}
      function X:A(a: facultative(string) <comptime>)
        print(a)
      end
      local z: X = {0}
      X.A(z)
      X.A(z, 'hello world')
      z:A('hello world')
    end
    do
      local function f(x: facultative(cstring)) return x end
      local function g(x: facultative(string)) return x end
      assert(#f('abc') == #'abc'_cstring)
      assert(g('abc'_cstring) == 'abc')
    end
  ]=])
end)

it("record as namespaces", function()
  expect.run_c([=[
    global Namespace = @record{}
    global Namespace.Point = @record{x: integer, y: integer}
    function Namespace.Point:mlen()
      return self.x + self.y
    end

    local function f(p: Namespace.Point): Namespace.Point
      return p
    end
    local p: Namespace.Point = {1,2}
    local p2 = f(p)
    assert(p:mlen() == 3)
    assert(p2:mlen() == 3)
  ]=])
end)

it("record initialize evaluation order", function()
  expect.generate_c([[
    local Boo = @record{x: integer}
    local Foo = @record{a: [2]Boo}
    local y = 0
    local function f(x: integer) y = x return x end
    local p: Foo = {a={{x=f(1)}, {x=f(2)}}}
  ]], [[_tmp.v[0] = (Boo){.x = f(1)};]])
  expect.generate_c([[
    local Piece = @record{
      layout: [2][3]byte,
      color: integer,
    }
    local RED = 1
    local GREEN = 2
    local PIECES: [2]Piece = {
      { layout={
          {0,0,0},
          {1,1,1},
        },
        color=RED,
      },
      { layout={
          {0,0,0},
          {1,1,1},
        },
        color=GREEN,
      },
    }
  ]], [[PIECES = (Piece_arr2){{{.layout = {{0U, 0U, 0U}, {1U, 1U, 1U}}, .color = RED}]])
  expect.run_c([=[
    local Point = @record{x: integer, y: integer}
    local function f(x: integer): integer
      print(x)
      return 1
    end
    local a: Point = {
      y=f(2),
      x=f(1),
    }
    local b: Point = {
      x=1+f(2),
      y=f(1),
    }
  ]=], "2\n1\n2\n1")
end)

it("polymorphic variable arguments", function()
  expect.generate_c([[
    local vec2 = @record{x: integer, y: integer}
    function vec2:sum(...: varargs)
      return self.x + self.y
    end
    local v: vec2 = {1,2}
    v:sum()
  ]],[[int64_t vec2_sum_1(vec2_ptr self) {
  return (self->x + self->y);
}]])

  expect.run_c([=[
    -- functions
    local function f(...: varargs)
      print(...)
      print('unpack', ...)
    end
    f()
    f('a')
    f('b', 0)
    f('c', 1, false)

    -- nesting
    local function g(...: varargs)
      f(...)
    end
    g()
    g('d')
    f('e', true)

    -- methods
    local R = @record{x: integer}
    function R:f(...: varargs)
      print(self.x, ...)
    end
    local r: R = {2}
    r:f('hello', 'world', 3)

    -- returns
    local function f(...: varargs)
      return ...
    end
    local a, b = f(1,2)
    assert(a == 1 and b == 2)

    -- assignments
    local function f(...: varargs)
      local a, b = ...
      a, b = ...
      return a + b
    end
    assert(f(1,2) == 3)

    -- operations
    local function f(...: varargs)
      local a = ... * 2
      local b = (...) * 3
      return a, b
    end
    local a, b = f(1)
    assert(a == 2 and b == 3)

    -- select
    local function f(...: varargs)
      ## for i=1,select('#', ...) do
        print(#[select(i, ...)]#)
      ## end
      print(...)
    end
    f(1,2,3)

    -- forwarding
    local function g(x: auto, ...: varargs)
      return x + ...
    end
    local function f(...: varargs)
      return g(1, ...)
    end
    assert(f(2) == 3)

    -- test a codegen issue
    local R = @record{x: integer}
    function R.__eq(a: R, b: R): boolean return a.x == b.x end
    local function foo(v: auto, ...: varargs) return v end
    local r1: R, r2: R
    local v = foo(r1 == r2)
    assert(v)
    local v = foo(R.__eq(r1, r2))
    assert(v)
  ]=], (([[
unpack
a
unpack a
b 0
unpack b 0
c 1 false
unpack c 1 false

unpack
d
unpack d
e true
unpack e true
2 hello world 3
1
2
3
1 2 3]]):gsub(' ', '\t')))

  expect.run_c([[
    local function push(...: varargs): void
      print(...)
    end

    local function resume(...: varargs): (boolean, string)
      push(...)
      return true, (@string){}
    end

    resume()
    resume(1)
    resume(1, 'test')

    local function f(...: varargs)
      local a: []integer = {...}
      return #a
    end

    assert(f() == 0)
    assert(f(1) == 1)
    assert(f(1, 2) == 2)
  ]], "1\ttest")
end)

it("record field aliases", function()
  expect.run_c([=[
    local vec3 = @record{x: number, y: number, z: number}

    ##[[
    local vec3fields = vec3.value.fields
    vec3fields.r = vec3fields.x
    vec3fields.g = vec3fields.y
    vec3fields.b = vec3fields.z
    ]]

    local col: vec3 = (@vec3){r=1.0,g=0.0,b=0.5}
    assert(col.x == 1.0 and col.y == 0.0 and col.z == 0.5)
    assert(col.r == 1.0 and col.g == 0.0 and col.b == 0.5)
    col.r = 0.0
    assert(col.r == 0.0 and col.x == 0.0)
  ]=])
end)

it("issue with multiple returns and dead code elimination", function()
  expect.run_c([=[
    local n = 0
    local function f()
      n = n + 1
      return 1, 2
    end

    local a, b = f()
    assert(b == 2)
    assert(n == 1)
  ]=])
end)

it("recursive function resolution", function()
  expect.run_c([=[
    local function fib(n: auto)
      if 2 <= n then return fib(n-1) + fib(n - 2) end
      return n
    end
    assert(fib(4) == 3)

    local function fib(n: int32)
      if 2 <= n then return fib(n-1) + fib(n - 2) end
      return n
    end
    assert(fib(4) == 3)
  ]=])
end)

it("comptime evaluation", function()
  -- results are folded into C as constants and static initializers
  expect.generate_c([[
    ## pragmas.nodce = true
    local function fib(n: integer): integer
      if n < 2 then return n end
      return fib(n - 1) + fib(n - 2)
    end
    local K <comptime> = comptime(fib(10))
    local x = K
    local y = comptime(fib(11))
    local function f(a: integer, b: integer): (integer, integer) return a + b, a * b end
    local p, q = comptime(f(3, 4))
    local function g(): boolean return true end
    local z = comptime(g())
    local function s(): string return 'a' .. 'b' end
    local w = comptime(s())
    local function h(): float32 return 1 / 3 end
    local v = comptime(h())
    local function u(a: uint8): uint8 return a + 10 end
    local r = comptime(u(250))
    local function m(): int32 return -5 end
    local i = comptime(m())
  ]], {
    "static int64_t x = 55;",
    "static int64_t y = 89;",
    "static int64_t p = 7;",
    "static int64_t q = 12;",
    "static bool z = true;",
    'static nlstring w = {(uint8_t*)"ab", 2};',
    "static float v = 0.333333333f;",
    "static uint8_t r = 4U;",
    "static int32_t i = -5;",
  })
  expect.generate_c([[
    ## pragmas.nodce = true
    local function f(): [4]uint32
      local t: [4]uint32
      for i=0,3 do t[i] = (@uint32)(i) * 0xEDB88320 end
      return t
    end
    local T = comptime(f())
    local R = @record{x: integer, y: float64, s: string, b: boolean}
    local function g(): R return R{x = 1, y = 2.5, s = 'hi', b = true} end
    local r = comptime(g())
  ]], {
    "static nluint32_arr4 T = {.v = {0U, 3988292384ULL, 3681617472ULL, 3374942560ULL}};",
    'static R r = {.x = 1, .y = 2.5, .s = {(uint8_t*)"hi", 2}, .b = true};',
  })
  -- a `<comptime>` function is never emitted, its calls are
  local _, context = expect.analyze_ast([[
    local function pw(b: integer, e: integer): integer <comptime>
      local r = 1
      for _=1,e do r = r * b end
      return r
    end
    local x = pw(3, 7)
    local function r(): integer return x end
    local z = r()
  ]], nil, 'c')
  local code = assert(require('nelua.cgenerator').generate(context))
  assert(not code:find('pw', 1, true), 'unexpected comptime function in C')
  assert(code:find('static int64_t x = 2187;', 1, true), 'missing folded constant')
  -- evaluation happens once per function and argument values
  expect.run_c([[
    local function f(): integer
      print('evaluated')
      return 1
    end
    local a = comptime(f())
    local b = comptime(f())
    local c <comptime> = comptime(f())
    print(a + b + c)
  ]], 'evaluated\n3')
  -- structured inputs still fold to static C data, with no runtime function
  local _, recordcontext = expect.analyze_ast([[
    ## pragmas.nodce = true
    local RadioConfig = @record{clock_hz: uint32, bitrate: uint32}
    local function radio_table(config: RadioConfig): [3]uint32 <comptime>
      local t: [3]uint32
      for i = 0, 2 do t[i] = config.clock_hz // config.bitrate + i end
      return t
    end
    local RADIO <comptime> = RadioConfig{clock_hz = 32000000, bitrate = 9600}
    local TABLE = radio_table(RADIO)
  ]], nil, 'c')
  local recordcode = assert(require('nelua.cgenerator').generate(recordcontext))
  assert(recordcode:find('static nluint32_arr3 TABLE = {.v = {3333U, 3334U, 3335U}};', 1, true),
    'missing folded radio table')
  assert(not recordcode:find('radio_table', 1, true), 'unexpected compile-time table builder in C')
end)

end)
