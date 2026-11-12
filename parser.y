%code requires {
#include "ast.h"
}

%{
#include <stdio.h>
#include "parse_state.h"

int yylex(void);
void yyerror(const char *message);

/* make a new node with one child node */
static AstNode *node_with_one_child(const char *kind, const char *text, const char *role, AstNode *child)
{
    AstNode *node = ast_new(&ast_tree, kind, text);

    if (node == NULL || !ast_add_child(node, role, child)) {
        out_of_memory = 1;
        return NULL;
    }

    return node;
}

/* Make a new node with two children nodes in this order */
static AstNode *node_with_two_children(const char *kind, const char *text, const char *role1, AstNode *child1, const char *role2, AstNode *child2)
{
    AstNode *node = node_with_one_child(kind, text, role1, child1);

    if (node == NULL || !ast_add_child(node, role2, child2)) {
        out_of_memory = 1;
        return NULL;
    }

    return node;
}
%}

%union {
    AstNode *node;
    const char *text;
}

%locations

%token KW_LET
%token KW_INT
%token KW_PRINT
%token KW_IF
%token KW_ELSE
%token KW_WHILE
%token KW_FOR

%token <node> IDENTIFIER
%token <node> INT_LITERAL

%token ASSIGN
%token EQ
%token NE
%token LT
%token LE
%token GT
%token GE

%token PLUS
%token MINUS
%token STAR
%token SLASH
%token PERCENT

%token SEMICOLON
%token LPAREN
%token RPAREN
%token LBRACE
%token RBRACE

%token STRING_BEGIN
%token <node> STRING_TEXT
%token STRING_END

%type <node> program statement_list statement
%type <node> declaration assignment print_statement quoted_text
%type <node> expression term unary primary
%type <node> block block_contents
%type <node> condition if_statement while_statement for_statement
%type <text> comparison_operator
%start program
%%

program:
      statement_list {
          ast_root = $1;
          $$ = $1;
      }
    ;

statement_list:
      statement {
          $$ = node_with_one_child("Program", NULL, "statement", $1);
          if ($$ == NULL) YYNOMEM;
      }
    | statement_list statement {
          if (!ast_add_child($1, "statement", $2)) {
              out_of_memory = 1;
              YYNOMEM;
          }
          $$ = $1;
      }
    ;

statement:
      declaration { $$ = $1; }
    | assignment SEMICOLON { $$ = $1; }
    | print_statement { $$ = $1; }
    | block { $$ = $1; }
    | if_statement { $$ = $1; }
    | while_statement { $$ = $1; }
    | for_statement { $$ = $1; }    
    ;

// dont use | here because all of them are needed to format a for loop
for_statement:
      KW_FOR LPAREN
      assignment SEMICOLON
      condition SEMICOLON
      assignment
      RPAREN block {
          $$ = node_with_two_children("For", NULL, "initial", $3, "condition", $5);
          if ($$ == NULL || !ast_add_child($$, "update", $7) || !ast_add_child($$, "body", $9)) {
              out_of_memory = 1;
              YYNOMEM;
          }
      }
    ;

print_statement:
      KW_PRINT LPAREN expression RPAREN SEMICOLON {
          $$ = node_with_one_child("Print", NULL, "value", $3);
          if ($$ == NULL) YYNOMEM;
      }
    | KW_PRINT LPAREN quoted_text RPAREN SEMICOLON {
          $$ = node_with_one_child("Print", NULL, "value", $3);
          if ($$ == NULL) YYNOMEM;
      }
    ;

quoted_text:
      STRING_BEGIN STRING_END {
          $$ = ast_new(&ast_tree, "String", "");
          if ($$ == NULL) {
              out_of_memory = 1;
              YYNOMEM;
          }
      }
    | STRING_BEGIN STRING_TEXT STRING_END { $$ = $2; }
    ;
block:
      LBRACE block_contents RBRACE { $$ = $2; }
    ;
