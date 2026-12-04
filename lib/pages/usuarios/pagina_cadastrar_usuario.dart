import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import '../../core/sistema_state.dart';
import '../../widgets/card_painel.dart';

/// Tela independente, aberta por Navigator.push.
/// O acesso definitivo ao cadastro é validado pela siga-api.
class PaginaCadastrarUsuario extends StatefulWidget {
  const PaginaCadastrarUsuario({super.key});

  @override
  State<PaginaCadastrarUsuario> createState() =>
      _PaginaCadastrarUsuarioState();
}

class _PaginaCadastrarUsuarioState extends State<PaginaCadastrarUsuario> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _telefone = TextEditingController();
  final Set<int> _unidades = <int>{};

  String? _cargo;
  bool _enviando = false;
  bool _concluido = false;
  String? _erro;
  int? _usuarioResponsavel;
  int? _clienteResponsavel;
  String? _perfilResponsavel;

  static const Map<String, String> _cargos = {
    'admin_cliente': 'Administrador',
    'coordenador': 'Coordenador',
    'professor': 'Professor',
    'auxiliar': 'Auxiliar',
    'gerente': 'Gerente',
    'secretaria': 'Secretaria',
    'portaria': 'Portaria',
  };

  bool get _admin => state.tipoUsuario == 'admin_cliente';

  bool get _sessaoResponsavel =>
      state.possuiSessao &&
      state.idUsuario == _usuarioResponsavel &&
      state.idCliente == _clienteResponsavel &&
      state.tipoUsuario == _perfilResponsavel;

  bool get _ocupado =>
      _enviando || state.carregando || state.carregandoUnidades;

  bool get _permitido =>
      _sessaoResponsavel && state.podeCadastrarUsuario;

  @override
  void initState() {
    super.initState();
    _usuarioResponsavel = state.idUsuario;
    _clienteResponsavel = state.idCliente;
    _perfilResponsavel = state.tipoUsuario;
    state.addListener(_estadoAlterado);
  }

  void _estadoAlterado() {
    if (!mounted) return;
    setState(() {
      _unidades.removeWhere(
        (id) => !state.unidades.any((u) => u['id_unidade'] == id),
      );
    });
  }

  @override
  void dispose() {
    state.removeListener(_estadoAlterado);
    _nome.dispose();
    _email.dispose();
    _telefone.dispose();
    super.dispose();
  }

  InputDecoration _decoracao(String titulo, IconData icone,
      {String? dica}) {
    return InputDecoration(
      labelText: titulo,
      hintText: dica,
      prefixIcon: Icon(icone, color: AppColors.textMuted),
      filled: true,
      fillColor: AppColors.inputBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Widget _mensagem(String mensagem, {bool erro = false}) {
    final cor = erro ? AppColors.dangerText : AppColors.textBody;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: erro ? AppColors.dangerBg : AppColors.bgMain,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(erro ? Icons.error_outline : Icons.info_outline,
              color: erro ? cor : AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(mensagem, style: TextStyle(color: cor))),
        ],
      ),
    );
  }

  Widget _titulo(String texto, IconData icone) {
    return Row(
      children: [
        Icon(icone, color: AppColors.primary, size: 21),
        const SizedBox(width: 8),
        Expanded(
          child: Text(texto,
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              )),
        ),
      ],
    );
  }

  String? _validarNome(String? valor) {
    final nome = (valor ?? '').trim();
    if (nome.isEmpty) return 'Informe o nome completo.';
    if (nome.length > 100) return 'Máximo de 100 caracteres.';
    return null;
  }

  String? _validarEmail(String? valor) {
    final email = (valor ?? '').trim();
    if (email.isEmpty) return 'Informe o e-mail.';
    if (email.length > 100) return 'Máximo de 100 caracteres.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Informe um e-mail válido.';
    }
    return null;
  }

  String? _validarTelefone(String? valor) {
    final telefone = (valor ?? '').trim();
    if (telefone.isEmpty) return null;
    final numeros = telefone.replaceAll(RegExp(r'\D'), '');
    if (!RegExp(r'^[0-9()+\s-]+$').hasMatch(telefone) ||
        ![10, 11].contains(numeros.length)) {
      return 'Informe o DDD e o telefone com 10 ou 11 dígitos.';
    }
    return null;
  }

  Future<void> _atualizarUnidades() async {
    if (_ocupado || !_permitido) return;
    await state.carregarUnidades();
  }

  Widget _seletorUnidades() {
    if (!_admin) {
      final id = state.idUnidadeAtiva;
      final valida = id != null &&
          state.unidadesAtivas.any((u) => u['id_unidade'] == id);
      return _mensagem(
        valida
            ? 'Unidade atual: ${state.nomeUnidadeAtiva}. '
                'O cadastro será vinculado somente a esta unidade.'
            : 'Nenhuma unidade ativa disponível. '
                'Selecione uma unidade antes de cadastrar.',
        erro: !valida,
      );
    }

    final unidades = state.unidades
        .where((u) => u['id_unidade'] is int)
        .toList();
    if (unidades.isEmpty) {
      return _mensagem(
        'Nenhuma unidade disponível para seleção.',
        erro: true,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('${_unidades.length} selecionada(s)',
                style: const TextStyle(color: AppColors.textMuted)),
            TextButton(
              onPressed: _ocupado || _concluido
                  ? null
                  : () => setState(() {
                        if (_unidades.length == unidades.length) {
                          _unidades.clear();
                        } else {
                          _unidades
                            ..clear()
                            ..addAll(unidades.map(
                              (u) => u['id_unidade'] as int,
                            ));
                        }
                      }),
              child: Text(_unidades.length == unidades.length
                  ? 'Desmarcar todas'
                  : 'Selecionar todas'),
            ),
          ],
        ),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ListView.separated(
              shrinkWrap: true,
              primary: false,
              itemCount: unidades.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppColors.border),
              itemBuilder: (context, index) {
                final u = unidades[index];
                final id = u['id_unidade'] as int;
                final ativa = u['status_unidade'] == 'ativo';
                return CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppColors.primary,
                  value: _unidades.contains(id),
                  title: Text(
                    (u['nome_unidade'] ?? 'Unidade $id').toString(),
                    style: const TextStyle(color: AppColors.textDark),
                  ),
                  subtitle: Text(ativa ? 'Ativa' : 'Inativa',
                      style: TextStyle(
                        color: ativa
                            ? AppColors.successText
                            : AppColors.textMuted,
                      )),
                  onChanged: _ocupado || _concluido
                      ? null
                      : (marcada) => setState(() {
                            if (marcada == true) {
                              _unidades.add(id);
                            } else {
                              _unidades.remove(id);
                            }
                          }),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<bool> _confirmar() async {
    const cor = AppColors.success;
    final resposta = await showDialog<bool>(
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
              _cabecalhoModalCadastro(
                titulo: 'Confirmar usuário',
                icone: Icons.shield_outlined,
                aoFechar: () => Navigator.pop(ctx, false),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: cor.withValues(alpha: 0.10),
                    child: const Icon(Icons.person_add_alt_1, size: 32, color: cor),
                  ),
                  const SizedBox(height: 14),
                  const Text('Cadastrar usuário?',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                      color: AppColors.textDark)),
                  const SizedBox(height: 8),
                  Text(_nome.text.trim(), textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                      color: AppColors.textDark)),
                  const SizedBox(height: 4),
                  Text(_cargos[_cargo] ?? '', textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  const SizedBox(height: 12),
                  _avisoModalCadastro(
                    'O usuário será criado como inativo e deverá ser aprovado '
                    'por um administrador antes de acessar o sistema.',
                    cor,
                  ),
                ]),
              ),
              _rodapeModalCadastro(
                secundario: _botaoSecundarioCadastro(
                  'Cancelar', () => Navigator.pop(ctx, false)),
                principal: _botaoPrincipalCadastro(
                  'Confirmar cadastro', Icons.person_add_alt_1, cor,
                  () => Navigator.pop(ctx, true)),
              ),
            ]),
          ),
        ),
      ),
    );
    return resposta == true;
  }

  Future<void> _cadastrar() async {
    if (_ocupado || _concluido || !_permitido) return;
    FocusScope.of(context).unfocus();
    setState(() => _erro = null);

    if (!(_form.currentState?.validate() ?? false)) return;

    if (_admin && _unidades.isEmpty) {
      setState(() => _erro = 'Selecione pelo menos uma unidade.');
      return;
    }

    if (!_admin &&
        !state.unidadesAtivas.any(
          (u) => u['id_unidade'] == state.idUnidadeAtiva,
        )) {
      setState(() => _erro = 'Selecione uma unidade ativa válida.');
      return;
    }

    final unidadeAntes = state.idUnidadeAtiva;
    setState(() => _enviando = true);

    try {
      if (!await _confirmar()) return;
      if (!mounted || !_permitido) return;

      if (!_admin && unidadeAntes != state.idUnidadeAtiva) {
        setState(() => _erro =
            'A unidade atual mudou. Confira os dados e confirme novamente.');
        return;
      }

      final resultado = await state.cadastrarUsuario(
        nome: _nome.text,
        email: _email.text,
        telefone: _telefone.text.replaceAll(RegExp(r'[^0-9]'), ''),
        cargo: _cargo!,
        unidadesSelecionadas: _unidades.toList(),
      );

      if (!mounted || !_sessaoResponsavel) return;

      if (resultado == null) {
        setState(() {
          _erro = state.flashOk
              ? 'Não foi possível confirmar o cadastro. Confira a listagem.'
              : state.flashMsg ??
                  'Não foi possível confirmar o cadastro. Confira a listagem.';
        });
        return;
      }

      setState(() => _concluido = true);

      // As credenciais são mantidas somente no diálogo local.
      // O resultado não é guardado no estado global nem retornado à rota.
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _DialogoCredenciais(
          nome: (resultado['nome_usuario'] ?? _nome.text).toString(),
          email: (resultado['email_usuario'] ?? _email.text).toString(),
          senha: resultado['senha_provisoria'] as String,
          sessaoValida: () => _permitido,
          listagemAtualizada: resultado['listagem_atualizada'] != false,
        ),
      );

      if (!mounted) return;
      if (_sessaoResponsavel) {
        setState(() => _enviando = false);
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted && _sessaoResponsavel) {
        setState(() => _erro = _concluido
            ? 'Cadastro realizado. Verifique a listagem antes de repetir.'
            : 'Não foi possível confirmar a operação. '
                'Verifique a listagem antes de tentar novamente.');
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Widget _acoes() {
    final cadastrar = ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      ),
      onPressed: _ocupado || !_permitido || _concluido ? null : _cadastrar,
      icon: _enviando
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.person_add_alt_1),
      label: Text(_enviando ? 'Processando...' : 'Cadastrar usuário'),
    );

    final cancelar = OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.danger,
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      ),
      onPressed: _enviando
          ? null
          : () => Navigator.of(context).pop(_concluido),
      icon: Icon(_concluido ? Icons.arrow_back : Icons.close),
      label: Text(_concluido ? 'Voltar' : 'Cancelar'),
    );

    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 520) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [cadastrar, const SizedBox(height: 10), cancelar],
        );
      }
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [cancelar, const SizedBox(width: 12), cadastrar],
      );
    });
  }

  Widget _formulario() {
    final habilitado = !_ocupado && !_concluido;
    final cargos = _cargos.entries
        .where((c) => _admin || c.key != 'admin_cliente')
        .toList();

    return CardPainel(
      child: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _titulo('Dados do usuário', Icons.person_outline),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nome,
              enabled: habilitado,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              decoration: _decoracao('Nome completo *', Icons.person_outline),
              validator: _validarNome,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              enabled: habilitado,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              autocorrect: false,
              decoration: _decoracao('E-mail *', Icons.email_outlined),
              validator: _validarEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _telefone,
              enabled: habilitado,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [_TelefoneInputFormatter()],
              decoration: _decoracao('Telefone (opcional)', Icons.phone_outlined,
                  dica: '(31) 99999-9999'),
              validator: _validarTelefone,
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: cargos.any((c) => c.key == _cargo) ? _cargo : null,
              isExpanded: true,
              decoration: _decoracao('Cargo *', Icons.badge_outlined),
              items: cargos
                  .map((c) => DropdownMenuItem(
                        value: c.key,
                        child: Text(c.value),
                      ))
                  .toList(),
              onChanged: habilitado
                  ? (valor) => setState(() => _cargo = valor)
                  : null,
              validator: (valor) =>
                  valor == null ? 'Selecione um cargo.' : null,
            ),
            const SizedBox(height: 24),
            const Divider(color: AppColors.border),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _titulo('Unidades vinculadas *', Icons.business_outlined),
                ),
                IconButton(
                  tooltip: 'Atualizar unidades',
                  onPressed: _ocupado ? null : _atualizarUnidades,
                  icon: const Icon(Icons.refresh, color: AppColors.primary),
                ),
              ],
            ),
            if (state.carregandoUnidades) const LinearProgressIndicator(),
            if (state.erroUnidades != null) ...[
              const SizedBox(height: 8),
              _mensagem(state.erroUnidades!, erro: true),
            ],
            const SizedBox(height: 10),
            _seletorUnidades(),
            const SizedBox(height: 22),
            _mensagem(
              'A senha provisória será gerada automaticamente pelo servidor. '
              'O acesso ficará inativo até a aprovação do administrador.',
            ),
            if (_erro != null) ...[
              const SizedBox(height: 12),
              _mensagem(_erro!, erro: true),
            ],
            const SizedBox(height: 24),
            _acoes(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_enviando,
      child: Scaffold(
        backgroundColor: AppColors.bgMain,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Cadastrar usuário'),
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: 'Voltar',
            onPressed: _enviando
                ? null
                : () => Navigator.of(context).pop(_concluido),
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Novo usuário',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Organização: ${state.nomeCliente}',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    if (!_permitido)
                      _mensagem(
                        'Sessão indisponível ou sem permissão para cadastro.',
                        erro: true,
                      )
                    else
                      _formulario(),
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

/// Não armazena credenciais no SistemaState.
/// Oculta e fecha o diálogo quando a sessão deixa de ser válida.
class _DialogoCredenciais extends StatefulWidget {
  final String nome;
  final String email;
  final String senha;
  final bool Function() sessaoValida;
  final bool listagemAtualizada;

  const _DialogoCredenciais({
    required this.nome,
    required this.email,
    required this.senha,
    required this.sessaoValida,
    required this.listagemAtualizada,
  });

  @override
  State<_DialogoCredenciais> createState() => _DialogoCredenciaisState();
}

class _DialogoCredenciaisState extends State<_DialogoCredenciais> {
  bool _fechando = false;
  String? _mensagemCopia;

  @override
  void initState() {
    super.initState();
    state.addListener(_verificarSessao);
    WidgetsBinding.instance.addPostFrameCallback((_) => _verificarSessao());
  }

  void _verificarSessao() {
    if (!mounted || widget.sessaoValida() || _fechando) return;
    _fechando = true;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    state.removeListener(_verificarSessao);
    super.dispose();
  }

  Future<void> _copiar() async {
    if (!widget.sessaoValida()) return;
    try {
      await Clipboard.setData(ClipboardData(text: widget.senha));
      if (!mounted || !widget.sessaoValida()) return;
      setState(() => _mensagemCopia = 'Senha provisória copiada.');
    } catch (_) {
      if (mounted && widget.sessaoValida()) {
        setState(() => _mensagemCopia = 'Não foi possível copiar a senha provisória.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final autorizado = !_fechando && widget.sessaoValida();
    const cor = AppColors.success;
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _cabecalhoModalCadastro(
              titulo: 'Usuário cadastrado',
              icone: Icons.check_circle_outline,
              aoFechar: () => Navigator.of(context).pop(),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: autorizado
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: CircleAvatar(
                            radius: 30,
                            backgroundColor: cor.withValues(alpha: 0.10),
                            child: const Icon(Icons.check_circle_outline,
                              size: 32, color: cor),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text('Cadastro realizado com sucesso!',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                            color: AppColors.textDark)),
                        const SizedBox(height: 8),
                        Text(widget.nome, textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                            color: AppColors.textDark)),
                        const SizedBox(height: 16),
                        const Divider(color: AppColors.border, height: 1),
                        const SizedBox(height: 16),
                        const Text('E-mail', style: TextStyle(fontSize: 11,
                          fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                        const SizedBox(height: 4),
                        SelectableText(widget.email, style: const TextStyle(
                          fontSize: 13, color: AppColors.textDark)),
                        const SizedBox(height: 16),
                        const Text('Senha provisória', style: TextStyle(fontSize: 11,
                          fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.bgMain,
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: SelectableText(widget.senha, style: const TextStyle(
                            color: AppColors.textDark, fontSize: 18,
                            fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _copiar,
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('Copiar senha provisória',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.border),
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                        if (_mensagemCopia != null) ...[
                          const SizedBox(height: 8),
                          Text(_mensagemCopia!, textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12,
                              color: _mensagemCopia == 'Senha provisória copiada.'
                                ? AppColors.successText : AppColors.dangerText)),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3CD),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('Status: Inativo — aguardando aprovação.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                              color: Color(0xFF856404))),
                        ),
                        const SizedBox(height: 12),
                        _avisoModalCadastro(
                          'Guarde as credenciais agora. A senha não poderá ser '
                          'consultada novamente nesta tela. Compartilhe por um '
                          'canal seguro e oriente o usuário a alterar a senha '
                          'após o primeiro acesso.',
                          AppColors.primary,
                        ),
                        if (!widget.listagemAtualizada) ...[
                          const SizedBox(height: 10),
                          _avisoModalCadastro(
                            'Cadastro concluído. Atualize a listagem manualmente.',
                            AppColors.primary,
                          ),
                        ],
                      ],
                    )
                  : const Text('Sessão encerrada. Credenciais indisponíveis.',
                      textAlign: TextAlign.center),
            ),
            _rodapeModalCadastro(
              secundario: autorizado
                  ? SizedBox(
                      width: double.infinity,
                      child: _botaoPrincipalCadastro(
                        'Concluir', Icons.check, cor,
                        () => Navigator.of(context).pop()),
                    )
                  : _botaoSecundarioCadastro(
                      'Fechar', () => Navigator.of(context).pop()),
            ),
          ]),
        ),
      ),
    );
  }
}


// ============================================================
// COMPONENTES VISUAIS DOS MODAIS — PADRÃO DA GESTÃO DE USUÁRIOS
// ============================================================

Widget _cabecalhoModalCadastro({
  required String titulo,
  required IconData icone,
  required VoidCallback aoFechar,
}) {
  return Container(
    color: AppColors.primary,
    padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
    child: Row(children: [
      Icon(icone, color: Colors.white, size: 21),
      const SizedBox(width: 10),
      Expanded(child: Text(titulo, style: const TextStyle(
        color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700))),
      IconButton(tooltip: 'Fechar', color: Colors.white,
        onPressed: aoFechar, icon: const Icon(Icons.close)),
    ]),
  );
}

Widget _avisoModalCadastro(String texto, Color cor) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.08),
      border: Border.all(color: cor.withValues(alpha: 0.25)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(texto, textAlign: TextAlign.center, style: const TextStyle(
      fontSize: 13, height: 1.45, color: AppColors.textBody)),
  );
}

