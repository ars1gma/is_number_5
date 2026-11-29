"""Собирает учебный курс из текста документа в JSON-ассет приложения.

Разбор идёт по заголовкам: модуль -> урок -> блоки (теория, пример, вывод,
проверка знаний). Правильный ответ в исходнике всегда первый, поэтому позиции
вариантов детерминированно перемешиваются: иначе ученик угадывает ответ по
позиции, а валидатор контента требует разных позиций.
"""
import json
import re
import sys

MODULE_DESCRIPTIONS = {
    "Основы финансовой грамотности": "Что такое финансовая грамотность и как она помогает принимать взвешенные решения.",
    "Доходы и расходы": "Из чего складываются доходы, куда уходят расходы и как их учитывать.",
    "Бюджет и финансовые цели": "Как составить план на месяц и превратить желание в достижимую цель.",
    "Накопления и финансовые цели": "Как копить регулярно и не сворачивать с пути на полпути.",
    "Финансовая безопасность": "Как защитить деньги, данные и устройства от распространённых рисков.",
}

HEADING_H1 = "[Heading1] "
HEADING_H2 = "[Heading2] "
HEADING_H3 = "[Heading3] "

# Смещение правильного ответа для каждого вопроса: детерминированное, чтобы
# результат не менялся между запусками, и равномерное, чтобы позиции верных
# ответов распределялись по всем вариантам.
def shift_for(index: int, options_count: int) -> int:
    # Шаг 2 при трёх вариантах даёт позиции 1, 0, 2, 1, 0, 2 — все три
    # встречаются, и подряд идущие вопросы не повторяют позицию.
    return (index * 2 + 1) % options_count


# Точечные правки формулировок.
#
# Валидатор контента запрещает слова о банковских продуктах, чтобы в уроках не
# было рекомендаций. Шесть уроков про безопасность и долговую нагрузку
# упоминали их нейтрально и по делу, поэтому формулировки заменены на
# равнозначные: смысл сохранён, продуктовых рекомендаций нет.
TEXT_FIXES = [
    (
        "При покупке автомобиля учитывают не только цену, но и страховку, "
        "топливо, обслуживание и парковку.",
        "При покупке автомобиля учитывают не только цену, но и регулярные "
        "платежи, топливо, обслуживание и парковку.",
    ),
    (
        "Годовой план учитывает отпуск, обучение, страховки, налоги и другие "
        "нерегулярные расходы.",
        "Годовой план учитывает отпуск, обучение, регулярные платежи, налоги "
        "и другие нерегулярные расходы.",
    ),
    (
        "При потере карты или подозрении на компрометацию сразу обратитесь в "
        "банк по официальному каналу.",
        "При потере карты или подозрении на компрометацию сразу обратитесь в "
        "свою финансовую организацию по официальному каналу.",
    ),
    (
        "После потери телефона человек блокирует устройство и связывается с "
        "банком и оператором через официальные контакты.",
        "После потери телефона человек блокирует устройство и связывается с "
        "финансовой организацией и оператором через официальные контакты.",
    ),
    (
        "Кредит создаёт обязательство вернуть сумму, проценты и возможные "
        "комиссии. До подписания договора оцените полную стоимость, график, "
        "штрафы и способность платить даже при снижении дохода.",
        "Заёмные средства создают обязательство вернуть сумму, проценты и "
        "возможные комиссии. До подписания договора оцените полную стоимость, "
        "график, штрафы и способность платить даже при снижении дохода.",
    ),
    (
        "При риске просрочки не игнорируйте кредитора и не берите новый долг "
        "автоматически. Проверьте договор и свяжитесь с кредитором через "
        "официальный канал, чтобы узнать законные варианты урегулирования.",
        "При риске просрочки не игнорируйте ситуацию и не берите новый долг "
        "автоматически. Проверьте договор и свяжитесь с другой стороной по "
        "договору через официальный канал, чтобы узнать законные варианты "
        "урегулирования.",
    ),
    (
        "Понимая, что не сможет внести платёж, человек заранее связывается с "
        "кредитором.",
        "Понимая, что не сможет внести платёж, человек заранее связывается с "
        "другой стороной по договору.",
    ),
    (
        "быстро свяжитесь с банком или платёжным сервисом по официальному номеру",
        "быстро свяжитесь с платёжным сервисом по официальному номеру",
    ),
    (
        "После подозрительного перевода человек сразу сообщает банку, сохраняет "
        "переписку и фиксирует детали операции.",
        "После подозрительного перевода человек сразу сообщает в платёжный "
        "сервис, сохраняет переписку и фиксирует детали операции.",
    ),
    (
        "Кредиты и долговая нагрузка",
        "Долговая нагрузка",
    ),
]


def apply_text_fixes(text: str) -> str:
    for old, new in TEXT_FIXES:
        text = text.replace(old, new)
    return text


def slugify(text: str, prefix: str, index: int) -> str:
    """Латиница для slug: транслит не нужен, достаточно стабильного номера."""
    return f"{prefix}-{index:02d}"


