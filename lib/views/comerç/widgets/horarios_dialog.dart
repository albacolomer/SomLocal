import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';

class HorariosDialog extends StatefulWidget {
  final Map<String, dynamic>? currentHorarios;

  const HorariosDialog({
    super.key,
    this.currentHorarios,
  });

  @override
  State<HorariosDialog> createState() => _HorariosDialogState();
}

class _HorariosDialogState extends State<HorariosDialog> {
  late Map<String, Map<String, dynamic>> _horarios;

  final List<String> _diasSemana = [
    'dilluns',
    'dimarts',
    'dimecres',
    'dijous',
    'divendres',
    'dissabte',
    'diumenge',
  ];

  final Map<String, String> _diasLabels = {
    'dilluns': 'Dilluns',
    'dimarts': 'Dimarts',
    'dimecres': 'Dimecres',
    'dijous': 'Dijous',
    'divendres': 'Divendres',
    'dissabte': 'Dissabte',
    'diumenge': 'Diumenge',
  };

  @override
  void initState() {
    super.initState();
    _initializeHorarios();
  }

  void _initializeHorarios() {
    _horarios = {};
    for (var dia in _diasSemana) {
      if (widget.currentHorarios != null &&
          widget.currentHorarios!.containsKey(dia)) {
        final horarioDia = widget.currentHorarios![dia];
        _horarios[dia] = {
          'obre': horarioDia['obre'] ?? '09:00',
          'tanca': horarioDia['tanca'] ?? '20:00',
          'tancat': horarioDia['tancat'] ?? false,
        };
      } else {
        // Default values
        _horarios[dia] = {
          'obre': dia == 'diumenge' ? '' : '09:00',
          'tanca': dia == 'diumenge' ? '' : '20:00',
          'tancat': dia == 'diumenge',
        };
      }
    }
  }

  Future<void> _selectTime(BuildContext context, String dia, bool isOpening) async {
    final currentTime = _horarios[dia]![isOpening ? 'obre' : 'tanca'] as String;

    TimeOfDay initialTime;
    if (currentTime.isEmpty) {
      initialTime = const TimeOfDay(hour: 9, minute: 0);
    } else {
      final parts = currentTime.split(':');
      initialTime = TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      );
    }

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _horarios[dia]![isOpening ? 'obre' : 'tanca'] =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(AppConstants.paddingLarge),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingLarge),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppConstants.borderRadiusMedium),
                  topRight: Radius.circular(AppConstants.borderRadiusMedium),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.access_time, color: AppColors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Configurar Horaris',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.white,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.paddingLarge),
                child: Column(
                  children: _diasSemana.map((dia) {
                    return _buildDiaRow(dia);
                  }).toList(),
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingLarge),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: AppColors.widgetSecondary,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel·lar'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, _horarios),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                    ),
                    child: const Text('Guardar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiaRow(String dia) {
    final isClosed = _horarios[dia]!['tancat'] as bool;
    final obre = _horarios[dia]!['obre'] as String;
    final tanca = _horarios[dia]!['tanca'] as String;

    return Container(
      margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
      padding: const EdgeInsets.all(AppConstants.paddingMedium),
      decoration: BoxDecoration(
        color: AppColors.widgetSecondary,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day name and closed checkbox
          Row(
            children: [
              Expanded(
                child: Text(
                  _diasLabels[dia]!,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Row(
                children: [
                  const Text(
                    'Tancat',
                    style: TextStyle(fontSize: 14),
                  ),
                  Checkbox(
                    value: isClosed,
                    onChanged: (value) {
                      setState(() {
                        _horarios[dia]!['tancat'] = value!;
                      });
                    },
                    activeColor: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),

          // Time pickers (only if not closed)
          if (!isClosed) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildTimePicker(
                    context,
                    'Obre',
                    obre,
                    () => _selectTime(context, dia, true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTimePicker(
                    context,
                    'Tanca',
                    tanca,
                    () => _selectTime(context, dia, false),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimePicker(
    BuildContext context,
    String label,
    String time,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusSmall),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textPrimary.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  time.isEmpty ? '--:--' : time,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            Icon(
              Icons.access_time,
              size: 20,
              color: AppColors.primary.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}
