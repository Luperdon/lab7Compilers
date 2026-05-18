# Лабораторная работа 7. Анализ и преобразование кода с использованием Clang и LLVM

**Автор:** Соболев Илья Олегович  

**Дисциплина:** компиляторы / анализ кода  
**Среда:** Windows 10, Clang 21.1.6 (LLVM), Graphviz 14.x, MSVC CRT  
**Исходные материалы:** каталог [`lab/`](lab/) — `scientific_notation.c`, скрипт `run_lab.ps1`, артефакты в `lab/output/`

---

## Постановка задачи

### Общее задание

Необходимо выполнить полный цикл анализа программы на C/C++ с помощью инфраструктуры LLVM:

1. **Установка среды** — Clang, LLVM, (по возможности) `opt`, Graphviz.
2. **Работа с AST** — получить абстрактное синтаксическое дерево для исходного файла.
3. **Генерация LLVM IR** — построить промежуточное представление без оптимизаций (`-O0`) и с оптимизациями (`-O2`).
4. **Оптимизация IR** — сравнить IR до и после оптимизаций; при наличии `opt` — применить дополнительные проходы.
5. **Построение CFG** — построить граф потока управления для одной или нескольких функций.

### Индивидуальное задание (вариант)

**Тема:** форматирование / парсинг научной нотации.

1. Получить AST и IR для программы с вызовами `strtod` / `atof` и литералами в научной нотации.
2. Применить `-O2` и проверить, остаётся ли вызов `strtod` или он заменяется встроенной (builtin) реализацией.
3. Исследовать, можно ли заменить вызов парсера на константу, если строка известна на этапе компиляции.
4. Построить CFG для ключевых функций.
5. Сформулировать вывод о том, как LLVM обрабатывает функции парсинга строк в числа с плавающей точкой.

---

## Структура проекта

| Путь | Назначение |
|------|------------|
| `lab/scientific_notation.c` | Основной исходник (вариант) |
| `lab/stod_test.cpp` | Дополнительно: `std::stod` (C++) |
| `lab/run_lab.ps1` | Автоматическая генерация AST, IR, CFG |
| `lab/llvm_ir_cfg.py` | Построение `.dot` по LLVM IR |
| `lab/output/` | AST, IR, CFG (PNG), вспомогательные файлы |

**Запуск экспериментов:**

```powershell
cd lab
.\run_lab.ps1
```

---

## Общее задание

### 1. Установка и проверка среды

| Компонент | Статус |
|-----------|--------|
| `clang` / `clang++` | Установлен (LLVM 21.1.6, `D:\Dev\LLVM\bin`) |
| Graphviz `dot` | Установлен |
| `opt` | В данной установке **отсутствует**; сравнение IR выполнено через флаги Clang `-O0` / `-O2` |

```text
clang version 21.1.6
Target: x86_64-pc-windows-msvc
dot - graphviz version 14.1.5
```

---

### 2. Работа с AST

**Команда:**

```powershell
clang -Xclang -ast-dump -fsyntax-only lab/scientific_notation.c > lab/output/ast_dump.txt
```

**Назначение AST:** дерево отражает синтаксическую структуру исходного кода *до* генерации машинных инструкций. Для варианта важно различие:

- `CallExpr` → `strtod` + `StringLiteral` `"1.23e-4"` — парсинг **строки**;
- `FloatingLiteral` `1.230000e-04` — число уже задано в исходнике как литерал `double`.

**Фрагмент AST (функции варианта):**

```text
|-FunctionDecl ... parse_runtime 'double (const char *)'
|   `-CallExpr ... 'double'
|       `-DeclRefExpr ... 'strtod'

|-FunctionDecl ... parse_const 'double (void)'
|   `-CallExpr ... 'double'
|       |-StringLiteral ... "1.23e-4"
|       `-DeclRefExpr ... 'strtod'

|-FunctionDecl ... literal_scientific 'double (void)'
|   `-FloatingLiteral ... 'double' 1.230000e-04