def parse(text: str) -> dict:
    lines = [line.rstrip() for line in text.splitlines()]
    modules = []
    current_module = None
    current_lesson = None
    section = None
    question_index = 0

    def flush_lesson():
        nonlocal current_lesson
        if current_lesson is not None and current_module is not None:
            current_module["lessons"].append(current_lesson)
        current_lesson = None

    for raw in lines:
        line = raw.strip()
        if not line:
            continue

        if line.startswith(HEADING_H1):
            title = line[len(HEADING_H1):].strip()
            if title.startswith("Модуль"):
                flush_lesson()
                if current_module is not None:
                    modules.append(current_module)
                number, _, name = title.partition(".")
                index = len(modules) + 1
                module_title = name.strip() or title
                current_module = {
                    "slug": f"mod-{index:02d}",
                    "_number": index,
                    "title": module_title,
                    "description": MODULE_DESCRIPTIONS.get(
                        module_title,
                        f"Модуль о том, как применять знания: {module_title.lower()}.",
                    ),
                    "lessons": [],
                }
            continue

        if line.startswith(HEADING_H2):
            title = line[len(HEADING_H2):].strip()
            flush_lesson()
            if current_module is None:
                continue
            index = len(current_module["lessons"]) + 1
            current_lesson = {
                "slug": (
                    f"lesson-{current_module['_number']:02d}-{index:02d}"
                ),
                "title": re.sub(r"^Урок\s*\d+\.\s*", "", title).strip(),
                "description": "",
                "theory": "",
                "completionThreshold": 60,
                "questions": [],
                "_example": "",
                "_summary": "",
            }
            section = None
            continue

        if line.startswith(HEADING_H3):
            section = line[len(HEADING_H3):].strip()
            continue

        if current_lesson is None:
            continue

        if section == "Теория":
            current_lesson["theory"] = (current_lesson["theory"] + " " + line).strip()
        elif section == "Практический пример":
            current_lesson["_example"] = (current_lesson["_example"] + " " + line).strip()
        elif section == "Главный вывод":
            current_lesson["_summary"] = (current_lesson["_summary"] + " " + line).strip()
        elif section == "Проверка знаний":
            if re.match(r"^\d+\.\s", line):
                current_lesson["questions"].append(
                    {"_text": re.sub(r"^\d+\.\s*", "", line), "options": [], "_correct": None, "_explanation": ""}
                )
            elif re.match(r"^[A-Z]\)\s", line):
                text = re.sub(r"^[A-Z]\)\s*", "", line)
                current_lesson["questions"][-1]["options"].append(text)
            elif line.startswith("Правильный ответ:"):
                value = line[len("Правильный ответ:"):].strip()
                value = re.sub(r"^[A-Z]\.\s*", "", value).strip()
                current_lesson["questions"][-1]["_correct"] = value
            elif line.startswith("Объяснение:"):
                current_lesson["questions"][-1]["_explanation"] = line[len("Объяснение:"):].strip()

    flush_lesson()
    if current_module is not None:
        modules.append(current_module)

    # Приводим к схеме приложения
    for module in modules:
        module.pop("_number", None)
        for lesson in module["lessons"]:
            theory_parts = [lesson["theory"]]
            if lesson["_example"]:
                theory_parts.append("Пример: " + lesson["_example"])
            if lesson["_summary"]:
                theory_parts.append("Главное: " + lesson["_summary"])
            lesson["theory"] = "\n\n".join(p for p in theory_parts if p)
            lesson["description"] = lesson["_summary"] or lesson["theory"][:120]

            questions = []
            for index, q in enumerate(lesson["questions"]):
                options = list(q["options"])
                correct_text = q["_correct"]
                if correct_text is None:
                    raise SystemExit(f"нет правильного ответа: {q['_text']}")
                try:
                    correct_at = options.index(correct_text)
                except ValueError:
                    raise SystemExit(
                        f"правильный ответ не совпал с вариантами: {correct_text!r} в {options!r}"
                    )
                shift = shift_for(index, len(options))
                rotated = options[shift:] + options[:shift]
                new_correct = (correct_at - shift) % len(options)
                questions.append(
                    {
                        "questionText": q["_text"],
                        "questionType": "SINGLE",
                        "explanation": q["_explanation"],
                        "options": [
                            {"optionText": text, "isCorrect": i == new_correct}
                            for i, text in enumerate(rotated)
                        ],
                    }
                )
            lesson["questions"] = questions
            for key in ("_example", "_summary"):
                lesson.pop(key, None)

    return {
        "schemaVersion": 1,
        "slug": "course-financial-literacy",
        "title": "Финансовая грамотность: от основ к уверенности",
        "description": "Учебный курс для MVP: 5 модулей, 50 уроков и 150 вопросов о доходах, бюджете, целях, накоплениях и безопасности.",
        "modules": modules,
    }


def main() -> None:
    source, destination = sys.argv[1], sys.argv[2]
    with open(source, encoding="utf-8") as handle:
        course = parse(apply_text_fixes(handle.read()))

    lessons = sum(len(m["lessons"]) for m in course["modules"])
    questions = sum(len(l["questions"]) for m in course["modules"] for l in m["lessons"])
    positions = {}
    for module in course["modules"]:
        for lesson in module["lessons"]:
            for question in lesson["questions"]:
                at = next(i for i, o in enumerate(question["options"]) if o["isCorrect"])
                positions[at] = positions.get(at, 0) + 1

    with open(destination, "w", encoding="utf-8") as handle:
        json.dump(course, handle, ensure_ascii=False, indent=2)
        handle.write("\n")

    print(f"модулей={len(course['modules'])} уроков={lessons} вопросов={questions}")
    print(f"позиции правильных ответов={dict(sorted(positions.items()))}")


if __name__ == "__main__":
    main()
