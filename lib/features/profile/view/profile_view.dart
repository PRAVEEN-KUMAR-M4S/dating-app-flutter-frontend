import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/state/screen_status.dart';
import '../../../core/state/ui_message.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/layout.dart';
import '../../../core/validators/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/interest_chip.dart';
import '../../../core/widgets/profile_photo.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../controller/profile_controller.dart';

/// Screen 3: Profile (view mode and edit mode).
class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  late final ProfileController _profile;
  late final Worker _messageWorker;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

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

  void _saveProfile() {
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;
    _profile.saveProfile();
  }

  void _showMessage(UiMessage? message) {
    if (message == null || !mounted) return;
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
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
      return _profile.editing.value ? _editView(side) : _savedView(side);
    });
  }

  // ------------------------------------------------------------
  // VIEW MODE
  // ------------------------------------------------------------

  Widget _savedView(double side) {
    final String name = _profile.fullNameController.text.trim();
    final String displayName = name.isEmpty ? 'You' : name;
    final int age = _profile.age.value;
    final String heading = age > 0 ? '$displayName, $age' : displayName;
    final String city = _profile.cityController.text.trim();
    final String gender = _profile.selectedGender.value.trim();
    final String detail = <String>[
      city,
      gender,
    ].where((String part) => part.isNotEmpty).join(' · ');
    final String bio = _profile.bioController.text.trim();
    final List<String> interests = _profile.selectedInterests.toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(side, 16, side, 40),
      children: <Widget>[
        Row(
          children: <Widget>[
            Text('Profile', style: Theme.of(context).textTheme.headlineMedium),
            const Spacer(),
            _editPillButton(),
          ],
        ),
        const SizedBox(height: 16),
        _heroCard(displayName: displayName, heading: heading, detail: detail),
        const SizedBox(height: 16),
        _infoCard(
          title: 'About me',
          child: Text(
            bio.isEmpty
                ? 'Add a short bio so matches can get to know you.'
                : bio,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w500,
              color: AppColors.plum,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _infoCard(
          title: 'Interests',
          child: interests.isEmpty
              ? const Text(
                  'Add a few interests to show on your profile.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.plumMuted,
                  ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: interests
                      .map(
                        (String interest) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.coralSoft.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppColors.coral.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            interest,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.coralDark,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 20),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'ACCOUNT',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppColors.plumMuted,
            ),
          ),
        ),
        _accountCard(),
      ],
    );
  }

  Widget _editPillButton() {
    return Material(
      color: AppColors.coralSoft,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: _profile.startEditing,
        borderRadius: BorderRadius.circular(999),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.edit_outlined, size: 14, color: AppColors.coralDark),
              SizedBox(width: 6),
              Text(
                'Edit',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.coralDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroCard({
    required String displayName,
    required String heading,
    required String detail,
  }) {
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
        children: <Widget>[
          ProfileAvatar(
            imageUrl: _profile.avatarUrl.value,
            name: displayName,
            size: 96,
            borderColor: AppColors.coralSoft,
          ),
          const SizedBox(height: 12),
          Text(
            heading,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.plum,
            ),
          ),
          if (detail.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.location_on_rounded,
                  size: 15,
                  color: AppColors.coral,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    detail,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.plumMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: _profile.startEditing,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.plum,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Edit profile'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderWarm),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.plum.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppColors.plumMuted,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }

  Widget _accountCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderWarm),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.plum.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.white,
          child: Column(
            children: <Widget>[
              _accountRow(
                icon: Icons.logout_rounded,
                label: 'Log out',
                color: AppColors.coralDark,
                iconColor: AppColors.coralDark,
                onTap: _profile.logout,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accountRow({
    required IconData icon,
    required String label,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.plumMuted,
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // EDIT MODE
  // ------------------------------------------------------------

  Widget _editView(double side) {
    return ListView(
      padding: EdgeInsets.fromLTRB(side, 16, side, 40),
      children: <Widget>[
        Row(
          children: <Widget>[
            SizedBox(
              width: 88,
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _profile.cancelEditing,
                  icon: const Icon(Icons.chevron_left_rounded, size: 22),
                  label: const Text('Cancel'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.plum,
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const Expanded(
              child: Text(
                'Edit Profile',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AppColors.plum,
                ),
              ),
            ),
            const SizedBox(width: 88),
          ],
        ),
        const SizedBox(height: 8),
        _avatarSection(),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: _formCard(),
        ),
      ],
    );
  }

  Widget _avatarSection() {
    final bool uploading = _profile.uploadingPhoto.value;
    final bool saving = _profile.submitting.value;
    final String pendingPath = _profile.pendingPhotoPath.value;
    final String hint = uploading
        ? 'Uploading photo...'
        : pendingPath.isNotEmpty
        ? 'Photo will upload when you save'
        : 'Tap icon to update photo';
    return Center(
      child: Column(
        children: <Widget>[
          GestureDetector(
            onTap: uploading || saving ? null : _profile.pickPhoto,
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                AnimatedBuilder(
                  animation: _profile.fullNameController,
                  builder: (BuildContext context, Widget? child) {
                    final String name = _profile.fullNameController.text.trim();
                    return ProfileAvatar(
                      imageUrl: pendingPath.isEmpty
                          ? _profile.avatarUrl.value
                          : '',
                      localFilePath: pendingPath,
                      name: name.isEmpty ? 'You' : name,
                      size: 96,
                      borderColor: AppColors.coralSoft,
                    );
                  },
                ),
                if (uploading)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (!uploading)
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.coral,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.photo_camera_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            hint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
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
          AppTextField(
            controller: _profile.fullNameController,
            label: 'Full name',
            hint: 'Your name',
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.name],
            validator: Validators.fullName,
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
          AppTextField(
            controller: _profile.cityController,
            label: 'City',
            hint: 'Where do you live?',
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.addressCity],
            validator: Validators.city,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _profile.bioController,
            label: 'Short bio',
            hint: 'Tell people a little about you',
            maxLines: 3,
            validator: Validators.bio,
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
              label: 'Save changes',
              loading: _profile.submitting.value,
              onPressed: _saveProfile,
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
            'Age (read-only)',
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
