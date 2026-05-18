# Лабораторная работа 7 — парсинг научной нотации (strtod)

**Вариант:** форматирование / парсинг научной нотации  
**Исходник:** `scientific_notation.c`  
**Среда:** Clang 21.1.6 (LLVM), Graphviz `dot`, Windows MSVC runtime.

## 1. AST

Команда:

```powershell
clang -Xclang -ast-dump -fsyntax-only scientific_notation.c
```

В AST вызов `strtod` представлен как `CallExpr` к объявлению из `<stdlib.h>`. Литерал `1.23e-4` в исходнике — это `FloatingLiteral` (тип `double`), а строка `"1.23e-4"` — `StringLiteral` + указатель, передаваемый в `strtod`. То есть компилятор **различает** уже распарсенное число в исходном коде и строку, которую нужно разобрать во время выполнения (или в библиотеке).

Полный дамп сохраняется в `output/ast_dump.txt` (фильтр по `strtod` / `CallExpr` — в скрипте `run_lab.ps1`).

## 2. LLVM IR без оптимизаций (-O0) и с -O2

```powershell
clang -S -emit-llvm -O0 scientific_notation.c -o output/ir_O0.ll
clang -S -emit-llvm -O2 scientific_notation.c -o output/ir_O2.ll
```

### -O0

- Для каждой функции (`parse_runtime`, `parse_const`, `parse_atof`) генерируется отдельный `define` с явным `call double @strtod(...)` или `call double @atof(...)`.
- `main` вызывает эти функции, а не библиотеку напрямую.
- Строковые литералы лежат в глобальных константах (`@"??_C@_..."`).

### -O2

- **Инлайнинг:** тела `parse_*` встраиваются в `main`; остаются прямые `tail call` к `@strtod` / `@atof`.
- **`strtod` не заменяется встроенной (builtin) функцией** на уровне IR: остаётся `declare dso_local double @strtod(...)`.
- **Константная строка не сворачивается в `double`:** даже `strtod("1.23e-4", NULL)` при -O2 по-прежнему — вызов `@strtod` с указателем на глобальную строку (см. `parse_const` и `only_const` в отдельном эксперименте).
- **`literal_scientific`:** возвращает константу `1.230000e-04` напрямую (`ret double`), без вызова libc — это эталон «число уже известно компилятору».
- **`atof`:** аналогично `strtod`, остаётся вызовом библиотеки; атрибуты `memory(read)` указывают, что функция только читает память.

Флаг `-fno-builtin` не меняет картину для `strtod` на MSVC: вызовы остаются внешними.

### C++ `std::stod` (-O2)

Файл `stod_test.cpp`. В IR:

- Строка копируется в объект `std::string` (`memcpy` из литерала).
- Парсинг — **`call double @strtod`** (MSVC STL внутри вызывает `strtod`).
- Добавлены **`invoke`** для `std::invalid_argument` / `std::out_of_range` и personality routine — оптимизатор **не может** так же агрессивно упростить код, как для голого `strtod` в C.

## 3. Замена вызова на константу (известная строка)

| Случай | -O2, результат в IR |
|--------|---------------------|
| `return 1.23e-4;` | `ret double` с константой |
| `return strtod("1.23e-4", NULL);` | `call @strtod` + `ret` |
| `argv[1]` → `strtod` | `call @strtod` (строка неизвестна) |

**Вывод:** свёртка строки в `double` на этапе LLVM **не выполняется** для `strtod` в данной связке Clang + MSVC CRT без прохода `opt`/LTO и без распознавания вызова как чистой «компиляторной» builtin-функции с константным аргументом. Теоретически это возможно (constant folding / libcall simplification), но в нашем прогоне **вызов остаётся**.

Для сравнения можно прогнать (если установлен `opt`):

```text
opt -passes='instcombine,libcall' -S ir_O2.ll -o ir_O2_opt.ll
```

## 4. Граф потока управления (CFG)

`opt -dot-cfg` в установке LLVM пользователя **отсутствует** (`opt.exe` нет в `D:\Dev\LLVM\bin`).

Построение CFG выполнено:

1. Скрипт `llvm_ir_cfg.py` по `output/ir_O2.ll` для функций `main` и `parse_const`.
2. Визуализация: `dot -Tpng output/cfg_main.dot -o output/cfg_main.png`.

### `main` при -O2

- Блок входа: проверка `argc > 1`.
- Ветвление: аргумент из `argv[1]` или литерал `"3.14e+2"`.
- Объединение через `phi` для указателя на строку.
- Линейная последовательность: три вызова парсинга + `printf` + `ret`.

### `parse_const` при -O2

- Один базовый блок: `strtod` → `ret` (ветвлений нет).

## 5. Общий вывод: как LLVM обрабатывает функции парсинга

1. **Генерация IR:** Clang переводит `strtod`/`atof` в вызовы внешних функций libc с соответствующими атрибутами (`readonly` для указателя на строку и т.д.).
2. **Оптимизации -O2:** инлайнинг обёрток, `tail call`, удаление лишних кадров; **не** замена парсера на константу для строковых литералов в нашем эксперименте.
3. **Builtin:** `__builtin_strtod` в Clang 21 на Windows **не поддерживается**; отдельного `llvm.strtod` в IR нет.
4. **Отличие от литерала:** запись `1.23e-4` в C — это уже значение `double` в AST/IR; `strtod("1.23e-4")` — работа библиотеки во время выполнения с точки зрения семантики языка, даже если строка «зашита» в бинарник.
5. **C++:** `std::stod` расширяет CFG проверками и исключениями, но нижний уровень на MSVC остаётся `strtod`.
6. **Практическая рекомендация:** для hot path и известных констант использовать литералы `double` или `constexpr`; для динамических строк — ожидать реальный вызов CRT; для максимальной оптимизации — LTO и/или `opt` с упрощением libcall (при наличии полного LLVM).

## Запуск

```powershell
cd lab
.\run_lab.ps1
```

## Файлы в `output/`

| Файл | Назначение |
|------|------------|
| `ast_dump.txt` | AST |
| `ir_O0.ll`, `ir_O2.ll` | IR |
| `stod_O2.ll` | C++ stod |
| `cfg_main.dot`, `cfg_main.png` | CFG `main` |
| `cfg_parse_const.dot`, `cfg_parse_const.png` | CFG `parse_const` |
