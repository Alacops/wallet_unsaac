import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';

/// Estados que el [MovementsBloc] puede emitir.
///
/// La jerarquía es sellada y exclusiva: en un instante el bloc está en una de
/// estas cuatro situaciones, nunca en dos. Cada subtipo lleva solo los datos
/// que necesita, de modo que la interfaz no tenga que revisar banderas ni
/// desreferenciar valores nulos.
sealed class MovementsState extends Equatable {
  const MovementsState();

  @override
  List<Object?> get props => const [];
}

/// Estado anterior a la primera carga.
final class MovementsInitial extends MovementsState {
  const MovementsInitial();
}

/// Hay una operación de lectura en curso.
final class MovementsLoading extends MovementsState {
  const MovementsLoading();
}

/// El resumen está disponible para pintarse.
///
/// [isSaving] es verdadero mientras una operación de guardado está en curso: la
/// lista sigue visible y la interfaz muestra un indicador lineal (Reto 2).
///
/// [errorMessage] es un mensaje transitorio cuando falla una operación de alta,
/// edición o baja: la lista se conserva y la pantalla muestra un `SnackBar` en
/// vez de reemplazar todo el contenido por una vista de error (Reto 3).
///
/// [filter] y [query] viven en la presentación: el saldo se calcula siempre
/// sobre todos los movimientos, mientras que [visibleMovements] aplica el filtro
/// por tipo (Reto 4) y la búsqueda por texto (Sesión 6 · Reto 2).
final class MovementsReady extends MovementsState {
  const MovementsReady(
    this.summary, {
    this.isSaving = false,
    this.errorMessage,
    this.filter = MovementFilter.all,
    this.query = '',
  });

  final WalletSummary summary;
  final bool isSaving;
  final String? errorMessage;
  final MovementFilter filter;
  final String query;

  /// Movimientos que se muestran según el [filter] por tipo y la búsqueda por
  /// texto [query] (sobre título o categoría, sin distinguir mayúsculas). El
  /// resumen y el saldo se calculan siempre sobre todos los movimientos.
  List<Movement> get visibleMovements {
    final byType = switch (filter) {
      MovementFilter.all => summary.movements,
      MovementFilter.income => summary.movements.where(
        (movement) => movement.isIncome,
      ),
      MovementFilter.expense => summary.movements.where(
        (movement) => !movement.isIncome,
      ),
    };
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return byType.toList();
    return byType
        .where(
          (movement) =>
              movement.title.toLowerCase().contains(term) ||
              movement.category.toLowerCase().contains(term),
        )
        .toList();
  }

  /// `true` cuando hay un filtro por tipo o un texto de búsqueda activos. Sirve
  /// para distinguir «no hay resultados para el filtro» de «historial vacío».
  bool get hasActiveFilter =>
      filter != MovementFilter.all || query.trim().isNotEmpty;

  MovementsReady copyWith({
    WalletSummary? summary,
    bool? isSaving,
    String? errorMessage,
    MovementFilter? filter,
    String? query,
  }) {
    return MovementsReady(
      summary ?? this.summary,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: errorMessage ?? this.errorMessage,
      filter: filter ?? this.filter,
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [summary, isSaving, errorMessage, filter, query];
}

/// La última operación falló; [message] es apto para mostrarse al usuario.
final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
