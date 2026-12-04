
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/sistema_state.dart';
import '../../widgets/card_painel.dart';
import '../../widgets/shell_layout.dart';
import 'pagina_cadastrar_usuario.dart';

class PaginaUsuariosAdm extends StatefulWidget {
  final Function(String) onNavegar;

  const PaginaUsuariosAdm({
    super.key,
    required this.onNavegar,
  });

  @override
  State<PaginaUsuariosAdm> createState() =>
      _PaginaUsuariosAdmState();
}

class _PaginaUsuariosAdmState
    extends State<PaginaUsuariosAdm> {
  // ==========================================================
  // CONTROLADORES E VARIÁVEIS
  // ==========================================================

  final _busca = TextEditingController();

  String _filtro = '';
  int _pagina = 0;
  bool _ocupado = false;

  static const int _registrosPorPagina = 8;

  bool get _admin =>
      state.logado &&
      state.tipoUsuario == 'admin_cliente';

  // ==========================================================
  // INICIALIZAÇÃO
  // ==========================================================

  @override
  void initState() {
    super.initState();

    state.addListener(_estadoAlterado);
  }

  void _estadoAlterado() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    state.removeListener(_estadoAlterado);

    _busca.dispose();

    super.dispose();
  }

  // ==========================================================
  // CADASTRO DE NOVOS USUÁRIOS
  // ==========================================================

  bool get _podeAbrirCadastro =>
      _admin &&
      state.podeCadastrarUsuario &&
      !_ocupado &&
      !state.carregando &&
      !state.carregandoUnidades;

  Future<void> _abrirCadastro() async {
    if (!_podeAbrirCadastro) return;

    final idResponsavel = state.idUsuario;
    final idOrganizacao = state.idCliente;

    FocusScope.of(context).unfocus();
    setState(() => _ocupado = true);

    try {
      final cadastrado = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => const PaginaCadastrarUsuario(),
        ),
      );

      if (!mounted ||
          !state.possuiSessao ||
          !_admin ||
          state.idUsuario != idResponsavel ||
          state.idCliente != idOrganizacao) {
        return;
      }

      if (cadastrado == true) {
        // O SistemaState já atualiza a lista após o cadastro.
        // Limpa a pesquisa para não ocultar o novo registro.
        _limparBusca();
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Widget _buildCabecalhoListagem() {
    return const Row(
      children: [
        Icon(
          Icons.people_outline,
          color: AppColors.primary,
          size: 20,
        ),
        SizedBox(width: 7),
        Expanded(
          child: Text(
            'Lista de Usuários',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );

  }

  Widget _buildBotaoNovoUsuario() {
    return ElevatedButton(
      onPressed: _podeAbrirCadastro ? _abrirCadastro : null,
      child: const Text(
        'Novo usuário',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );

  }

  // ==========================================================
  // ATUALIZAR USUÁRIOS
  // ==========================================================

  Future<void> _atualizarUsuarios() async {
    if (!_admin || _ocupado || state.carregando) {
      return;
    }

    setState(() => _ocupado = true);

    try {
      await state.carregarDados();
    } catch (_) {
      if (mounted) {
        state.setFlash(
          'Não foi possível atualizar os usuários.',
          ok: false,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  // ==========================================================
  // BUSCAR USUÁRIOS
  // ==========================================================

  void _buscar() {
    setState(() {
      _filtro = _busca.text.trim().toLowerCase();
      _pagina = 0;
    });
  }

  void _limparBusca() {
    _busca.clear();

    setState(() {
      _filtro = '';
      _pagina = 0;
    });
  }

  // ==========================================================
  // FORMATAR PERFIL
  // ==========================================================

  String _formatarPerfil(dynamic perfil) {
    switch (perfil?.toString()) {
      case 'admin_cliente':
        return 'Administrador';

      case 'gerente':
        return 'Gerente';

      case 'usuario':
        return 'Usuário';

      case 'visualizador':
        return 'Visualizador';

      default:
        return perfil?.toString() ?? '—';
    }
  }

  // ==========================================================
  // FORMATAR STATUS
  // ==========================================================

  String _formatarStatus(dynamic status) {
    switch (status?.toString()) {
      case 'ativo':
        return 'Ativo';

      case 'pendente':
        return 'Pendente';

      case 'inativo':
        return 'Inativo';

      case 'bloqueado':
        return 'Bloqueado';

      default:
        return status?.toString() ?? '—';
    }
  }

  // ==========================================================
  // VERIFICAR PERMISSÃO DE ALTERAÇÃO
  // ==========================================================

  bool _podeAlterarUsuario(
    Map<String, dynamic> usuario,
  ) {
    if (!_admin || usuario['id_usuario'] == state.idUsuario) {
      return false;
    }

    // Contas administrativas só podem ser aprovadas.
    if (usuario['tipo_usuario'] == 'admin_cliente') {
      return ['pendente', 'inativo'].contains(usuario['status_usuario']);
    }

    return true;
  }

  bool _podeExecutarStatus(Map<String, dynamic> usuario, String novoStatus) {
    if (!_podeAlterarUsuario(usuario)) return false;
    final atual = usuario['status_usuario'];
    if (usuario['tipo_usuario'] == 'admin_cliente') {
      return novoStatus == 'ativo' && ['pendente', 'inativo'].contains(atual);
    }
    return (novoStatus == 'ativo' && ['pendente', 'inativo', 'bloqueado'].contains(atual)) ||
        (novoStatus == 'bloqueado' && atual == 'ativo');
  }

  // ==========================================================
  // INDICADOR DE STATUS
  // ==========================================================

  Widget _status(
    String status, {
    bool compacto = false,
  }) {
    Color fundo;
    Color cor;

    switch (status) {
      case 'ativo':
        fundo = AppColors.successBg;
        cor = AppColors.successText;
        break;

      case 'pendente':
      case 'inativo':
        fundo = const Color(0xFFFFF3CD);
        cor = const Color(0xFF856404);
        break;

      case 'bloqueado':
        fundo = AppColors.dangerBg;
        cor = AppColors.dangerText;
        break;

      default:
        fundo = AppColors.bgMain;
        cor = AppColors.textMuted;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 5 : 10,
        vertical: compacto ? 5 : 6,
      ),

      decoration: BoxDecoration(
        color: fundo,

        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        _formatarStatus(status),

        textAlign: TextAlign.center,

        softWrap: true,

        style: TextStyle(
          fontSize: compacto ? 11 : 12,

          fontWeight: FontWeight.w600,

          color: cor,
        ),
      ),
    );
  }

  // ==========================================================
  // ALTERAR STATUS DO USUÁRIO
  // ==========================================================

  Future<void> _alterarStatus(
    Map<String, dynamic> usuario,
    String novoStatus,
  ) async {
    if (_ocupado ||
        state.carregando ||
        !_podeExecutarStatus(usuario, novoStatus)) {
      return;
    }

    final idUsuario = usuario['id_usuario'];

    if (idUsuario is! int) {
      state.setFlash(
        'Identificador de usuário inválido.',
        ok: false,
      );

      return;
    }

    final statusAtual =
        (usuario['status_usuario'] ?? '')
            .toString();

    final nome =
        (usuario['nome_usuario'] ?? 'Usuário')
            .toString();

    String acao;

    if (novoStatus == 'bloqueado') {
      acao = 'Bloquear';
    } else if (statusAtual == 'bloqueado') {
      acao = 'Desbloquear';
    } else {
      acao = 'Aprovar';
    }

    setState(() => _ocupado = true);

    try {
      final confirmar = await _confirmarStatus(
        nome: nome,
        acao: acao,
        bloquear: novoStatus == 'bloqueado',
        administrador: usuario['tipo_usuario'] == 'admin_cliente',
      );

      if (confirmar != true || !mounted) {
        return;
      }

      // Revalida a conta atual antes de enviar a operação.
      final atuais = state.usuarios.where((u) => u['id_usuario'] == idUsuario);
      if (atuais.isEmpty || !_podeExecutarStatus(atuais.first, novoStatus)) {
        state.setFlash('O status do usuário mudou. Atualize a lista.', ok: false);
        return;
      }

      await state.alterarStatusUsuario(
        idUsuario,
        novoStatus,
      );
    } catch (_) {
      if (mounted) {
        state.setFlash(
          'Não foi possível alterar o usuário.',
          ok: false,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  // ==========================================================
  // BOTÕES RESPONSIVOS DOS MODAIS
  // ==========================================================

  Widget _rodapeModal({
    required Widget secundario,
    Widget? principal,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: AppColors.bgMain,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        if (principal == null) {
          return Align(alignment: Alignment.centerRight, child: secundario);
        }
        // Em telas estreitas, cada botão ocupa uma linha inteira.
        final escala = MediaQuery.textScalerOf(context).scale(1);
        if (constraints.maxWidth < 380 || escala > 1.2) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [principal, const SizedBox(height: 8), secundario],
          );
        }
        return Row(children: [
          Expanded(flex: 2, child: secundario),
          const SizedBox(width: 12),
          Expanded(flex: 3, child: principal),
        ]);
      }),
    );
  }

  Widget _botaoSecundario(String texto, VoidCallback onPressed) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textBody,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.border),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(texto, textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
    );
  }

  Widget _botaoPrincipal(String texto, IconData icone, Color cor,
      VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: cor, foregroundColor: Colors.white,
        minimumSize: const Size(0, 48), elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center,
        children: [Icon(icone, size: 18), const SizedBox(width: 8),
          Flexible(child: Text(texto, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)))],
      ),
    );
  }

  // ==========================================================
  // CONFIRMAÇÃO NO PADRÃO VISUAL DO SIGA
  // ==========================================================

  Future<bool?> _confirmarStatus({
    required String nome,
    required String acao,
    required bool bloquear,
    required bool administrador,
  }) {
    final cor = bloquear ? AppColors.danger :
        acao == 'Desbloquear' ? AppColors.primary : AppColors.success;
    final icone = bloquear ? Icons.block :
        acao == 'Desbloquear' ? Icons.lock_open_outlined : Icons.check_circle_outline;
    final efeito = bloquear
        ? 'O usuário ficará impedido de acessar o sistema.'
        : administrador
            ? 'A conta será liberada com privilégios de administrador da organização.'
            : 'A conta será liberada para acesso ao sistema, mediante credenciais válidas.';
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                color: AppColors.primary,
                padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                child: Row(children: [
                  const Icon(Icons.shield_outlined, color: Colors.white, size: 21),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('Confirmar operação', style: TextStyle(
                    color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700))),
                  IconButton(tooltip: 'Cancelar', color: Colors.white,
                    onPressed: () => Navigator.pop(ctx, false), icon: const Icon(Icons.close)),
                ]),
              ),
              Padding(padding: const EdgeInsets.all(20), child: Column(children: [
                CircleAvatar(radius: 30, backgroundColor: cor.withValues(alpha: 0.10),
                  child: Icon(icone, size: 32, color: cor)),
                const SizedBox(height: 14),
                Text('$acao ${administrador ? 'administrador' : 'usuário'}?',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 18,
                    fontWeight: FontWeight.w700, color: AppColors.textDark)),
                const SizedBox(height: 8),
                Text(nome, textAlign: TextAlign.center, style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark)),
                const SizedBox(height: 12),
                Container(width: double.infinity, padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: cor.withValues(alpha: 0.08),
                    border: Border.all(color: cor.withValues(alpha: 0.25)),
                    borderRadius: BorderRadius.circular(8)),
                  child: Text(efeito, textAlign: TextAlign.center, style: const TextStyle(
                    fontSize: 13, height: 1.45, color: AppColors.textBody))),
              ])),
              _rodapeModal(
                secundario: _botaoSecundario('Cancelar', () => Navigator.pop(ctx, false)),
                principal: _botaoPrincipal('Confirmar ${acao.toLowerCase() == 'aprovar' ? 'aprovação' : bloquear ? 'bloqueio' : 'desbloqueio'}',
                  icone, cor, () => Navigator.pop(ctx, true)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // VISUALIZAR DETALHES DO USUÁRIO
  // ==========================================================

  Future<void> _verDetalhes(Map<String, dynamic> usuario) async {
    String valor(String campo, {String fallback = 'Não informado'}) {
      final texto = (usuario[campo] ?? '').toString().trim();
      return texto.isEmpty ? fallback : texto;
    }

    final nome = valor('nome_usuario', fallback: 'Usuário');
    final perfil = _formatarPerfil(usuario['tipo_usuario']);
    final status = valor('status_usuario', fallback: '');
    final ehEu = usuario['id_usuario'] == state.idUsuario;
    final partes = nome.split(RegExp(r'\s+'));
    final iniciais = (partes.first.characters.first +
        (partes.length > 1 ? partes.last.characters.first : ''))
        .toUpperCase();

    final podeAlterar = _podeExecutarStatus(
        usuario, status == 'ativo' ? 'bloqueado' : 'ativo') &&
        !_ocupado && !state.carregando;
    final String? acao = !podeAlterar ? null :
        status == 'pendente' || status == 'inativo' ?
          (usuario['tipo_usuario'] == 'admin_cliente' ? 'Aprovar administrador' : 'Aprovar usuário') :
        status == 'ativo' ? 'Bloquear usuário' :
        status == 'bloqueado' ? 'Desbloquear usuário' : null;
    final corAcao = status == 'ativo' ? AppColors.danger :
        status == 'bloqueado' ? AppColors.primary : AppColors.success;

    Widget tituloSecao(IconData icone, String titulo) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Icon(icone, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(titulo, style: const TextStyle(
          fontSize: 14, fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ))),
      ]),
    );

    Widget campo(String rotulo, String texto, {IconData? icone}) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (icone != null) ...[
            Padding(padding: const EdgeInsets.only(top: 3),
              child: Icon(icone, size: 18, color: AppColors.textMuted)),
            const SizedBox(width: 10),
          ],
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rotulo, style: const TextStyle(fontSize: 11,
                color: AppColors.textMuted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              SelectableText(texto, style: const TextStyle(fontSize: 13,
                height: 1.35, color: AppColors.textDark)),
            ],
          )),
        ]);

    Widget painel(Widget child) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: child,
    );

    final escolhido = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560,
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.88),
          child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Cabeçalho.
            Container(
              color: AppColors.primary,
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              child: Row(children: [
                const Icon(Icons.manage_accounts_outlined, color: Colors.white, size: 21),
                const SizedBox(width: 10),
                const Expanded(child: Text('Gerenciar Usuário',
                  style: TextStyle(color: Colors.white, fontSize: 16,
                    fontWeight: FontWeight.w700))),
                IconButton(tooltip: 'Fechar', color: Colors.white,
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    CircleAvatar(radius: 30,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                      child: Text(iniciais, style: const TextStyle(fontSize: 22,
                        fontWeight: FontWeight.w700, color: AppColors.primary))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nome, style: const TextStyle(fontSize: 17,
                          fontWeight: FontWeight.w700, color: AppColors.textDark)),
                        const SizedBox(height: 4),
                        Text(perfil, style: const TextStyle(fontSize: 13,
                          color: AppColors.textMuted)),
                        const SizedBox(height: 6),
                        Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center,
                          children: [_status(status), if (ehEu) const Text('Sua conta',
                            style: TextStyle(fontSize: 11, color: AppColors.primary))]),
                      ])),
                  ]),
                  const SizedBox(height: 16),
                  const Divider(color: AppColors.border, height: 1),
                  const SizedBox(height: 16),
                  tituloSecao(Icons.person_outline, 'Informações pessoais'),
                  painel(Column(children: [
                    campo('Nome completo', nome, icone: Icons.person_outline),
                    const Divider(height: 22, color: AppColors.border),
                    campo('E-mail', valor('email_usuario'), icone: Icons.email_outlined),
                    const Divider(height: 22, color: AppColors.border),
                    campo('Telefone', valor('telefone_usuario'), icone: Icons.phone_outlined),
                  ])),
                  const SizedBox(height: 18),
                  tituloSecao(Icons.shield_outlined, 'Informações de acesso'),
                  painel(LayoutBuilder(builder: (context, constraints) {
                    final cadastro = _formatarData(usuario['data_cadastro']);
                    final acesso = _formatarData(usuario['data_ultimo_acesso']);
                    final campos = [
                      campo('Perfil de acesso', perfil),
                      campo('Status da conta', _formatarStatus(status)),
                      campo('Data de cadastro', cadastro),
                      campo('Último acesso', acesso == '—' ? 'Não informado' : acesso),
                    ];
                    final largura = constraints.maxWidth < 240
                        ? constraints.maxWidth : (constraints.maxWidth - 12) / 2;
                    return Wrap(spacing: 12, runSpacing: 16, children: [
                      for (final item in campos) SizedBox(width: largura, child: item),
                    ]);
                  })),
                ],
              ),
            ),
            // Rodapé responsivo: ações exclusivamente nos detalhes.
            _rodapeModal(
              secundario: _botaoSecundario('Fechar', () => Navigator.pop(ctx)),
              principal: acao == null ? null : _botaoPrincipal(
                acao,
                status == 'ativo' ? Icons.block : status == 'bloqueado'
                    ? Icons.lock_open_outlined : Icons.check_circle_outline,
                corAcao,
                () => Navigator.pop(ctx, status == 'ativo' ? 'bloqueado' : 'ativo'),
              ),
            ),
          ]),
          ),
        ),
      ),
    );

    if (!mounted || escolhido == null) return;
    // Reutiliza a confirmação e a validação já existentes.
    await _alterarStatus(usuario, escolhido);
  }

  // ==========================================================
  // FORMATAR DATAS
  // ==========================================================

  String _formatarData(dynamic valor) {
    if (valor == null ||
        valor.toString().trim().isEmpty) {
      return '—';
    }

    final data = DateTime.tryParse(
      valor.toString(),
    );

    if (data == null) {
      return valor.toString();
    }

    final dia =
        data.day.toString().padLeft(2, '0');

    final mes =
        data.month.toString().padLeft(2, '0');

    final hora =
        data.hour.toString().padLeft(2, '0');

    final minuto =
        data.minute.toString().padLeft(2, '0');

    return '$dia/$mes/${data.year} '
        'às $hora:$minuto';
  }

  // ==========================================================
  // BOTÃO DIRETO DE DETALHES
  // ==========================================================

  Widget _botaoDetalhes(Map<String, dynamic> usuario) {
    return IconButton(
      tooltip: 'Gerenciar usuário',
      onPressed: _ocupado || state.carregando ? null : () => _verDetalhes(usuario),
      icon: const Icon(Icons.manage_accounts_outlined, size: 21),
      color: AppColors.primary,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      padding: EdgeInsets.zero,
    );
  }

  // ==========================================================
  // MENSAGENS DO SISTEMA
  // ==========================================================

  Widget _buildMensagem() {
    final sucesso = state.flashOk;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),

      padding: const EdgeInsets.all(10),

      decoration: BoxDecoration(
        color: sucesso
            ? AppColors.successBg
            : AppColors.dangerBg,

        borderRadius: BorderRadius.circular(8),

        border: Border.all(
          color: sucesso
              ? AppColors.success.withValues(
                  alpha: 0.3,
                )
              : AppColors.danger.withValues(
                  alpha: 0.3,
                ),
        ),
      ),

      child: Row(
        children: [
          Icon(
            sucesso
                ? Icons.check_circle_outline
                : Icons.error_outline,

            size: 20,

            color: sucesso
                ? AppColors.successText
                : AppColors.dangerText,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              state.flashMsg ?? '',

              style: TextStyle(
                fontSize: 12,

                color: sucesso
                    ? AppColors.successText
                    : AppColors.dangerText,
              ),
            ),
          ),

          IconButton(
            tooltip: 'Fechar mensagem',

            onPressed: () {
              setState(() {
                state.flashMsg = null;
              });
            },

            icon: const Icon(
              Icons.close,
              size: 17,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // CAMPO DE BUSCA RESPONSIVO
  // ==========================================================

  Widget _buildBusca(int total) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile =
            constraints.maxWidth < 600;

        final muitoEstreito =
            constraints.maxWidth < 280;

        final campoBusca = TextField(
          controller: _busca,

          style: const TextStyle(
            fontSize: 13,

            color: AppColors.textDark,
          ),

          textInputAction: TextInputAction.search,

          onSubmitted: (_) => _buscar(),

          onChanged: (_) => setState(() {}),

          decoration: InputDecoration(
            hintText: 'Buscar usuário...',

            hintStyle: const TextStyle(
              fontSize: 12,

              color: AppColors.textMuted,
            ),

            prefixIcon: muitoEstreito
                ? null
                : const Icon(
                    Icons.search,

                    size: 18,

                    color: AppColors.textMuted,
                  ),

            suffixIcon:
                _busca.text.isNotEmpty ||
                        _filtro.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpar busca',

                        onPressed: _limparBusca,

                        icon: const Icon(
                          Icons.close,

                          size: 17,
                        ),
                      )
                    : null,

            filled: true,

            fillColor: AppColors.inputBg,

            contentPadding:
                const EdgeInsets.symmetric(
              horizontal: 10,

              vertical: 10,
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),

              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),

              borderSide: const BorderSide(
                color: AppColors.primary,

                width: 1.5,
              ),
            ),
          ),
        );

        final podeAtualizar =
            _admin &&
            !_ocupado &&
            !state.carregando;

        final contador = Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,

            vertical: 6,
          ),

          decoration: BoxDecoration(
            color: AppColors.bgMain,

            borderRadius: BorderRadius.circular(6),
          ),

          child: Text(
            'Total: $total',

            style: const TextStyle(
              fontSize: 12,

              fontWeight: FontWeight.w600,

              color: AppColors.textDark,
            ),
          ),
        );

        final botaoBuscar = SizedBox(
          width: 48,

          height: 48,

          child: ElevatedButton(
            onPressed: _buscar,

            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.zero,

              backgroundColor: AppColors.primary,

              foregroundColor: Colors.white,

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(8),
              ),

              elevation: 0,
            ),

            child: const Tooltip(
              message: 'Buscar',

              child: Icon(
                Icons.search,

                size: 20,
              ),
            ),
          ),
        );

        final botaoAtualizar = SizedBox(
          width: 48,

          height: 48,

          child: OutlinedButton(
            onPressed: podeAtualizar
                ? _atualizarUsuarios
                : null,

            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,

              foregroundColor: AppColors.primary,

              side: const BorderSide(
                color: AppColors.border,
              ),

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(8),
              ),
            ),

            child: const Tooltip(
              message: 'Atualizar',

              child: Icon(
                Icons.refresh,

                size: 20,
              ),
            ),
          ),
        );

        // ====================================================
        // TELAS MUITO ESTREITAS
        // ====================================================

        if (muitoEstreito) {
          return Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,

            children: [
              campoBusca,

              const SizedBox(height: 8),

              Wrap(
                spacing: 6,

                runSpacing: 6,

                crossAxisAlignment:
                    WrapCrossAlignment.center,

                children: [
                  botaoBuscar,

                  botaoAtualizar,

                  contador,
                ],
              ),
            ],
          );
        }

        // ====================================================
        // CELULARES
        // ====================================================

        if (mobile) {
          return Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,

            children: [
              Row(
                children: [
                  Expanded(
                    child: campoBusca,
                  ),

                  const SizedBox(width: 6),

                  botaoBuscar,

                  const SizedBox(width: 6),

                  botaoAtualizar,
                ],
              ),

              const SizedBox(height: 8),

              Align(
                alignment: Alignment.centerRight,

                child: contador,
              ),
            ],
          );
        }

        // ====================================================
        // COMPUTADORES E TABLETS MAIORES
        // ====================================================

        return Wrap(
          spacing: 8,

          runSpacing: 8,

          crossAxisAlignment:
              WrapCrossAlignment.center,

          children: [
            SizedBox(
              width: 250,

              child: campoBusca,
            ),

            ElevatedButton.icon(
              onPressed: _buscar,

              icon: const Icon(
                Icons.search,

                size: 17,
              ),

              label: const Text(
                'Buscar',

                style: TextStyle(
                  fontSize: 12,
                ),
              ),

              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,

                foregroundColor: Colors.white,

                minimumSize: const Size(0, 48),

                padding: const EdgeInsets.symmetric(
                  horizontal: 14,

                  vertical: 10,
                ),
              ),
            ),

            OutlinedButton.icon(
              onPressed: podeAtualizar
                  ? _atualizarUsuarios
                  : null,

              icon: const Icon(
                Icons.refresh,

                size: 17,
              ),

              label: const Text(
                'Atualizar',

                style: TextStyle(
                  fontSize: 12,
                ),
              ),

              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,

                minimumSize: const Size(0, 48),

                side: const BorderSide(
                  color: AppColors.border,
                ),

                padding: const EdgeInsets.symmetric(
                  horizontal: 14,

                  vertical: 10,
                ),
              ),
            ),

            contador,
          ],
        );
      },
    );
  }

  // ==========================================================
  // CONSTRUÇÃO DA TABELA
  // ==========================================================

  Widget _buildTabela(
    List<Map<String, dynamic>> registros,
  ) {
    if (state.carregando) {
      return const Padding(
        padding: EdgeInsets.all(24),

        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (registros.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 30,
        ),

        child: Column(
          children: [
            const Icon(
              Icons.people_outline,

              size: 38,

              color: AppColors.textMuted,
            ),

            const SizedBox(height: 10),

            Text(
              _filtro.isNotEmpty
                  ? 'Nenhum usuário encontrado.'
                  : 'Nenhum usuário cadastrado.',

              textAlign: TextAlign.center,

              style: const TextStyle(
                color: AppColors.textMuted,

                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 850) {
          return _buildTabelaMobile(
            registros,
            constraints.maxWidth,
          );
        }

        return _buildTabelaDesktop(registros);
      },
    );
  }

  // ==========================================================
  // CÉLULA PADRÃO DA TABELA
  // ==========================================================

  Widget _celulaTabela(
    String texto, {
    bool destaque = false,
    bool cabecalho = false,
    bool compacto = false,
    Color? cor,
    TextAlign alinhamento = TextAlign.start,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 5 : 8,

        vertical: cabecalho ? 11 : 12,
      ),

      child: Text(
        texto.isEmpty ? '—' : texto,

        softWrap: true,

        textAlign: alinhamento,

        style: TextStyle(
          fontSize: 12,

          height: 1.35,

          color: cor ??
              (cabecalho
                  ? AppColors.textDark
                  : AppColors.textBody),

          fontWeight: cabecalho || destaque
              ? FontWeight.w600
              : FontWeight.normal,
        ),
      ),
    );
  }

  // ==========================================================
  // CÉLULA COM NOME DO USUÁRIO
  // ==========================================================

  Widget _celulaUsuario(
    Map<String, dynamic> usuario, {
    bool mostrarPerfil = false,
    bool mostrarEmail = false,
    bool compacto = false,
  }) {
    final nome =
        (usuario['nome_usuario'] ?? '—')
            .toString();

    final email =
        (usuario['email_usuario'] ?? '')
            .toString();

    final perfil = _formatarPerfil(
      usuario['tipo_usuario'],
    );

    final ehEu =
        usuario['id_usuario'] == state.idUsuario;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 6 : 8,

        vertical: 12,
      ),

      child: Column(
        mainAxisSize: MainAxisSize.min,

        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Text(
            nome,

            softWrap: true,

            style: const TextStyle(
              fontSize: 12,

              height: 1.35,

              fontWeight: FontWeight.w600,

              color: AppColors.textDark,
            ),
          ),

          if (mostrarPerfil) ...[
            const SizedBox(height: 4),

            Text(
              perfil,

              softWrap: true,

              style: const TextStyle(
                fontSize: 11,

                height: 1.3,

                color: AppColors.textMuted,
              ),
            ),
          ],

          if (mostrarEmail && email.isNotEmpty) ...[
            const SizedBox(height: 4),

            Text(
              email,

              softWrap: true,

              style: const TextStyle(
                fontSize: 11,

                height: 1.3,

                color: AppColors.textMuted,
              ),
            ),
          ],

          if (ehEu) ...[
            const SizedBox(height: 4),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 6,

                vertical: 3,
              ),

              decoration: BoxDecoration(
                color: const Color(0xFFE8F0FE),

                borderRadius:
                    BorderRadius.circular(5),
              ),

              child: const Text(
                'Você',

                style: TextStyle(
                  fontSize: 10,

                  fontWeight: FontWeight.w600,

                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // CONTAINER DA TABELA
  // ==========================================================

  Widget _containerTabela(Widget tabela) {
    return Container(
      clipBehavior: Clip.antiAlias,

      decoration: BoxDecoration(
        border: Border.all(
          color: AppColors.border,

          width: 0.8,
        ),

        borderRadius: BorderRadius.circular(8),
      ),

      child: tabela,
    );
  }

  // ==========================================================
  // TABELA RESPONSIVA PARA CELULARES E TABLETS
  // ==========================================================

  Widget _buildTabelaMobile(
    List<Map<String, dynamic>> registros,
    double largura,
  ) {
    final estreito = largura < 420;

    return _containerTabela(
      Table(
        defaultVerticalAlignment:
            TableCellVerticalAlignment.middle,

        columnWidths: estreito
            ? const {
                0: FlexColumnWidth(1.8),
                1: FlexColumnWidth(1.1),
                2: FixedColumnWidth(48),
              }
            : const {
                0: FlexColumnWidth(1.8),
                1: FlexColumnWidth(1.2),
                2: FlexColumnWidth(1.1),
                3: FixedColumnWidth(48),
              },

        border: const TableBorder(
          horizontalInside: BorderSide(
            color: AppColors.border,

            width: 0.7,
          ),
        ),

        children: [
          // ==================================================
          // CABEÇALHO
          // ==================================================

          TableRow(
            decoration: const BoxDecoration(
              color: AppColors.bgMain,
            ),

            children: [
              _celulaTabela(
                'Usuário',

                cabecalho: true,

                compacto: estreito,
              ),

              if (!estreito)
                _celulaTabela(
                  'Perfil',

                  cabecalho: true,
                ),

              _celulaTabela(
                'Status',

                cabecalho: true,

                compacto: estreito,

                alinhamento: TextAlign.center,
              ),

              const SizedBox(height: 40),
            ],
          ),

          // ==================================================
          // REGISTROS
          // ==================================================

          ...registros.asMap().entries.map((item) {
            final usuario = item.value;

            final status =
                (usuario['status_usuario'] ?? '')
                    .toString();

            final perfil = _formatarPerfil(
              usuario['tipo_usuario'],
            );

            return TableRow(
              decoration: BoxDecoration(
                color: item.key.isEven
                    ? Colors.white
                    : AppColors.bgMain,
              ),

              children: [
                _celulaUsuario(
                  usuario,

                  mostrarPerfil: estreito,

                  mostrarEmail: !estreito,

                  compacto: estreito,
                ),

                if (!estreito)
                  _celulaTabela(perfil),

                Padding(
                  padding: const EdgeInsets.all(3),

                  child: Center(
                    child: _status(
                      status,

                      compacto: true,
                    ),
                  ),
                ),

                Center(
                  child: _botaoDetalhes(usuario),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  // ==========================================================
  // TABELA TRADICIONAL PARA COMPUTADORES
  // ==========================================================

  Widget _buildTabelaDesktop(
    List<Map<String, dynamic>> registros,
  ) {
    return _containerTabela(
      Table(
        defaultVerticalAlignment:
            TableCellVerticalAlignment.middle,

        columnWidths: const {
          0: FlexColumnWidth(1.5),
          1: FlexColumnWidth(1.9),
          2: FlexColumnWidth(1.1),
          3: FlexColumnWidth(1.0),
          4: FixedColumnWidth(76),
        },

        border: const TableBorder(
          horizontalInside: BorderSide(
            color: AppColors.border,

            width: 0.7,
          ),
        ),

        children: [
          // ==================================================
          // CABEÇALHO
          // ==================================================

          TableRow(
            decoration: const BoxDecoration(
              color: AppColors.bgMain,
            ),

            children: [
              _celulaTabela(
                'Usuário',

                cabecalho: true,
              ),

              _celulaTabela(
                'E-mail',

                cabecalho: true,
              ),

              _celulaTabela(
                'Perfil',

                cabecalho: true,
              ),

              _celulaTabela(
                'Status',

                cabecalho: true,

                alinhamento: TextAlign.center,
              ),

              _celulaTabela(
                'Ações',

                cabecalho: true,

                alinhamento: TextAlign.center,
              ),
            ],
          ),

          // ==================================================
          // REGISTROS
          // ==================================================

          ...registros.asMap().entries.map((item) {
            final usuario = item.value;

            final status =
                (usuario['status_usuario'] ?? '')
                    .toString();

            return TableRow(
              decoration: BoxDecoration(
                color: item.key.isEven
                    ? Colors.white
                    : AppColors.bgMain,
              ),

              children: [
                _celulaUsuario(usuario),

                _celulaTabela(
                  (usuario['email_usuario'] ?? '')
                      .toString(),
                ),

                _celulaTabela(
                  _formatarPerfil(
                    usuario['tipo_usuario'],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(4),

                  child: Center(
                    child: _status(status),
                  ),
                ),

                Center(
                  child: _botaoDetalhes(usuario),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  // ==========================================================
  // PAGINAÇÃO COMPACTA
  // ==========================================================

  Future<void> _irParaPagina(int paginaAtual, int totalPaginas) async {
    if (totalPaginas <= 1 || _ocupado || state.carregando) return;

    final form = GlobalKey<FormState>();
    String valor = '${paginaAtual + 1}';
    final idResponsavel = state.idUsuario;
    final idOrganizacao = state.idCliente;

    void confirmar(BuildContext ctx) {
      if (form.currentState?.validate() != true) return;
      Navigator.of(ctx).pop(int.parse(valor.trim()) - 1);
    }

    final destino = await showDialog<int>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                color: AppColors.primary,
                padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                child: Row(children: [
                  const Icon(Icons.find_in_page_outlined,
                    color: Colors.white, size: 21),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('Ir para página',
                    style: TextStyle(color: Colors.white, fontSize: 16,
                      fontWeight: FontWeight.w700))),
                  IconButton(
                    tooltip: 'Cancelar',
                    color: Colors.white,
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Páginas disponíveis: 1 a $totalPaginas',
                        style: const TextStyle(color: AppColors.textBody,
                          fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: valor,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.go,
                        decoration: InputDecoration(
                          labelText: 'Número da página',
                          filled: true,
                          fillColor: AppColors.inputBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                        ),
                        onChanged: (texto) => valor = texto,
                        onFieldSubmitted: (_) => confirmar(ctx),
                        validator: (texto) {
                          final numero = int.tryParse((texto ?? '').trim());
                          if (numero == null ||
                              numero < 1 || numero > totalPaginas) {
                            return 'Informe uma página de 1 a $totalPaginas.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              _rodapeModal(
                secundario: _botaoSecundario('Cancelar', () => Navigator.of(ctx).pop()),
                principal: _botaoPrincipal('Ir para página',
                  Icons.arrow_forward, AppColors.primary, () => confirmar(ctx)),
              ),
            ]),
          ),
        ),
      ),
    );

    if (!mounted || destino == null ||
        !_admin || !state.possuiSessao ||
        state.idUsuario != idResponsavel ||
        state.idCliente != idOrganizacao) return;

    // O build limita a página novamente caso a listagem tenha mudado.
    setState(() => _pagina = destino);
  }

  Widget _buildPaginacao(
    int paginaAtual,
    int totalPaginas,
    int totalRegistros,
  ) {
    if (totalRegistros == 0) return const SizedBox.shrink();

    final primeiro = paginaAtual * _registrosPorPagina + 1;
    final ultimo = ((paginaAtual + 1) * _registrosPorPagina)
        .clamp(0, totalRegistros).toInt();
    final habilitado = !_ocupado && !state.carregando;
    final temAnterior = habilitado && paginaAtual > 0;
    final temProxima = habilitado && paginaAtual + 1 < totalPaginas;

    Widget navegar(String dica, IconData icone, int destino, bool ativo) {
      return IconButton(
        tooltip: dica,
        onPressed: ativo ? () => setState(() => _pagina = destino) : null,
        icon: Icon(icone, size: 21),
        color: AppColors.primary,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 12),
          Text(
            'Exibindo $primeiro–$ultimo de $totalRegistros usuários',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 0,
            runSpacing: 4,
            children: [
              navegar('Primeira página', Icons.first_page, 0, temAnterior),
              navegar('Página anterior', Icons.chevron_left,
                paginaAtual - 1, temAnterior),
              OutlinedButton(
                onPressed: habilitado && totalPaginas > 1
                    ? () => _irParaPagina(paginaAtual, totalPaginas)
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text('Página ${paginaAtual + 1} de $totalPaginas',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              navegar('Próxima página', Icons.chevron_right,
                paginaAtual + 1, temProxima),
              navegar('Última página', Icons.last_page,
                totalPaginas - 1, temProxima),
            ],
          ),
          if (totalPaginas > 1) ...[
            const SizedBox(height: 4),
            Center(
              child: TextButton.icon(
                onPressed: habilitado
                    ? () => _irParaPagina(paginaAtual, totalPaginas)
                    : null,
                icon: const Icon(Icons.find_in_page_outlined, size: 17),
                label: Text('Ir para página (1–$totalPaginas)',
                  textAlign: TextAlign.center),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // ACESSO RESTRITO
  // ==========================================================

  Widget _buildAcessoRestrito() {
    return const CardPainel(
      child: Padding(
        padding: EdgeInsets.all(24),

        child: Column(
          children: [
            Icon(
              Icons.lock_outline,

              size: 40,

              color: AppColors.danger,
            ),

            SizedBox(height: 12),

            Text(
              'Acesso restrito',

              style: TextStyle(
                fontSize: 16,

                fontWeight: FontWeight.w700,

                color: AppColors.textDark,
              ),
            ),

            SizedBox(height: 8),

            Text(
              'Somente administradores podem '
              'gerenciar os usuários da organização.',

              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 13,

                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // CONSTRUÇÃO DA PÁGINA
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    // Filtrar os usuários.

    final usuarios =
        state.usuarios.where((usuario) {
      final campos = [
        usuario['nome_usuario'],

        usuario['email_usuario'],

        usuario['tipo_usuario'],

        usuario['status_usuario'],

        _formatarPerfil(
          usuario['tipo_usuario'],
        ),

        _formatarStatus(
          usuario['status_usuario'],
        ),
      ];

      return campos.any(
        (campo) => (campo ?? '')
            .toString()
            .toLowerCase()
            .contains(_filtro),
      );
    }).toList();

    // ========================================================
    // ORDENAÇÃO ALFABÉTICA
    // ========================================================

    usuarios.sort(
      (a, b) => (a['nome_usuario'] ?? '')
          .toString()
          .toLowerCase()
          .compareTo(
            (b['nome_usuario'] ?? '')
                .toString()
                .toLowerCase(),
          ),
    );

    // ========================================================
    // CALCULAR PAGINAÇÃO
    // ========================================================

    final totalPaginas =
        (usuarios.length / _registrosPorPagina)
            .ceil();

    final paginaAtual = totalPaginas == 0
        ? 0
        : _pagina
            .clamp(0, totalPaginas - 1)
            .toInt();

    final registros = usuarios
        .skip(paginaAtual * _registrosPorPagina)
        .take(_registrosPorPagina)
        .toList();

    // ========================================================
    // LAYOUT PRINCIPAL
    // ========================================================

    return ShellLayout(
      rotaAtiva: '/usuarios',

      titulo: 'Gestão de Usuários (ADM)',

      subtitulo: 'Aprovação e controle de usuários',

      icone: Icons.people,

      onNavegar: widget.onNavegar,

      acoesAoLadoDaUnidade: _admin,
      acoesHeader: _admin ? [_buildBotaoNovoUsuario()] : null,

      child: !_admin
          ? _buildAcessoRestrito()
          : Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,

              children: [
                if (state.flashMsg != null)
                  _buildMensagem(),

                CardPainel(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,

                    children: [
                      // Título da listagem.

                      _buildCabecalhoListagem(),

                      const SizedBox(height: 10),

                      const Divider(
                        color: AppColors.border,

                        height: 1,
                      ),

                      const SizedBox(height: 10),

                      // Pesquisa e atualização.

                      _buildBusca(usuarios.length),

                      const SizedBox(height: 12),

                      // Tabela responsiva.

                      _buildTabela(registros),

                      // Paginação.

                      _buildPaginacao(
                        paginaAtual,
                        totalPaginas,
                        usuarios.length,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
