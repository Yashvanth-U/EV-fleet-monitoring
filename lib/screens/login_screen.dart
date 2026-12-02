import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_role.dart';
import '../services/session_service.dart';

class LoginScreen extends StatefulWidget {
  static const String routeName = '/login';

  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  UserRole _selectedRole = UserRole.user;

  bool _obscurePassword = true;
  bool _isLoading = false;

  // ============================================================
  // FIREBASE ACCOUNT EMAILS
  // ============================================================

  static const String _userEmail = 'user@gmail.com';
  static const String _ownerEmail = 'owner@gmail.com';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF172236),
      ),
    );
  }

  // ============================================================
  // LOGIN
  // ============================================================

  Future<void> _login() async {
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text.trim();

    // ----------------------------------------------------------
    // BASIC VALIDATION
    // ----------------------------------------------------------

    if (email.isEmpty) {
      _showMessage('Please enter your email.');
      return;
    }

    if (!email.contains('@')) {
      _showMessage('Please enter a valid email address.');
      return;
    }

    if (password.isEmpty) {
      _showMessage('Please enter your password.');
      return;
    }

    // ----------------------------------------------------------
    // ROLE CHECK BEFORE FIREBASE LOGIN
    // ----------------------------------------------------------

    if (_selectedRole == UserRole.user && email != _userEmail) {
      _showMessage('Please use the EV User Firebase account.');
      return;
    }

    if (_selectedRole == UserRole.fleetOwner && email != _ownerEmail) {
      _showMessage('Please use the Fleet Owner Firebase account.');
      return;
    }

    // ----------------------------------------------------------
    // LOGIN START
    // ----------------------------------------------------------

    setState(() {
      _isLoading = true;
    });

    try {
      // --------------------------------------------------------
      // FIREBASE AUTHENTICATION
      // --------------------------------------------------------

      final UserCredential credential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      // --------------------------------------------------------
      // VERIFY FIREBASE USER
      // --------------------------------------------------------

      final User? firebaseUser = credential.user;

      if (firebaseUser == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }

        _showMessage('Firebase login failed.');
        return;
      }

      // --------------------------------------------------------
      // DEBUG INFORMATION
      // --------------------------------------------------------

      debugPrint('==========================================');
      debugPrint('       FIREBASE LOGIN SUCCESS');
      debugPrint('==========================================');
      debugPrint('Email: ${firebaseUser.email}');
      debugPrint('UID: ${firebaseUser.uid}');
      debugPrint('Role: $_selectedRole');
      debugPrint('==========================================');

      // --------------------------------------------------------
      // CREATE APPLICATION SESSION
      // --------------------------------------------------------

      SessionService.instance.login(role: _selectedRole, email: email);

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      // --------------------------------------------------------
      // NAVIGATION
      // --------------------------------------------------------

      if (_selectedRole == UserRole.user) {
        Navigator.of(context).pushReplacementNamed('/user-dashboard');
      } else {
        Navigator.of(context).pushReplacementNamed('/dashboard');
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      String message;

      switch (e.code) {
        case 'user-not-found':
          message = 'Firebase account not found. Please check your email.';
          break;

        case 'wrong-password':
          message = 'Incorrect password. Please try again.';
          break;

        case 'invalid-credential':
          message = 'Invalid email or password.';
          break;

        case 'invalid-email':
          message = 'Invalid email address.';
          break;

        case 'user-disabled':
          message = 'This Firebase account has been disabled.';
          break;

        case 'too-many-requests':
          message = 'Too many login attempts. Please try again later.';
          break;

        case 'network-request-failed':
          message = 'Network error. Please check your internet connection.';
          break;

        case 'operation-not-allowed':
          message = 'Email/Password authentication is not enabled in Firebase.';
          break;

        default:
          message = 'Firebase login failed: ${e.message ?? e.code}';
      }

      debugPrint('Firebase Authentication Error: ${e.code}');

      _showMessage(message);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      debugPrint('Login Error: $e');

      _showMessage('Login error. Please try again.');
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07111F),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),

              child: Row(
                children: [
                  if (MediaQuery.of(context).size.width >= 850)
                    Expanded(child: _buildLeftPanel()),

                  if (MediaQuery.of(context).size.width >= 850)
                    const SizedBox(width: 60),

                  Expanded(child: _buildLoginCard()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // LEFT PANEL
  // ============================================================

  Widget _buildLeftPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Container(
          width: 76,
          height: 76,

          decoration: BoxDecoration(
            color: const Color(0xFF00D6B4),
            borderRadius: BorderRadius.circular(20),
          ),

          child: const Icon(
            Icons.electric_car_rounded,
            size: 42,
            color: Color(0xFF07111F),
          ),
        ),

        const SizedBox(height: 28),

        const Text(
          'EV Fleet\nMonitoring',
          style: TextStyle(
            color: Colors.white,
            fontSize: 44,
            height: 1.1,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 18),

        const Text(
          'AI-Driven IoT-Based Fleet Monitoring & '
          'Battery Management System',
          style: TextStyle(color: Colors.white60, fontSize: 17, height: 1.5),
        ),

        const SizedBox(height: 32),

        _featureRow(
          Icons.battery_charging_full_rounded,
          'Real-time battery monitoring',
        ),

        const SizedBox(height: 14),

        _featureRow(Icons.location_on_rounded, 'Live vehicle tracking'),

        const SizedBox(height: 14),

        _featureRow(
          Icons.thermostat_rounded,
          'Temperature and load monitoring',
        ),

        const SizedBox(height: 14),

        _featureRow(Icons.alt_route_rounded, 'Smart route optimization'),
      ],
    );
  }

  // ============================================================
  // FEATURE ROW
  // ============================================================

  Widget _featureRow(IconData icon, String text) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,

          decoration: BoxDecoration(
            color: const Color(0xFF00D6B4).withValues(alpha: 0.12),

            borderRadius: BorderRadius.circular(10),
          ),

          child: Icon(icon, color: const Color(0xFF00D6B4), size: 21),
        ),

        const SizedBox(width: 13),

        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // LOGIN CARD
  // ============================================================

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(30),

      decoration: BoxDecoration(
        color: const Color(0xFF101B2B),

        borderRadius: BorderRadius.circular(24),

        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Welcome Back',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Sign in to continue to EV Fleet Monitoring',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),

          const SizedBox(height: 30),

          // ====================================================
          // ROLE
          // ====================================================
          const Text(
            'Login As',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _roleCard(
                  role: UserRole.user,
                  icon: Icons.person_rounded,
                  title: 'EV User',
                  subtitle: 'My vehicle',
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _roleCard(
                  role: UserRole.fleetOwner,
                  icon: Icons.business_center_rounded,
                  title: 'Fleet Owner',
                  subtitle: 'Entire fleet',
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          // ====================================================
          // EMAIL
          // ====================================================
          const Text(
            'Email Address',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: _emailController,

            keyboardType: TextInputType.emailAddress,

            style: const TextStyle(color: Colors.white),

            decoration: _inputDecoration(
              hint: 'Enter your email',
              icon: Icons.email_outlined,
            ),
          ),

          const SizedBox(height: 20),

          // ====================================================
          // PASSWORD
          // ====================================================
          const Text(
            'Password',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: _passwordController,

            obscureText: _obscurePassword,

            style: const TextStyle(color: Colors.white),

            onSubmitted: (_) => _login(),

            decoration:
                _inputDecoration(
                  hint: 'Enter your password',
                  icon: Icons.lock_outline_rounded,
                ).copyWith(
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },

                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: Colors.white54,
                    ),
                  ),
                ),
          ),

          const SizedBox(height: 28),

          // ====================================================
          // LOGIN BUTTON
          // ====================================================
          SizedBox(
            width: double.infinity,
            height: 52,

            child: ElevatedButton(
              onPressed: _isLoading ? null : _login,

              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00D6B4),

                foregroundColor: const Color(0xFF07111F),

                disabledBackgroundColor: const Color(
                  0xFF00D6B4,
                ).withValues(alpha: 0.45),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),

              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,

                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Color(0xFF07111F),
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        Text(
                          'LOGIN',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),

                        SizedBox(width: 10),

                        Icon(Icons.arrow_forward_rounded, size: 20),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 20),

          // ====================================================
          // ACCESS INFORMATION
          // ====================================================
          Center(
            child: Text(
              _selectedRole == UserRole.user
                  ? 'EV User • Access to assigned vehicle only'
                  : 'Fleet Owner • Full fleet management access',

              textAlign: TextAlign.center,

              style: const TextStyle(color: Color(0xFF00D6B4), fontSize: 12),
            ),
          ),

          const SizedBox(height: 12),

          Center(
            child: Text(
              'Secured with Firebase Authentication',

              textAlign: TextAlign.center,

              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.32),
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ROLE CARD
  // ============================================================

  Widget _roleCard({
    required UserRole role,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _selectedRole == role;

    return InkWell(
      borderRadius: BorderRadius.circular(14),

      onTap: () {
        setState(() {
          _selectedRole = role;

          // Clear previous credentials
          // when role changes.
          _emailController.clear();
          _passwordController.clear();
        });
      },

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),

        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF00D6B4).withValues(alpha: 0.12)
              : const Color(0xFF172236),

          borderRadius: BorderRadius.circular(14),

          border: Border.all(
            color: selected
                ? const Color(0xFF00D6B4)
                : Colors.white.withValues(alpha: 0.07),

            width: selected ? 1.5 : 1,
          ),
        ),

        child: Column(
          children: [
            Icon(
              icon,
              color: selected ? const Color(0xFF00D6B4) : Colors.white54,
              size: 29,
            ),

            const SizedBox(height: 9),

            Text(
              title,

              style: TextStyle(
                color: selected ? Colors.white : Colors.white70,

                fontSize: 14,

                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 3),

            Text(
              subtitle,

              style: TextStyle(
                color: selected ? const Color(0xFF00D6B4) : Colors.white38,

                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // INPUT DECORATION
  // ============================================================

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,

      hintStyle: const TextStyle(color: Colors.white30),

      prefixIcon: Icon(icon, color: const Color(0xFF00D6B4)),

      filled: true,

      fillColor: const Color(0xFF172236),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),

        borderSide: BorderSide.none,
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),

        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.07)),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),

        borderSide: const BorderSide(color: Color(0xFF00D6B4), width: 1.5),
      ),

      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    );
  }
}