// it can be empty {}
block_contents:
      %empty {
          $$ = ast_new(&ast_tree, "Block", NULL);
          if ($$ == NULL) {
              out_of_memory = 1;
              YYNOMEM;
          }
      }
    | block_contents statement {
          if (!ast_add_child($1, "statement", $2)) {
              out_of_memory = 1;
              YYNOMEM;
          }
          $$ = $1;
      }
    ;

condition:
      expression comparison_operator expression {
          $$ = node_with_two_children("Binary", $2, "left", $1, "right", $3);
          if ($$ == NULL) YYNOMEM;
      }
    ;

comparison_operator:
      EQ { $$ = "=="; }
    | NE { $$ = "!="; }
    | LT { $$ = "<"; }
    | LE { $$ = "<="; }
    | GT { $$ = ">"; }
    | GE { $$ = ">="; }
    ;

if_statement:
      KW_IF LPAREN condition RPAREN block {
          $$ = node_with_two_children("If", NULL, "condition", $3, "then", $5);
          if ($$ == NULL) YYNOMEM;
      }
    | KW_IF LPAREN condition RPAREN block KW_ELSE block {
          $$ = node_with_two_children("If", NULL, "condition", $3, "then", $5);
          if ($$ == NULL || !ast_add_child($$, "else", $7)) {
              out_of_memory = 1;
              YYNOMEM;
          }
      }
    ;

while_statement:
      KW_WHILE LPAREN condition RPAREN block {
          $$ = node_with_two_children("While", NULL, "condition", $3, "body", $5);
          if ($$ == NULL) YYNOMEM;
      }
    ;
declaration:
      KW_LET IDENTIFIER ASSIGN expression SEMICOLON {
          $$ = node_with_two_children("Declaration", "let", "name", $2, "initializer", $4);
          if ($$ == NULL) YYNOMEM;
      }
    | KW_INT IDENTIFIER SEMICOLON {
          $$ = node_with_one_child("Declaration", "int", "name", $2);
          if ($$ == NULL) YYNOMEM;
      }
    | KW_INT IDENTIFIER ASSIGN expression SEMICOLON {
          $$ = node_with_two_children("Declaration", "int", "name", $2, "initializer", $4);
          if ($$ == NULL) YYNOMEM;
      }
    ;
// no semicolon because of cases like for (i = 0; i < 10; i = i + 1)
assignment:
      IDENTIFIER ASSIGN expression {
          $$ = node_with_two_children("Assign", NULL, "target", $1, "value", $3);
          if ($$ == NULL) YYNOMEM;
      }
    ;

expression:
      expression PLUS term {
          $$ = node_with_two_children("Binary", "+", "left", $1, "right", $3);
          if ($$ == NULL) YYNOMEM;
      }
    | expression MINUS term {
          $$ = node_with_two_children("Binary", "-", "left", $1, "right", $3);
          if ($$ == NULL) YYNOMEM;
      }
    | term { $$ = $1; }
    ;

term:
      term STAR unary {
          $$ = node_with_two_children("Binary", "*", "left", $1, "right", $3);
          if ($$ == NULL) YYNOMEM;
      }
    | term SLASH unary {
          $$ = node_with_two_children("Binary", "/", "left", $1, "right", $3);
          if ($$ == NULL) YYNOMEM;
      }
    | term PERCENT unary {
          $$ = node_with_two_children("Binary", "%", "left", $1, "right", $3);
          if ($$ == NULL) YYNOMEM;
      }
    | unary { $$ = $1; }
    ;

unary:
      PLUS unary {
          $$ = node_with_one_child("Unary", "+", "operand", $2);
          if ($$ == NULL) YYNOMEM;
      }
    | MINUS unary {
          $$ = node_with_one_child("Unary", "-", "operand", $2);
          if ($$ == NULL) YYNOMEM;
      }
    | primary { $$ = $1; }
    ;

primary:
      INT_LITERAL { $$ = $1; }
    | IDENTIFIER { $$ = $1; }
    | LPAREN expression RPAREN { $$ = $2; }
    ;
%%

void yyerror(const char *message)
{
    if (!lexical_error && !out_of_memory) {
        fprintf(stderr, "PARSER_ERROR %d:%d %s\n", yylloc.first_line, yylloc.first_column, message);
    }
}