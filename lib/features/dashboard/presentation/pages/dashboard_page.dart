import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Panel con indicadores, gráfico circular por categoría y barras por mes.
///
/// Escucha el mismo [MovementsBloc] de la billetera: no crea una segunda fuente
/// de datos. Los filtros por tipo y rango de fechas viven en el estado local de
/// esta pantalla; el cálculo lo hace [DashboardCalculator] en el dominio.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DashboardFilter _filter = const DashboardFilter();

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _filter.from != null && _filter.to != null
          ? DateTimeRange(start: _filter.from!, end: _filter.to!)
          : DateTimeRange(start: DateTime(now.year, now.month), end: now),
    );
    if (range == null || !mounted) return;
    setState(() {
      _filter = _filter.copyWith(
        from: DateTime(range.start.year, range.start.month, range.start.day),
        to: DateTime(range.end.year, range.end.month, range.end.day, 23, 59),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Panel',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: BlocBuilder<MovementsBloc, MovementsState>(
        builder: (context, state) {
          return switch (state) {
            MovementsInitial() || MovementsLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            MovementsFailure(:final message) => _DashboardError(
              message: message,
            ),
            MovementsReady(:final summary) => _DashboardView(
              summary: summary,
              filter: _filter,
              onFilterChanged: (filter) => setState(() => _filter = filter),
              onPickRange: _pickRange,
            ),
          };
        },
      ),
    );
  }
}

/// Estado de error con botón de reintento, por si la carga inicial falla.
class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message});

  final String message;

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
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () =>
                  context.read<MovementsBloc>().add(const MovementsStarted()),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView({
    required this.summary,
    required this.filter,
    required this.onFilterChanged,
    required this.onPickRange,
  });

  final WalletSummary summary;
  final DashboardFilter filter;
  final ValueChanged<DashboardFilter> onFilterChanged;
  final VoidCallback onPickRange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final data = DashboardCalculator.build(
      summary,
      type: filter.type,
      from: filter.from,
      to: filter.to,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          'Resumen financiero',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Indicadores y gráficas calculados en el dominio.',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              key: const Key('dashboard_filter_all'),
              label: const Text('Todos'),
              selected: filter.type == null,
              onSelected: (_) =>
                  onFilterChanged(filter.copyWith(clearType: true)),
            ),
            ChoiceChip(
              key: const Key('dashboard_filter_income'),
              label: const Text('Ingresos'),
              selected: filter.type == MovementType.income,
              onSelected: (_) =>
                  onFilterChanged(filter.copyWith(type: MovementType.income)),
            ),
            ChoiceChip(
              key: const Key('dashboard_filter_expense'),
              label: const Text('Egresos'),
              selected: filter.type == MovementType.expense,
              onSelected: (_) =>
                  onFilterChanged(filter.copyWith(type: MovementType.expense)),
            ),
            OutlinedButton.icon(
              key: const Key('dashboard_date_range'),
              onPressed: onPickRange,
              icon: const Icon(Icons.date_range_outlined, size: 18),
              label: Text(
                filter.from == null || filter.to == null
                    ? 'Todo el período'
                    : '${formatShortDate(filter.from!)} – '
                          '${formatShortDate(filter.to!)}',
              ),
            ),
            if (filter.from != null)
              TextButton(
                key: const Key('dashboard_clear_range'),
                onPressed: () =>
                    onFilterChanged(filter.copyWith(clearRange: true)),
                child: const Text('Quitar fechas'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          '${data.movementCount} movimientos en el período seleccionado',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _SummaryTile(
                label: 'Ingresos',
                value: MoneyFormat.soles(data.income),
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryTile(
                label: 'Egresos',
                value: MoneyFormat.soles(data.expenses),
                color: scheme.error,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryTile(
                label: 'Saldo',
                value: MoneyFormat.soles(data.balance),
                color: data.balance >= 0 ? scheme.primary : scheme.error,
              ),
            ),
          ],
        ),
        if (data.expenseChangePct != null) ...[
          const SizedBox(height: 10),
          _ExpenseTrend(changePct: data.expenseChangePct!),
        ],
        const SizedBox(height: 16),
        _CategoryChart(data: data),
        const SizedBox(height: 16),
        _MonthlyChart(data: data),
        const SizedBox(height: 16),
        _BalanceChart(data: data),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          key: const Key('dashboard_export'),
          onPressed: data.byCategory.isEmpty
              ? null
              : () => _exportCsv(context, data),
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: const Text('Exportar categorías a CSV'),
        ),
      ],
    );
  }

  /// Reto 3: copia el CSV de categorías al portapapeles. Se comparte el
  /// agregado, nunca el historial crudo ni los metadatos del autor.
  Future<void> _exportCsv(BuildContext context, DashboardData data) async {
    final messenger = ScaffoldMessenger.of(context);
    final csv = DashboardCsv.fromCategories(data.byCategory);
    await Clipboard.setData(ClipboardData(text: csv));
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('CSV de categorías copiado al portapapeles.'),
      ),
    );
  }
}

/// Reto 2: tendencia de egresos frente al mes anterior, con flecha y porcentaje.
class _ExpenseTrend extends StatelessWidget {
  const _ExpenseTrend({required this.changePct});

