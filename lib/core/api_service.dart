// ============================================================
// ARQUIVO: api_service.dart
// PROJETO: SIGA Mobile
// RESPONSABILIDADE: Comunicação com as Edge Functions
// ============================================================

import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

// ============================================================
// EXCEÇÃO PERSONALIZADA DA API
// ============================================================

class ApiException implements Exception {
  final String mensagem;
  final int? statusCode;

  const ApiException(
    this.mensagem, {
    this.statusCode,
  });

  bool get sessaoExpirada => statusCode == 401;

  @override
  String toString() => mensagem;
}

// ============================================================
// SERVIÇO CENTRAL DA API
// ============================================================

class ApiService {
  ApiService._();

  // ==========================================================
  // CONFIGURAÇÕES
  // ==========================================================

  static const String _funcaoLogin = 'siga-login';
  static const String _funcaoApi = 'siga-api';

  static const Duration _timeout = Duration(seconds: 30);

  // ==========================================================
  // CONTROLE DE SESSÃO E ARMAZENAMENTO SEGURO
  // ==========================================================

  static const _storage = FlutterSecureStorage();
  static const _chaveSessao = 'siga_mobile_refresh_token_v1';
  static const _margem = Duration(seconds: 30);
  static const _validadeMaximaRefresh = 90 * 24 * 60 * 60;

  static String? _token;
  static String? _refreshToken;
  static DateTime? _expiracao;
  static int _versaoSessao = 0;
  static Future<Map<String, dynamic>>? _renovacao;
  static Future<void> _filaStorage = Future<void>.value();

  // Uma sessão pode ser renovável mesmo sem Access Token válido.
  static bool get possuiSessao => _refreshToken != null;

  static bool get possuiTokenValido {
    final expiracao = _expiracao;
    return _token != null &&
        expiracao != null &&
        DateTime.now().isBefore(expiracao);
  }

  static DateTime? get expiracao => _expiracao;

  static Duration get tempoRestante {
    final expiracao = _expiracao;
    if (expiracao == null) return Duration.zero;
    final restante = expiracao.difference(DateTime.now());
    return restante.isNegative ? Duration.zero : restante;
  }

  static void _conferirVersao(int versao) {
    if (versao != _versaoSessao) {
      throw const ApiException(
        'A sessão foi encerrada ou substituída.',
        statusCode: 401,
      );
    }
  }

  // Serializa leituras, gravações e exclusões. Um logout não
  // pode ser sobrescrito por uma renovação iniciada anteriormente.
  static Future<T> _comStorage<T>(Future<T> Function() operacao) {
    final tarefa = _filaStorage.then<T>((_) => operacao());
    _filaStorage = tarefa.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return tarefa;
  }

  static void liberarMemoria() {
    _versaoSessao++;
    _token = null;
    _refreshToken = null;
    _expiracao = null;
    _renovacao = null;
  }

  // A exclusão deve ser aguardada pelo SistemaState no logout manual.
  // O Future mantém compatibilidade de assinatura com chamadas antigas
  // que não utilizavam o retorno, mas elas deverão ser atualizadas.
  static Future<void> logout() {
    liberarMemoria();
    return _comStorage<void>(() async {
      try {
        await _storage.delete(key: _chaveSessao);
      } catch (_) {
        throw const ApiException(
          'Não foi possível remover a sessão armazenada. Tente sair novamente.',
        );
      }
    });
  }

  // ==========================================================
  // CONVERSÃO DE RESPOSTAS
  // ==========================================================

  static Map<String, dynamic> _converterMapa(
    dynamic valor,
  ) {
    if (valor is String) {
      try {
        valor = jsonDecode(valor);
      } catch (_) {
        throw const ApiException(
          'Resposta inválida do servidor.',
        );
      }
    }

    if (valor is Map) {
      return Map<String, dynamic>.from(valor);
    }

    throw const ApiException(
      'Formato de resposta inválido.',
    );
  }

  static List<Map<String, dynamic>> _converterLista(
    dynamic valor,
  ) {
    if (valor is! List) {
      throw const ApiException(
        'Formato de listagem inválido.',
      );
    }

    return valor.map((item) => _converterMapa(item)).toList();
  }

  // ==========================================================
  // TRATAMENTO DE MENSAGENS
  // ==========================================================

