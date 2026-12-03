import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final AuthService _authService = AuthService();

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  bool _isLoading = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOGIN
  // ============================================================

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty) {
      _showMessage('Email wajib diisi.');
      return;
    }

    if (password.isEmpty) {
      _showMessage('Password wajib diisi.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // ========================================================
      // FIREBASE AUTHENTICATION
      // ========================================================

      await _authService.login(
        email: email,
        password: password,
      );

      final User? user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Akun tidak ditemukan.',
        );
      }

      // ========================================================
      // AMBIL PROFILE DARI FIRESTORE
      // ========================================================

      final DocumentSnapshot<
          Map<String, dynamic>> userSnapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

      if (!userSnapshot.exists) {
        await FirebaseAuth.instance.signOut();

        throw FirebaseAuthException(
          code: 'profile-not-found',
          message:
              'Data profile akun belum ditemukan.',
        );
      }

      final Map<String, dynamic> data =
          userSnapshot.data() ?? {};

      final String role =
          (data['role'] ?? 'citizen')
              .toString()
              .trim()
              .toLowerCase();

      final String status =
          (data['status'] ?? 'active')
              .toString()
              .trim()
              .toLowerCase();

      final String institutionId =
          (data['institutionId'] ?? '')
              .toString()
              .trim();

      final String institutionName =
          (data['institutionName'] ?? '')
              .toString()
              .trim();

      // ========================================================
      // DEBUG
      // ========================================================
      //
      // Saat login, lihat terminal:
      //
      // ROLE:
      // STATUS:
      // INSTITUTION ID:
      // INSTITUTION NAME:
      //
      // ========================================================

      debugPrint('========================================');
      debugPrint('RUANGWARGA LOGIN');
      debugPrint('UID              : ${user.uid}');
      debugPrint('EMAIL            : ${user.email}');
      debugPrint('ROLE             : $role');
      debugPrint('STATUS           : $status');
      debugPrint('INSTITUTION ID   : $institutionId');
      debugPrint('INSTITUTION NAME : $institutionName');
      debugPrint('========================================');

      // ========================================================
      // VALIDASI STATUS AKUN
      // ========================================================

      if (status == 'pending') {
        await FirebaseAuth.instance.signOut();

        throw FirebaseAuthException(
          code: 'account-pending',
          message:
              'Akun kamu masih menunggu verifikasi.',
        );
      }

      if (status == 'inactive' ||
          status == 'rejected' ||
          status == 'suspended') {
        await FirebaseAuth.instance.signOut();

        throw FirebaseAuthException(
          code: 'account-inactive',
          message:
              'Akun kamu tidak aktif. Hubungi administrator.',
        );
      }

      if (!mounted) return;

      _showMessage(
        'Login berhasil. Mengarahkan ke dashboard...',
      );

      // ========================================================
      // PENTING
      // ========================================================
      //
      // Tidak menggunakan Navigator di sini.
      //
      // AuthGate pada main.dart akan membaca:
      //
      // role
      // status
      // institutionId
      // institutionName
      //
      // lalu menentukan dashboard yang sesuai.
      //
      // ========================================================

    } on FirebaseAuthException catch (e) {
      String message = 'Login gagal.';

      switch (e.code) {
        case 'invalid-credential':
          message = 'Email atau password salah.';
          break;

        case 'user-not-found':
          message = 'Akun tidak ditemukan.';
          break;

        case 'wrong-password':
          message = 'Password salah.';
          break;

        case 'invalid-email':
          message = 'Format email tidak valid.';
          break;

        case 'user-disabled':
          message = 'Akun telah dinonaktifkan.';
          break;

        case 'too-many-requests':
          message =
              'Terlalu banyak percobaan. Coba lagi nanti.';
          break;

        case 'profile-not-found':
          message =
              'Data profile akun belum ditemukan di Firestore.';
          break;

        case 'account-pending':
          message =
              'Akun masih menunggu verifikasi administrator.';
          break;

        case 'account-inactive':
          message =
              'Akun tidak aktif. Hubungi administrator.';
          break;

        default:
          message =
              e.message ?? 'Login gagal.';
      }

      _showMessage(message);
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');

      _showMessage(
        'Terjadi kesalahan saat login.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // RESET PASSWORD
  // ============================================================

  Future<void> _resetPassword() async {
    final email =
        _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage(
        'Masukkan email terlebih dahulu.',
      );
      return;
    }

    try {
      await _authService.resetPassword(email);

      if (!mounted) return;

      _showMessage(
        'Link reset password telah dikirim ke email.',
      );
    } on FirebaseAuthException catch (e) {
      _showMessage(
        e.message ??
            'Gagal mengirim reset password.',
      );
    } catch (e) {
      _showMessage(
        'Terjadi kesalahan.',
      );
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F7FA),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF0F172A),
        ),
        title: const Text(
          'Login',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Column(
            children: [
              const SizedBox(height: 20),

              // ==================================================
              // LOGO
              // ==================================================

              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius:
                      BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.people_alt_outlined,
                  color: Colors.white,
                  size: 42,
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Selamat Datang',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Login ke akun RuangWarga kamu.',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 35),

              // ==================================================
              // EMAIL
              // ==================================================

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Email',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: _emailController,
                keyboardType:
                    TextInputType.emailAddress,
                textInputAction:
                    TextInputAction.next,
                decoration: InputDecoration(
                  hintText: 'Masukkan email',
                  prefixIcon: const Icon(
                    Icons.email_outlined,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // ==================================================
              // PASSWORD
              // ==================================================

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Password',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: _passwordController,
                obscureText: _hidePassword,
                textInputAction:
                    TextInputAction.done,
                onSubmitted: (_) => _login(),
                decoration: InputDecoration(
                  hintText: 'Masukkan password',
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                  ),
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _hidePassword =
                            !_hidePassword;
                      });
                    },
                    icon: Icon(
                      _hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // ==================================================
              // FORGOT PASSWORD
              // ==================================================

              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed:
                      _isLoading
                          ? null
                          : _resetPassword,
                  child: const Text(
                    'Lupa password?',
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ==================================================
              // LOGIN BUTTON
              // ==================================================

              SizedBox(
                width: double.infinity,
                height: 54,

                child: ElevatedButton(
                  onPressed:
                      _isLoading
                          ? null
                          : _login,

                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(0xFF2563EB),
                    foregroundColor:
                        Colors.white,
                    elevation: 0,
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(14),
                    ),
                  ),

                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child:
                              CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'Login',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),

              // ==================================================
              // REGISTER
              // ==================================================

              Row(
                mainAxisAlignment:
                    MainAxisAlignment.center,

                children: [
                  const Text(
                    'Belum punya akun?',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                    ),
                  ),

                  TextButton(
                    onPressed:
                        _isLoading
                            ? null
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (_) =>
                                            const RegisterPage(),
                                  ),
                                );
                              },

                    child: const Text(
                      'Daftar',
                      style: TextStyle(
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}