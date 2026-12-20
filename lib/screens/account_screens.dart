import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/gold_theme.dart';
import '../widgets/gv_components.dart';

class OfflineGuardScreen extends StatelessWidget {
  final GoldVaultState state;
  const OfflineGuardScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: GVCard(
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GVSquircleIcon(
                      size: 56,
                      radius: 16,
                      backgroundColor: c.amber.withValues(alpha: 0.12),
                      borderColor: c.amber.withValues(alpha: 0.28),
                      child: Icon(Icons.cloud_off_rounded, size: 28, color: c.amber),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Sin conexión a internet',
                      style: GVTxt.h2(c),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'GoldVault requiere conexión activa para mantener tus cuentas, movimientos y bancos sincronizados sin errores.',
                      style: GVTxt.sm(c),
                      textAlign: TextAlign.center,
                    ),
                    if (state.hasPendingSync) ...[
                      const SizedBox(height: 12),
                      GVPillBadge(
                        label: '${state.pendingSyncCount} cambio(s) pendiente(s) a salvo',
                        color: c.acc,
                      ),
                    ],
                    const SizedBox(height: 24),
                    GVPillButton(
                      label: 'Reintentar conexión',
                      onPressed: () => state.checkOnlineStatus(manual: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SyncErrorScreen extends StatelessWidget {
  final GoldVaultState state;
  const SyncErrorScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: GVCard(
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GVSquircleIcon(
                      size: 56,
                      radius: 16,
                      backgroundColor: c.amber.withValues(alpha: 0.12),
                      borderColor: c.amber.withValues(alpha: 0.28),
                      child: Icon(Icons.sync_problem_rounded, size: 28, color: c.amber),
                    ),
                    const SizedBox(height: 18),
                    Text('Error al sincronizar', style: GVTxt.h2(c), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(
                      state.syncError ?? 'No pudimos cargar tus cuentas desde la nube. Reintenta para evitar perder información.',
                      style: GVTxt.sm(c),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    GVPillButton(
                      label: state.loadingCloud ? 'Reintentando…' : 'Reintentar sincronización',
                      onPressed: state.loadingCloud ? null : () => state.retrySync(),
                    ),
                    const SizedBox(height: 10),
                    GVPillButton(
                      label: 'Cerrar sesión',
                      variant: GVPillButtonVariant.secondary,
                      onPressed: () => state.logout(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GoogleLoginScreen extends StatelessWidget {
  final GoldVaultState state;
  const GoogleLoginScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: GVCard(
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: GoldVaultLogo(fontSize: GVTxt.fsH1)),
                    const SizedBox(height: 14),
                    Text(
                      'Claridad sobre tu dinero, al ritmo de tu ciclo.',
                      style: GVTxt.h2(c),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cuentas, deudas, bolsillos y tu IA en una sola bóveda minimalista.',
                      style: GVTxt.sm(c, color: c.mut),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    _featureRow(
                      c,
                      icon: Icons.date_range_rounded,
                      color: c.acc,
                      title: 'Ciclo real de pago',
                      subtitle: 'Define tu día de inicio (del 1 al 28), no solo mes calendario.',
                    ),
                    const SizedBox(height: 12),
                    _featureRow(
                      c,
                      icon: Icons.account_balance_wallet_outlined,
                      color: c.green,
                      title: 'Saldos reales en COP y USD',
                      subtitle: 'Cuentas, bolsillos con % E.A., tarjetas y cuotas de crédito.',
                    ),
                    const SizedBox(height: 12),
                    _featureRow(
                      c,
                      icon: Icons.hub_outlined,
                      color: c.blue,
                      title: 'Conecta tu IA (API y MCP)',
                      subtitle: 'Registra y consulta movimientos desde tu agente favorito.',
                    ),
                    const SizedBox(height: 26),
                    Material(
                      color: Colors.white,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: c.isDark ? const Color(0x2EFFFFFF) : const Color(0x22000000),
                        ),
                      ),
                      child: InkWell(
                        onTap: () => state.googleLogin(),
                        customBorder: const StadiumBorder(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const GoogleGIcon(size: 20),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  'Continuar con Google',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GVTxt.body(
                                    c,
                                    weight: FontWeight.w600,
                                    color: const Color(0xFF1D1D1F),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Gratis · Sincroniza en Web, Android, iOS y Escritorio.',
                      style: GVTxt.xs(c, color: c.mut),
                      textAlign: TextAlign.center,
                    ),
                    if (state.authError != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        state.authError!,
                        style: GVTxt.xs(c, color: c.amber, weight: FontWeight.w600),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _featureRow(
    GVColors c, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GVSquircleIcon(
          size: 36,
          radius: 10,
          backgroundColor: color.withValues(alpha: 0.12),
          borderColor: color.withValues(alpha: 0.24),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
              ),
              const SizedBox(height: 1),
              Text(subtitle, style: GVTxt.xs(c, color: c.mut)),
            ],
          ),
        ),
      ],
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  final GoldVaultState state;
  const OnboardingScreen({super.key, required this.state});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0; // 0 = template, 1 = cycle start day, 2 = ready
  String _template = 'complete';
  int _cycleDay = 1;
  bool _submitting = false;

  Future<void> _finish() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.state.createSpaceFromOnboarding(_template, cycleStartDay: _cycleDay);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: GoldVaultLogo(fontSize: GVTxt.fsH1)),
                  const SizedBox(height: 18),
                  Row(
                    children: List.generate(3, (i) {
                      final active = i <= _step;
                      return Expanded(
                        child: Container(
                          height: 3.5,
                          margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: active ? c.acc : c.line,
                            borderRadius: BorderRadius.circular(GVRadius.pill),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  if (_step == 0) _buildStepTemplate(c),
                  if (_step == 1) _buildStepCycle(c),
                  if (_step == 2) _buildStepReady(c),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepTemplate(GVColors c) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: GVTxt.h1(c),
            children: [
              const TextSpan(text: '¿Cómo quieres '),
              TextSpan(
                text: 'empezar?',
                style: TextStyle(color: c.acc),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Puedes cambiar categorías, cuentas y metas cuando quieras.',
          style: GVTxt.sm(c),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        _templateCard(
          c: c,
          icon: Icons.auto_awesome_rounded,
          badge: 'Recomendado',
          title: 'Configuración recomendada',
          desc: 'Categorías, cuentas (Nequi, Nu, Lulo, ARQ, Morse) y metas listas. Empieza de inmediato.',
          highlighted: true,
          onTap: () => setState(() {
            _template = 'complete';
            _step = 1;
          }),
        ),
        const SizedBox(height: 14),
        _templateCard(
          c: c,
          icon: Icons.layers_outlined,
          title: 'Desde cero',
          desc: 'Define tu propia estructura: cada categoría, cuenta y meta.',
          onTap: () => setState(() {
            _template = 'zero';
            _step = 1;
          }),
        ),
      ],
    );
  }

  Widget _buildStepCycle(GVColors c) {
    final previewYm = cycleMonth(DateTime.now(), _cycleDay);
    final (from, to) = cycleRangeForYm(previewYm, _cycleDay);
    final previewRange = cycleRangeLabel(from, to);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('¿Qué día inicia tu ciclo?', style: GVTxt.h1(c), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          'Elige el día en que cobras para medir tu dinero disponible con precisión.',
          style: GVTxt.sm(c, color: c.mut),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        GVCard(
          radius: GVRadius.control,
          color: c.card2,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.date_range_rounded, size: 18, color: c.acc),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _cycleDay == 1
                          ? 'Mes calendario (día 1)'
                          : 'Inicia el día $_cycleDay de cada mes',
                      style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                    ),
                    Text('Ciclo actual: $previewRange', style: GVTxt.xs(c, color: c.mut)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (day, label) in [
              (1, 'Día 1'),
              (5, 'Día 5'),
              (10, 'Día 10'),
              (15, 'Día 15'),
              (20, 'Día 20'),
              (25, 'Día 25'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: _cycleDay == day,
                selectedColor: c.acc,
                backgroundColor: c.card2,
                side: BorderSide(color: _cycleDay == day ? c.acc : c.line),
                labelStyle: GVTxt.xs(
                  c,
                  weight: FontWeight.w600,
                  color: _cycleDay == day ? c.ink : c.txt,
                ),
                onSelected: (_) => setState(() => _cycleDay = day),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Día anterior',
              onPressed: _cycleDay > 1 ? () => setState(() => _cycleDay--) : null,
              icon: const Icon(Icons.remove_circle_outline_rounded),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                'Día $_cycleDay',
                style: GVTxt.body(c, weight: FontWeight.w600, tabular: true),
              ),
            ),
            IconButton(
              tooltip: 'Día siguiente',
              onPressed: _cycleDay < 28 ? () => setState(() => _cycleDay++) : null,
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: GVPillButton(
                label: 'Atrás',
                variant: GVPillButtonVariant.secondary,
                onPressed: () => setState(() => _step = 0),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GVPillButton(label: 'Continuar', onPressed: () => setState(() => _step = 2)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepReady(GVColors c) {
    final previewYm = cycleMonth(DateTime.now(), _cycleDay);
    final (from, to) = cycleRangeForYm(previewYm, _cycleDay);
    final previewRange = cycleRangeLabel(from, to);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Tu bóveda está lista', style: GVTxt.h1(c), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          'Registra tu primer movimiento o conecta tu agente de IA desde Ajustes.',
          style: GVTxt.sm(c, color: c.mut),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        GVCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _summaryRow(
                c,
                'Estructura',
                _template == 'complete' ? 'Configuración recomendada' : 'Desde cero',
              ),
              Divider(height: 20, color: c.line),
              _summaryRow(
                c,
                'Ciclo financiero',
                _cycleDay == 1
                    ? 'Mes calendario ($previewRange)'
                    : 'Día $_cycleDay ($previewRange)',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: GVPillButton(
                label: 'Atrás',
                variant: GVPillButtonVariant.secondary,
                onPressed: _submitting ? null : () => setState(() => _step = 1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GVPillButton(
                label: _submitting ? 'Creando…' : 'Empezar',
                onPressed: _submitting ? null : _finish,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _summaryRow(GVColors c, String label, String value) {
    return Row(
      children: [
        Text(label, style: GVTxt.sm(c, color: c.mut)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
          ),
        ),
      ],
    );
  }

  Widget _templateCard({
    required GVColors c,
    required IconData icon,
    required String title,
    required String desc,
    String? badge,
    bool highlighted = false,
    required VoidCallback onTap,
  }) {
    return GVCard(
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      borderColor: highlighted ? c.acc.withValues(alpha: 0.45) : c.line,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GVSquircleIcon(
            size: 46,
            radius: 14,
            backgroundColor: highlighted ? c.acc.withValues(alpha: 0.14) : c.card2,
            borderColor: highlighted ? c.acc.withValues(alpha: 0.3) : c.line,
            child: Icon(icon, color: highlighted ? c.acc : c.txt, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (badge != null) ...[
                  GVPillBadge(label: badge, color: c.acc),
                  const SizedBox(height: 6),
                ],
                Text(title, style: GVTxt.h3(c)),
                const SizedBox(height: 4),
                Text(desc, style: GVTxt.sm(c)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Icon(Icons.chevron_right_rounded, color: c.tertiary, size: 20),
          ),
        ],
      ),
    );
  }
}