  static String _mensagemErro(
    dynamic detalhes,
    int? status,
  ) {
    try {
      final mapa = _converterMapa(detalhes);
      final mensagem = mapa['mensagem'];

      if (mensagem is String && mensagem.trim().isNotEmpty) {
        return mensagem;
      }
    } catch (_) {
      // Utiliza uma mensagem padrão.
    }

    switch (status) {
      case 400:
        return 'Dados inválidos.';

      case 401:
        return 'Autenticação inválida ou sessão expirada.';

      case 403:
        return 'Você não possui permissão para esta operação.';

      case 404:
        return 'Registro ou serviço não encontrado.';

      case 409:
        return 'A operação apresenta um conflito de dados.';

      case 429:
        return 'Muitas tentativas. Contate o administrador.';

      case 500:
        return 'Erro interno do servidor.';

      case 503:
        return 'Servidor temporariamente indisponível.';

      default:
        return 'Não foi possível concluir a operação.';
    }
  }

  // ==========================================================
  // COMUNICAÇÃO COM AS EDGE FUNCTIONS
  // ==========================================================

  static Future<Map<String, dynamic>> _requisitar({
    required String funcao,
    required Map<String, dynamic> corpo,
    required int versao,
    String? token,
  }) async {
    _conferirVersao(versao);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'x-siga-token': token,
    };

    try {
      final resposta = await supabase.functions
          .invoke(funcao, method: HttpMethod.post, headers: headers, body: corpo)
          .timeout(_timeout);
      _conferirVersao(versao);
      final resultado = _converterMapa(resposta.data);
      if (resultado['sucesso'] != true) {
        throw ApiException(
          _mensagemErro(resultado, resposta.status),
          statusCode: resposta.status,
        );
      }
      return resultado;
    } on FunctionException catch (erro) {
      _conferirVersao(versao);
      throw ApiException(_mensagemErro(erro.details, erro.status), statusCode: erro.status);
    } on TimeoutException {
      _conferirVersao(versao);
      throw const ApiException(
        'O servidor demorou para responder. '
        'Verifique sua conexão e o estado da operação.',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      _conferirVersao(versao);
      throw const ApiException(
        'Não foi possível comunicar com o servidor. Verifique sua conexão.',
      );
    }
  }

  static Future<Map<String, dynamic>> _executar({
    required String funcao,
    required Map<String, dynamic> corpo,
  }) async {
    final versao = _versaoSessao;
    if (!possuiSessao) {
      throw const ApiException('Realize o login novamente.', statusCode: 401);
    }

    if (!possuiTokenValido) await renovarSessao();
    _conferirVersao(versao);
    final tokenUsado = _token!;
    try {
      return await _requisitar(funcao: funcao, corpo: corpo, versao: versao, token: tokenUsado);
    } on ApiException catch (erro) {
      _conferirVersao(versao);
      // A siga-api retorna 401 antes de executar suas operações.
      // Nunca repetir automaticamente falhas de rede, timeout ou 403.
      if (erro.statusCode != 401) rethrow;
    }

    // Se outra chamada já renovou o token, reutiliza o novo.
    if (_token == tokenUsado || !possuiTokenValido) await renovarSessao();
    _conferirVersao(versao);
    final novoToken = _token!;
    try {
      return await _requisitar(funcao: funcao, corpo: corpo, versao: versao, token: novoToken);
    } on ApiException catch (erro) {
      _conferirVersao(versao);
      if (erro.statusCode == 401) {
        if (_token != novoToken) {
          throw const ApiException('A sessão foi renovada. Tente novamente.');
        }
        await logout();
      }
      rethrow;
    }
  }

  // ==========================================================
  // AUTENTICAÇÃO E PERSISTÊNCIA
  // ==========================================================

