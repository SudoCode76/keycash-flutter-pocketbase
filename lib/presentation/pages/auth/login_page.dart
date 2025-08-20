import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/glass_card.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/app_constants.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoginMode = true;
  final _nameController = TextEditingController();
  final _passwordConfirmController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() {
      _isLoginMode = !_isLoginMode;
    });
    // Limpiar errores al cambiar de modo
    context.read<AuthProvider>().clearError();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    bool success = false;

    if (_isLoginMode) {
      success = await authProvider.signIn(
        _emailController.text,
        _passwordController.text,
      );
    } else {
      success = await authProvider.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        passwordConfirm: _passwordConfirmController.text,
        name: _nameController.text,
      );
    }

    if (success && mounted) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Por favor ingresa tu email';
    }
    if (!value.contains('@') || !value.contains('.')) {
      return 'Por favor ingresa un email válido';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Por favor ingresa tu contraseña';
    }
    if (!_isLoginMode && value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }
    return null;
  }

  String? _validatePasswordConfirm(String? value) {
    if (!_isLoginMode) {
      if (value == null || value.isEmpty) {
        return 'Por favor confirma tu contraseña';
      }
      if (value != _passwordController.text) {
        return 'Las contraseñas no coinciden';
      }
    }
    return null;
  }

  String? _validateName(String? value) {
    if (!_isLoginMode) {
      if (value == null || value.isEmpty) {
        return 'Por favor ingresa tu nombre';
      }
      if (value.length < 2) {
        return 'El nombre debe tener al menos 2 caracteres';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spacingLarge),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo y título
                  _buildHeader(),

                  const SizedBox(height: AppConstants.spacingLarge * 2),

                  // Formulario
                  GlassCard(
                    child: _buildForm(),
                  ),

                  const SizedBox(height: AppConstants.spacingLarge),

                  // Botón para cambiar entre login y registro
                  _buildToggleModeButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        // Logo
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.3),
              width: 2,
            ),
          ),
          child: const Icon(
            Icons.account_balance_wallet_rounded,
            size: 40,
            color: AppColors.primary,
          ),
        ),

        const SizedBox(height: AppConstants.spacing),

        // Título
        Text(
          'KeyCash',
          style: AppTextStyles.headlineMedium.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: AppConstants.spacingSmall),

        // Subtítulo
        Text(
          _isLoginMode ? 'Inicia sesión en tu cuenta' : 'Crea tu cuenta',
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Título del formulario
              Text(
                _isLoginMode ? 'Iniciar Sesión' : 'Registrarse',
                style: AppTextStyles.titleLarge,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: AppConstants.spacingLarge),

              // Campo de nombre (solo en registro)
              if (!_isLoginMode) ...[
                CustomTextField(
                  label: 'Nombre completo',
                  hint: 'Ingresa tu nombre',
                  prefixIcon: Icons.person_outline,
                  controller: _nameController,
                  validator: _validateName,
                  keyboardType: TextInputType.name,
                ),
                const SizedBox(height: AppConstants.spacing),
              ],

              // Campo de email
              CustomTextField(
                label: 'Email',
                hint: 'ejemplo@correo.com',
                prefixIcon: Icons.email_outlined,
                controller: _emailController,
                validator: _validateEmail,
                keyboardType: TextInputType.emailAddress,
              ),

              const SizedBox(height: AppConstants.spacing),

              // Campo de contraseña
              CustomTextField(
                label: 'Contraseña',
                hint: 'Ingresa tu contraseña',
                prefixIcon: Icons.lock_outline,
                controller: _passwordController,
                validator: _validatePassword,
                isPassword: true,
              ),

              // Confirmar contraseña (solo en registro)
              if (!_isLoginMode) ...[
                const SizedBox(height: AppConstants.spacing),
                CustomTextField(
                  label: 'Confirmar contraseña',
                  hint: 'Confirma tu contraseña',
                  prefixIcon: Icons.lock_outline,
                  controller: _passwordConfirmController,
                  validator: _validatePasswordConfirm,
                  isPassword: true,
                ),
              ],

              const SizedBox(height: AppConstants.spacingLarge),

              // Mostrar error si existe
              if (authProvider.error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                    border: Border.all(
                      color: AppColors.error.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: AppConstants.spacingSmall),
                      Expanded(
                        child: Text(
                          authProvider.error!,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacing),
              ],

              // Botón principal
              CustomButton(
                text: _isLoginMode ? 'Iniciar Sesión' : 'Registrarse',
                onPressed: authProvider.isLoading ? null : _submitForm,
                isLoading: authProvider.isLoading,
                width: double.infinity,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildToggleModeButton() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _isLoginMode ? '¿No tienes cuenta?' : '¿Ya tienes cuenta?',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: AppConstants.spacingSmall),
        CustomButton(
          text: _isLoginMode ? 'Registrarse' : 'Iniciar Sesión',
          variant: ButtonVariant.text,
          onPressed: _toggleMode,
        ),
      ],
    );
  }
}