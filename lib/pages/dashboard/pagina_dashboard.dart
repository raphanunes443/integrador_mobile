import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/sistema_state.dart';
import '../../widgets/app_modal.dart';
import '../../widgets/card_painel.dart';
import '../../widgets/shell_layout.dart';

class PaginaDashboard extends StatelessWidget {
  final Function(String) onNavegar;
  const PaginaDashboard({super.key, required this.onNavegar});

  @override
  Widget build(BuildContext context) {
    return ShellLayout(
      rotaAtiva: '/dashboard', titulo: 'Dashboard',
      subtitulo: 'Bem-vindo(a), ${state.nomeUsuario}!',
      icone: Icons.pie_chart, onNavegar: onNavegar,
      estiloDashboard: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _stat('${state.unidades.length}', 'Unidades', Icons.business)),
              const SizedBox(width: 12),
              Expanded(child: _stat('${state.cursos.length}', 'Cursos', Icons.book)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _stat('${state.usuarios.length}', 'Funcionários', Icons.people)),
              const SizedBox(width: 12),
              Expanded(child: _stat('${state.salas.length}', 'Salas', Icons.door_front_door)),
            ],
          ),
          const SizedBox(height: 20),
          CardPainel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.explore, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text('Navegação Rápida', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                  ],
                ),
                const SizedBox(height: 16),
                _atalhos(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Pergunta "Tem certeza?" antes de sair do app.
  void _confirmarSaida(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AppModal(
        title: 'Sair do Siga',
        icon: Icons.logout,
        maxWidth: 440,
        onClose: () => Navigator.pop(ctx),
        secondaryAction: AppModalButton.secondary(
          label: 'Cancelar',
          onPressed: () => Navigator.pop(ctx),
        ),
        primaryAction: AppModalButton.primary(
          label: 'Sair',
          icon: Icons.logout,
          color: AppColors.danger,
          onPressed: () {
            Navigator.pop(ctx);
            state.logout();
            onNavegar('/login');
          },
        ),
        child: const Column(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.dangerBg,
              child: Icon(Icons.logout, size: 30, color: AppColors.danger),
            ),
            SizedBox(height: 14),
            Text('Tem certeza que deseja sair?', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                color: AppColors.textDark)),
            SizedBox(height: 8),
            Text('Você precisará entrar novamente para acessar o sistema.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.textBody)),
          ],
        ),
      ),
    );
  }

  /// Atalhos só com texto. Celular: 2 por linha (o "Sair" ocupa a última linha inteira).
  /// Tela larga: todos na mesma linha, como na foto.
  Widget _atalhos(BuildContext context) {
    final itens = <_Atalho>[
      _Atalho('Unidades', () => onNavegar('/unidades')),
      _Atalho('Cursos', () => onNavegar('/cursos')),
      _Atalho('Salas', () => onNavegar('/salas')),
      _Atalho('Cronograma', () => onNavegar('/cronograma')),
      _Atalho('Mapa de Salas', () => onNavegar('/mapa')),
      _Atalho('Usuários', () => onNavegar('/usuarios')),
      _Atalho('Sair', () => _confirmarSaida(context), perigo: true),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        const espaco = 12.0;
        final colunas = c.maxWidth >= 700 ? itens.length : 2;
        final larg = (c.maxWidth - espaco * (colunas - 1)) / colunas;
        return Wrap(
          spacing: espaco, runSpacing: espaco,
          children: [
            for (int i = 0; i < itens.length; i++)
              SizedBox(
                width: (colunas == 2 && i == itens.length - 1 && itens.length.isOdd) ? c.maxWidth : larg,
                child: _botaoAtalho(itens[i]),
              ),
          ],
        );
      },
    );
  }

  Widget _botaoAtalho(_Atalho a) => InkWell(
    onTap: a.tap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: a.perigo ? AppColors.danger : const Color(0xFFEEF3FA)),
      ),
      child: Text(
        a.nome, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w500,
          color: a.perigo ? AppColors.danger : AppColors.textBody,
        ),
      ),
    ),
  );

  Widget _stat(String num, String label, IconData icon) => Container(
    padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Stack(
      children: [
        // Número e nome centralizados no card.
        SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                num,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.textDark),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1, style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
              ),
            ],
          ),
        ),
        // Ícone claro no canto de cima, à direita.
        Positioned(
          top: 0, right: 0,
          child: Icon(icon, size: 24, color: AppColors.primary.withValues(alpha: 0.2)),
        ),
      ],
    ),
  );
}

class _Atalho {
  final String nome;
  final VoidCallback tap;
  final bool perigo;
  const _Atalho(this.nome, this.tap, {this.perigo = false});
}
