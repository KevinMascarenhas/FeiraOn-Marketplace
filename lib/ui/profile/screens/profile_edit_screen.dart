import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/profile_view_model.dart';

/// Editar dados pessoais (`/perfil/editar`).
class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _photo = TextEditingController();
  bool _filled = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _photo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final state = ref.watch(profileEditViewModelProvider);

    if (user != null && !_filled) {
      _filled = true;
      _name.text = user.name;
      _phone.text = user.phone ?? '';
      _email.text = user.email;
      _photo.text = user.photoUrl ?? '';
    }

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: const AppTopBar(title: 'Dados pessoais', showBack: true),
      bottomNavigationBar: BottomActionBar(
        label: 'Salvar alterações',
        icon: Icons.save_outlined,
        loading: state.isSaving,
        onPressed: user == null ? null : _save,
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Center(
                  child: ValueListenableBuilder(
                    valueListenable: _photo,
                    builder: (context, value, _) => ClipOval(
                      child: NetImage(
                        url: value.text.trim(),
                        width: 96,
                        height: 96,
                        icon: Icons.person,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FormSection(
                  title: 'Seus dados',
                  icon: Icons.person_outline,
                  children: [
                    AppTextField(
                      label: 'Nome completo',
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                    ),
                    AppTextField(
                      label: 'WhatsApp / telefone',
                      hint: '(75) 99999-9999',
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                    ),
                    AppTextField(
                      label: 'Link da foto de perfil (opcional)',
                      hint: 'https://...',
                      controller: _photo,
                      keyboardType: TextInputType.url,
                      textCapitalization: TextCapitalization.none,
                    ),
                    AppTextField(
                      label: 'E-mail',
                      controller: _email,
                      enabled: false,
                    ),
                    Text(
                      'O e-mail é o seu login e não pode ser alterado aqui.',
                      style: AppText.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  FormErrorBanner(message: state.errorMessage!),
                ],
              ],
            ),
    );
  }

  Future<void> _save() async {
    final ok = await ref
        .read(profileEditViewModelProvider.notifier)
        .save(
          name: _name.text,
          phone: _phone.text,
          photoUrl: _photo.text,
        );
    if (ok && mounted) {
      showAppSnack(context, 'Dados atualizados.');
      goBack(context);
    }
  }
}
