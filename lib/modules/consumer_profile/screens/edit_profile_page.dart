import 'package:flutter/material.dart';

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
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void saveProfile() {
    if (username.text.trim().isEmpty) {
      showMessage('Username tidak boleh kosong.');
      return;
    }

    showMessage(
      'Validasi berhasil. Penyimpanan perlu dihubungkan ke API Django.',
    );
  }

  void changePassword() {
    if (oldPassword.text.isEmpty ||
        newPassword.text.length < 8 ||
        newPassword.text != confirmPassword.text) {
      showMessage('Periksa kembali password dan konfirmasinya.');
      return;
    }

    showMessage(
      'Validasi berhasil. Perubahan password perlu dihubungkan ke API Django.',
    );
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
                      '‹ Back to Home',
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
                'Perbarui nomor telepon atau kata sandi akun Anda.',
                style: TextStyle(fontSize: 11),
              ),

              const SizedBox(height: 18),

              // TAB SELECTOR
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

              // FORM CARD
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
    final currentUsername = AuthService.instance.currentUser?.username ?? '-';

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

        const SizedBox(height: 13),

        Text(
          'Username saat ini: $currentUsername',
          style: const TextStyle(fontSize: 10),
        ),

        const SizedBox(height: 15),

        fieldLabel('Nomor Telepon (+62):'),

        textField(phone, 'Contoh: 8123456789', keyboard: TextInputType.phone),

        const SizedBox(height: 7),

        const Text(
          'Masukkan nomor setelah +62, contoh: 8123456789',
          style: TextStyle(fontSize: 9),
        ),

        const SizedBox(height: 15),

        fieldLabel('Username:'),

        textField(username, 'Masukkan username'),

        const SizedBox(height: 16),

        primaryButton('Simpan Profil', saveProfile),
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
          '• Your password can’t be too similar to your other personal information.\n'
          '• Your password must contain at least 8 characters.\n'
          '• Your password can’t be a commonly used password.\n'
          '• Your password can’t be entirely numeric.',
          style: TextStyle(fontSize: 9, height: 1.4, color: Color(0xFF526452)),
        ),

        const SizedBox(height: 13),

        fieldLabel('New password confirmation:'),

        passwordField(
          confirmPassword,
          'Ulangi kata sandi baru',
          hideConfirm,
          () => setState(() => hideConfirm = !hideConfirm),
        ),

        const SizedBox(height: 8),

        const Text(
          'Enter the same password as before, for verification.',
          style: TextStyle(fontSize: 9),
        ),

        const SizedBox(height: 13),

        primaryButton('Ubah Kata Sandi', changePassword),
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

  Widget primaryButton(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 43,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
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
