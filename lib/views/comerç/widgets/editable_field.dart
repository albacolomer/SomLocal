import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';

class EditableField extends StatefulWidget {
  final String label;
  final String value;
  final Function(String) onSave;
  final bool readOnly;
  final IconData? icon;
  final int maxLines;
  final TextInputType? keyboardType;

  const EditableField({
    super.key,
    required this.label,
    required this.value,
    required this.onSave,
    this.readOnly = false,
    this.icon,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  State<EditableField> createState() => _EditableFieldState();
}

class _EditableFieldState extends State<EditableField> {
  bool _isEditing = false;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(EditableField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_isEditing) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startEditing() {
    if (!widget.readOnly) {
      setState(() {
        _isEditing = true;
      });
    }
  }

  void _cancelEditing() {
    setState(() {
      _isEditing = false;
      _controller.text = widget.value;
    });
  }

  void _saveEditing() {
    final newValue = _controller.text.trim();
    if (newValue.isNotEmpty && newValue != widget.value) {
      widget.onSave(newValue);
    }
    setState(() {
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
      padding: const EdgeInsets.all(AppConstants.paddingMedium),
      decoration: BoxDecoration(
        color: widget.readOnly
            ? AppColors.widgetSecondary.withValues(alpha: 0.5)
            : AppColors.widgetSecondary,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label
          Row(
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  widget.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (!widget.readOnly && !_isEditing)
                IconButton(
                  icon: const Icon(Icons.edit, size: 18),
                  color: AppColors.primary,
                  onPressed: _startEditing,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Value or TextField
          if (_isEditing)
            Column(
              children: [
                TextField(
                  controller: _controller,
                  maxLines: widget.maxLines,
                  keyboardType: widget.keyboardType,
                  autofocus: true,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppConstants.borderRadiusSmall),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _cancelEditing,
                      child: const Text('Cancel·lar'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _saveEditing,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                      ),
                      child: const Text('Guardar'),
                    ),
                  ],
                ),
              ],
            )
          else
            Text(
              widget.value.isEmpty ? 'No especificat' : widget.value,
              style: TextStyle(
                fontSize: 16,
                color: widget.value.isEmpty
                    ? AppColors.textPrimary.withValues(alpha: 0.5)
                    : AppColors.textPrimary,
              ),
              maxLines: widget.maxLines,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}
