import 'dart:async';

import 'package:flutter/material.dart';

import 'api_service.dart';

class SistemaState extends ChangeNotifier {
  bool logado = false;
  bool carregando = false;
  bool carregandoUnidades = false;

  String? erroUnidades;

  int _versaoSessao = 0;
  bool _autenticando = false;

  Timer? _timerSessao;

  // ==========================================================
  // SESSÃO DO USUÁRIO
  // ==========================================================

  int? idUsuario;
  int? idCliente;

  String nomeUsuario = '';
  String emailUsuario = '';
  String tipoUsuario = '';
  String nomeCliente = '';

  int tentativasLogin = 0;

  int? idUnidadeAtiva;

  String? flashMsg;
  bool flashOk = true;

  // ==========================================================
  // DADOS VINDOS DA API
  // ==========================================================

  List<Map<String, dynamic>> unidades = [];
  List<Map<String, dynamic>> salas = [];
  List<Map<String, dynamic>> cursos = [];
  List<Map<String, dynamic>> aulas = [];
  List<Map<String, dynamic>> recessos = [];
  List<Map<String, dynamic>> usuarios = [];

  // ==========================================================
  // INFORMAÇÕES COMPLEMENTARES DA ORGANIZAÇÃO
  // ==========================================================

  String planoCliente = '';

  int? limiteUnidades;
  int? limiteUsuarios;

  // ==========================================================
  // INFORMAÇÕES DA SESSÃO
  // ==========================================================

  String get nomeUnidadeAtiva {
    if (idUnidadeAtiva == null) return '—';

    final u = unidades.firstWhere(
      (e) => e['id_unidade'] == idUnidadeAtiva,
      orElse: () => <String, dynamic>{
        'nome_unidade': '—',
      },
    );

    return (u['nome_unidade'] ?? '—').toString();
  }

  String get tipoUsuarioFormatado {
    switch (tipoUsuario) {
      case 'admin_cliente':
        return 'Administrador';

      case 'gerente':
        return 'Coordenador';

      case 'usuario':
        return 'Usuário';

      default:
        return 'Visualizador';
    }
  }

  bool get possuiSessao => logado && ApiService.possuiSessao;

  bool get _podeGerenciarUnidades =>
      possuiSessao && idCliente != null && tipoUsuario == 'admin_cliente';

  bool get _podeGerenciar =>
      possuiSessao &&
      idCliente != null &&
      (tipoUsuario == 'admin_cliente' || tipoUsuario == 'gerente');

  List<Map<String, dynamic>> get unidadesAtivas => unidades
      .where(
        (u) => u['status_unidade'] == 'ativo',
      )
      .toList();

  // ==========================================================
  // FUNÇÕES AUXILIARES
  // ==========================================================

  Map<String, dynamic> _converterMapa(
    dynamic valor,
  ) {
    if (valor is! Map) {
      throw const ApiException(
        'Formato de resposta inválido.',
      );
    }

    return Map<String, dynamic>.from(valor);
  }

  List<Map<String, dynamic>> _converterLista(
    dynamic valor,
  ) {
    if (valor is! List) {
      throw const ApiException(
        'Formato de listagem inválido.',
      );
    }

    return valor.map((item) => _converterMapa(item)).toList();
  }

  bool _sessaoValida(int versao) {
    return logado && ApiService.possuiSessao && _versaoSessao == versao;
  }

  String _mensagemErro(
    Object erro, {
    String padrao = 'Não foi possível concluir a operação.',
  }) {
    if (erro is ApiException) {
      return erro.mensagem;
    }

    return padrao;
  }

  void _tratarErro(
    Object erro,
    int versao, {
    String padrao = 'Não foi possível concluir a operação.',
  }) {
    // Ignora respostas pertencentes a sessões anteriores.

    if (_versaoSessao != versao) {
      return;
    }

    if (erro is ApiException && erro.sessaoExpirada) {
      _encerrarSessao(
        'Sua sessão expirou. Realize o login novamente.',
        ok: false,
      );

      return;
    }

    setFlash(
      _mensagemErro(
        erro,
        padrao: padrao,
      ),
      ok: false,
    );
  }

  // ==========================================================
  // CONTROLE DE EXPIRAÇÃO
  // ==========================================================

  void _iniciarControleSessao() {
    _timerSessao?.cancel();

    final versao = _versaoSessao;
    final restante = ApiService.tempoRestante;

    _timerSessao = Timer(
      restante,
      () {
        if (logado && _versaoSessao == versao) {
          _encerrarSessao(
            'Sua sessão expirou. Realize o login novamente.',
            ok: false,
          );
        }
      },
    );
  }

  // ==========================================================
  // ATUALIZAR INFORMAÇÕES DO USUÁRIO
  // ==========================================================

