-- TextMate's required external grammar schema; no Lua fallback language scope.
return {
  name='Nelua', scopeName='source.nelua', fileTypes={'nelua'},
  patterns={
    {include='#comments'}, {include='#preprocessor'}, {include='#strings'},
    {include='#annotations'}, {include='#functions'}, {include='#numbers'},
    {include='#typecontexts'}, {include='#types'}, {include='#keywords'}, {include='#operators'},
  },
  repository={
    comments={patterns={
      {name='comment.block.nelua',begin='(--)(\\[)(=*)(\\[)',
        ['end']='\\]\\3\\]',beginCaptures={['1']={name='punctuation.definition.comment.nelua'}}},
      {name='comment.line.double-dash.nelua',match='--[^\\r\\n]*'},
    }},
    preprocessor={patterns={
      {name='meta.preprocessor.block.nelua',contentName='source.lua.embedded.nelua',
        begin='##(\\[)(=*)(\\[)',['end']='\\]\\2\\]',patterns={{include='#strings'},{include='source.lua'}}},
      {name='meta.preprocessor.inline.nelua',begin='#\\[',['end']='\\]#',patterns={{include='#strings'},{include='source.lua'}}},
      {name='meta.preprocessor.name.nelua',begin='#\\|',['end']='\\|#',patterns={{include='#strings'},{include='source.lua'}}},
      {name='meta.preprocessor.line.nelua',begin='##',['end']='$',patterns={{include='#strings'},{include='source.lua'}}},
    }},
    strings={patterns={
      {name='string.quoted.other.long.nelua',begin='\\[(=*)\\[',['end']='\\]\\1\\]'},
      {name='string.quoted.double.nelua',begin='"',['end']='"[A-Za-z_0-9]*',patterns={{name='constant.character.escape.nelua',match='\\\\(?:u\\{[0-9a-fA-F]+\\}|x[0-9a-fA-F]{2}|[0-9]{1,3}|.)'}}},
      {name='string.quoted.single.nelua',begin="'",['end']="'[A-Za-z_0-9]*",patterns={{name='constant.character.escape.nelua',match='\\\\(?:u\\{[0-9a-fA-F]+\\}|x[0-9a-fA-F]{2}|[0-9]{1,3}|.)'}}},
    }},
    annotations={patterns={
      {name='meta.annotation.nelua',
        begin='(?<=[A-Za-z_0-9\\)])\\s*(<)(?=\\s*(?:cimport|cexport|comptime|const|nodecl|ctypedef|codename|inline|noinline|cincomplete|volatile|packed|aligned|deprecated|polymorphic)\\b)',
        ['end']='>',patterns={{include='#strings'},{include='#numbers'},
          {name='entity.other.attribute-name.nelua',match='\\b[A-Za-z_][A-Za-z_0-9]*\\b'}},
      },
    }},
    functions={patterns={
      {match='\\b(?:(local|global)\\s+)?(function)\\s+([\\p{L}_][\\p{L}\\p{N}_]*(?:[.:][\\p{L}_][\\p{L}\\p{N}_]*)*)',
        captures={['1']={name='storage.modifier.nelua'},['2']={name='storage.type.function.nelua'},['3']={name='entity.name.function.nelua'}}},
    }},
    numbers={patterns={
      {name='constant.numeric.nelua',match='(?<![A-Za-z_0-9])(?:0[xX][0-9a-fA-F]+(?:\\.[0-9a-fA-F]*)?(?:[pP][+-]?[0-9]+)?|0[bB][01]+(?:\\.[01]*)?(?:[pP][+-]?[0-9]+)?|(?:[0-9]+(?:\\.[0-9]*)?|\\.[0-9]+)(?:[eE][+-]?[0-9]+)?)(?:_[A-Za-z_0-9]+)?'},
    }},
    -- Type contexts are a line heuristic: a `:` after a name (a declaration or
    -- return type, but also a method call such as `obj:method(...)`) or a `@`
    -- type expression, up to `=`, `,`, `;`, `<`, a closing bracket, a statement
    -- keyword (`end`, `return`, `do`, ...) or end of line. Parentheses, brackets
    -- and braces inside stay balanced and keep the type rules, so `|` nested in
    -- `variant(...)` or `function(...)` is still the variant operator; comments,
    -- preprocessor code and strings (`t:insert[[...]]`) keep their own scope.
    typecontexts={patterns={
      {name='meta.type.annotation.nelua',
        begin='(?<=[\\p{L}\\p{N}_\\)\\]])\\s*(:)(?!:)(?=\\s*[\\p{L}_*\\[@(#])',
        ['end']='(?=[=,;)\\]}<]|\\s*\\b(?:end|return|do|then|else|elseif|local|global|if|for|while|repeat|until|in|defer|break|continue|goto)\\b|$)',
        beginCaptures={['1']={name='punctuation.separator.type.nelua'}},
        patterns={{include='#typecontents'}}},
      {name='meta.type.expression.nelua',
        begin='(@)\\s*(?:(record|union|enum|array|pointer|variant)\\b)?',
        ['end']='(?=[=,;)\\]}<]|\\s*\\b(?:end|return|do|then|else|elseif|local|global|if|for|while|repeat|until|in|defer|break|continue|goto)\\b|$)',
        beginCaptures={['1']={name='keyword.operator.nelua'},['2']={name='storage.type.nelua'}},
        patterns={{include='#typecontents'}}},
    }},
    typecontents={patterns={
      {include='#comments'}, {include='#preprocessor'}, {include='#strings'},
      {match='(\\*)\\s*(const)\\b',captures={['1']={name='keyword.operator.nelua'},['2']={name='storage.modifier.const.nelua'}}},
      {name='keyword.operator.type.variant.nelua',match='\\|'},
      -- `?` after a type name (spaces allowed, `integer ?`) is the optional
      -- suffix; after `)` or `]` it falls through to the try operator, so a
      -- method call that opened the context (`f:write(x)?`) keeps its try
      -- suffix (`variant(A, B)?` is the price).
      {match='(?<=[\\p{L}\\p{N}_])\\s*(\\?)',captures={['1']={name='keyword.operator.type.optional.nelua'}}},
      {name='storage.type.nelua',match='\\b(?:record|union|enum|array|pointer|variant)\\b(?=\\s*[({])'},
      {begin='\\(',['end']='\\)',patterns={{include='#typecontents'}}},
      {begin='\\[',['end']='\\]',patterns={{include='#typecontents'}}},
      {begin='\\{',['end']='\\}',patterns={{include='#typecontents'}}},
      {include='$self'},
    }},
    -- `const` is a modifier only after `*` inside a type context; elsewhere it
    -- is an ordinary name (`x * const`, `local const = 1`).
    types={patterns={
      {name='storage.type.nelua',match='\\b(?:boolean|cchar|cint|csize|cstring|float(?:32|64|128)?|int(?:8|16|32|64|128)?|uint(?:8|16|32|64|128)?|isize|usize|number|string|table|type|void)\\b'},
    }},
    -- `if local x = e then` / `elseif local`: the binding keyword keeps its
    -- storage scope inside a `meta.if-local` span so themes can tell it apart.
    keywords={patterns={
      -- `match` is contextual in the compiler (`s:match(p)` is a method call): the
      -- statement keyword is a `match` not preceded by `.`/`:` whose line goes on
      -- to a `do` or a `case`.
      {name='keyword.control.match.nelua',match='(?<![\\p{L}\\p{N}_.:])match(?=\\s+[^=\\s].*\\b(?:do|case)\\b)'},
      {name='meta.if-local.nelua',match='\\b(if|elseif)\\s+(local)\\b',
        captures={['1']={name='keyword.control.nelua'},['2']={name='storage.modifier.nelua'}}},
      {name='storage.modifier.nelua',match='\\b(?:local|global)\\b'},
      {name='constant.language.nelua',match='\\b(?:true|false|nil|nilptr)\\b'},
      {name='keyword.control.nelua',match='\\b(?:function|end|if|then|elseif|else|switch|case|for|in|do|while|repeat|until|defer|return|break|continue|fallthrough|goto)\\b'},
      {name='keyword.operator.orelse.nelua',match='\\borelse\\b'},
      {name='keyword.operator.nelua',match='\\b(?:and|or|not)\\b'},
    }},
    -- every other `?` is the try suffix (`f()?`, `x?`, `x??`, `x ?`; the
    -- language has no other use for it); `?` after a type inside a type
    -- context is the optional suffix above.
    operators={patterns={
      {name='keyword.operator.try.nelua',match='\\?'},
      {name='keyword.operator.nelua',match='>>>|<<|>>|///|//|%%%|~=|==|<=|>=|\\.\\.|[+*/%&|~^#$@<>=-]'},
    }},
  },
}
