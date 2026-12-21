import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/gold_theme.dart';
import '../widgets/gv_components.dart';
import '../widgets/open_link.dart';
import 'api_keys_sheet.dart';
import 'space_modals.dart';

class SettingsTab extends StatelessWidget {
  final GoldVaultState state;
  final TextEditingController customBankController;
  final VoidCallback onNavigateHome;

  const SettingsTab({
    super.key,
    required this.state,
    required this.customBankController,
    required this.onNavigateHome,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      children: [
        Text('Ajustes', style: GVTxt.h1(c)),
        const SizedBox(height: 16),

        // 1. Appearance
        GVCard(
          margin: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GVSectionHeader(title: 'Apariencia'),
              const SizedBox(height: 12),
              GVSegmentedControl<ThemePreference>(
                value: ThemePreference.fromWire(state.themePref),
                items: [for (final pref in ThemePreference.values) (pref, pref.labelEs)],
                onChanged: (pref) => state.setThemePref(pref.wireValue),
              ),
            ],
          ),
        ),

        // 2. Account & Sync
        GVCard(
          margin: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GVSquircleIcon(
                    size: 44,
                    radius: 22,
                    child: Text(
                      state.userDisplayName.isNotEmpty
                          ? state.userDisplayName[0].toUpperCase()
                          : 'G',
                      style: GVTxt.h3(c),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.userDisplayName,
                          style: GVTxt.h3(c),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          state.session?.user.email ?? '',
                          style: GVTxt.xs(c),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GVPillButton(
                    label: 'Salir',
                    variant: GVPillButtonVariant.secondary,
                    fullWidth: false,
                    compact: true,
                    onPressed: () => state.logout(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(height: 1, color: c.line),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    state.syncError != null
                        ? Icons.sync_problem_rounded
                        : (state.hasPendingSync
                              ? Icons.cloud_upload_outlined
                              : Icons.cloud_done_outlined),
                    size: 17,
                    color: state.syncError != null || state.hasPendingSync ? c.amber : c.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      state.loadingCloud
                          ? 'Sincronizando…'
                          : (state.syncError ??
                                (state.hasPendingSync
                                    ? '${state.pendingSyncCount} cambio(s) pendiente(s)'
                                    : 'Sincronización automática activa')),
                      style: GVTxt.xs(c),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: c.line),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.mail_outline_rounded, size: 17, color: c.mut),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recordatorios por correo',
                          style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                        ),
                        Text(
                          'Resumen semanal y alertas de cuotas próximas',
                          style: GVTxt.xs(c, color: c.mut),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: state.emailDigestEnabled,
                    activeTrackColor: c.acc,
                    onChanged: (v) => state.setEmailDigestEnabled(v),
                  ),
                ],
              ),
              if (state.supportsWebPush || state.needsIosHomeScreenForPush) ...[
                const SizedBox(height: 10),
                Divider(height: 1, color: c.line),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.notifications_none_rounded, size: 17, color: c.mut),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notificaciones push',
                            style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                          ),
                          Text(
                            state.needsIosHomeScreenForPush
                                ? 'En iPhone, toca Compartir → Agregar a inicio para activar push'
                                : 'Alertas de cuotas y resumen en este dispositivo',
                            style: GVTxt.xs(c, color: c.mut),
                          ),
                        ],
                      ),
                    ),
                    if (state.supportsWebPush)
                      Switch.adaptive(
                        value: state.webPushEnabled,
                        activeTrackColor: c.acc,
                        onChanged: state.webPushBusy
                            ? null
                            : (v) async {
                                try {
                                  await state.setWebPushEnabled(v);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          v
                                              ? 'Notificaciones push activadas en este dispositivo.'
                                              : 'Notificaciones push desactivadas.',
                                        ),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(content: Text('$e')));
                                  }
                                }
                              },
                      ),
                  ],
                ),
                if (state.webPushEnabled) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: Icon(Icons.send_rounded, size: 14, color: c.blue),
                      label: Text(
                        'Enviar notificación de prueba',
                        style: GVTxt.xs(c, weight: FontWeight.w600, color: c.blue),
                      ),
                      onPressed: () async {
                        try {
                          final sent = await state.sendTestPush();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  sent > 0
                                      ? 'Notificación de prueba enviada.'
                                      : 'No hay dispositivos suscritos activos.',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text('$e')));
                          }
                        }
                      },
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),

        // 3. Bank Automation (native Android notification listener only)
        if (state.supportsBankNotifications)
          GVCard(
            margin: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GVSectionHeader(
                  title: 'Bancos automáticos',
                  trailing: GVPillBadge(label: 'Android', color: c.green),
                ),
                const SizedBox(height: 6),
                Text('Compatible con Nequi, Nu, Lulo, ARQ y Morse.', style: GVTxt.sm(c)),
                const SizedBox(height: 14),
                _buildAndroidNativePanel(c),
              ],
            ),
          ),

        // 4. AI Agents (API Keys & MCP Docs)
        GVCard(
          margin: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GVSectionHeader(
                title: 'Agentes IA (API y MCP)',
                trailing: GVPillBadge(label: 'API Key', color: c.blue),
              ),
              const SizedBox(height: 6),
              Text(
                'Conecta Claude, Antigravity o Cursor a tu bóveda para registrar y consultar movimientos.',
                style: GVTxt.sm(c),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GVPillButton(
                      label: 'API Keys',
                      compact: true,
                      leading: Icon(Icons.vpn_key_outlined, size: 16, color: c.ink),
                      onPressed: () => showApiKeysSheet(context, state),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GVPillButton(
                      label: 'Documentación',
                      variant: GVPillButtonVariant.secondary,
                      compact: true,
                      leading: Icon(Icons.menu_book_outlined, size: 16, color: c.txt),
                      onPressed: () => openExternalLink(
                        context,
                        GoldVaultState.apiDocsUrl,
                        label: 'enlace de documentación',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 5. Space Structure
        GVCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GVSectionHeader(title: 'Espacio y categorías'),
              const SizedBox(height: 12),
              GVCard(
                radius: GVRadius.control,
                color: c.card2,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => showCycleStartDaySheet(context, state),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 17, color: c.mut),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ciclo del mes',
                            style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.usesCustomCycle
                                ? 'Inicia el día ${state.curSpace.cycleStartDay} (${cycleRangeLabel(state.cycleFrom, state.cycleTo)})'
                                : 'Mes calendario (día 1)',
                            style: GVTxt.xs(c, color: c.mut),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 18, color: c.mut),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GVPillButton(
                      label: 'Personalizar',
                      compact: true,
                      onPressed: () => showCustomizeSpaceSheet(context, state),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GVPillButton(
                      label: 'Espacios',
                      variant: GVPillButtonVariant.secondary,
                      compact: true,
                      onPressed: () => showSpacesSheet(context, state),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 6. Feedback & Support
        GVCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GVSectionHeader(title: 'Comentarios y soporte'),
              const SizedBox(height: 6),
              Text(
                '¿Encontraste un error o tienes una idea para mejorar GoldVault?',
                style: GVTxt.sm(c),
              ),
              const SizedBox(height: 12),
              GVPillButton(
                label: 'Enviar comentarios',
                variant: GVPillButtonVariant.secondary,
                compact: true,
                leading: Icon(Icons.chat_bubble_outline_rounded, size: 16, color: c.txt),
                onPressed: () => _showFeedbackSheet(context, c),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showFeedbackSheet(BuildContext context, GVColors c) {
    final msgCtrl = TextEditingController();
    var category = 'idea';
    var sending = false;
    String? errorMsg;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.card,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Enviar comentarios', style: GVTxt.h2(c)),
              const SizedBox(height: 4),
              Text(
                'Tu mensaje llega directo al equipo con la versión y plataforma actual.',
                style: GVTxt.sm(c, color: c.mut),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: [
                  for (final (key, label) in [
                    ('idea', 'Idea'),
                    ('bug', 'Error'),
                    ('other', 'Otro'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: category == key,
                      selectedColor: c.acc,
                      backgroundColor: c.card2,
                      side: BorderSide(color: category == key ? c.acc : c.line),
                      labelStyle: GVTxt.xs(
                        c,
                        weight: FontWeight.w600,
                        color: category == key ? c.ink : c.txt,
                      ),
                      onSelected: (_) => setModal(() => category = key),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: msgCtrl,
                maxLines: 4,
                minLines: 3,
                onChanged: (_) {
                  if (errorMsg != null) setModal(() => errorMsg = null);
                },
                style: GVTxt.sm(c, color: c.txt),
                decoration: InputDecoration(
                  hintText: 'Cuéntanos qué mejorarías o qué ocurrió…',
                  hintStyle: GVTxt.sm(c, color: c.mut),
                  filled: true,
                  fillColor: c.card2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.line),
                  ),
                ),
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorMsg!,
                  style: GVTxt.xs(c, color: c.red, weight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 16),
              GVPillButton(
                label: sending ? 'Enviando…' : 'Enviar',
                onPressed: sending
                    ? null
                    : () async {
                        FocusScope.of(ctx).unfocus();
                        final text = msgCtrl.text.trim();
                        if (text.length < 3) {
                          setModal(() => errorMsg = 'Escribe al menos 3 caracteres.');
                          return;
                        }
                        setModal(() {
                          sending = true;
                          errorMsg = null;
                        });
                        try {
                          await state.submitFeedback(
                            category: category,
                            message: text,
                            screen: 'settings',
                          );
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('¡Gracias! Recibimos tu comentario.')),
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            setModal(() {
                              sending = false;
                              errorMsg = e.toString().replaceFirst('Bad state: ', '');
                            });
                          }
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(msgCtrl.dispose);
  }

  Widget _buildAndroidNativePanel(GVColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              state.androidPermissionGranted
                  ? Icons.check_circle_rounded
                  : Icons.notifications_none_rounded,
              color: state.androidPermissionGranted ? c.green : c.amber,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                state.androidPermissionGranted
                    ? 'Lectura activa en segundo plano'
                    : 'Permiso de notificaciones pendiente',
                style: GVTxt.body(c, weight: FontWeight.w600),
              ),
            ),
            if (state.androidPermissionGranted)
              Switch(
                value: state.androidListenerToggleOn,
                activeThumbColor: c.green,
                onChanged: state.setAndroidListenerToggle,
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (!state.androidPermissionGranted) ...[
          Text(
            'En Android 13+: abre Info de App → ⋮ → «Permitir ajustes restringidos» y luego activa el permiso.',
            style: GVTxt.xs(c),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GVPillButton(
                  label: '1. Info de App',
                  variant: GVPillButtonVariant.secondary,
                  compact: true,
                  onPressed: () => state.openAndroidAppDetailsSettings(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GVPillButton(
                  label: '2. Activar permiso',
                  compact: true,
                  onPressed: () => state.openAndroidNotificationSettings(),
                ),
              ),
            ],
          ),
        ] else
          GVPillButton(
            label: 'Configurar permiso en Android',
            variant: GVPillButtonVariant.secondary,
            compact: true,
            onPressed: () => state.openAndroidNotificationSettings(),
          ),
      ],
    );
  }
}
