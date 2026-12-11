import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import 'app_modal.dart';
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
      final seletor = _SeletorUnidade(
        idSelecionado: valorSel,
        unidades: unidadesAtivas,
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
          if (constraints.maxWidth < 340 || escala > 1.4) {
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
                      Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          if (estiloDashboard) _PerfilHeader(),
                          if (valorSel != null && (!estiloDashboard || unidadesAtivas.length > 1))
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: _SeletorUnidade(
                                idSelecionado: valorSel,
                                unidades: unidadesAtivas,
                              ),
                            ),
                          if (acoesHeader != null) ...acoesHeader!,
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


// Seletor compartilhado entre os cabeçalhos.
class _SeletorUnidade extends StatelessWidget {
  final int? idSelecionado;
  final List<dynamic> unidades;

  const _SeletorUnidade({
    required this.idSelecionado,
    required this.unidades,
  });

  Future<void> _abrir(BuildContext context) async {
    final id = await showDialog<int>(
      context: context,
      builder: (_) => _DialogoUnidades(
        unidades: unidades,
        idSelecionado: idSelecionado,
      ),
    );

    if (!context.mounted || id == null || !state.logado ||
        state.encerrandoSessao || id == state.idUnidadeAtiva) {
      return;
    }

    // Revalida a disponibilidade, caso os dados tenham mudado
    // enquanto o seletor estava aberto.
    if (!state.unidades.any((u) =>
        u['id_unidade'] == id && u['status_unidade'] == 'ativo')) {
      return;
    }
    state.trocarUnidade(id);
  }

  @override
  Widget build(BuildContext context) {
    final nome = unidades
        .where((u) => u['id_unidade'] == idSelecionado)
        .map((u) => u['nome_unidade'].toString())
        .join();
    final raio = BorderRadius.circular(8);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: raio,
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: idSelecionado == null ? null : () => _abrir(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.business_outlined,
                  size: 21, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Unidade atual',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    Text(
                      nome.isEmpty ? 'Selecionar unidade' : nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13,
                          fontWeight: FontWeight.w600, color: AppColors.textDark),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.keyboard_arrow_down,
                  size: 19, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogoUnidades extends StatefulWidget {
  final List<dynamic> unidades;
  final int? idSelecionado;

  const _DialogoUnidades({
    required this.unidades,
    required this.idSelecionado,
  });

  @override
  State<_DialogoUnidades> createState() => _DialogoUnidadesState();
}

class _DialogoUnidadesState extends State<_DialogoUnidades> {
  final _busca = TextEditingController();
  final _rolagem = ScrollController();
  String _termo = '';

  String _normalizar(String texto) {
    var resultado = texto.toLowerCase().trim();
    const grupos = <String, String>{
      'a': 'áàâãä', 'e': 'éèêë', 'i': 'íìîï',
      'o': 'óòôõö', 'u': 'úùûü', 'c': 'ç',
    };
    grupos.forEach((letra, acentos) {
      for (final acento in acentos.split('')) {
        resultado = resultado.replaceAll(acento, letra);
      }
    });
    return resultado;
  }

  void _filtrar(String valor) {
    setState(() => _termo = _normalizar(valor));
    if (_rolagem.hasClients) _rolagem.jumpTo(0);
  }

  @override
  void dispose() {
    _busca.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtradas = widget.unidades.where((u) =>
        _normalizar(u['nome_unidade'].toString()).contains(_termo)).toList();
    final atual = widget.unidades
        .where((u) => u['id_unidade'] == widget.idSelecionado)
        .map((u) => u['nome_unidade'].toString()).join();

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final altura = MediaQuery.sizeOf(context).height * .65;
          // Com teclado aberto, respeita também o espaço real disponível.
          final limite = constraints.maxHeight < altura
              ? constraints.maxHeight : altura;
          return SizedBox(
            width: 420,
            height: limite,
            child: Column(
              children: [
                Container(
                  color: AppColors.primary,
                  padding: const EdgeInsets.only(left: 14, right: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.business_outlined, color: Colors.white),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text('Selecionar unidade',
                          style: TextStyle(color: Colors.white,
                            fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _busca,
                        onChanged: _filtrar,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Buscar unidade...',
                          prefixIcon: const Icon(Icons.search, size: 20),
                          suffixIcon: _busca.text.isEmpty ? null : IconButton(
                            tooltip: 'Limpar pesquisa',
                            onPressed: () {
                              _busca.clear();
                              _filtrar('');
                            },
                            icon: const Icon(Icons.close, size: 18),
                          ),
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.bgMain,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('${filtradas.length} de ${widget.unidades.length} unidades',
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Expanded(
                  child: filtradas.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('Nenhuma unidade encontrada.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textMuted)),
                          ),
                        )
                      : Scrollbar(
                          controller: _rolagem,
                          child: ListView.separated(
                            controller: _rolagem,
                            padding: EdgeInsets.zero,
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            itemCount: filtradas.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1, color: AppColors.border),
                            itemBuilder: (context, index) {
                              final u = filtradas[index];
                              final id = u['id_unidade'] as int;
                              final selecionada = id == widget.idSelecionado;
                              return Material(
                                color: selecionada
                                    ? const Color(0xFFEDF5FF) : Colors.white,
                                child: InkWell(
                                  onTap: () => Navigator.of(context).pop(id),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 9),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 32, height: 32,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE3EEFC),
                                            borderRadius: BorderRadius.circular(7),
                                          ),
                                          child: const Icon(Icons.business_outlined,
                                              size: 18, color: AppColors.primary),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(u['nome_unidade'].toString(),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: selecionada
                                                  ? FontWeight.w700 : FontWeight.w500,
                                              color: selecionada
                                                  ? AppColors.primary : AppColors.textDark,
                                            )),
                                        ),
                                        if (selecionada) ...[
                                          const SizedBox(width: 8),
                                          const Icon(Icons.check_circle_outline,
                                              size: 20, color: Color(0xFF198754)),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
                // Em telas muito baixas (por exemplo, com teclado),
                // prioriza a pesquisa e a área rolável.
                if (limite >= 300) ...[
                  const Divider(height: 1, color: AppColors.border),
                  Container(
                    color: AppColors.bgMain,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline,
                            size: 20, color: Color(0xFF198754)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Unidade atual',
                                  style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                              Text(atual, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13,
                                    fontWeight: FontWeight.w600, color: AppColors.textDark)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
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
      canPop: !_tentouSair,
      child: AppLogoutModal(
        closing: _encerrando,
        attempted: _tentouSair,
        error: _erro,
        onClose: () => Navigator.of(context).pop(),
        onLogout: _sair,
      ),
    );
  }
}