  void _atualizarUsuario(
    Map<String, dynamic> usuario,
  ) {
    idUsuario = usuario['id_usuario'] as int;
    idCliente = usuario['id_cliente'] as int;

    nomeUsuario = (usuario['nome_usuario'] ?? '').toString();

    emailUsuario = (usuario['email_usuario'] ?? '').toString();

    tipoUsuario = (usuario['tipo_usuario'] ?? '').toString();
  }

  // ==========================================================
  // ATUALIZAR INFORMAÇÕES DO CLIENTE
  // ==========================================================

  void _atualizarCliente(
    Map<String, dynamic> cliente,
  ) {
    nomeCliente = (cliente['nome_cliente'] ?? 'Organização').toString();

    planoCliente = (cliente['plano_cliente'] ?? '').toString();

    limiteUnidades = cliente['limite_unidades'] as int?;

    limiteUsuarios = cliente['limite_usuarios'] as int?;
  }

  // ==========================================================
  // DEFINIR UNIDADE ATIVA
  // ==========================================================

  void _ajustarUnidadeAtiva() {
    final ativas = unidadesAtivas;

    if (!ativas.any(
      (u) => u['id_unidade'] == idUnidadeAtiva,
    )) {
      idUnidadeAtiva =
          ativas.isEmpty ? null : ativas.first['id_unidade'] as int;
    }
  }

  void _ordenarUnidades() {
    unidades.sort(
      (a, b) => (a['nome_unidade'] ?? '').toString().toLowerCase().compareTo(
            (b['nome_unidade'] ?? '').toString().toLowerCase(),
          ),
    );
  }

  // ==========================================================
  // LOGIN
  // ==========================================================

  Future<String?> login(
    String email,
    String senha,
  ) async {
    if (email.trim().isEmpty || senha.isEmpty) {
      return 'Preencha todos os campos.';
    }

    if (_autenticando) {
      return 'Aguarde a autenticação.';
    }

    // A limitação de tentativas é realizada no servidor.

    _limparSessao();

    final versao = _versaoSessao;

    _autenticando = true;
    carregando = true;

    notifyListeners();

    try {
      final resposta = await ApiService.login(
        email: email.trim(),
        senha: senha,
      );

      if (_versaoSessao != versao) {
        return 'Autenticação cancelada.';
      }

      final usuario = _converterMapa(
        resposta['usuario'],
      );

      final cliente = _converterMapa(
        resposta['cliente'],
      );

      _atualizarUsuario(usuario);
      _atualizarCliente(cliente);

      tentativasLogin = 0;

      logado = true;
      carregando = false;

      _iniciarControleSessao();

      // Carrega os dados iniciais pela siga-api.

      final carregou = await _carregarDadosInterno();

      if (_versaoSessao != versao) {
        return 'Sua sessão foi encerrada.';
      }

      if (!carregou || !ApiService.possuiSessao) {
        _limparSessao();

        notifyListeners();

        return 'Não foi possível carregar os dados '
            'do sistema. Tente novamente.';
      }

      notifyListeners();

      return null;
    } catch (erro) {
      if (_versaoSessao != versao) {
        return 'Autenticação cancelada.';
      }

      final mensagem = _mensagemErro(
        erro,
        padrao: 'Erro ao realizar o login.',
      );

      _limparSessao();

      notifyListeners();

      return mensagem;
    } finally {
      if (_versaoSessao == versao) {
        _autenticando = false;
        carregando = false;

        notifyListeners();
      }
    }
  }

  // ==========================================================
  // CARREGAMENTO INDEPENDENTE DAS UNIDADES
  // ==========================================================

  Future<bool> carregarUnidades() async {
    if (!logado || idCliente == null) {
      setFlash(
        'Nenhuma organização vinculada ao usuário.',
        ok: false,
      );

      return false;
    }

    if (!ApiService.possuiSessao) {
      _encerrarSessao(
        'Sua sessão expirou. Realize o login novamente.',
        ok: false,
      );

      return false;
    }

    if (carregandoUnidades || carregando) {
      return false;
    }

    final versao = _versaoSessao;

    carregandoUnidades = true;
    erroUnidades = null;

    notifyListeners();

    try {
      final resposta = await ApiService.listarUnidades();

      if (!_sessaoValida(versao)) {
        return false;
      }

      unidades = resposta;

      _ordenarUnidades();
      _ajustarUnidadeAtiva();

      debugPrint(
        '[UNIDADES] Total encontrado: ${unidades.length}',
      );

      debugPrint(
        '[UNIDADES] Unidade ativa: $idUnidadeAtiva',
      );

      return true;
    } catch (erro) {
      if (_versaoSessao == versao) {
        erroUnidades = _mensagemErro(
          erro,
          padrao: 'Não foi possível carregar as unidades. '
              'Tente atualizar.',
        );

        _tratarErro(
          erro,
          versao,
          padrao: erroUnidades!,
        );
      }

      return false;
    } finally {
      if (_versaoSessao == versao) {
        carregandoUnidades = false;

        notifyListeners();
      }
    }
  }

