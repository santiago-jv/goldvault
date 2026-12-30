import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/gv_components.dart';
import '../widgets/open_link.dart';

Future<void> showApiKeysSheet(BuildContext context, GoldVaultState state) {
  state.loadApiKeys();
  return showGVSheet<void>(
    context: context,
    maxWidth: 540,
    builder: (_) => _ApiKeysSheet(state: state),
  );
}

class _ApiKeysSheet extends StatefulWidget {
  final GoldVaultState state;

  const _ApiKeysSheet({required this.state});

  @override
  State<_ApiKeysSheet> createState() => _ApiKeysSheetState();
}

class _ApiKeysSheetState extends State<_ApiKeysSheet> {
  final TextEditingController _nameCtrl = TextEditingController();
  int? _expiresInDays = 90;
  String? _revealedSecret;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    setState(() => _submitting = true);
    try {
      final secret = await widget.state.createApiKey(
        name: _nameCtrl.text,
        expiresInDays: _expiresInDays,
      );
      if (mounted && secret != null) {
        _nameCtrl.clear();
        setState(() => _revealedSecret = secret);
      }
    } catch (e) {
      if (mounted) {
        showGVToast(context, 'No se pudo crear la API Key: $e', tone: GVToastTone.error);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleRotate(ApiKeyItem item) async {
    setState(() => _submitting = true);
    try {
      final secret = await widget.state.rotateApiKey(item.id);
      if (mounted && secret != null) {
        setState(() => _revealedSecret = secret);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final st = widget.state;

    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        return GVSheetContainer(
          maxWidth: 540,
          maxHeightFactor: 0.88,
          title: 'API Keys (API y MCP)',
          subtitle: 'Crea llaves privadas para conectar tu agente de IA por MCP o REST API. Solo tú puedes verlas o rotarlas.',
          trailing: InkWell(
            onTap: () => openExternalLink(
              context,
              GoldVaultState.apiDocsUrl,
              label: 'enlace de documentación',
            ),
            borderRadius: BorderRadius.circular(GVRadius.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                'Ver docs ↗',
                style: GVTxt.xs(c, weight: FontWeight.w600, color: c.blue),
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // One-time secret reveal banner
              if (_revealedSecret != null) ...[
                Container(
                  padding: const EdgeInsets.all(GVSpacing.s14),
                  decoration: BoxDecoration(
                    color: c.positiveBg,
                    borderRadius: BorderRadius.circular(GVRadius.control),
                    border: Border.all(color: c.positiveBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.vpn_key_rounded, size: 16, color: c.green),
                          const SizedBox(width: GVSpacing.xs),
                          Expanded(
                            child: Text(
                              'Cópiala ahora — no se volverá a mostrar',
                              style: GVTxt.xs(c, weight: FontWeight.w700, color: c.green),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        _revealedSecret!,
                        style: GVTxt.xs(c, weight: FontWeight.w600, color: c.txt),
                      ),
                      const SizedBox(height: GVSpacing.sm),
                      GVPillButton(
                        label: 'Copiar API Key',
                        compact: true,
                        leading: Icon(Icons.copy_rounded, size: 15, color: c.ink),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _revealedSecret!));
                          showGVToast(
                            context,
                            'API Key copiada al portapapeles',
                            tone: GVToastTone.success,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: GVSpacing.md),
              ],

              // Create new API key form
              Text(
                'NUEVA API KEY',
                style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
              ),
              const SizedBox(height: 8),
              GVTextField(
                controller: _nameCtrl,
                hintText: 'Nombre (ej: Claude Desktop, Antigravity)',
                prefixIcon: Icons.label_outline_rounded,
              ),
              const SizedBox(height: GVSpacing.sm),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _expiryChip('30 días', 30),
                  _expiryChip('90 días', 90),
                  _expiryChip('1 año', 365),
                  _expiryChip('Sin expiración', null),
                ],
              ),
              const SizedBox(height: GVSpacing.s12),
              GVPillButton(
                label: _submitting ? 'Generando…' : 'Crear API Key',
                compact: true,
                onPressed: _submitting ? null : _handleCreate,
              ),
              const SizedBox(height: GVSpacing.lg),
              Divider(height: 1, color: c.line),
              const SizedBox(height: GVSpacing.md),

              // Existing keys list
              Text(
                'TUS LLAVES (${st.apiKeys.length})',
                style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
              ),
              const SizedBox(height: GVSpacing.sm),
              if (st.loadingApiKeys)
                const GVSkeleton(rows: 2, rowHeight: 74)
              else if (st.apiKeysError != null)
                Text(st.apiKeysError!, style: GVTxt.xs(c, color: c.red))
              else if (st.apiKeys.isEmpty)
                const GVEmptyState(
                  icon: Icons.vpn_key_outlined,
                  title: 'Aún no tienes API Keys creadas.',
                  inCard: false,
                )
              else
                ...st.apiKeys.map((item) => _buildKeyTile(c, st, item)),
            ],
          ),
        );
      },
    );
  }

  Widget _expiryChip(String label, int? days) {
    final on = _expiresInDays == days;
    return GVChip(
      label: label,
      selected: on,
      variant: GVChipVariant.filter,
      compact: true,
      onTap: () => setState(() => _expiresInDays = days),
    );
  }

  Widget _buildKeyTile(GVColors c, GoldVaultState st, ApiKeyItem item) {
    final statusLabel = item.isRevoked ? 'Revocada' : (item.isExpired ? 'Expirada' : 'Activa');
    final statusColor = item.isActive ? c.green : c.red;
    final expLabel = item.expiresAt != null
        ? 'Expira: ${item.expiresAt!.toIso8601String().substring(0, 10)}'
        : 'Sin expiración';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.card2,
        borderRadius: BorderRadius.circular(GVRadius.control),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  style: GVTxt.body(c, weight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              GVPillBadge(label: statusLabel, color: statusColor),
            ],
          ),
          const SizedBox(height: 4),
          Text('${item.keyPrefix}•••••••• · $expLabel', style: GVTxt.xs(c)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GVPillButton(
                  label: 'Rotar',
                  variant: GVPillButtonVariant.secondary,
                  compact: true,
                  onPressed: _submitting ? null : () => _handleRotate(item),
                ),
              ),
              const SizedBox(width: 8),
              if (item.isActive)
                Expanded(
                  child: GVPillButton(
                    label: 'Revocar',
                    variant: GVPillButtonVariant.danger,
                    compact: true,
                    onPressed: _submitting ? null : () => st.revokeApiKey(item.id),
                  ),
                )
              else
                Expanded(
                  child: GVPillButton(
                    label: 'Eliminar',
                    variant: GVPillButtonVariant.danger,
                    compact: true,
                    onPressed: _submitting ? null : () => st.deleteApiKey(item.id),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
