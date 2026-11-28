import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:photo_gallery/modules/auth/controllers/AuthController.dart';

/// نفس ألوان شاشة البداية حتى يكون الانتقال متناسقًا
class _C {
  static const top = Color(0xFF2A1B5C);
  static const bottom = Color(0xFF120B2E);
  static const accent = Color(0xFF9B7BFF);
  static const accentDeep = Color(0xFF6C47E8);
  static const field = Color(0x14FFFFFF); // أبيض شفاف 8%
  static const fieldBorder = Color(0x1FFFFFFF); // أبيض شفاف 12%
}

class LoginScreen extends StatelessWidget {
  LoginScreen({super.key});

  final AuthController controller = Get.find<AuthController>();

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _C.bottom,
      ),
      child: Scaffold(
        backgroundColor: _C.bottom,
        body: GestureDetector(
          // إغلاق الكيبورد عند الضغط خارج الحقول
          onTap: () => FocusScope.of(context).unfocus(),
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_C.top, _C.bottom],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // توهّج ناعم أعلى الشاشة
                Positioned(
                  top: -120,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 380,
                      height: 380,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            _C.accent.withOpacity(0.25),
                            _C.accent.withOpacity(0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 32,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          children: [
                            const _Header(),
                            const SizedBox(height: 36),
                            _LoginForm(controller: controller),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// الهيدر: نفس شعار شاشة البداية
// ======================================================
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFB79CFF), _C.accentDeep],
            ),
            boxShadow: [
              BoxShadow(
                color: _C.accent.withOpacity(0.4),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: const Icon(
            Icons.photo_library_rounded,
            size: 42,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'مرحبًا بعودتك',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'سجّل دخولك للوصول إلى صورك',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withOpacity(0.6),
          ),
        ),
      ],
    );
  }
}

// ======================================================
// النموذج
// ======================================================
class _LoginForm extends StatefulWidget {
  final AuthController controller;
  const _LoginForm({required this.controller});

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  bool _obscure = true;
  final _passFocus = FocusNode();

  @override
  void dispose() {
    _passFocus.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    widget.controller.login();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Input(
              controller: widget.controller.emailCtrl,
              label: 'البريد الإلكتروني',
              hint: 'name@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email, AutofillHints.username],
              ltr: true,
              onSubmitted: (_) => _passFocus.requestFocus(),
            ),
            const SizedBox(height: 16),
            _Input(
              controller: widget.controller.passCtrl,
              focusNode: _passFocus,
              label: 'كلمة المرور',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              obscure: _obscure,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              ltr: true,
              onSubmitted: (_) => _submit(),
              suffix: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.white.withOpacity(0.55),
                  size: 20,
                ),
                tooltip: _obscure ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
              ),
            ),
            const SizedBox(height: 28),

            // زر الدخول
            GetBuilder<AuthController>(
              builder: (controller) {
                final loading = controller.loading;
                return SizedBox(
                  height: 54,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        colors: loading
                            ? [
                                _C.accentDeep.withOpacity(0.5),
                                _C.accent.withOpacity(0.5),
                              ]
                            : const [_C.accentDeep, _C.accent],
                      ),
                      boxShadow: loading
                          ? []
                          : [
                              BoxShadow(
                                color: _C.accent.withOpacity(0.35),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                    ),
                    child: ElevatedButton(
                      onPressed: loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        disabledBackgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: loading
                            ? const SizedBox(
                                key: ValueKey('loading'),
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'تسجيل الدخول',
                                key: ValueKey('text'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// حقل إدخال
// ======================================================
class _Input extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final String? hint;
  final IconData icon;
  final bool obscure;
  final bool ltr;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  const _Input({
    required this.controller,
    required this.label,
    required this.icon,
    this.focusNode,
    this.hint,
    this.obscure = false,
    this.ltr = false,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.75),
            ),
          ),
        ),
        TextField(
          controller: controller,
          focusNode: focusNode,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          onSubmitted: onSubmitted,
          autocorrect: false,
          enableSuggestions: !obscure,
          // البريد وكلمة المرور تُكتب من اليسار حتى في الواجهة العربية
          textDirection: ltr ? TextDirection.ltr : null,
          cursorColor: _C.accent,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
            hintTextDirection: ltr ? TextDirection.ltr : null,
            prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.55), size: 20),
            suffixIcon: suffix,
            filled: true,
            fillColor: _C.field,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: border(_C.fieldBorder),
            enabledBorder: border(_C.fieldBorder),
            focusedBorder: border(_C.accent, 1.5),
          ),
        ),
      ],
    );
  }
}