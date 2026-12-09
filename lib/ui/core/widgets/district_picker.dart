import 'package:flutter/material.dart';

import '../../../domain/models/feira_districts.dart';
import '../../../utils/text_utils.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'ui_kit.dart';

/// Abre a lista dos bairros oficiais de Feira de Santana, com busca.
///
/// - [multiple] = true (filtro da busca): marca vários e confirma em
///   "Aplicar"; devolve o conjunto escolhido (vazio = todos os bairros).
/// - [multiple] = false (cadastro da loja): tocar num bairro já devolve
///   `{bairro}`.
///
/// Devolve `null` quando a folha é fechada sem confirmar.
Future<Set<String>?> showDistrictPicker(
  BuildContext context, {
  Set<String> selected = const {},
  bool multiple = true,
}) => showModalBottomSheet<Set<String>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.surfaceCard,
  builder: (context) =>
      _DistrictPickerSheet(initial: selected, multiple: multiple),
);

class _DistrictPickerSheet extends StatefulWidget {
  const _DistrictPickerSheet({required this.initial, required this.multiple});

  final Set<String> initial;
  final bool multiple;

  @override
  State<_DistrictPickerSheet> createState() => _DistrictPickerSheetState();
}

class _DistrictPickerSheetState extends State<_DistrictPickerSheet> {
  // Guarda sempre o nome oficial, mesmo que o valor inicial venha com outra
  // grafia ("Caseb" -> "CASEB").
  late final Set<String> _selected = {
    for (final name in widget.initial) officialDistrict(name) ?? name,
  };
  String _query = '';

  bool _isSelected(String district) =>
      _selected.any((s) => sameDistrict(s, district));

  void _toggle(String district) {
    if (!widget.multiple) {
      Navigator.pop<Set<String>>(context, {district});
      return;
    }
    setState(() {
      if (_isSelected(district)) {
        _selected.removeWhere((s) => sameDistrict(s, district));
      } else {
        _selected.add(district);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final query = normalizeText(_query);
    final districts = feiraDistricts
        .where((d) => query.isEmpty || normalizeText(d).contains(query))
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              0,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.multiple ? 'Bairros' : 'Bairro da loja',
                    style: AppText.headlineMd,
                  ),
                ),
                if (widget.multiple)
                  TextButton(
                    onPressed: _selected.isEmpty
                        ? null
                        : () => setState(_selected.clear),
                    child: const Text('Limpar'),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.xs,
              AppSpacing.margin,
              AppSpacing.sm,
            ),
            child: SearchBox(
              hint: 'Buscar bairro...',
              fillColor: AppColors.surfaceContainerLow,
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          Expanded(
            child: districts.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      'Nenhum bairro com esse nome. Confira a grafia.',
                      textAlign: TextAlign.center,
                      style: AppText.bodyMd.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: scrollController,
                    itemCount: districts.length,
                    itemBuilder: (context, i) {
                      final district = districts[i];
                      final selected = _isSelected(district);
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.margin,
                        ),
                        leading: Icon(
                          Icons.location_on_outlined,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        title: Text(district, style: AppText.bodyMd),
                        trailing: widget.multiple
                            ? Checkbox(
                                value: selected,
                                activeColor: AppColors.primaryContainer,
                                onChanged: (_) => _toggle(district),
                              )
                            : selected
                            ? const Icon(Icons.check, color: AppColors.primary)
                            : null,
                        onTap: () => _toggle(district),
                      );
                    },
                  ),
          ),
          if (widget.multiple)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin,
                  AppSpacing.sm,
                  AppSpacing.margin,
                  AppSpacing.sm,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceCard,
                  border: Border(
                    top: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                child: PillButton(
                  label: switch (_selected.length) {
                    0 => 'Todos os bairros',
                    1 => 'Aplicar 1 bairro',
                    final n => 'Aplicar $n bairros',
                  },
                  height: 48,
                  radius: AppSpacing.radiusMd,
                  style: AppText.labelLg,
                  onPressed: () =>
                      Navigator.pop<Set<String>>(context, {..._selected}),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