  // ==========================================================
  // CARREGAMENTO GERAL DOS DADOS
  // ==========================================================

  Future<void> carregarDados() async {
    await _carregarDadosInterno();
  }

  Future<bool> _carregarDadosInterno() async {
    if (!logado || idCliente == null) {
      return false;
    }

    if (!ApiService.possuiSessao) {
      _encerrarSessao(
        'Sua sessão expirou. Realize o login novamente.',
        ok: false,
      );

      return false;
    }

    if (carregando || carregandoUnidades) {
      return false;
    }

    final versao = _versaoSessao;

    carregando = true;
    carregandoUnidades = true;
    erroUnidades = null;

    notifyListeners();

    try {
      final dados = await ApiService.carregarDados();

      if (!_sessaoValida(versao)) {
        return false;
      }

      // Converte todos os dados antes de atualizar o estado.

      final cliente = _converterMapa(
        dados['cliente'],
      );

      final usuario = _converterMapa(
        dados['usuario'],
      );

      final novasUnidades = _converterLista(
        dados['unidades'],
      );

      final novasSalas = _converterLista(
        dados['salas'],
      );

      final novosCursos = _converterLista(
        dados['cursos'],
      );

      final novasAulas = _converterLista(
        dados['aulas'],
      );

      final novosRecessos = _converterLista(
        dados['recessos'],
      );

      final novosUsuarios = _converterLista(
        dados['usuarios'],
      );

      // Confere se a resposta pertence à sessão atual.

      if (usuario['id_usuario'] != idUsuario ||
          usuario['id_cliente'] != idCliente ||
          cliente['id_cliente'] != idCliente) {
        _encerrarSessao(
          'Os dados da sessão foram alterados. '
          'Realize o login novamente.',
          ok: false,
        );

        return false;
      }

      _atualizarUsuario(usuario);
      _atualizarCliente(cliente);

      unidades = novasUnidades;
      salas = novasSalas;
      cursos = novosCursos;
      aulas = novasAulas;
      recessos = novosRecessos;
      usuarios = novosUsuarios;

      _ordenarUnidades();
      _ajustarUnidadeAtiva();

      // Registros de diagnóstico sem senhas ou tokens.

      debugPrint('[API] Carregamento geral concluído.');

      debugPrint(
        '[API] Unidades: ${unidades.length}',
      );

      debugPrint(
        '[API] Salas: ${salas.length}',
      );

      debugPrint(
        '[API] Cursos: ${cursos.length}',
      );

      debugPrint(
        '[API] Aulas: ${aulas.length}',
      );

      debugPrint(
        '[API] Recessos: ${recessos.length}',
      );

      debugPrint(
        '[API] Usuários: ${usuarios.length}',
      );

      debugPrint(
        '[API] Unidade ativa: $idUnidadeAtiva',
      );

      return true;
    } catch (erro) {
      if (_versaoSessao == versao) {
        erroUnidades = _mensagemErro(
          erro,
          padrao: 'Não foi possível carregar os dados.',
        );

        _tratarErro(
          erro,
          versao,
          padrao: erroUnidades!,
        );
      }

      return false;
    } finally {
      if (_versaoSessao == versao) {
        carregando = false;
        carregandoUnidades = false;

        notifyListeners();
      }
    }
  }

  // ==========================================================
  // TROCAR UNIDADE ATIVA
  // ==========================================================

  void trocarUnidade(int novoId) {
    final unidadeValida = unidades.any(
      (u) => u['id_unidade'] == novoId && u['status_unidade'] == 'ativo',
    );

    if (!unidadeValida) {
      setFlash(
        'Selecione uma unidade ativa válida.',
        ok: false,
      );

      return;
    }

    idUnidadeAtiva = novoId;

    notifyListeners();
  }

  // ==========================================================
  // LIMPAR DADOS DA SESSÃO
  // ==========================================================

  void _limparSessao() {
    _versaoSessao++;

    _timerSessao?.cancel();
    _timerSessao = null;

    ApiService.logout();

    _autenticando = false;

    carregando = false;
    carregandoUnidades = false;

    erroUnidades = null;

    logado = false;

    idUsuario = null;
    idCliente = null;
    idUnidadeAtiva = null;

    nomeUsuario = '';
    emailUsuario = '';
    tipoUsuario = '';
    nomeCliente = '';

    planoCliente = '';

    limiteUnidades = null;
    limiteUsuarios = null;

    tentativasLogin = 0;

    unidades = [];
    salas = [];
    cursos = [];
    aulas = [];
    recessos = [];
    usuarios = [];

    flashMsg = null;
    flashOk = true;
  }

