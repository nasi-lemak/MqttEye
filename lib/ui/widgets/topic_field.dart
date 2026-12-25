import 'package:flutter/material.dart';

import '../theme.dart';
import '../../l10n/l10n.dart';

/// Text field for a topic with suggestions from [topics].
class TopicField extends StatefulWidget {
  const TopicField({
    super.key,
    required this.controller,
    required this.topics,
    this.label,
    this.helper,
    this.hint,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final Iterable<String> Function() topics;
  final String? label;
  final String? helper;
  final String? hint;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  State<TopicField> createState() => _TopicFieldState();
}

class _TopicFieldState extends State<TopicField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: widget.controller,
      focusNode: _focus,
      optionsBuilder: (v) {
        final q = v.text.trim().toLowerCase();
        if (q.isEmpty) return const Iterable<String>.empty();
        return widget
            .topics()
            .where((t) => t.toLowerCase().contains(q) && t != v.text)
            .take(8);
      },
      onSelected: (v) => widget.onChanged?.call(v),
      fieldViewBuilder: (context, controller, focus, _) => TextFormField(
        controller: controller,
        focusNode: focus,
        autocorrect: false,
        style: AppTheme.mono(context, size: 14),
        decoration: InputDecoration(
          labelText: widget.label ?? l10n.topic,
          helperText: widget.helper,
          hintText: widget.hint,
        ),
        validator: widget.validator,
        onChanged: widget.onChanged,
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260, maxWidth: 480),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final o in options)
                  ListTile(
                    dense: true,
                    title: Text(o, style: AppTheme.mono(context, size: 13)),
                    onTap: () => onSelected(o),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
