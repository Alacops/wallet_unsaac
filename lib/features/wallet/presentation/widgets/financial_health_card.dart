import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/financial_health.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Tarjeta de salud financiera (Sesión 10, detalle novedoso).
///
/// Muestra la tasa de ahorro del período como un anillo animado con un nivel y
/// un consejo. La métrica se calcula en el dominio ([FinancialHealth]); este
/// widget solo la pinta. Respeta la privacidad: cuando el saldo está oculto, no
/// revela el porcentaje.
class FinancialHealthCard extends StatelessWidget {
  const FinancialHealthCard({
    super.key,
    required this.summary,
    required this.hideBalance,
  });

  final WalletSummary summary;
  final bool hideBalance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final health = FinancialHealth.fromSummary(summary);
    final color = _tierColor(health.tier, scheme);

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            _HealthRing(
              fraction: hideBalance ? 0 : health.ringFraction,
              color: hideBalance ? scheme.outline : color,
              centerLabel: hideBalance ? '••' : _percentLabel(health),
              track: scheme.outlineVariant.withValues(alpha: 0.4),
              masked: hideBalance,
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.favorite_rounded, size: 16, color: color),
                      const SizedBox(width: 6),
                      Text(
                        'Salud financiera',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hideBalance ? 'Oculta' : health.label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: hideBalance ? scheme.onSurfaceVariant : color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hideBalance
                        ? 'Toca el ojo del saldo para ver tu tasa de ahorro.'
                        : health.tip,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _percentLabel(FinancialHealth health) =>
      health.hasData ? '${health.percent}%' : '—';

  static Color _tierColor(FinancialHealthTier tier, ColorScheme scheme) {
    return switch (tier) {
      FinancialHealthTier.excellent => const Color(0xFF2E9E5B),
      FinancialHealthTier.good => const Color(0xFF7CB342),
      FinancialHealthTier.tight => const Color(0xFFEFA02B),
      FinancialHealthTier.risk => scheme.error,
      FinancialHealthTier.noData => scheme.outline,
    };
  }
}

/// Anillo circular animado que se llena de 0 a [fraction] al aparecer.
class _HealthRing extends StatelessWidget {
  const _HealthRing({
    required this.fraction,
    required this.color,
    required this.centerLabel,
    required this.track,
    required this.masked,
  });

  final double fraction;
  final Color color;
  final String centerLabel;
  final Color track;
  final bool masked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // RepaintBoundary: el anillo se repinta durante la animación sin obligar a
    // repintar el resto de la tarjeta (criterio de rendimiento de la Sesión 9).
    return RepaintBoundary(
      child: SizedBox(
        width: 72,
        height: 72,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fraction),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return CustomPaint(
              painter: _RingPainter(
                fraction: value,
                color: color,
                track: track,
              ),
              child: Center(
                child: masked
                    ? Icon(Icons.lock_outline_rounded, size: 22, color: color)
                    : Text(
                        centerLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.fraction,
    required this.color,
    required this.track,
  });

  final double fraction;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawCircle(center, radius, trackPaint);

    if (fraction <= 0) return;

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    // Empieza arriba (-90°) y avanza en sentido horario.
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * fraction, false, arcPaint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}
