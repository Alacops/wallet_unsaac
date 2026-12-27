import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/app_profile.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/financial_health_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/identity_header.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/seed_color_selector.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/unsaac_logo.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_card.dart';

/// Abre la hoja modal de alta o edición. Si el usuario guarda, envía el evento
/// correcto al bloc: [MovementAdded] en alta, [MovementUpdated] en edición
/// (Sesión 6, Pasos 7 y 8). El formulario no conoce el bloc: devuelve un
/// [Movement] y la pantalla decide la intención.
Future<void> _openMovementForm(
  BuildContext context, {
  Movement? movement,
}) async {
  final bloc = context.read<MovementsBloc>();
  final result = await showModalBottomSheet<Movement>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => MovementFormSheet(movement: movement),
  );
  if (result == null) return;
  bloc.add(movement == null ? MovementAdded(result) : MovementUpdated(result));
}

/// Confirma antes de enviar un movimiento a la papelera (Sesión 6, Paso 10 ·
/// Reto 3). El borrado es lógico: se puede restaurar desde la papelera, así que
/// el diálogo lo aclara en vez de advertir que es irreversible.
Future<void> _confirmTrash(BuildContext context, Movement movement) async {
  final bloc = context.read<MovementsBloc>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Enviar a la papelera'),
      content: Text(
        'Se enviará «${movement.title}» a la papelera. '
        'Podrás restaurarlo después.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('trash_confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Enviar'),
        ),
      ],
    ),
  );
  if ((confirmed ?? false) && context.mounted) {
    bloc.add(MovementTrashed(movement.id));
  }
}

/// Pantalla principal de Wallet UNSAAC.
///
/// El flujo de movimientos lo gobierna [MovementsBloc]: la pantalla no calcula
/// saldos ni habla directamente con el repositorio, solo envía eventos y pinta
/// estados. Desde la Sesión 6 el alta y la edición usan una hoja modal
/// ([MovementFormSheet]) y el borrado es lógico (papelera, Reto 3).
class WalletHomePage extends StatelessWidget {
  const WalletHomePage({super.key, required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            const UnsaacLogo(size: 32),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                AppProfile.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                ),
              ),
            ),
          ],
        ),
        actions: const [
          _ProfileButton(),
          _TrashButton(),
          _ClearHistoryButton(),
          _ThemeModeButton(),
          SizedBox(width: 8),
        ],
      ),
      floatingActionButton: BlocBuilder<MovementsBloc, MovementsState>(
        buildWhen: (previous, current) =>
            (previous is MovementsReady) != (current is MovementsReady),
        builder: (context, state) {
          if (state is! MovementsReady) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            key: const Key('add_movement'),
            onPressed: () => _openMovementForm(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Nuevo'),
          );
        },
      ),
      body: BlocListener<MovementsBloc, MovementsState>(
        // Reto 3: solo reacciona a un error nuevo sobre una lista visible.
        listenWhen: (previous, current) =>
            current is MovementsReady &&
            current.errorMessage != null &&
            (previous is! MovementsReady ||
                previous.errorMessage != current.errorMessage),
        listener: (context, state) {
          final message = (state as MovementsReady).errorMessage!;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(message),
                action: SnackBarAction(
                  label: 'Reintentar',
                  onPressed: () => context.read<MovementsBloc>().add(
                    const MovementsStarted(),
                  ),
                ),
              ),
            );
        },
        child: BlocBuilder<MovementsBloc, MovementsState>(
          // Un cambio de solo-filtro o de solo-búsqueda no reconstruye toda la
          // pantalla: eso lo hace la sección de movimientos internamente.
          buildWhen: (previous, current) {
            if (previous is MovementsReady && current is MovementsReady) {
              return previous.summary != current.summary ||
                  previous.isSaving != current.isSaving ||
                  previous.errorMessage != current.errorMessage;
            }
            return true;
          },
          builder: (context, state) {
            return switch (state) {
              MovementsInitial() || MovementsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
              MovementsFailure(:final message) => _ErrorView(
                message: message,
                onRetry: () =>
                    context.read<MovementsBloc>().add(const MovementsStarted()),
              ),
              MovementsReady(:final summary, :final isSaving) => _SummaryView(
                summary: summary,
                isSaving: isSaving,
                firebaseStatus: firebaseStatus,
              ),
            };
          },
        ),
      ),
    );
  }
}

