import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/image_picking.dart';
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
  bool _filled = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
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
                  child: GestureDetector(
                    onTap: _pickPhoto,
                    child: Stack(
                      children: [
                        ClipOval(
                          child: state.newPhoto != null
                              ? Image.memory(
                                  state.newPhoto!,
                                  width: 96,
                                  height: 96,
                                  fit: BoxFit.cover,
                                )
                              : NetImage(
                                  url: user.photoUrl,
                                  width: 96,
                                  height: 96,
                                  icon: Icons.person,
                                ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.photo_camera_outlined,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: TextButton(
                    onPressed: _pickPhoto,
                    child: const Text('Trocar foto'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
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

  Future<void> _pickPhoto() async {
    final bytes = await pickImageBytes(context, maxWidth: 400);
    if (bytes != null) {
      ref.read(profileEditViewModelProvider.notifier).setPhoto(bytes);
    }
  }

  Future<void> _save() async {
    final ok = await ref
        .read(profileEditViewModelProvider.notifier)
        .save(name: _name.text, phone: _phone.text);
    if (ok && mounted) {
      showAppSnack(context, 'Dados atualizados.');
      goBack(context);
    }
  }
}
