#include <string>

/* C++-обёртка над парсингом; для сравнения с C strtod. */
double cpp_stod_const()
{
    return std::stod("1.23e-4");
}

double cpp_stod_runtime(const std::string& s)
{
    return std::stod(s);
}
