import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/state/screen_status.dart';
import '../../../core/state/ui_message.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/layout.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/interest_chip.dart';
import '../../../core/widgets/profile_photo.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../controller/profile_controller.dart';
import 'widgets/debug_panel.dart';

/// Screen 3: Profile (edit my details, Save, Logout).
class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  late final ProfileController _profile;
  late final Worker _messageWorker;

  @override
  void initState() {
    super.initState();
    _profile = Get.find<ProfileController>();
    _messageWorker = ever<UiMessage?>(_profile.message, _showMessage);
  }

  @override
  void dispose() {
    _messageWorker.dispose();
    super.dispose();
  }

  void _showMessage(UiMessage? message) {
    if (message == null || !mounted) return;
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message.text)));
  }

  @override
  Widget build(BuildContext context) {
    final double side = contentSidePadding(context);
    return Obx(() {
      final ScreenStatus status = _profile.status.value;
      if (status == ScreenStatus.loading) return _loading(side);
      if (status == ScreenStatus.error) {
        return ErrorStateView(
          message: _profile.errorMessage.value,
          onRetry: _profile.loadProfile,
        );
      }
      return ListView(
        padding: EdgeInsets.fromLTRB(side, 16, side, 40),
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Profile', style: Theme.of(context).textTheme.headlineMedium),
              const Spacer(),
              TextButton(
                onPressed: _profile.logout,
                child: const Text('Logout'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _avatarSection(),
          const SizedBox(height: 20),
          _formCard(),
          if (kDebugMode) ...<Widget>[
            const SizedBox(height: 24),
            const DebugPanel(),
          ],
        ],
      );
    });
  }

  Widget _avatarSection() {
    return Center(
      child: Column(
        children: <Widget>[
          GestureDetector(
            onTap: _profile.showPhotoNotice,
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                AnimatedBuilder(
                  animation: _profile.fullNameController,
                  builder: (BuildContext context, Widget? child) {
                    final String name =
                        _profile.fullNameController.text.trim();
                    return ProfileAvatar(
                      imageUrl: _profile.avatarUrl.value,
                      name: name.isEmpty ? 'You' : name,
                      size: 96,
                    );
                  },
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.coral,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Placeholder avatar',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderWarm),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.plum.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 8),
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Obx(
            () => AppTextField(
              controller: _profile.fullNameController,
              label: 'Full name',
              hint: 'Your name',
              textInputAction: TextInputAction.next,
              errorText: _profile.fieldErrors['fullName'],
              autofillHints: const <String>[AutofillHints.name],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Obx(
                  () => AppDropdown(
                    label: 'Gender',
                    value: _profile.selectedGender.value,
                    items: kGenders,
                    onChanged: _profile.selectGender,
                    errorText: _profile.fieldErrors['gender'],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _ageField()),
            ],
          ),
          const SizedBox(height: 16),
          Obx(
            () => AppTextField(
              controller: _profile.cityController,
              label: 'City',
              hint: 'Where do you live?',
              textInputAction: TextInputAction.next,
              errorText: _profile.fieldErrors['city'],
              autofillHints: const <String>[AutofillHints.addressCity],
            ),
          ),
          const SizedBox(height: 16),
          Obx(
            () => AppTextField(
              controller: _profile.bioController,
              label: 'Short bio',
              hint: 'Tell people a little about you',
              maxLines: 3,
              errorText: _profile.fieldErrors['bio'],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Interests',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.plum,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kAllInterests.map((String interest) {
              return Obx(
                () => InterestChip(
                  label: interest,
                  selected: _profile.selectedInterests.contains(interest),
                  onTap: () => _profile.toggleInterest(interest),
                ),
              );
            }).toList(),
          ),
          Obx(() {
            final String? error = _profile.fieldErrors['interests'];
            if (error == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                error,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          Obx(
            () => AppButton(
              label: 'Save',
              loading: _profile.submitting.value,
              onPressed: _profile.saveProfile,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ageField() {
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Age (read only)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.plum,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            decoration: BoxDecoration(
              color: AppColors.plum.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderWarm),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 15,
                  color: AppColors.plumMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  '${_profile.age.value}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.plumMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _loading(double side) {
    return ListView(
      padding: EdgeInsets.fromLTRB(side, 16, side, 40),
      children: <Widget>[
        Row(
          children: const <Widget>[
            SkeletonBox(width: 110, height: 30, radius: 12),
            Spacer(),
            SkeletonBox(width: 60, height: 18, radius: 9),
          ],
        ),
        const SizedBox(height: 20),
        const Center(child: SkeletonBox(width: 96, height: 96, radius: 48)),
        const SizedBox(height: 24),
        const SkeletonBox(height: 380, radius: 24),
      ],
    );
  }
}
