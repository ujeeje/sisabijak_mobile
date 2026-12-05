import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  static const green = Color(0xFF405C40);
  static const darkGreen = Color(0xFF315438);
  static const paleGreen = Color(0xFFE8F0E5);

  bool passwordTab = false;
  bool isSaving = false;
  bool isChangingPassword = false;
  bool hideOld = true;
  bool hideNew = true;
  bool hideConfirm = true;

  late final TextEditingController username;
  final phone = TextEditingController();
  final oldPassword = TextEditingController();
  final newPassword = TextEditingController();
  final confirmPassword = TextEditingController();

  @override
  void initState() {
    super.initState();
    username = TextEditingController(
      text: AuthService.instance.currentUser?.username ?? '',
    );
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
        .showSnackBar(SnackBar(content: Text(message)));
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
      if (value != null && value.toString().isNotEmpty) {
        return value.toString();
      }
    }

    final errors = decoded['errors'];
    if (errors is Map) {
      for (final error in errors.values) {
        if (error is List && error.isNotEmpty) return error.first.toString();
        if (error != null) return error.toString();
      }
    }
    return fallback;
  }

  Future<void> loadProfile() async {
    try {
      final response = await AuthService.instance.get(ApiEndpoints.profile);

      if (response.statusCode < 200 || response.statusCode >= 300) return;

      final decoded = decodeResponseBody(response.body);
      if (decoded is! Map) return;

      final root = Map<String, dynamic>.from(decoded);
      final data = root['profile'] ?? root['data'] ?? root['consumer_profile'];
      final profile = data is Map ? Map<String, dynamic>.from(data) : root;

      if (!mounted) return;

      final loadedUsername = profile['username']?.toString().trim() ?? '';
      if (loadedUsername.isNotEmpty) username.text = loadedUsername;
      phone.text = (profile['phone_number'] ?? profile['phone'] ?? '')
          .toString();
    } catch (_) {
      // Form tetap bisa digunakan jika data profil gagal dimuat.
    }
  }

  Future<void> saveProfile() async {
    if (username.text.trim().isEmpty) {
      showMessage('Username tidak boleh kosong.');
      return;
    }

    setState(() => isSaving = true);

    try {
      final response = await AuthService.instance.post(
        ApiEndpoints.consumerEditProfile,
        body: {
          'username': username.text.trim(),
          'phone_number': phone.text.trim(),
        },
      );

      final decoded = decodeResponseBody(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (!mounted) return;
        showMessage('Profil berhasil diperbarui.');
        Navigator.pop(context, true);
      } else {
        showMessage(responseMessage(decoded, 'Gagal memperbarui profil.'));
      }
    } catch (e) {
      showMessage('Gagal menyimpan profil: $e');
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> changePassword() async {
    if (oldPassword.text.isEmpty ||
        newPassword.text.length < 8 ||
        newPassword.text != confirmPassword.text) {
      showMessage('Periksa kembali password dan konfirmasinya.');
      return;
    }

    setState(() => isChangingPassword = true);
    try {
      final response = await AuthService.instance.post(
        ApiEndpoints.consumerEditProfile,
        body: {
          'old_password': oldPassword.text,
          'new_password': newPassword.text,
          'confirm_password': confirmPassword.text,
        },
      );
      if (!mounted) return;
      final decoded = decodeResponseBody(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        oldPassword.clear();
        newPassword.clear();
        confirmPassword.clear();
        showMessage('Kata sandi berhasil diperbarui.');
      } else {
        showMessage(responseMessage(decoded, 'Gagal mengubah kata sandi.'));
      }
    } catch (error) {
      showMessage('Gagal mengubah kata sandi: $error');
    } finally {
      if (mounted) setState(() => isChangingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text(
                      '‹ Back to Profile',
                      style: TextStyle(fontSize: 11, color: darkGreen),
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.eco, color: darkGreen),
                  const SizedBox(width: 6),
                  const Text(
                    'SisaBijak',
                    style: TextStyle(
                      color: darkGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 23),
              const Text(
                'Edit Profil',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: darkGreen,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Perbarui informasi akun Anda.',
                style: TextStyle(fontSize: 11),
              ),
              const SizedBox(height: 18),
              Container(
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFECEDEF),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Row(
                  children: [
                    tabButton(
                      'Informasi Profil',
                      !passwordTab,
                      () => setState(() => passwordTab = false),
                    ),
                    tabButton(
                      'Kata Sandi',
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
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget profileForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Informasi Profil',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: darkGreen,
          ),
        ),
        const SizedBox(height: 15),
        fieldLabel('Username:'),
        textField(username, 'Masukkan username'),
        const SizedBox(height: 15),
        fieldLabel('Nomor Telepon:'),
        textField(phone, 'Contoh: 8123456789', keyboard: TextInputType.phone),
        const SizedBox(height: 7),
        const Text(
          'Masukkan nomor telepon setelah kode negara jika diperlukan.',
          style: TextStyle(fontSize: 9),
        ),
        const SizedBox(height: 16),
        primaryButton(
          isSaving ? 'Menyimpan...' : 'Simpan Profil',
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
          'Masukkan kata sandi lama',
          hideOld,
          () => setState(() => hideOld = !hideOld),
        ),
        const SizedBox(height: 13),
        fieldLabel('New password:'),
        passwordField(
          newPassword,
          'Masukkan kata sandi baru',
          hideNew,
          () => setState(() => hideNew = !hideNew),
        ),
        const SizedBox(height: 9),
        const Text(
          'Password harus memiliki minimal 8 karakter.',
          style: TextStyle(fontSize: 9, height: 1.4),
        ),
        const SizedBox(height: 13),
        fieldLabel('New password confirmation:'),
        passwordField(
          confirmPassword,
          'Ulangi kata sandi baru',
          hideConfirm,
          () => setState(() => hideConfirm = !hideConfirm),
        ),
        const SizedBox(height: 13),
        primaryButton(
          isChangingPassword ? 'Memproses...' : 'Ubah Kata Sandi',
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
          fontSize: 11,
          fontWeight: FontWeight.bold,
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
      style: const TextStyle(fontSize: 11),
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
      style: const TextStyle(fontSize: 11),
      decoration: inputDecoration(hint).copyWith(
        prefixIcon: const Icon(Icons.lock_outline, size: 15),
        suffixIcon: IconButton(
          onPressed: toggle,
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 16,
          ),
        ),
      ),
    );
  }

  InputDecoration inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 10, color: Color(0xFF879187)),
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
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
