import 'package:flutter/material.dart';

import '../../landing/screens/landing_guest_page.dart';

/// Exact color palette extracted from Figma "Login page web".
class AuthColors {
  AuthColors._();

  static const Color white = Color(0xFFFFFFFF);
  static const Color mintNav = Color(0x80EFF8EB); // #EFF8EB @ 50% opacity
  static const Color sageCard = Color(0xFFE6EFE3);
  static const Color forestHeading = Color(0xFF1F4D2B);
  static const Color pinePrimary = Color(0xFF385938);
  static const Color black = Color(0xFF000000);
  static const Color inkDark = Color(0xFF090D09);
  static const Color grayPlaceholder = Color(0xFFD9D9D9);
  static const Color lightText = Color(0xFFEEEEEE);
}

class AuthScreenScaffold extends StatelessWidget {
  final Widget child;
  final VoidCallback? onBackPressed;
  final String backLabel;

  const AuthScreenScaffold({
    super.key,
    required this.child,
    this.onBackPressed,
    this.backLabel = '← Back to Home',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(onBackPressed: onBackPressed, backLabel: backLabel),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 402),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthTopBar extends StatelessWidget {
  final VoidCallback? onBackPressed;
  final String backLabel;
  final bool isBackEnabled;

  const AuthTopBar({
    super.key,
    this.onBackPressed,
    this.backLabel = '← Back to Home',
    this.isBackEnabled = true,
  });

  void _handleBack(BuildContext context) {
    if (!isBackEnabled) return;
    if (onBackPressed != null) {
      onBackPressed!();
      return;
    }
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LandingGuestPage(skipSplash: true),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AuthColors.mintNav,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Tooltip(
            message: 'Back',
            child: InkWell(
              onTap: isBackEnabled ? () => _handleBack(context) : null,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Text(
                  backLabel,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AuthColors.black,
                  ),
                ),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(
                  'assets/images/tinysisabijaklogo.png',
                  width: 28,
                  height: 28,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.eco,
                    size: 24,
                    color: AuthColors.forestHeading,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'SisaBijak',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AuthColors.forestHeading,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AuthCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AuthCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AuthColors.sageCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AuthColors.black, width: 1.5),
      ),
      child: child,
    );
  }
}

class AuthTextField extends StatefulWidget {
  final String label;
  final String hintText;
  final TextEditingController controller;
  final IconData prefixIcon;
  final bool isPassword;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  const AuthTextField({
    super.key,
    required this.label,
    required this.hintText,
    required this.controller,
    required this.prefixIcon,
    this.isPassword = false,
    this.textInputAction,
    this.onSubmitted,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AuthColors.black,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.controller,
          obscureText: widget.isPassword ? _obscureText : false,
          textInputAction: widget.textInputAction,
          onSubmitted: widget.onSubmitted,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AuthColors.inkDark,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AuthColors.white,
            hintText: widget.hintText,
            hintStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AuthColors.pinePrimary,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            prefixIcon: Icon(
              widget.prefixIcon,
              size: 18,
              color: AuthColors.pinePrimary,
            ),
            suffixIcon: widget.isPassword
                ? IconButton(
                    onPressed: () {
                      setState(() => _obscureText = !_obscureText);
                    },
                    icon: Icon(
                      _obscureText
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: AuthColors.pinePrimary,
                    ),
                  )
                : null,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: AuthColors.pinePrimary,
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: AuthColors.forestHeading,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AuthColors.pinePrimary,
          disabledBackgroundColor: AuthColors.pinePrimary,
          foregroundColor: AuthColors.white,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AuthColors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.white,
                ),
              ),
      ),
    );
  }
}

class AuthSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const AuthSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AuthColors.white,
          foregroundColor: AuthColors.inkDark,
          elevation: 0,
          side: const BorderSide(color: AuthColors.pinePrimary, width: 1.5),
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AuthColors.inkDark,
          ),
        ),
      ),
    );
  }
}