  void _encerrarSessao(
    String mensagem, {
    bool ok = true,
  }) {
    _limparSessao();

    setFlash(
      mensagem,
      ok: ok,
    );
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  void logout() {
    _encerrarSessao(
      'Você saiu do sistema com sucesso.',
    );
  }

  // ==========================================================
  // MENSAGENS DO SISTEMA
  // ==========================================================

  void setFlash(
    String msg, {
    bool ok = true,
  }) {
    flashMsg = msg;
    flashOk = ok;

    notifyListeners();
  }

  // ==========================================================
  // FUSOS HORÁRIOS PERMITIDOS
  // ==========================================================

  static const _fusosValidos = [
    'America/Noronha',
    'America/Belem',
    'America/Fortaleza',
    'America/Recife',
    'America/Araguaina',
    'America/Maceio',
    'America/Bahia',
    'America/Sao_Paulo',
    'America/Campo_Grande',
    'America/Cuiaba',
    'America/Santarem',
    'America/Porto_Velho',
    'America/Boa_Vista',
    'America/Manaus',
    'America/Eirunepe',
    'America/Rio_Branco',
  ];

  // ==========================================================
  // ESTADOS BRASILEIROS PERMITIDOS
  // ==========================================================

  static const _ufsValidas = [
    'AC',
    'AL',
    'AP',
    'AM',
    'BA',
    'CE',
    'DF',
    'ES',
    'GO',
    'MA',
    'MT',
    'MS',
    'MG',
    'PA',
    'PB',
    'PR',
    'PE',
    'PI',
    'RJ',
    'RN',
    'RS',
    'RO',
    'RR',
    'SC',
    'SP',
    'SE',
    'TO',
  ];

  // ==========================================================
  // AUXILIAR PARA OPERAÇÕES DE ESCRITA
  // ==========================================================

  Future<bool> _executarOperacao({
    required Future<void> Function() operacao,
    required String mensagemSucesso,
    required String mensagemErro,
  }) async {
    if (!logado) {
      setFlash(
        'Realize o login para continuar.',
        ok: false,
      );

      return false;
    }

    if (!ApiService.possuiSessao) {
      _encerrarSessao(
        'Sua sessão expirou. Realize o login novamente.',
        ok: false,
      );

      return false;
    }

    if (carregando || carregandoUnidades) {
      setFlash(
        'Existe um carregamento em andamento.',
        ok: false,
      );

      return false;
    }

    final versao = _versaoSessao;

    carregando = true;

    notifyListeners();

    try {
      await operacao();

      if (!_sessaoValida(versao)) {
        return false;
      }
    } catch (erro) {
      _tratarErro(
        erro,
        versao,
        padrao: mensagemErro,
      );

      return false;
    } finally {
      if (_versaoSessao == versao) {
        carregando = false;

        notifyListeners();
      }
    }

    if (!_sessaoValida(versao)) {
      return false;
    }

    // A gravação foi confirmada pelo servidor.
    // Agora atualizamos as listagens.

    final atualizado = await _carregarDadosInterno();

    if (_versaoSessao != versao) {
      return true;
    }

    if (atualizado) {
      setFlash(mensagemSucesso);
    } else {
      setFlash(
        '$mensagemSucesso '
        'Não foi possível atualizar a listagem. '
        'Atualize os dados manualmente.',
        ok: false,
      );
    }

    // Não informa falha de gravação apenas porque
    // a atualização posterior da listagem falhou.

    return true;
  }

  // ==========================================================
  // CRIAR UNIDADE
  // ==========================================================

  Future<bool> criarUnidade({
    required String nome,
    required String cidade,
    required String estado,
    required String endereco,
    String telefone = '',
    String email = '',
    String status = 'ativo',
    String fuso = 'America/Sao_Paulo',
  }) {
    return salvarUnidade(
      nome: nome,
      cidade: cidade,
      estado: estado,
      endereco: endereco,
      telefone: telefone,
      email: email,
      status: status,
      fuso: fuso,
    );
  }

  // ==========================================================
  // CADASTRAR OU EDITAR UNIDADE
  // ==========================================================

  Future<bool> salvarUnidade({
    int? id,
    required String nome,
    required String cidade,
    required String estado,
    required String endereco,
    String telefone = '',
    String email = '',
    String status = 'ativo',
    String fuso = 'America/Sao_Paulo',
  }) async {
    if (!_podeGerenciarUnidades) {
      setFlash(
        'Você não possui permissão para gerenciar unidades.',
        ok: false,
      );

      return false;
    }

    // ========================================================
    // NORMALIZAÇÃO DOS DADOS
    // ========================================================

    nome = nome.trim();
    cidade = cidade.trim();
    estado = estado.trim().toUpperCase();
    endereco = endereco.trim();

    telefone = telefone.trim();
    email = email.trim();

    // ========================================================
    // CAMPOS OBRIGATÓRIOS
    // ========================================================

    if (nome.isEmpty || cidade.isEmpty || estado.isEmpty || endereco.isEmpty) {
      setFlash(
        'Preencha todos os campos obrigatórios.',
        ok: false,
      );

      return false;
    }

    // ========================================================
    // LIMITES DOS CAMPOS
    // ========================================================

    if (nome.length > 100) {
      setFlash(
        'O nome da unidade deve possuir até 100 caracteres.',
        ok: false,
      );

      return false;
    }

    if (cidade.length > 80) {
      setFlash(
        'A cidade deve possuir até 80 caracteres.',
        ok: false,
      );

      return false;
    }

    if (endereco.length > 200) {
      setFlash(
        'O endereço deve possuir até 200 caracteres.',
        ok: false,
      );

      return false;
    }

    if (telefone.length > 15) {
      setFlash(
        'O telefone deve possuir até 15 caracteres.',
        ok: false,
      );

      return false;
    }

    if (email.length > 100) {
      setFlash(
        'O e-mail deve possuir até 100 caracteres.',
        ok: false,
      );

      return false;
    }

    // ========================================================
    // VALIDAR UF
    // ========================================================

    if (!_ufsValidas.contains(estado)) {
      setFlash(
        'Informe uma UF brasileira válida.',
        ok: false,
      );

      return false;
    }

    // ========================================================
    // VALIDAR E-MAIL
    // ========================================================

    if (email.isNotEmpty &&
        !RegExp(
          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
        ).hasMatch(email)) {
      setFlash(
        'Informe um e-mail válido.',
        ok: false,
      );

      return false;
    }

    // ========================================================
    // VALIDAR TELEFONE
    // ========================================================

    if (telefone.isNotEmpty) {
      final numeros = telefone.replaceAll(
        RegExp(r'\D'),
        '',
      );

      if (!RegExp(r'^[0-9()+\s-]+$').hasMatch(telefone) ||
          ![10, 11].contains(numeros.length)) {
        setFlash(
          'Informe um telefone válido.',
          ok: false,
        );

        return false;
      }
    }

    // ========================================================
    // VALIDAR STATUS
    // ========================================================

    if (!['ativo', 'inativo'].contains(status)) {
      setFlash(
        'Status da unidade inválido.',
        ok: false,
      );

      return false;
    }

    // ========================================================
    // VALIDAR FUSO HORÁRIO
    // ========================================================

    if (!_fusosValidos.contains(fuso)) {
      setFlash(
        'Selecione um fuso horário válido.',
        ok: false,
      );

      return false;
    }

    // ========================================================
    // ENVIAR DADOS PARA A API
    // ========================================================

    // A API realiza as verificações definitivas:
    //
    // - Permissões do usuário;
    // - Organização;
    // - Limite de unidades;
    // - Nomes duplicados;
    // - Vínculos da unidade;
    // - Cadastro ou edição.

    return _executarOperacao(
      operacao: () async {
        await ApiService.salvarUnidade(
          id: id,
          nome: nome,
          cidade: cidade,
          estado: estado,
          endereco: endereco,
          telefone: telefone,
          email: email,
          status: status,
          fuso: fuso,
        );
      },
      mensagemSucesso: id == null
          ? 'Unidade cadastrada com sucesso.'
          : 'Unidade atualizada com sucesso.',
      mensagemErro: 'Não foi possível salvar a unidade.',
    );
  }

  // ==========================================================
  // ATIVAR OU INATIVAR UNIDADE
  // ==========================================================

  Future<void> toggleUnidade(
    Map<String, dynamic> u,
  ) async {
    if (!_podeGerenciarUnidades) {
      setFlash(
        'Você não possui permissão para alterar unidades.',
        ok: false,
      );

      return;
    }

    final id = u['id_unidade'];

    if (id is! int) {
      setFlash(
        'Identificador da unidade inválido.',
        ok: false,
      );

      return;
    }

    final novoStatus = u['status_unidade'] == 'ativo' ? 'inativo' : 'ativo';

    await _executarOperacao(
      operacao: () async {
        await ApiService.alterarStatusUnidade(
          idUnidade: id,
          status: novoStatus,
        );
      },
      mensagemSucesso: novoStatus == 'ativo'
          ? 'Unidade ativada com sucesso.'
          : 'Unidade inativada com sucesso.',
      mensagemErro: 'Não foi possível alterar o status da unidade.',
    );
  }

  // ==========================================================
  // CADASTRAR SALA
  // ==========================================================

  Future<bool> criarSala({
    required int numero,
    required String tipo,
    required int capacidade,
    required int andar,
  }) async {
    if (!_podeGerenciar) {
      setFlash(
        'Você não possui permissão para cadastrar salas.',
        ok: false,
      );

      return false;
    }

    final unidade = idUnidadeAtiva;

    if (unidade == null) {
      setFlash(
        'Selecione uma unidade ativa.',
        ok: false,
      );

      return false;
    }

    if (numero <= 0 || capacidade <= 0 || tipo.trim().isEmpty) {
      setFlash(
        'Informe os dados válidos da sala.',
        ok: false,
      );

      return false;
    }

    return _executarOperacao(
      operacao: () async {
        await ApiService.salvarSala(
          idUnidade: unidade,
          andar: andar,
          numero: numero,
          tipo: tipo,
          capacidade: capacidade,
          status: 'disponivel',
        );
      },
      mensagemSucesso: 'Sala cadastrada com sucesso.',
      mensagemErro: 'Não foi possível cadastrar a sala.',
    );
  }

  // ==========================================================
  // EDITAR SALA
  // ==========================================================

  Future<bool> editarSala({
    required int id,
    required int idUnidade,
    required int numero,
    required String tipo,
    required int capacidade,
    required int andar,
    String? recursos,
    String? descricao,
    String status = 'disponivel',
  }) async {
    if (!_podeGerenciar) {
      setFlash(
        'Você não possui permissão para editar salas.',
        ok: false,
      );

      return false;
    }

    return _executarOperacao(
      operacao: () async {
        await ApiService.salvarSala(
          id: id,
          idUnidade: idUnidade,
          andar: andar,
          numero: numero,
          tipo: tipo,
          capacidade: capacidade,
          recursos: recursos,
          descricao: descricao,
          status: status,
        );
      },
      mensagemSucesso: 'Sala atualizada com sucesso.',
      mensagemErro: 'Não foi possível atualizar a sala.',
    );
  }

  // ==========================================================
  // EXCLUIR SALA
  // ==========================================================

  Future<void> deletarSala(int idSala) async {
    if (!possuiSessao || tipoUsuario != 'admin_cliente') {
      setFlash(
        'Você não possui permissão para excluir salas.',
        ok: false,
      );

      return;
    }

    await _executarOperacao(
      operacao: () async {
        await ApiService.excluirSala(
          idSala: idSala,
        );
      },
      mensagemSucesso: 'Sala excluída com sucesso.',
      mensagemErro: 'Não foi possível excluir a sala.',
    );
  }

  // ==========================================================
  // ATUALIZAR STATUS DA SALA
  // ==========================================================

  Future<void> atualizarStatusSala(
    int idSala,
    String novoStatus,
  ) async {
    if (!_podeGerenciar) {
      setFlash(
        'Você não possui permissão para alterar salas.',
        ok: false,
      );

      return;
    }

    if (![
      'disponivel',
      'ocupada',
      'manutencao',
      'inativa',
    ].contains(novoStatus)) {
      setFlash(
        'Status da sala inválido.',
        ok: false,
      );

      return;
    }

    await _executarOperacao(
      operacao: () async {
        await ApiService.alterarStatusSala(
          idSala: idSala,
          status: novoStatus,
        );
      },
      mensagemSucesso: 'Status da sala atualizado.',
      mensagemErro: 'Não foi possível alterar a sala.',
    );
  }

  // ==========================================================
  // ATIVAR OU INATIVAR CURSO
  // ==========================================================

  Future<void> toggleCurso(
    Map<String, dynamic> c,
  ) async {
    if (!_podeGerenciar) {
      setFlash(
        'Você não possui permissão para alterar cursos.',
        ok: false,
      );

      return;
    }

    final id = c['id_curso'];

    if (id is! int) {
      setFlash(
        'Identificador do curso inválido.',
        ok: false,
      );

      return;
    }

    if (c['status_curso'] == 'concluido') {
      setFlash(
        'O curso já foi concluído.',
        ok: false,
      );

      return;
    }

    final novoStatus = c['status_curso'] == 'ativo' ? 'inativo' : 'ativo';

    await _executarOperacao(
      operacao: () async {
        await ApiService.alterarStatusCurso(
          idCurso: id,
          status: novoStatus,
        );
      },
      mensagemSucesso: 'Status do curso atualizado.',
      mensagemErro: 'Não foi possível alterar o curso.',
    );
  }

  // ==========================================================
  // MARCAR AULA COMO REALIZADA
  // ==========================================================

  Future<void> marcarAulaRealizada(
    int idAula,
  ) async {
    if (!_podeGerenciar) {
      setFlash(
        'Você não possui permissão para alterar aulas.',
        ok: false,
      );

      return;
    }

    await _executarOperacao(
      operacao: () async {
        await ApiService.marcarAulaRealizada(
          idAula: idAula,
        );
      },
      mensagemSucesso: 'Aula marcada como realizada.',
      mensagemErro: 'Não foi possível atualizar a aula.',
    );
  }

  // ==========================================================
  // CADASTRAR USUÁRIO
  // ==========================================================

  bool get podeCadastrarUsuario => _podeGerenciar;

  Future<Map<String, dynamic>?> cadastrarUsuario({
    required String nome,
    required String email,
    String telefone = '',
    required String cargo,
    required List<int> unidadesSelecionadas,
  }) async {
    if (!logado) {
      setFlash('Realize o login para continuar.', ok: false);
      return null;
    }

    if (!ApiService.possuiSessao) {
      _encerrarSessao(
        'Sua sessão expirou. Realize o login novamente.',
        ok: false,
      );
      return null;
    }

    if (!podeCadastrarUsuario) {
      setFlash(
        'Você não possui permissão para cadastrar usuários.',
        ok: false,
      );
      return null;
    }

    if (carregando || carregandoUnidades) {
      setFlash('Existe uma operação em andamento.', ok: false);
      return null;
    }

    nome = nome.trim();
    email = email.trim();
    telefone = telefone.trim();
    cargo = cargo.trim();

    if (nome.isEmpty || email.isEmpty || cargo.isEmpty) {
      setFlash('Preencha todos os campos obrigatórios.', ok: false);
      return null;
    }

    if (nome.length > 100 || email.length > 100) {
      setFlash(
        'O nome e o e-mail devem possuir até 100 caracteres cada.',
        ok: false,
      );
      return null;
    }

    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setFlash('Informe um e-mail válido.', ok: false);
      return null;
    }

    if (telefone.isNotEmpty) {
      final numeros = telefone.replaceAll(RegExp(r'\D'), '');

      if (!RegExp(r'^[0-9()+\s-]+$').hasMatch(telefone) ||
          ![10, 11].contains(numeros.length)) {
        setFlash('Informe um telefone válido.', ok: false);
        return null;
      }

      telefone = numeros;
    }

    const cargosPermitidos = [
      'admin_cliente',
      'coordenador',
      'professor',
      'auxiliar',
      'gerente',
      'secretaria',
      'portaria',
    ];

    if (!cargosPermitidos.contains(cargo)) {
      setFlash('Selecione um cargo válido.', ok: false);
      return null;
    }

    final administrador = tipoUsuario == 'admin_cliente';
    final unidadeAtual = idUnidadeAtiva;
    final List<int> ids;

    if (administrador) {
      ids = unidadesSelecionadas.toSet().toList();

      if (ids.isEmpty) {
        setFlash('Selecione pelo menos uma unidade.', ok: false);
        return null;
      }

      if (ids.any(
        (id) => id <= 0 ||
            !unidades.any((u) => u['id_unidade'] == id),
      )) {
        setFlash('Existe uma unidade não autorizada.', ok: false);
        return null;
      }
    } else {
      if (cargo == 'admin_cliente') {
        setFlash(
          'Coordenadores não podem cadastrar administradores.',
          ok: false,
        );
        return null;
      }

      if (unidadeAtual == null ||
          !unidadesAtivas.any((u) => u['id_unidade'] == unidadeAtual)) {
        setFlash('Selecione uma unidade ativa válida.', ok: false);
        return null;
      }

      // O coordenador cadastra somente na unidade atual.
      ids = [unidadeAtual];
    }

    final versao = _versaoSessao;

    carregando = true;
    notifyListeners();

    try {
      // As permissões definitivas são verificadas no servidor.
      final resultado = await ApiService.cadastrarUsuario(
        nome: nome,
        email: email,
        telefone: telefone,
        cargo: cargo,
        unidades: ids,
        idUnidadeAtiva: administrador ? null : unidadeAtual,
      );

      if (!_sessaoValida(versao)) {
        return null;
      }

      // Não guardar a senha provisória em usuarios, flashMsg,
      // atributos do estado global ou logs.
      final senha = resultado['senha_provisoria'];

      if (resultado['sucesso'] != true ||
          resultado['id_usuario'] is! int ||
          senha is! String ||
          senha.isEmpty) {
        setFlash(
          'Não foi possível confirmar todos os dados do cadastro. '
          'Verifique a listagem antes de tentar novamente.',
          ok: false,
        );
        return null;
      }

      // O cadastro já foi confirmado. Uma falha na consulta
      // posterior não deve ser interpretada como falha de gravação.
      var listagemAtualizada = true;

      if (administrador) {
        try {
          final novosUsuarios = await ApiService.listarUsuarios();

          if (!_sessaoValida(versao)) {
            return null;
          }

          usuarios = novosUsuarios;
        } catch (erro) {
          if (_versaoSessao != versao) {
            return null;
          }

          if (erro is ApiException && erro.sessaoExpirada) {
            _encerrarSessao(
              'Cadastro realizado, mas a sessão expirou. '
              'Realize o login novamente.',
              ok: false,
            );
            return null;
          }

          // Se a permissão foi revogada, não exibir credenciais.
          if (erro is ApiException && erro.statusCode == 403) {
            setFlash(
              'Cadastro realizado, mas o acesso à listagem foi negado.',
              ok: false,
            );
            return null;
          }

          listagemAtualizada = false;
        }
      }

      if (!_sessaoValida(versao)) {
        return null;
      }

      if (listagemAtualizada) {
        setFlash('Usuário cadastrado com sucesso.');
      } else {
        setFlash(
          'Usuário cadastrado com sucesso. '
          'Não foi possível atualizar a listagem. '
          'Atualize os dados manualmente.',
          ok: false,
        );
      }

      // Retorno local destinado à tela de cadastro.
      // A senha deve ser exibida apenas à sessão responsável.
      if (!_sessaoValida(versao)) {
        return null;
      }

      return {
        ...resultado,
        'listagem_atualizada': listagemAtualizada,
      };
    } catch (erro) {
      _tratarErro(
        erro,
        versao,
        padrao: 'Não foi possível confirmar o cadastro do usuário. '
            'Verifique a listagem antes de tentar novamente.',
      );
      return null;
    } finally {
      if (_versaoSessao == versao) {
        carregando = false;
        notifyListeners();
      }
    }
  }

