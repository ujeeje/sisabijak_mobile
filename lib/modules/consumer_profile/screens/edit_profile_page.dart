import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../authentication/services/auth_service.dart';
import '../../../common/constants/api_endpoints.dart';
import '../../../common/constants/colors.dart';
import '../../../common/utils/tab_slide_route.dart';
import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../../common/widgets/merchant_bottom_nav.dart';
import '../../../common/widgets/user_profile_avatar.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../../landing/screens/home_merchant_page.dart';
import '../../merchant_product/screens/my_products_page.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../../order/screens/merchant_orders_page.dart';
import '../../order/screens/my_orders_page.dart';

class EditProfilePage extends StatefulWidget {
  final bool isMerchant;
  final bool isAdmin;

  const EditProfilePage({
    super.key,
    this.isMerchant = false,
    this.isAdmin = false,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  static const green = Color(0xFF405C40);
  static const darkGreen = Color(0xFF315438);
  static const paleGreen = Color(0xFFE8F0E5);
  static const _maxPhotoBytes = 5 * 1024 * 1024;
  static const _allowedPhotoExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
    'heif',
  };

  bool passwordTab = false;
  bool isSaving = false;
  bool isChangingPassword = false;
  bool hideOld = true;
  bool hideNew = true;
  bool hideConfirm = true;

  String _existingPhotoUrl = '';
  Uint8List? _selectedPhotoBytes;
  String? _selectedPhotoName;
  bool _removePhoto = false;

  late final TextEditingController username;
  final phone = TextEditingController();
  final oldPassword = TextEditingController();
  final newPassword = TextEditingController();
  final confirmPassword = TextEditingController();

  @override
  void initState() {
    super.initState();
    final currentUser = AuthService.instance.currentUser;
    username = TextEditingController(text: currentUser?.username ?? '');
    _existingPhotoUrl = currentUser?.profilePhotoUrl ?? '';
    loadProfile();
  }

  @override
  void dispose() {
    username.dispose();
    phone.dispose();
    oldPassword.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  dynamic decodeResponseBody(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  String responseMessage(dynamic decoded, String fallback) {
    if (decoded is! Map) return fallback;

    for (final key in ['message', 'detail', 'error']) {
      final value = decoded[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return _englishErrorMessage(value.toString(), fallback);
      }
    }

    final errors = decoded['errors'];
    if (errors is Map) {
      for (final error in errors.values) {
        if (error is List && error.isNotEmpty) {
          return _englishErrorMessage(error.first.toString(), fallback);
        }
        if (error != null) {
          return _englishErrorMessage(error.toString(), fallback);
        }
      }
    }
    return fallback;
  }

  String _englishErrorMessage(String message, String fallback) {
    const indonesianMarkers = [
      'gagal',
      'tidak',
      'belum',
      'harus',
      'wajib',
      'salah',
      'silakan',
      'masukkan',
      'kosong',
      'minimal',
      'kurang',
      'cocok',
      'sesuai',
      'terdaftar',
      'kata sandi',
      'nomor telepon',
    ];
    final normalizedMessage = message.trim();
    final lowercaseMessage = normalizedMessage.toLowerCase();

    if (normalizedMessage.isEmpty ||
        indonesianMarkers.any(lowercaseMessage.contains)) {
      return fallback;
    }

    return normalizedMessage;
  }

  String get _profileEndpoint => (widget.isMerchant || widget.isAdmin)
      ? ApiEndpoints.accountProfile
      : ApiEndpoints.profile;

  String get _updateProfileEndpoint => (widget.isMerchant || widget.isAdmin)
      ? ApiEndpoints.accountProfile
      : ApiEndpoints.consumerEditProfile;

  Future<void> _pickProfilePhoto() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowCompression: true,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        showMessage('Could not read the selected photo.');
        return;
      }
      if (bytes.length > _maxPhotoBytes) {
        showMessage('Profile photo must be 5 MB or smaller.');
        return;
      }
      final name = file.name.trim();
      final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
      if (ext.isNotEmpty && !_allowedPhotoExtensions.contains(ext)) {
        showMessage('Please choose a JPG, PNG, WebP, or HEIC image.');
        return;
      }
      if (!mounted) return;
      setState(() {
        _selectedPhotoBytes = bytes;
        _selectedPhotoName = name.isNotEmpty ? name : 'profile_photo.jpg';
        _removePhoto = false;
      });
    } catch (_) {
      showMessage('Could not open photo picker.');
    }
  }

  void _clearSelectedPhoto() {
    setState(() {
      _selectedPhotoBytes = null;
      _selectedPhotoName = null;
      if (_existingPhotoUrl.isNotEmpty) {
        _removePhoto = true;
      }
    });
  }