Widget _rodapeModalCadastro({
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

Widget _botaoSecundarioCadastro(String texto, VoidCallback onPressed) {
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

Widget _botaoPrincipalCadastro(String texto, IconData icone, Color cor,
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

// ============================================================
// MÁSCARA DINÂMICA DE TELEFONE BRASILEIRO (DDD + NÚMERO)
// ============================================================

class _TelefoneInputFormatter extends TextInputFormatter {
  static final _naoDigito = RegExp(r'[^0-9]');

  String _digitos(String texto) => texto.replaceAll(_naoDigito, '');

  String _formatar(String numeros) {
    if (numeros.isEmpty) return '';
    if (numeros.length <= 2) return '($numeros';

    final ddd = numeros.substring(0, 2);
    final telefone = numeros.substring(2);
    final corte = numeros.length == 11 ? 5 : 4;

    if (telefone.length <= corte) return '($ddd) $telefone';

    return '($ddd) ${telefone.substring(0, corte)}-${telefone.substring(corte)}';
  }

  int _posicao(String texto, int quantidade) {
    if (quantidade <= 0) return texto.startsWith('(') ? 1 : 0;
    var encontrados = 0;
    for (var i = 0; i < texto.length; i++) {
      if (!_naoDigito.hasMatch(texto[i])) {
        encontrados++;
        if (encontrados == quantidade) return i + 1;
      }
    }
    return texto.length;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var numeros = _digitos(newValue.text);
    final cursor = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, newValue.text.length).toInt()
        : newValue.text.length;
    var antesDoCursor = _digitos(newValue.text.substring(0, cursor)).length;

    // Ao apagar um separador da máscara, apaga o dígito adjacente
    // em vez de simplesmente recolocar o separador.
    if (oldValue.selection.isCollapsed &&
        newValue.selection.isCollapsed &&
        newValue.text.length < oldValue.text.length &&
        numeros == _digitos(oldValue.text)) {
      final retrocesso = cursor < oldValue.selection.extentOffset;
      final indice = retrocesso ? antesDoCursor - 1 : antesDoCursor;
      if (indice >= 0 && indice < numeros.length) {
        numeros = numeros.substring(0, indice) + numeros.substring(indice + 1);
        if (retrocesso) antesDoCursor--;
      }
    }

    // Não permite mais de 11 dígitos, inclusive ao colar texto.
    if (numeros.length > 11) {
      if (_digitos(oldValue.text).length >= 11) return oldValue;
      numeros = numeros.substring(0, 11);
    }

    final formatado = _formatar(numeros);
    final posicao = _posicao(formatado, antesDoCursor);
    return TextEditingValue(
      text: formatado,
      selection: TextSelection.collapsed(offset: posicao),
      composing: TextRange.empty,
    );
  }
}