  // ==========================================================
  // ALTERAR STATUS DO USUÁRIO
  // ==========================================================

  Future<void> alterarStatusUsuario(
    int idUsuario,
    String status,
  ) async {
    if (!possuiSessao || tipoUsuario != 'admin_cliente') {
      setFlash(
        'Você não possui permissão para alterar usuários.',
        ok: false,
      );

      return;
    }

    if (idUsuario == this.idUsuario) {
      setFlash(
        'Não é permitido alterar seu próprio status.',
        ok: false,
      );

      return;
    }

    if (![
      'ativo',
      'inativo',
      'pendente',
      'bloqueado',
    ].contains(status)) {
      setFlash(
        'Status do usuário inválido.',
        ok: false,
      );

      return;
    }

    await _executarOperacao(
      operacao: () async {
        await ApiService.alterarStatusUsuario(
          idUsuario: idUsuario,
          status: status,
        );
      },
      mensagemSucesso: 'Status do usuário atualizado.',
      mensagemErro: 'Não foi possível alterar o usuário.',
    );
  }

  // ==========================================================
  // ALTERAR SENHA
  // ==========================================================

  Future<String?> alterarSenha(
    String atual,
    String nova,
  ) async {
    if (!possuiSessao) {
      _encerrarSessao(
        'Sua sessão expirou. Realize o login novamente.',
        ok: false,
      );

      return 'Sua sessão expirou.';
    }

    if (atual.isEmpty || nova.isEmpty) {
      return 'Preencha todos os campos.';
    }

    if (nova.length < 6 ||
        !RegExp(r'[A-Z]').hasMatch(nova) ||
        !RegExp(r'[a-z]').hasMatch(nova) ||
        !RegExp(
          r'[!@#$%^&*(),.?":{}|<>]',
        ).hasMatch(nova)) {
      return 'A nova senha não atende aos requisitos.';
    }

    if (nova == atual) {
      return 'A nova senha não pode ser igual à atual.';
    }

    if (carregando || carregandoUnidades) {
      return 'Existe uma operação em andamento.';
    }

    final versao = _versaoSessao;

    carregando = true;

    notifyListeners();

    try {
      // A validação BCrypt será realizada pelo servidor.
      // Nenhum hash de senha será recebido pelo Flutter.

      await ApiService.alterarSenha(
        senhaAtual: atual,
        novaSenha: nova,
      );

      if (_versaoSessao != versao) {
        return null;
      }

      _encerrarSessao(
        'Senha alterada com sucesso. '
        'Realize o login novamente.',
      );

      return null;
    } catch (erro) {
      if (_versaoSessao != versao) {
        return 'A sessão foi encerrada.';
      }

      final mensagem = _mensagemErro(
        erro,
        padrao: 'Não foi possível alterar a senha.',
      );

      if (erro is ApiException && erro.sessaoExpirada) {
        _encerrarSessao(
          'Sua sessão expirou. Realize o login novamente.',
          ok: false,
        );
      }

      return mensagem;
    } finally {
      if (_versaoSessao == versao) {
        carregando = false;

        notifyListeners();
      }
    }
  }

  // ==========================================================
  // LIBERAR RECURSOS
  // ==========================================================

  @override
  void dispose() {
    _versaoSessao++;

    _timerSessao?.cancel();

    ApiService.logout();

    super.dispose();
  }
}

// ============================================================
// INSTÂNCIA GLOBAL DO SISTEMA
// ============================================================

final state = SistemaState();
