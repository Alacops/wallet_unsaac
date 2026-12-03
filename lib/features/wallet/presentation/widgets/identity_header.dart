import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/app_profile.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/unsaac_logo.dart';

/// Cabecera de identidad: escudo de la UNSAAC + saludo + datos del estudiante.
///
/// El saludo y el nombre se toman del usuario autenticado ([AuthBloc]), de modo
/// que al iniciar sesión cada usuario ve su propio nombre. El escudo oficial y
/// los datos del curso (código derivado del correo, curso y semestre) completan
/// el bloque. Si aún no hay nombre para mostrar, se usa el correo.
class IdentityHeader extends StatelessWidget {
  const IdentityHeader({super.key});

  /// Primer nombre para un saludo cercano ("Hola, Juan"). Prioriza el nombre
  /// para mostrar; si falta, usa la parte local del correo.
  static String _firstName(AuthUser? user) {
    final name = user?.displayName?.trim() ?? '';
    if (name.isNotEmpty) return name.split(RegExp(r'\s+')).first;
    final email = user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return AppProfile.firstName;
  }

  /// Nombre completo del usuario; si no definió uno, cae al correo.
  static String _fullName(AuthUser? user) {
    final name = user?.displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final email = user?.email ?? '';
    return email.isNotEmpty ? email : AppProfile.studentName;
  }

  /// Código del estudiante derivado de la parte local del correo institucional.
  static String _code(AuthUser? user) {
    final email = user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return AppProfile.studentCode;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return BlocBuilder<AuthBloc, AuthState>(
      // Solo reconstruye cuando cambia el usuario (no en cada estado de carga).
      buildWhen: (previous, current) {
        final before = previous is AuthAuthenticated ? previous.user : null;
        final now = current is AuthAuthenticated ? current.user : null;
        return before != now;
      },
      builder: (context, state) {
        final user = state is AuthAuthenticated ? state.user : null;
        final fullName = _fullName(user);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.primaryContainer.withValues(alpha: 0.55),
                scheme.surfaceContainerHighest.withValues(alpha: 0.30),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Escudo oficial sobre un disco claro para que resalte siempre.
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                ),
                child: const UnsaacLogo(size: 56),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hola, ${_firstName(user)}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _Chip(
                          icon: Icons.badge_outlined,
                          label: 'Código ${_code(user)}',
                        ),
                        _Chip(
                          icon: Icons.menu_book_outlined,
                          label: AppProfile.courseCode,
                        ),
                        _Chip(
                          icon: Icons.calendar_today_outlined,
                          label: AppProfile.semester,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Etiqueta compacta con icono para los metadatos académicos.
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
