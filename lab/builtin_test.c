#include <stdlib.h>
double builtin_const(void) {
    return __builtin_strtod("1.23e-4", 0);
}
