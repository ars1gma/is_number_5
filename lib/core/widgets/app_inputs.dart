import 'package:flutter/material.dart';

/// Поле ввода с подписью и поддержкой ошибки.
///
/// Использует оформление из темы, поэтому одинаково выглядит на всех экранах.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.errorText,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.prefixIcon,
    this.suffixText,
    this.onChanged,
    this.textInputAction,
    this.autofocus = false,
    this.enabled = true,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;

  /// Текст ошибки под полем. Обычно берётся из валидатора.
  final String? errorText;

  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final IconData? prefixIcon;

  /// Подпись справа внутри поля: например, код валюты.
  final String? suffixText;

  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      onChanged: onChanged,
      textInputAction: textInputAction,
      autofocus: autofocus,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        errorText: errorText,
        counterText: '',
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
        suffixText: suffixText,
      ),
    );
  }
}

/// Поле ввода с проверкой значения внутри [Form].
///
/// В отличие от [AppTextField] умеет показывать ошибку, полученную при
/// отправке формы: до первого сохранения поле выглядит обычным.
class AppValidatedField extends StatelessWidget {
  const AppValidatedField({
    super.key,
    required this.label,
    required this.validator,
    this.controller,
    this.hint,
    this.helper,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.prefixIcon,
    this.suffixText,
    this.textInputAction,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
  });

  final String label;
  final FormFieldValidator<String> validator;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final IconData? prefixIcon;
  final String? suffixText;
  final TextInputAction? textInputAction;
  final AutovalidateMode autovalidateMode;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: validator,
      autovalidateMode: autovalidateMode,
      initialValue: controller?.text ?? '',
      builder: (field) => AppTextField(
        label: label,
        controller: controller,
        hint: hint,
        helper: helper,
        errorText: field.errorText,
        keyboardType: keyboardType,
        maxLines: maxLines,
        maxLength: maxLength,
        prefixIcon: prefixIcon,
        suffixText: suffixText,
        textInputAction: textInputAction,
        onChanged: field.didChange,
      ),
    );
  }
}

/// Переключатель из двух и более вариантов.
///
/// Используется там, где выбор меняет только отображение: период итогов,
/// тип операции. Для выбора внутри формы есть [AppDropdownField].
class AppSegmentedField<T> extends StatelessWidget {
  const AppSegmentedField({
    super.key,
    required this.value,
    required this.segments,
    required this.onChanged,
  });

  final T value;

  /// Пары «значение — подпись» в порядке показа.
  final List<(T value, String label)> segments;

  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        segments: [
          for (final segment in segments)
            ButtonSegment<T>(
              value: segment.$1,
              label: Text(segment.$2),
            ),
        ],
        selected: {value},
        showSelectedIcon: false,
        onSelectionChanged: (selection) => onChanged(selection.first),
      ),
    );
  }
}

/// Поле выбора значения из списка.
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.labelBuilder,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final T? value;
  final List<T> items;
  final String Function(T item) labelBuilder;
  final ValueChanged<T?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(labelText: label, errorText: errorText),
      items: [
        for (final item in items)
          DropdownMenuItem<T>(value: item, child: Text(labelBuilder(item))),
      ],
      onChanged: onChanged,
    );
  }
}
