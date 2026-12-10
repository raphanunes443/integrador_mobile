import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/sistema_state.dart';

class ShellLayout extends StatelessWidget {
  final String rotaAtiva, titulo, subtitulo;
  final IconData icone;
  final Function(String) onNavegar;
  final List<Widget>? acoesHeader;
  final Widget child;
  final bool estiloDashboard;
  final bool acoesAoLadoDaUnidade;

  const ShellLayout({
    super.key, required this.rotaAtiva, required this.titulo, required this.subtitulo,
    required this.icone, required this.onNavegar, this.acoesHeader, required this.child,
    this.estiloDashboard = false,
    this.acoesAoLadoDaUnidade = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 860;
    final unidadesAtivas = state.unidades.where((u) => u['status_unidade'] == 'ativo').toList();
    final idsAtivos = unidadesAtivas.map((u) => u['id_unidade']).toList();
    final valorSel = idsAtivos.contains(state.idUnidadeAtiva)
        ? state.idUnidadeAtiva
        : (idsAtivos.isNotEmpty ? idsAtivos.first as int : null);

    final usarLinhaDeAcoes = acoesAoLadoDaUnidade &&
        !estiloDashboard && (acoesHeader?.isNotEmpty ?? false);

    Widget linhaDeAcoes() {
      final seletor = Container(
  padding: const EdgeInsets.symmetric(horizontal: 12),
  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(60), border: Border.all(color: AppColors.border)),
  child: DropdownButtonHideUnderline(
    child: DropdownButton<int>(
      value: valorSel,
      isExpanded: true,
      icon: const Icon(Icons.swap_horiz, size: 18, color: AppColors.primary),
      items: unidadesAtivas.map((u) => DropdownMenuItem<int>(
        value: u['id_unidade'] as int,
        child: Text(u['nome_unidade'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      )).toList(),
      onChanged: (v) { if (v != null) state.trocarUnidade(v); },
    ),
  ),
);
      final acoes = Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: acoesHeader!,
      );

      return LayoutBuilder(
        builder: (context, constraints) {
          final escala = MediaQuery.textScalerOf(context).scale(1);
          if (valorSel == null) {
            return Align(alignment: Alignment.centerRight, child: acoes);
          }
          if (constraints.maxWidth < 260 || escala > 1.4) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: seletor,
                  ),
                ),
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: acoes),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: seletor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              acoes,
            ],
          );
        },
      );
    }

    return Scaffold(
      appBar: isDesktop ? null : AppBar(
        backgroundColor: estiloDashboard ? AppColors.bgMain : Colors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: estiloDashboard ? 0 : null,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: estiloDashboard
            ? null
            : Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      drawer: isDesktop ? null : Drawer(child: _Sidebar(rotaAtiva: rotaAtiva, onNavegar: onNavegar)),
      body: Row(
        children: [
          if (isDesktop)
            Container(
              decoration: const BoxDecoration(border: Border(right: BorderSide(color: Color(0xFFE8EDF5)))),
              child: _Sidebar(rotaAtiva: rotaAtiva, onNavegar: onNavegar),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isDesktop ? 32 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16, runSpacing: 12,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icone, color: AppColors.primary, size: 24),
                              const SizedBox(width: 10),
                              if (usarLinhaDeAcoes)
                                Flexible(child: Text(titulo, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textDark)))
                              else
                                Text(titulo, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(subtitulo, style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
                        ],
                      ),
                      if (!usarLinhaDeAcoes)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (estiloDashboard) Flexible(child: _PerfilHeader()),
                          if (estiloDashboard && unidadesAtivas.length > 1) const SizedBox(width: 12),
                          if (valorSel != null && (!estiloDashboard || unidadesAtivas.length > 1))
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(60), border: Border.all(color: AppColors.border)),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int>(
                                  value: valorSel,
                                  icon: const Icon(Icons.swap_horiz, size: 18, color: AppColors.primary),
                                  items: unidadesAtivas.map((u) => DropdownMenuItem<int>(
                                    value: u['id_unidade'] as int,
                                    child: Text(u['nome_unidade'].toString(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                  )).toList(),
                                  onChanged: (v) { if (v != null) state.trocarUnidade(v); },
                                ),
                              ),
                            ),
                          if (acoesHeader != null) ...[const SizedBox(width: 12), ...acoesHeader!],
                        ],
                      ),
                    ],
                  ),
                  if (usarLinhaDeAcoes) ...[
                    const SizedBox(height: 12),
                    linhaDeAcoes(),
                  ],
                  const SizedBox(height: 24),
                  child,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PerfilHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.apartment, size: 14, color: AppColors.textMuted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            state.nomeCliente,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFE3EEFC),
            borderRadius: BorderRadius.circular(60),
          ),
          child: Text(
            state.tipoUsuarioFormatado,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.primaryDark),
          ),
        ),
      ],
    );
  }
}

class _Sidebar extends StatelessWidget {
  final String rotaAtiva;
  final Function(String) onNavegar;
  const _Sidebar({required this.rotaAtiva, required this.onNavegar});