/// Botón del AppBar que recorre claro → oscuro → sistema. El icono y el
/// tooltip reflejan el modo actual.
class _ThemeModeButton extends StatelessWidget {
  const _ThemeModeButton();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, state) {
        final (IconData icon, String tooltip) = switch (state.mode) {
          ThemeMode.light => (
            Icons.light_mode_outlined,
            'Tema claro · tocar para oscuro',
          ),
          ThemeMode.dark => (
            Icons.dark_mode_outlined,
            'Tema oscuro · tocar para seguir al sistema',
          ),
          ThemeMode.system => (
            Icons.brightness_auto_outlined,
            'Según el sistema · tocar para claro',
          ),
        };
        return IconButton(
          tooltip: tooltip,
          icon: Icon(icon),
          onPressed: () => context.read<ThemeCubit>().toggle(),
        );
      },
    );
  }
}

/// Botón del AppBar que abre la papelera (Reto 3).
class _TrashButton extends StatelessWidget {
  const _TrashButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Papelera',
      icon: const Icon(Icons.delete_outline_rounded),
      onPressed: () => context.pushNamed(AppRoutes.trashName),
    );
  }
}

/// Botón del AppBar con la inicial del usuario (Reto 2). Al tocarlo abre un
/// formulario mínimo para editar el nombre para mostrar.
class _ProfileButton extends StatelessWidget {
  const _ProfileButton();

