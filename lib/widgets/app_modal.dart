import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Estrutura visual padrão dos diálogos do SIGA.
///
/// Mantém o cabeçalho azul, o conteúdo branco e o rodapé responsivo usados
/// nos modais de gestão de usuários.
class AppModal extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final VoidCallback? onClose;
  final Widget? secondaryAction;
  final Widget? primaryAction;
  final double maxWidth;
  final double? maxHeight;
  final EdgeInsetsGeometry contentPadding;
  final String closeTooltip;

  const AppModal({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.onClose,
    this.secondaryAction,
    this.primaryAction,
    this.maxWidth = 520,
    this.maxHeight,
    this.contentPadding = const EdgeInsets.all(20),
    this.closeTooltip = 'Fechar',
  });

  @override
  Widget build(BuildContext context) {
    final availableHeight = MediaQuery.sizeOf(context).height * 0.88;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: maxHeight == null
              ? availableHeight
              : maxHeight!.clamp(0, availableHeight).toDouble(),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              color: AppColors.primary,
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              child: Row(
                children: [
                  Icon(icon, color: Colors.white, size: 21),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: closeTooltip,
                    color: Colors.white,
                    onPressed: onClose ?? () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Flexible(
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                padding: contentPadding,
                child: child,
              ),
            ),
            if (secondaryAction != null || primaryAction != null)
              AppModalFooter(
                secondaryAction: secondaryAction,
                primaryAction: primaryAction,
              ),
          ],
        ),
      ),
    );
  }
}

class AppModalFooter extends StatelessWidget {
  final Widget? secondaryAction;
  final Widget? primaryAction;

  const AppModalFooter({
    super.key,
    this.secondaryAction,
    this.primaryAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: AppColors.bgMain,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (primaryAction == null) {
            return Align(
              alignment: Alignment.centerRight,
              child: secondaryAction ?? const SizedBox.shrink(),
            );
          }
          if (secondaryAction == null) {
            return Align(
              alignment: Alignment.centerRight,
              child: primaryAction!,
            );
          }

          final textScale = MediaQuery.textScalerOf(context).scale(1);
          if (constraints.maxWidth < 380 || textScale > 1.2) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                primaryAction!,
                const SizedBox(height: 8),
                secondaryAction!,
              ],
            );
          }

          return Row(
            children: [
              Expanded(flex: 2, child: secondaryAction!),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: primaryAction!),
            ],
          );
        },
      ),
    );
  }
}

class AppModalButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final bool primary;
  final bool loading;

  const AppModalButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = AppColors.primary,
    this.loading = false,
  }) : primary = true;

  const AppModalButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  })  : primary = false,
        color = AppColors.textBody;

  @override
  Widget build(BuildContext context) {
    final content = loading
        ? const SizedBox(
            width: 18,
            height: 18,
            child:
                CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          );

    if (primary) {
      return ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: color.withValues(alpha: 0.65),
          disabledForegroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: content,
      );
    }

    return OutlinedButton(
      onPressed: loading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textBody,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.border),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: content,
    );
  }
}

class AppModalNotice extends StatelessWidget {
  final String text;
  final Color color;
  final TextAlign textAlign;

  const AppModalNotice({
    super.key,
    required this.text,
    required this.color,
    this.textAlign = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        textAlign: textAlign,
        style: const TextStyle(
          fontSize: 13,
          height: 1.45,
          color: AppColors.textBody,
        ),
      ),
    );
  }
}

class AppModalPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AppModalPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: child,
    );
  }
}

/// Confirmação de saída no mesmo padrão dos demais modais, mantendo os
/// estados de processamento e erro controlados pelo fluxo de autenticação.
class AppLogoutModal extends StatelessWidget {
  final bool closing;
  final bool attempted;
  final String? error;
  final VoidCallback onClose;
  final VoidCallback onLogout;

  const AppLogoutModal({
    super.key,
    required this.closing,
    required this.attempted,
    required this.error,
    required this.onClose,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return AppModal(
      title: 'Sair do Siga',
      icon: Icons.logout,
      maxWidth: 440,
      onClose: attempted ? () {} : onClose,
      secondaryAction: attempted
          ? null
          : AppModalButton.secondary(
              label: 'Cancelar',
              onPressed: onClose,
            ),
      primaryAction: AppModalButton.primary(
        label: closing
            ? 'Saindo...'
            : error != null
                ? 'Tentar novamente'
                : 'Sair',
        icon: error != null ? Icons.refresh : Icons.logout,
        color: AppColors.danger,
        loading: closing,
        onPressed: closing ? null : onLogout,
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.danger.withValues(alpha: 0.10),
            child: const Icon(Icons.logout, size: 30, color: AppColors.danger),
          ),
          const SizedBox(height: 14),
          Text(
            closing
                ? 'Encerrando sua sessão...'
                : error != null
                    ? 'Não foi possível concluir a saída'
                    : 'Tem certeza que deseja sair?',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            closing
                ? 'Aguarde a exclusão segura da sessão armazenada.'
                : error ??
                    'Você precisará informar seu e-mail e senha novamente para acessar o sistema.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: error != null ? AppColors.dangerText : AppColors.textBody,
            ),
          ),
          if (closing) ...[
            const SizedBox(height: 18),
            const LinearProgressIndicator(color: AppColors.primary),
          ],
          if (error != null) ...[
            const SizedBox(height: 14),
            AppModalNotice(
              text: error!,
              color: AppColors.danger,
            ),
          ],
        ],
      ),
    );
  }
}