  @override
  Widget build(BuildContext context) {
    final atrasadas = state.aulas.where((a) => a['status_aula'] == 'agendada' && DateTime.parse(a['data_aula'].toString()).isBefore(DateTime.now())).length;

    return Container(
      width: 265, color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.meeting_room, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Siga', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    Text('Sistema Multi-Tenant', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 28, color: AppColors.bgMain, thickness: 2),
          Expanded(
            child: ListView(
              children: [
                _nav(context, Icons.pie_chart, 'Dashboard', '/dashboard'),
                _nav(context, Icons.admin_panel_settings, 'Painel Coordenador', '/coordenador', badge: atrasadas > 0 ? '$atrasadas' : null),
                const Padding(padding: EdgeInsets.fromLTRB(14, 14, 14, 6), child: Text('CADASTROS & AMBIENTES', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF9AABBF)))),
                _nav(context, Icons.business, 'Unidades', '/unidades'),
                _nav(context, Icons.door_front_door, 'Salas', '/salas'),
                _nav(context, Icons.book, 'Cursos', '/cursos'),
                _nav(context, Icons.calendar_month, 'Cronograma Aulas', '/cronograma'),
                _nav(context, Icons.map, 'Mapa de Salas', '/mapa'),
                _nav(context, Icons.event_busy, 'Recessos', '/recessos'),
                const Padding(padding: EdgeInsets.fromLTRB(14, 14, 14, 6), child: Text('ADMINISTRAÇÃO', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF9AABBF)))),
                _nav(context, Icons.people, 'Usuários (ADM)', '/usuarios'),
                _nav(context, Icons.key, 'Alterar Senha', '/resetar-senha'),
              ],
            ),
          ),
          const Divider(color: Color(0xFFEDF2F9)),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: const Color(0xFFEEF2F9), child: Text(state.nomeUsuario.isNotEmpty ? state.nomeUsuario[0].toUpperCase() : '?')),
            title: Text(state.nomeUsuario, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: Text(state.nomeCliente, style: const TextStyle(fontSize: 11, color: AppColors.primary)),
          ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _confirmarSaida(context),
              icon: const Icon(Icons.logout, size: 16),
              label: const Text('Sair'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60))),
            ),
          ),
        ],
      ),
    );
  }

  /// Confirma a saída e aguarda a exclusão da sessão armazenada.
  Future<void> _confirmarSaida(BuildContext context) async {
    if (state.encerrandoSessao) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DialogoSaida(),
    );

    // O main.dart observa state.logado e redireciona para o login.
    // Não navegar antes da confirmação da exclusão persistente.
  }

  Widget _nav(BuildContext context, IconData icon, String label, String rota, {String? badge}) {
    final ativo = rotaAtiva == rota;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: InkWell(
        onTap: () {
          if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) Navigator.pop(context);
          onNavegar(rota);
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: ativo ? AppColors.primary : Colors.transparent, borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              Icon(icon, size: 18, color: ativo ? Colors.white : const Color(0xFF8A9BB5)),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: ativo ? Colors.white : const Color(0xFF5A6A7E)))),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFFF6B6B), borderRadius: BorderRadius.circular(60)),
                  child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// CONFIRMAÇÃO E ENCERRAMENTO DA SESSÃO
// ============================================================

class _DialogoSaida extends StatefulWidget {
  const _DialogoSaida();

  @override
  State<_DialogoSaida> createState() => _DialogoSaidaState();
}

class _DialogoSaidaState extends State<_DialogoSaida> {
  bool _encerrando = false;
  bool _tentouSair = false;
  String? _erro;

  Future<void> _sair() async {
    if (_encerrando || state.encerrandoSessao) return;

    setState(() {
      _encerrando = true;
      _tentouSair = true;
      _erro = null;
    });

    try {
      await state.logout();

      if (!mounted) return;

      // SistemaState registra falhas de exclusão em vez de
      // necessariamente lançar uma exceção.
      final erro = state.erroEncerramentoSessao;
      if (erro != null || state.logado || state.encerrandoSessao) {
        setState(() {
          _encerrando = false;
          _erro = erro ??
              'Não foi possível confirmar a saída. Tente novamente.';
        });
        return;
      }

      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _encerrando = false;
        _erro = 'Não foi possível encerrar a sessão. Tente novamente.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Mantém a proteção durante a exclusão da sessão.
      canPop: !_tentouSair,
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 24,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cabeçalho do modal.
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDE8E8),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.logout,
                          size: 22,
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sair do sistema',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Encerramento de sessão',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_tentouSair)
                        IconButton(
                          tooltip: 'Fechar',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),

                // Conteúdo: confirmação, processamento ou falha.
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _encerrando
                            ? 'Encerrando sua sessão...'
                            : _erro != null
                                ? 'Não foi possível concluir a saída'
                                : 'Deseja realmente sair da sua conta?',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _encerrando
                            ? 'Aguarde a exclusão da sessão armazenada.'
                            : _erro ??
                                'Você precisará informar seu e-mail e senha novamente para acessar o sistema.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: _erro != null
                              ? AppColors.danger
                              : AppColors.textMuted,
                        ),
                      ),
                      if (_encerrando) ...[
                        const SizedBox(height: 18),
                        const LinearProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ],
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),

                // Rodapé com ações alinhadas à direita.
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (!_tentouSair)
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textMuted,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Cancelar',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ElevatedButton.icon(
                        onPressed: _encerrando ? null : _sair,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: _encerrando
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.textMuted,
                                ),
                              )
                            : Icon(
                                _erro != null ? Icons.refresh : Icons.logout,
                                size: 16,
                              ),
                        label: Text(
                          _encerrando
                              ? 'Saindo...'
                              : _erro != null
                                  ? 'Tentar novamente'
                                  : 'Sair',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