  Future<void> _editName(BuildContext context, AuthUser user) async {
    final bloc = context.read<AuthBloc>();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: user.displayName ?? ''),
    );
    final trimmed = name?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      bloc.add(AuthDisplayNameUpdated(trimmed));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) {
        final before = previous is AuthAuthenticated ? previous.user : null;
        final now = current is AuthAuthenticated ? current.user : null;
        return before != now;
      },
      builder: (context, state) {
        if (state is! AuthAuthenticated) return const SizedBox.shrink();
        final user = state.user;
        final label = (user.displayName?.trim().isNotEmpty ?? false)
            ? user.displayName!.trim()
            : user.email;
        final initial = label.isNotEmpty ? label[0].toUpperCase() : '?';
        final scheme = Theme.of(context).colorScheme;
        return IconButton(
          tooltip: 'Perfil: $label',
          onPressed: () => _editName(context, user),
          icon: CircleAvatar(
            radius: 14,
            backgroundColor: scheme.primaryContainer,
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Diálogo con estado propio para editar el nombre para mostrar (Reto 2).
///
/// Posee su [TextEditingController] y lo libera en [dispose], cuando el diálogo
/// ya está completamente desmontado. Así se evita el error de usar el
/// controller tras liberarlo mientras la animación de cierre aún está en curso.
class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar perfil'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Nombre para mostrar'),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// Botón del AppBar que vacía el historial tras confirmar. Envía
/// [MovementsCleared]; la decisión de borrar la toma el usuario en el diálogo.
class _ClearHistoryButton extends StatelessWidget {
  const _ClearHistoryButton();

  Future<void> _confirmAndClear(BuildContext context) async {
    final bloc = context.read<MovementsBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Vaciar historial'),
        content: const Text(
          '¿Seguro que quieres eliminar todos los movimientos? '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      bloc.add(const MovementsCleared());
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Vaciar historial',
      icon: const Icon(Icons.delete_sweep_outlined),
      onPressed: () => _confirmAndClear(context),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({
    required this.summary,
    required this.isSaving,
    required this.firebaseStatus,
  });

  final WalletSummary summary;
  final bool isSaving;
  final FirebaseStatus firebaseStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<PrivacyCubit, PrivacyState>(
      builder: (context, privacy) {
        return RefreshIndicator(
          onRefresh: () async {
            final bloc = context.read<MovementsBloc>();
            bloc.add(const MovementsStarted());
            await bloc.stream.firstWhere((state) => state is! MovementsLoading);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              const IdentityHeader(),
              const SizedBox(height: 16),
              Text(
                'Este es el resumen de tus finanzas en noviembre de 2026.',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              BalanceCard(
                summary: summary,
                hideBalance: privacy.hidden,
                onTogglePrivacy: () => context.read<PrivacyCubit>().toggle(),
              ),
              const SizedBox(height: 12),
              // Sesión 10 (novedad): salud financiera a partir de la tasa de
              // ahorro, calculada en el dominio. Respeta la privacidad del saldo.
              FinancialHealthCard(
                summary: summary,
                hideBalance: privacy.hidden,
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Últimos movimientos',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isSaving)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Guardando…',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      '${summary.movements.length} registros',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _MovementsSection(summary: summary, hideAmount: privacy.hidden),
              const SizedBox(height: 16),
              const SeedColorSelector(),
              const SizedBox(height: 20),
              // Sesión 7: tarjeta de clima (Open-Meteo), fuente independiente de
              // Firestore. Si el clima falla, el saldo y los movimientos siguen.
              const WeatherCard(),
              const SizedBox(height: 12),
              const ExchangeCard(),
              const SizedBox(height: 20),
              FirebaseStatusCard(status: firebaseStatus),
              const SizedBox(height: 20),
              const _AcademicFooter(),
            ],
          ),
        );
      },
    );
  }
}

/// Búsqueda (Reto 2), filtro por tipo (Reto 4) y lista de movimientos.
///
/// Es un [StatefulWidget] por el controlador del campo de búsqueda, que debe
/// sobrevivir a las reconstrucciones para no perder el foco ni el texto. La
/// lista se reconstruye con un [BlocBuilder] cuando cambia el resumen, el filtro
/// o la búsqueda, y usa `ListView.builder` con una `ValueKey` por fila.
class _MovementsSection extends StatefulWidget {
  const _MovementsSection({required this.summary, required this.hideAmount});

  final WalletSummary summary;
  final bool hideAmount;

  @override
  State<_MovementsSection> createState() => _MovementsSectionState();
}

class _MovementsSectionState extends State<_MovementsSection> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MovementsBloc, MovementsState>(
      buildWhen: (previous, current) => current is MovementsReady,
      builder: (context, state) {
        final filter = state is MovementsReady
            ? state.filter
            : MovementFilter.all;
        final visible = state is MovementsReady
            ? state.visibleMovements
            : widget.summary.movements;
        final hasFilter = state is MovementsReady && state.hasActiveFilter;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('movement_search'),
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar por título o categoría',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          context.read<MovementsBloc>().add(
                            const MovementsSearchChanged(''),
                          );
                          setState(() {});
                        },
                      ),
                isDense: true,
              ),
              onChanged: (value) {
                context.read<MovementsBloc>().add(
                  MovementsSearchChanged(value),
                );
                setState(() {});
              },
            ),
            const SizedBox(height: 12),
            SegmentedButton<MovementFilter>(
              segments: const [
                ButtonSegment(value: MovementFilter.all, label: Text('Todos')),
                ButtonSegment(
                  value: MovementFilter.income,
                  label: Text('Ingresos'),
                ),
                ButtonSegment(
                  value: MovementFilter.expense,
                  label: Text('Egresos'),
                ),
              ],
              selected: {filter},
              onSelectionChanged: (selection) => context
                  .read<MovementsBloc>()
                  .add(MovementsFilterChanged(selection.first)),
            ),
            const SizedBox(height: 12),
            if (widget.summary.isEmpty)
              const _EmptyMovements()
            else if (visible.isEmpty)
              _NoMovementsForFilter(filtered: hasFilter)
            else
              ListView.builder(
                key: const Key('movements_list'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: visible.length,
                itemBuilder: (context, index) {
                  final movement = visible[index];
                  return Padding(
                    key: ValueKey('movement_${movement.id}'),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MovementTile(
                      movement: movement,
                      hideAmount: widget.hideAmount,
                      onTap: () => context.pushNamed(
                        AppRoutes.movementDetailName,
                        pathParameters: {'id': movement.id},
                      ),
                      onEdit: () =>
                          _openMovementForm(context, movement: movement),
                      onDelete: () => _confirmTrash(context, movement),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

/// Vista de error con botón de reintento.
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: scheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Revisa la conexión y vuelve a intentarlo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pie con el contexto académico del proyecto (curso, docente y versión).
class _AcademicFooter extends StatelessWidget {
  const _AcademicFooter();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      children: [
        const UnsaacLogo(size: 36),
        const SizedBox(height: 8),
        Text(AppProfile.courseLine, style: style, textAlign: TextAlign.center),
        Text(
          'Docente: ${AppProfile.teacher}',
          style: style,
          textAlign: TextAlign.center,
        ),
        Text(AppProfile.unit, style: style, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(
          'Datos de demostración · ${AppProfile.appName} ${AppProfile.appVersion}',
          style: style?.copyWith(fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Mensaje cuando no hay movimientos para el filtro o la búsqueda activos
/// (Retos 2 y 4). Distinto del historial totalmente vacío.
class _NoMovementsForFilter extends StatelessWidget {
  const _NoMovementsForFilter({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(
              Icons.filter_alt_off_outlined,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                filtered
                    ? 'No hay movimientos que coincidan con la búsqueda.'
                    : 'No hay movimientos de este tipo.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMovements extends StatelessWidget {
  const _EmptyMovements();

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('empty_movements'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            const Text('Todavía no registraste movimientos.'),
            const SizedBox(height: 4),
            Text(
              'Toca «Nuevo» para registrar tu primer movimiento.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