  Future<void> loadProfile() async {
    try {
      final response = await AuthService.instance.get(_profileEndpoint);

      if (response.statusCode < 200 || response.statusCode >= 300) return;

      final decoded = decodeResponseBody(response.body);
      if (decoded is! Map) return;

      final root = Map<String, dynamic>.from(decoded);
      final data =
          root['profile'] ??
          root['data'] ??
          root['consumer_profile'] ??
          root['user'];
      final profile = data is Map
          ? {...root, ...Map<String, dynamic>.from(data)}
          : root;

      if (!mounted) return;

      final loadedUsername = profile['username']?.toString().trim() ?? '';
      final loadedPhone = (profile['phone_number'] ?? profile['phone'] ?? '')
          .toString();
      final loadedPhoto = (profile['profile_photo_url'] ?? '')
          .toString()
          .trim();
      setState(() {
        if (loadedUsername.isNotEmpty) username.text = loadedUsername;
        phone.text = loadedPhone;
        if (loadedPhoto.isNotEmpty) {
          _existingPhotoUrl = loadedPhoto;
        }
      });
    } catch (_) {
      // Form tetap bisa digunakan jika data profil gagal dimuat.
    }
  }

  Future<void> saveProfile() async {
    if (username.text.trim().isEmpty) {
      showMessage('Username cannot be empty.');
      return;
    }

    setState(() => isSaving = true);

    try {
      final trimmedUsername = username.text.trim();
      final trimmedPhone = phone.text.trim();
      final response = _selectedPhotoBytes != null
          ? await AuthService.instance.postMultipart(
              _updateProfileEndpoint,
              fields: {
                'username': trimmedUsername,
                if (!widget.isAdmin) 'phone_number': trimmedPhone,
              },
              fileFieldName: 'profile_photo',
              fileBytes: _selectedPhotoBytes,
              filename: _selectedPhotoName,
            )
          : await AuthService.instance.post(
              _updateProfileEndpoint,
              body: {
                'username': trimmedUsername,
                if (!widget.isAdmin) 'phone_number': trimmedPhone,
                if (_removePhoto) 'remove_profile_photo': true,
              },
            );

      final decoded = decodeResponseBody(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        String updatedUsername = trimmedUsername;
        String? updatedPhotoUrl = _removePhoto ? '' : null;
        if (decoded is Map) {
          final profileMap = decoded['profile'];
          if (profileMap is Map) {
            if (profileMap['username']?.toString().trim().isNotEmpty == true) {
              updatedUsername = profileMap['username'].toString().trim();
            }
            if (profileMap.containsKey('profile_photo_url')) {
              updatedPhotoUrl = (profileMap['profile_photo_url'] ?? '')
                  .toString()
                  .trim();
            }
          }
        }
        await AuthService.instance.refreshCurrentUser(
          fallbackUsername: updatedUsername,
          fallbackProfilePhotoUrl: updatedPhotoUrl,
        );
        if (!mounted) return;
        showMessage('Profile saved successfully.');
        Navigator.pop(context, true);
      } else {
        showMessage(responseMessage(decoded, 'Could not update profile.'));
      }
    } catch (e) {
      showMessage('Could not save profile: $e');
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> changePassword() async {
    if (oldPassword.text.isEmpty ||
        newPassword.text.length < 8 ||
        newPassword.text != confirmPassword.text) {
      showMessage('Check your password and confirmation.');
      return;
    }

    setState(() => isChangingPassword = true);
    try {
      final response = await AuthService.instance.post(
        _updateProfileEndpoint,
        body: {
          'old_password': oldPassword.text,
          'new_password': newPassword.text,
          'confirm_password': confirmPassword.text,
        },
      );
      if (!mounted) return;
      final decoded = decodeResponseBody(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        await AuthService.instance.refreshCurrentUser();
        if (!mounted) return;
        oldPassword.clear();
        newPassword.clear();
        confirmPassword.clear();
        showMessage('Password changed successfully.');
      } else {
        showMessage(responseMessage(decoded, 'Could not change password.'));
      }
    } catch (error) {
      showMessage('Could not change password: $error');
    } finally {
      if (mounted) setState(() => isChangingPassword = false);
    }
  }

  void openConsumerTab(int index) {
    if (index == 3) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      return;
    }
    final page = widget.isMerchant
        ? switch (index) {
            0 => const HomeMerchantPage(),
            1 => const MyProductsPage(),
            2 => const MerchantOrdersPage(),
            _ => null,
          }
        : switch (index) {
            0 => const HomeConsumerPage(),
            1 => const CatalogPage(),
            2 => const MyOrdersPage(),
            _ => null,
          };
    if (page != null) {
      Navigator.pushAndRemoveUntil(
        context,
        buildBottomTabSlideRoute(page: page, fromIndex: 3, toIndex: index),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.figmaMintTopBar,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                      child: Text(
                        '← Back',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SisaBijakBrandMark(size: 30, borderRadius: 8),
                      SizedBox(width: 8),
                      Text(
                        'SisaBijak',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.figmaForestBrand,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Edit profile',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: darkGreen,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Update your phone number or password.',
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECEDEF),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Row(
                        children: [
                          tabButton(
                            'Profile information',
                            !passwordTab,
                            () => setState(() => passwordTab = false),
                          ),
                          tabButton(
                            'Password',
                            passwordTab,
                            () => setState(() => passwordTab = true),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: paleGreen,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: passwordTab ? passwordForm() : profileForm(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: widget.isAdmin
          ? null
          : widget.isMerchant
          ? MerchantBottomNav(currentIndex: 3, onTap: openConsumerTab)
          : ConsumerBottomNav(currentIndex: 3, onTap: openConsumerTab),
    );
  }

  Widget tabButton(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.all(3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? green : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : Colors.black,
            ),
          ),
        ),
      ),
    );
  }

  Widget profileForm() {
    final effectivePhotoUrl = _removePhoto ? '' : _existingPhotoUrl;
    final hasAnyPhoto =
        _selectedPhotoBytes != null || effectivePhotoUrl.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Profile information',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: darkGreen,
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Column(
            children: [
              InkWell(
                onTap: isSaving ? null : _pickProfilePhoto,
                customBorder: const CircleBorder(),
                child: UserProfileAvatar(
                  displayName: username.text.trim().isNotEmpty
                      ? username.text.trim()
                      : (AuthService.instance.currentUser?.username ?? 'User'),
                  photoUrl: effectivePhotoUrl,
                  previewBytes: _selectedPhotoBytes,
                  size: 84,
                  darkVariant: true,
                  showEditBadge: true,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: isSaving ? null : _pickProfilePhoto,
                    icon: const Icon(Icons.photo_library_outlined, size: 16),
                    label: Text(hasAnyPhoto ? 'Change photo' : 'Upload photo'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: darkGreen,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: darkGreen),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  if (hasAnyPhoto)
                    TextButton.icon(
                      onPressed: isSaving ? null : _clearSelectedPhoto,
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text('Remove photo'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.figmaDangerRed,
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              if (_selectedPhotoName != null) ...[
                const SizedBox(height: 4),
                Text(
                  _selectedPhotoName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF536653),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Current username: ${username.text}',
          style: const TextStyle(fontSize: 11, color: Color(0xFF536653)),
        ),
        if (!widget.isAdmin) ...[
          const SizedBox(height: 12),
          fieldLabel('Phone number (+62):'),
          textField(
            phone,
            'Example: 8123456789',
            keyboard: TextInputType.phone,
          ),
          const SizedBox(height: 7),
          const Text(
            'Enter digits after +62, e.g. 8123456789',
            style: TextStyle(fontSize: 9),
          ),
        ],
        const SizedBox(height: 13),
        fieldLabel('Username:'),
        textField(username, 'Enter your username'),
        const SizedBox(height: 16),
        primaryButton(
          isSaving ? 'Saving...' : 'Save profile',
          isSaving ? null : saveProfile,
        ),
      ],
    );
  }

  Widget passwordForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        fieldLabel('Old password:'),
        passwordField(
          oldPassword,
          'Enter your old password',
          hideOld,
          () => setState(() => hideOld = !hideOld),
        ),
        const SizedBox(height: 13),
        fieldLabel('New password:'),
        passwordField(
          newPassword,
          'Enter your new password',
          hideNew,
          () => setState(() => hideNew = !hideNew),
        ),
        const SizedBox(height: 9),
        const Text(
          '• Your password can’t be too similar to your other personal information.\n• Your password must contain at least 8 characters.\n• Your password can’t be a commonly used password.\n• Your password can’t be entirely numeric.',
          style: TextStyle(fontSize: 9, height: 1.4),
        ),
        const SizedBox(height: 13),
        fieldLabel('New password confirmation:'),
        passwordField(
          confirmPassword,
          'Re-enter your new password',
          hideConfirm,
          () => setState(() => hideConfirm = !hideConfirm),
        ),
        const SizedBox(height: 6),
        const Text(
          'Enter the same password again to confirm.',
          style: TextStyle(fontSize: 9, color: Color(0xFF536653)),
        ),
        const SizedBox(height: 13),
        primaryButton(
          isChangingPassword ? 'Changing password...' : 'Change password',
          isChangingPassword ? null : changePassword,
        ),
      ],
    );
  }

  Widget fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF253D29),
        ),
      ),
    );
  }

  Widget textField(
    TextEditingController controller,
    String hint, {
    TextInputType? keyboard,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      style: const TextStyle(fontSize: 13),
      decoration: inputDecoration(hint),
    );
  }

  Widget passwordField(
    TextEditingController controller,
    String hint,
    bool obscure,
    VoidCallback toggle,
  ) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(fontSize: 13),
      decoration: inputDecoration(hint).copyWith(
        prefixIcon: const Icon(Icons.lock_outline, size: 16),
        suffixIcon: IconButton(
          onPressed: toggle,
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 18,
          ),
        ),
      ),
    );
  }

  InputDecoration inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF879187)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF789178)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF789178)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
    );
  }

  Widget primaryButton(String label, VoidCallback? onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 43,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
