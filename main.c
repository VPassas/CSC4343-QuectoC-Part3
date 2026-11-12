/* Build: bash build.sh
 * Run:   ./build/quectoc-ast examples/sample.qc > build/ast.dot
 * View:  dot -Tsvg build/ast.dot -o build/ast.svg
 * Input may be omitted or '-' for stdin. Only DOT is written to stdout.
 * Exit codes: 0 success, 1 lexical/syntax error, 2 I/O/resource/usage error.
 */
#include "parse_state.h"
#include "ast_dot.h"
#include <stdio.h>
#include <string.h>

Ast ast_tree = {0};
AstNode *ast_root = NULL;
int out_of_memory = 0;

extern FILE *yyin;
int yyparse(void);
int yylex_destroy(void);

int main(int argc, char **argv)
{
    if (argc > 2) {
        fprintf(stderr, "usage: %s [source.qc|-]\n", argv[0]);
        return 2;
    }
    yyin = stdin;
    if (argc == 2 && strcmp(argv[1], "-") != 0) {
        yyin = fopen(argv[1], "rb");
        if (yyin == NULL) {
            perror(argv[1]);
            return 2;
        }
    }

    int parsed = yyparse();
    int status = parsed == 2 || out_of_memory ? 2 :
                 parsed != 0 || lexical_error ? 1 : 0;
    if (ferror(yyin)) {
        fprintf(stderr, "input read failed\n");
        status = 2;
    }
    if (yyin != stdin && fclose(yyin) != 0) {
        perror("closing input");
        status = 2;
    }
    /* Do not emit even a partial graph for an invalid source program. */
    if (status == 0 &&
        (ast_write_dot(stdout, ast_root) != 0 || fflush(stdout) != 0)) {
        fprintf(stderr, "DOT output failed\n");
        status = 2;
    }
    if (out_of_memory)
        fprintf(stderr, "out of memory while creating an AST node\n");
    yylex_destroy();
    ast_destroy(&ast_tree);
    return status;
}