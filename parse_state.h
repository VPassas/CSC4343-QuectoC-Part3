#ifndef PARSE_STATE_H
#define PARSE_STATE_H

#include "ast.h"

/* Shared between scanner.l, parser.y and main.c */
extern Ast ast_tree;        /* owns every node created during this run */
extern AstNode *ast_root;   /* the Program node, set when parsing succeeds */
extern int lexical_error;   /* set by the scanner on a LEX_ERROR */
extern int out_of_memory;   /* set when a node could not be allocated */

#endif