`-FunctionDecl ... main 'int (int, char **)'
    `-CallExpr ... parse_runtime / parse_const / atof / literal_scientific
```

Полный дамп: [`lab/output/ast_dump.txt`](lab/output/ast_dump.txt) (фрагмент пользовательского кода — строки 7538–7621).

**Иллюстрация (фрагмент дерева):**

![Фрагмент AST: parse_const и literal_scientific](lab/output/ast_snippet.png)

Полный дамп: [`lab/output/ast_dump.txt`](lab/output/ast_dump.txt).

---

### 3. Генерация LLVM IR

**Команды:**

```powershell
clang -S -emit-llvm -O0 lab/scientific_notation.c -o lab/output/ir_O0.ll
clang -S -emit-llvm -O2 lab/scientific_notation.c -o lab/output/ir_O2.ll
```

#### IR при `-O0`

Функции `parse_*` остаются отдельными; `main` вызывает их по цепочке:

```llvm
define dso_local double @parse_const() {
  %1 = call double @strtod(ptr noundef @"??_C@_...", ptr noundef null)
  ret double %1
}

; в main:
%22 = call double @parse_const()
%24 = call double @literal_scientific()
```

#### IR при `-O2`

- Тела `parse_runtime`, `parse_const`, `parse_atof` **встраиваются** в `main` (инлайнинг).
- Вызовы оформляются как `tail call` к `@strtod` / `@atof`.
- `literal_scientific` сворачивается в константу `1.230000e-04` (в `main` передаётся напрямую в `printf`).

```llvm
define dso_local noundef i32 @main(i32 noundef %0, ptr noundef readonly %1) {
  %3 = icmp sgt i32 %0, 1
  br i1 %3, label %4, label %7
  ; ...
  %9 = tail call double @strtod(ptr %8, ptr null)
  %10 = tail call double @strtod(ptr @"??_C@_...1?423e?94...", ptr null)
  %11 = tail call double @atof(ptr @"??_C@_...2?45e3...")
  %12 = tail call i32 @printf(..., double %9, double %10, double %11, double 1.230000e-04)
  ret i32 0
}
```

**Сравнение IR (`-O0` vs `-O2`):**

![Сравнение фрагментов LLVM IR](lab/output/ir_comparison.png)

Полные файлы: [`ir_O0.ll`](lab/output/ir_O0.ll), [`ir_O2.ll`](lab/output/ir_O2.ll).

| Аспект | `-O0` | `-O2` |
|--------|-------|-------|
| Структура функций | Отдельные `parse_*` | Инлайн в `main` |
| `strtod` | `call @strtod` | `tail call @strtod` |
| Литерал `1.23e-4` в C | `ret double 1.23e-04` | Константа в `printf` |
| `strtod("1.23e-4")` | `call @strtod` | `call @strtod` (без свёртки) |

Файлы: [`ir_O0.ll`](lab/output/ir_O0.ll), [`ir_O2.ll`](lab/output/ir_O2.ll).

---

### 4. Оптимизация IR

**Способ 1 (выполнен):** флаг компилятора `-O2` при генерации IR.

**Способ 2 (при наличии `opt`):**

```text
opt -passes='instcombine,libcall' -S ir_O2.ll -o ir_O2_opt.ll
```

В текущей среде `opt.exe` не установлен; сравнение выполнено между `ir_O0.ll` и `ir_O2.ll`, дополнительно — `ir_O2_nobuiltin.ll` (`-fno-builtin`): картина для `strtod` **не меняется** — вызовы libc сохраняются.

**Наблюдаемые преобразования при `-O2`:**

- инлайнинг мелких функций;
- упрощение CFG (`main`: ветвление по `argc`, узел с `phi`);
- атрибуты вызовов (`readonly`, `tail`, `nocallback` у declare);
- constant folding для **числового литерала** `1.23e-4`, но не для результата `strtod("1.23e-4")`.

---

### 5. Построение CFG

CFG построен по LLVM IR (`ir_O2.ll`) скриптом `llvm_ir_cfg.py` и визуализирован через Graphviz:

```powershell
py -3 lab/llvm_ir_cfg.py lab/output/ir_O2.ll main lab/output/cfg_main.dot
dot -Tpng lab/output/cfg_main.dot -o lab/output/cfg_main.png
```

#### CFG функции `main` (оптимизация `-O2`)

Три базовых блока: проверка `argc > 1`, загрузка `argv[1]`, объединение потоков (`phi`) и линейная цепочка вызовов `strtod` / `atof` / `printf`.

![CFG функции main (-O2)](lab/output/cfg_main.png)

#### CFG функции `parse_const` (до инлайна в IR модуля)

Один блок: вызов `strtod` → `ret` (ветвлений нет).

![CFG функции parse_const (-O2)](lab/output/cfg_parse_const.png)

Исходные `.dot`: [`cfg_main.dot`](lab/output/cfg_main.dot), [`cfg_parse_const.dot`](lab/output/cfg_parse_const.dot).

---

## Индивидуальное задание

### Исходная программа

См. [`lab/scientific_notation.c`](lab/scientific_notation.c):

- `parse_runtime(s)` — `strtod` от строки времени выполнения (`argv[1]` или `"3.14e+2"`);
- `parse_const()` — `strtod("1.23e-4", NULL)`;
- `parse_atof("2.5e3")` — альтернативный парсер;
- `literal_scientific()` — `return 1.23e-4` без парсинга строки.

### 1. AST и IR

Выполнено (разделы выше). AST фиксирует тип конструкции; IR — фактические вызовы и глобальные строковые константы (`@"??_C@_..."`).

### 2. `-O2`: `strtod` или встроенная функция?

**Результат:** при `-O2` в IR остаётся **внешний** вызов:

```llvm
declare dso_local double @strtod(ptr noundef readonly, ptr noundef captures(none))
%10 = tail call double @strtod(ptr noundef nonnull @"??_C@_...", ptr noundef null)
```

- Замены на `llvm.*` intrinsic **нет**.
- `__builtin_strtod` в Clang 21 на Windows **не поддерживается**.
- Инлайнинг распространяется на **обёртки** (`parse_const`), но не на тело libc `strtod`.

### 3. Замена вызова на константу (известная строка)

| Код | Поведение в IR (`-O2`) |
|-----|-------------------------|
| `return 1.23e-4;` | `ret double 1.230000e-04` или константа в `printf` |
| `return strtod("1.23e-4", NULL);` | по-прежнему `call @strtod` |
| `strtod(argv[1], NULL)` | `call @strtod` (строка неизвестна) |

**Вывод:** LLVM/Clang **не выполняет** compile-time парсинг строки для `strtod` в нашей конфигурации (Clang + MSVC CRT). Семантика C требует вызова функции, имеющей побочные эффекты и зависимость от локали; без специального прохода libcall simplification (например, через `opt` + LTO) строка в бинарнике остаётся, парсинг — во время выполнения.

### 4. CFG

См. рисунки выше: `main` содержит ветвление и `phi`; `parse_const` — линейный граф из одного блока.

### 5. C++ `std::stod` (дополнительно)

```powershell
clang++ -S -emit-llvm -O2 lab/stod_test.cpp -o lab/output/stod_O2.ll
```

В IR: подготовка `std::string`, затем `call double @strtod`, плюс `invoke` для исключений (`invalid_argument`, `out_of_range`). Оптимизатор ограничен в агрессивности из‑за exception edges.

### Выводы по индивидуальному заданию

1. **Парсинг научной нотации** в программе реализован через libc (`strtod` / `atof`); на уровне LLVM это **непрозрачные** вызовы внешних функций.
2. **`-O2`** убирает накладные расходы обёрток и упрощает CFG, но **не заменяет** `strtod` константой даже для строкового литерала.
3. **Числовой литерал** `1.23e-4` в исходнике обрабатывается иначе, чем строка `"1.23e-4"`: первый — `FloatingLiteral` / `ret double`, второй — `StringLiteral` + `strtod`.
4. Для горячих участков с **известными** константами следует использовать литералы `double` или `constexpr`, а не `strtod` со строкой.
5. **`std::stod`** на MSVC опирается на `strtod` и расширяет CFG обработкой ошибок.

---

## Выводы (ответы на контрольные вопросы)

### 1. Какую роль играют Clang и LLVM в анализе программы?

**Clang** разбирает исходный код, строит AST, выполняет семантический анализ и генерирует **LLVM IR**. **LLVM** предоставляет универсальное промежуточное представление, набор оптимизаций и backend для целевой платформы. В лабораторной работе анализ выполняется *до* финальной кодогенерации: AST показывает структуру языка, IR — то, что видит оптимизатор.

### 2. Чем AST отличается от LLVM IR?

| | AST | LLVM IR |
|---|-----|---------|
| Уровень | Синтаксис и семантика языка C/C++ | Универсальные инструкции, SSA, типы LLVM |
| Пример | `CallExpr` к `strtod`, `StringLiteral` | `call double @strtod(ptr %0, ptr null)` |
| Оптимизации | Не применяются | Инлайнинг, DCE, constant fold, и др. |

AST ближе к исходнику; IR ближе к машинной модели (блоки, `phi`, `tail call`).

### 3. Какие изменения вносят оптимизации `-O2` в IR?

- инлайнинг функций `parse_*` в `main`;
- `tail call` к библиотечным функциям;
- упрощение CFG (`phi` для выбора строки);
- свёртка **числовых** литералов (`literal_scientific` → `1.230000e-04`);
- **отсутствие** свёртки `strtod` для строковых литералов.

### 4. Что показывает граф потока управления (CFG)?

CFG отображает **базовые блоки** и переходы между ними (`br`, `ret`). Для `main` при `-O2` видно ветвление по `argc` и единый блок вычислений; для `parse_const` — один блок без разветвлений. CFG нужен для анализа достижимости, оптимизаций и зависимостей данных.

### 5. Вызывается ли `strtod` при `-O2`? Является ли он «встроенным»?

**Да, вызывается** — как `declare` / `call @strtod` к внешней функции. Встроенной LLVM-реализацией **не заменяется**. Инлайнируются только пользовательские обёртки.

### 6. Можно ли заменить `strtod("1.23e-4", NULL)` на константу на этапе компиляции?

В выполненном эксперименте — **нет**: IR сохраняет `call @strtod` с указателем на глобальную строку. Теоретически при **LTO**, полном наборе LLVM и проходе упрощения вызовов библиотеки возможна свёртка, но в стандартной сборке Clang + MSVC CRT этого не наблюдается. Для сравнения `return 1.23e-4` даёт прямую константу в IR.

### 7. Как LLVM обрабатывает функции парсинга (`strtod`, `atof`, `std::stod`)?

1. Clang генерирует **внешние вызовы** с атрибутами (`readonly` для аргумента-строки и т.п.).
2. Оптимизатор **не знает** семантику разбора строки без специальных builtin/libcall правил.
3. **Строковые литералы** помещаются в глобальные константы; парсинг остаётся runtime-операцией.
4. **C++** добавляет exception control flow (`invoke`), что ещё сильнее закрепляет вызов `strtod`.

### 8. Практические рекомендации (по результатам варианта)

- Для констант использовать литералы `double`, а не `strtod("...")`.
- Для динамического ввода ожидать реальный вызов CRT.
- Для максимальной оптимизации рассматривать LTO и полный пакет LLVM (`opt`).

---

## Приложение: воспроизведение рисунков

```powershell
cd lab
.\run_lab.ps1
# CFG PNG: lab/output/cfg_main.png, lab/output/cfg_parse_const.png
```

**Примечание:** если `run_lab.ps1` не находит Python, выполните вручную:

```powershell
py -3 lab/llvm_ir_cfg.py lab/output/ir_O2.ll main lab/output/cfg_main.dot
dot -Tpng lab/output/cfg_main.dot -o lab/output/cfg_main.png
```

---

*Дата выполнения: май 2026.*
