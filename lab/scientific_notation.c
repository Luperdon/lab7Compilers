/*
 * Laba7 — вариант: парсинг научной нотации (strtod / atof).
 * Сборка IR: clang -S -emit-llvm -O0|-O2 scientific_notation.c -o output/ir_Ox.ll
 */
#include <stdio.h>
#include <stdlib.h>

/* Строка приходит только во время выполнения (argv). */
double parse_runtime(const char* s)
{
    return strtod(s, NULL);
}

/* Строковый литерал известен на этапе компиляции. */
double parse_const(void)
{
    return strtod("1.23e-4", NULL);
}

/* Альтернатива из stdlib — тот же класс парсеров. */
double parse_atof(const char* s)
{
    return atof(s);
}

/* Прямой литерал с плавающей точкой (без парсинга строки). */
double literal_scientific(void)
{
    return 1.23e-4;
}

int main(int argc, char** argv)
{
    const char* s = (argc > 1) ? argv[1] : "3.14e+2";
    double a = parse_runtime(s);
    double b = parse_const();
    double c = parse_atof("2.5e3");
    double d = literal_scientific();
    printf("%g %g %g %g\n", a, b, c, d);
    return 0;
}