  static Future<Map<String, dynamic>> _receberSessao(
    Map<String, dynamic> resultado,
    DateTime inicio,
    int versao,
  ) async {
    _conferirVersao(versao);
    final token = resultado['token'];
    final refresh = resultado['refresh_token'];
    final validade = resultado['expira_em'];
    final validadeRefresh = resultado['refresh_expira_em'];
    if (token is! String || token.isEmpty || token.length > 4096 ||
        refresh is! String || refresh.isEmpty || refresh.length > 4096 ||
        validade is! int || validade <= 0 || validade > 1800 ||
        validadeRefresh is! int || validadeRefresh <= 0 ||
        validadeRefresh > _validadeMaximaRefresh) {
      throw const ApiException('O servidor não retornou uma sessão válida.');
    }
    final usuario = _converterMapa(resultado['usuario']);
    final cliente = _converterMapa(resultado['cliente']);
    if (usuario['id_usuario'] is! int || usuario['id_cliente'] is! int ||
        usuario['id_cliente'] != cliente['id_cliente'] ||
        usuario['status_usuario'] != 'ativo' || cliente['status_cliente'] != 'ativo') {
      throw const ApiException('Dados de autenticação inválidos.');
    }
    final vencimento = inicio.add(Duration(seconds: validade)).subtract(_margem);
    if (!DateTime.now().isBefore(vencimento)) {
      throw const ApiException('O token recebido está próximo de expirar. Tente novamente.');
    }

    // Persiste apenas o Refresh Token. O Access Token fica em memória.
    // Não grava senha, hash, perfil ou dados de negócio no dispositivo.
    await _comStorage<void>(() async {
      _conferirVersao(versao);
      try {
        await _storage.write(key: _chaveSessao, value: refresh);
      } catch (_) {
        throw const ApiException('Não foi possível salvar a sessão com segurança. Tente novamente.');
      }
      _conferirVersao(versao);
      _token = token;
      _refreshToken = refresh;
      _expiracao = vencimento;
    });
    _conferirVersao(versao);

    // Nunca disponibilizar os tokens ao SistemaState ou às páginas.
    return {
      'sucesso': true,
      'mensagem': resultado['mensagem'],
      'usuario': usuario,
      'cliente': cliente,
      'expira_em': validade,
    };
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String senha,
  }) async {
    final emailLimpo = email.trim();
    if (emailLimpo.isEmpty || senha.isEmpty) {
      throw const ApiException('Preencha todos os campos.', statusCode: 400);
    }
    final limpeza = logout();
    final versao = _versaoSessao;
    await limpeza;
    _conferirVersao(versao);
    final inicio = DateTime.now();
    final resultado = await _requisitar(
      funcao: _funcaoLogin,
      corpo: {'email': emailLimpo, 'senha': senha},
      versao: versao,
    );
    return _receberSessao(resultado, inicio, versao);
  }

  // Uma única renovação em andamento, compartilhada pelas chamadas.
  static Future<Map<String, dynamic>> renovarSessao() {
    final emAndamento = _renovacao;
    if (emAndamento != null) return emAndamento;
    final versao = _versaoSessao;
    final refresh = _refreshToken;
    if (refresh == null) {
      return Future.error(const ApiException('Realize o login novamente.', statusCode: 401));
    }
    late final Future<Map<String, dynamic>> tarefa;
    tarefa = _renovarInterno(refresh, versao).whenComplete(() {
      if (identical(_renovacao, tarefa)) _renovacao = null;
    });
    _renovacao = tarefa;
    return tarefa;
  }

  static Future<Map<String, dynamic>> _renovarInterno(String refresh, int versao) async {
    final inicio = DateTime.now();
    try {
      final resultado = await _requisitar(
        funcao: _funcaoLogin,
        corpo: {'acao': 'renovar_sessao', 'refresh_token': refresh},
        versao: versao,
      );
      return await _receberSessao(resultado, inicio, versao);
    } on ApiException catch (erro) {
      _conferirVersao(versao);
      if (erro.statusCode == 401 || erro.statusCode == 403) {
        await logout();
        throw ApiException(erro.mensagem, statusCode: 401);
      }
      // Falhas temporárias não removem as credenciais persistidas.
      rethrow;
    }
  }

  // Retorna null apenas se não houver sessão salva. Falhas transitórias
  // devem apresentar opção de tentar novamente, não apagar a sessão.
  static Future<Map<String, dynamic>?> restaurarSessao() async {
    final versao = _versaoSessao;
    if (_refreshToken == null) {
      await _comStorage<void>(() async {
        _conferirVersao(versao);
        if (_refreshToken != null) return;
        String? salvo;
        try {
          salvo = await _storage.read(key: _chaveSessao);
        } catch (_) {
          throw const ApiException('Não foi possível acessar a sessão armazenada. Tente novamente.');
        }
        _conferirVersao(versao);
        if (salvo != null && salvo.isNotEmpty) _refreshToken = salvo;
      });
    }
    _conferirVersao(versao);
    if (_refreshToken == null) return null;
    return renovarSessao();
  }

  // ==========================================================
  // EXECUTAR OPERAÇÃO NA SIGA-API
  // ==========================================================

  static Future<dynamic> executarAcao(
    String acao, {
    Map<String, dynamic>? dados,
  }) async {
    final resultado = await _executar(
      funcao: _funcaoApi,
      corpo: {
        'acao': acao,
        if (dados != null) 'dados': dados,
      },
    );

    return resultado['dados'];
  }

  // ==========================================================
  // AUXILIARES DE CONSULTA
  // ==========================================================

  static Future<List<Map<String, dynamic>>> _listar(
    String acao,
  ) async {
    final resultado = await executarAcao(acao);

    return _converterLista(resultado);
  }

  static Future<Map<String, dynamic>> _registro(
    String acao, {
    Map<String, dynamic>? dados,
  }) async {
    final resultado = await executarAcao(
      acao,
      dados: dados,
    );

    return _converterMapa(resultado);
  }

  // ==========================================================
  // VERIFICAÇÃO DE SESSÃO
  // ==========================================================

  static Future<Map<String, dynamic>> verificarSessao() {
    return _registro('verificar_sessao');
  }

  // ==========================================================
  // CARREGAMENTO GERAL
  // ==========================================================

  static Future<Map<String, dynamic>> carregarDados() {
    return _registro('carregar_dados');
  }

  // ==========================================================
  // CLIENTES
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarClientes() {
    return _listar('listar_clientes');
  }

  static Future<Map<String, dynamic>> consultarCliente() async {
    final clientes = await listarClientes();

    if (clientes.isEmpty) {
      throw const ApiException(
        'Organização não encontrada.',
        statusCode: 404,
      );
    }

    return clientes.first;
  }

  // ==========================================================
  // UNIDADES — CONSULTA
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarUnidades() {
    return _listar('listar_unidades');
  }

  // ==========================================================
  // UNIDADES — CADASTRO E EDIÇÃO
  // ==========================================================

  static Future<Map<String, dynamic>> salvarUnidade({
    int? id,
    required String nome,
    required String cidade,
    required String estado,
    required String endereco,
    String? telefone,
    String? email,
    String status = 'ativo',
    String fuso = 'America/Sao_Paulo',
  }) {
    return _registro(
      'salvar_unidade',
      dados: {
        if (id != null) 'id_unidade': id,
        'nome_unidade': nome.trim(),
        'cidade_unidade': cidade.trim(),
        'estado_unidade': estado.trim().toUpperCase(),
        'endereco_unidade': endereco.trim(),
        'telefone_unidade': telefone?.trim(),
        'email_unidade': email?.trim(),
        'status_unidade': status,
        'fuso': fuso,
      },
    );
  }

  // ==========================================================
  // UNIDADES — ALTERAR STATUS
  // ==========================================================

  static Future<Map<String, dynamic>> alterarStatusUnidade({
    required int idUnidade,
    required String status,
  }) {
    return _registro(
      'alterar_status_unidade',
      dados: {
        'id_unidade': idUnidade,
        'status_unidade': status,
      },
    );
  }

  // ==========================================================
  // SALAS — CONSULTA
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarSalas() {
    return _listar('listar_salas');
  }

  // ==========================================================
  // SALAS — CADASTRO E EDIÇÃO
  // ==========================================================

  static Future<Map<String, dynamic>> salvarSala({
    int? id,
    required int idUnidade,
    required int andar,
    required int numero,
    required String tipo,
    required int capacidade,
    String? recursos,
    String? descricao,
    String status = 'disponivel',
  }) {
    return _registro(
      'salvar_sala',
      dados: {
        if (id != null) 'id_sala': id,
        'id_unidade': idUnidade,
        'andar_sala': andar,
        'numero_sala': numero,
        'tipo_sala': tipo.trim(),
        'capacidade_sala': capacidade,
        'recursos_sala': recursos?.trim(),
        'descricao_sala': descricao?.trim(),
        'status_sala': status,
      },
    );
  }

  // ==========================================================
  // SALAS — ALTERAR STATUS
  // ==========================================================

  static Future<Map<String, dynamic>> alterarStatusSala({
    required int idSala,
    required String status,
  }) {
    return _registro(
      'alterar_status_sala',
      dados: {
        'id_sala': idSala,
        'status_sala': status,
      },
    );
  }

  // ==========================================================
  // SALAS — EXCLUIR
  // ==========================================================

  static Future<void> excluirSala({
    required int idSala,
  }) async {
    await executarAcao(
      'excluir_sala',
      dados: {
        'id_sala': idSala,
      },
    );
  }

  // ==========================================================
  // CURSOS — CONSULTA
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarCursos() {
    return _listar('listar_cursos');
  }

  // ==========================================================
  // CURSOS — ALTERAR STATUS
  // ==========================================================

  static Future<Map<String, dynamic>> alterarStatusCurso({
    required int idCurso,
    required String status,
  }) {
    return _registro(
      'alterar_status_curso',
      dados: {
        'id_curso': idCurso,
        'status_curso': status,
      },
    );
  }

  // ==========================================================
  // CRONOGRAMA — CONSULTA
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarCronograma() {
    return _listar('listar_cronograma');
  }

  // ==========================================================
  // CRONOGRAMA — MARCAR AULA REALIZADA
  // ==========================================================

  static Future<Map<String, dynamic>> marcarAulaRealizada({
    required int idAula,
  }) {
    return _registro(
      'marcar_aula_realizada',
      dados: {
        'id_aula': idAula,
      },
    );
  }

  // ==========================================================
  // RECESSOS
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarRecessos() {
    return _listar('listar_recessos');
  }

  // ==========================================================
  // FUNCIONÁRIOS
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarFuncionarios() {
    return _listar('listar_funcionarios');
  }

  // ==========================================================
  // USUÁRIOS — CONSULTA
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarUsuarios() {
    return _listar('listar_usuarios');
  }

  // ==========================================================
  // USUÁRIOS — CADASTRO
  // ==========================================================

  static Future<Map<String, dynamic>> cadastrarUsuario({
    required String nome,
    required String email,
    String telefone = '',
    required String cargo,
    required List<int> unidades,
    int? idUnidadeAtiva,
  }) {
    return _registro(
      'cadastrar_usuario',
      dados: {
        'nome_usuario': nome.trim(),
        'email_usuario': email.trim(),
        'telefone_usuario': telefone.trim(),
        'cargo': cargo.trim(),
        'unidades': unidades.toSet().toList(),
        if (idUnidadeAtiva != null)
          'id_unidade_ativa': idUnidadeAtiva,
      },
    );
  }

  // ==========================================================
  // USUÁRIOS — ALTERAR STATUS
  // ==========================================================

  static Future<Map<String, dynamic>> alterarStatusUsuario({
    required int idUsuario,
    required String status,
  }) {
    return _registro(
      'alterar_status_usuario',
      dados: {
        'id_usuario': idUsuario,
        'status_usuario': status,
      },
    );
  }

  // ==========================================================
  // USUÁRIOS — ALTERAR SENHA
  // ==========================================================

  static Future<void> alterarSenha({
    required String senhaAtual,
    required String novaSenha,
  }) async {
    await executarAcao(
      'alterar_senha',
      dados: {
        'senha_atual': senhaAtual,
        'nova_senha': novaSenha,
      },
    );

    // Exige um novo login após a alteração da senha.
    await logout();
  }

  // ==========================================================
  // RESERVAS
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarReservas() {
    return _listar('listar_reservas');
  }

  // ==========================================================
  // MANUTENÇÕES
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarManutencoes() {
    return _listar('listar_manutencoes');
  }

  // ==========================================================
  // PROGRESSO DOS CURSOS
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarProgresso() {
    return _listar('listar_progresso');
  }

  // ==========================================================
  // HISTÓRICO DO SISTEMA
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarHistorico() {
    return _listar('listar_historico');
  }

  // ==========================================================
  // CONFIGURAÇÕES DOS TURNOS
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarTurnos() {
    return _listar('listar_turnos');
  }

  // ==========================================================
  // VÍNCULOS DE USUÁRIOS E UNIDADES
  // ==========================================================

  static Future<List<Map<String, dynamic>>> listarUsuariosUnidades() {
    return _listar('listar_usuarios_unidades');
  }
}