  final double changePct;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUp = changePct > 0;
    final isFlat = changePct == 0;
    // Más gasto que el mes anterior es desfavorable (rojo); menos, favorable.
    final color = isFlat
        ? scheme.onSurfaceVariant
        : (isUp ? scheme.error : scheme.primary);
    final icon = isFlat
        ? Icons.trending_flat_rounded
        : (isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded);
    final sign = isUp ? '+' : '';
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Egresos $sign${changePct.toStringAsFixed(1)} % frente al mes '
            'anterior',
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChart extends StatelessWidget {
  const _CategoryChart({required this.data});

  final DashboardData data;

  /// Paleta fija de alto contraste para distinguir categorías en el sector y la
  /// leyenda. Se recorre con módulo si hay más categorías que colores.
  static const _palette = [
    Color(0xFF7A1F3D),
    Color(0xFF2E7D32),
    Color(0xFF1565C0),
    Color(0xFFE65100),
    Color(0xFF6A1B9A),
    Color(0xFF00838F),
    Color(0xFFAD1457),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = data.byCategory.fold<double>(
      0,
      (sum, item) => sum + item.total,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Distribución por categoría',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Participación de cada categoría en el período.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (data.byCategory.isEmpty)
              const _EmptyChart(message: 'No hay datos para estos filtros.')
            else
              Row(
                children: [
                  SizedBox(
                    width: 150,
                    height: 150,
                    child: RepaintBoundary(
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 36,
                          sections: [
                            for (var i = 0; i < data.byCategory.length; i++)
                              PieChartSectionData(
                                value: data.byCategory[i].total,
                                color: _palette[i % _palette.length],
                                radius: 44,
                                showTitle:
                                    total > 0 &&
                                    data.byCategory[i].total / total >= 0.08,
                                title:
                                    '${(data.byCategory[i].total / total * 100).round()}%',
                                titleStyle: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        for (var i = 0; i < data.byCategory.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _palette[i % _palette.length],
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    data.byCategory[i].category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                Text(
                                  MoneyFormat.soles(data.byCategory[i].total),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final maxValue = data.byMonth.fold<double>(0, (max, item) {
      final current = item.income > item.expenses ? item.income : item.expenses;
      return current > max ? current : max;
    });
    final maxY = maxValue == 0 ? 10.0 : maxValue * 1.25;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ingresos y egresos por mes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                _LegendDot(color: scheme.primary, label: 'Ingresos'),
                const SizedBox(width: 14),
                _LegendDot(color: scheme.error, label: 'Egresos'),
              ],
            ),
            const SizedBox(height: 12),
            if (data.byMonth.isEmpty)
              const _EmptyChart(message: 'No hay datos para estos filtros.')
            else
              SizedBox(
                height: 180,
                child: RepaintBoundary(
                  child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      alignment: BarChartAlignment.spaceAround,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: maxY / 4,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: scheme.outlineVariant,
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 42,
                            getTitlesWidget: (value, meta) => Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Text(
                                MoneyFormat.soles(value),
                                style: TextStyle(
                                  fontSize: 9,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= data.byMonth.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  data.byMonth[index].label,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < data.byMonth.length; i++)
                          BarChartGroupData(
                            x: i,
                            barsSpace: 4,
                            barRods: [
                              BarChartRodData(
                                toY: data.byMonth[i].income,
                                color: scheme.primary,
                                width: 10,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              BarChartRodData(
                                toY: data.byMonth[i].expenses,
                                color: scheme.error,
                                width: 10,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ],
                          ),
                      ],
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

/// Reto 1: línea del saldo acumulado por día en el período filtrado.
class _BalanceChart extends StatelessWidget {
  const _BalanceChart({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final series = data.balanceSeries;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Saldo acumulado por día',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Evolución del saldo según el orden de los movimientos.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (series.length < 2)
              const _EmptyChart(
                message: 'Se necesitan al menos dos días con movimientos.',
              )
            else
              SizedBox(
                height: 160,
                child: RepaintBoundary(
                  child: LineChart(
                    LineChartData(
                      minY: _minY(series),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: scheme.outlineVariant,
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 46,
                            getTitlesWidget: (value, meta) {
                              if (value == meta.max || value == meta.min) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Text(
                                  MoneyFormat.soles(value),
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= series.length) {
                                return const SizedBox.shrink();
                              }
                              final date = series[index].date;
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '${date.day}/${date.month}',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          isCurved: false,
                          color: scheme.primary,
                          barWidth: 3,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: scheme.primary.withValues(alpha: 0.12),
                          ),
                          spots: [
                            for (var i = 0; i < series.length; i++)
                              FlSpot(i.toDouble(), series[i].balance),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// El eje Y baja un poco del mínimo para que la línea no toque el borde. Si el
  /// saldo nunca es negativo, se ancla en cero.
  double _minY(List<BalancePoint> series) {
    final lowest = series
        .map((point) => point.balance)
        .reduce((a, b) => a < b ? a : b);
    if (lowest >= 0) return 0;
    return lowest * 1.1;
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

/// Mensaje uniforme cuando una gráfica no tiene datos para el filtro actual.
class _EmptyChart extends StatelessWidget {
  const _EmptyChart({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart_rounded, color: scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Flexible(child: Text(message, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
