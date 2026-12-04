// ============================================================
// ARQUIVO: api_service.dart
// PROJETO: SIGA Mobile
// RESPONSABILIDADE: Comunicação com as Edge Functions
// ============================================================

import 'dart:async';
import 'dart:convert';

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
  // CONTROLE DE SESSÃO
  // ==========================================================

  static String? _token;
  static DateTime? _expiracao;

  static int _versaoSessao = 0;

  static bool get possuiSessao {
    final expiracao = _expiracao;

    return _token != null &&
        expiracao != null &&
        DateTime.now().isBefore(expiracao);
  }

  static DateTime? get expiracao => _expiracao;

  static Duration get tempoRestante {
    final expiracao = _expiracao;

    if (expiracao == null) {
      return Duration.zero;
    }

    final restante = expiracao.difference(DateTime.now());

    return restante.isNegative ? Duration.zero : restante;
  }

  // ==========================================================
  // ENCERRAR SESSÃO
  // ==========================================================

  static void logout() {
    _token = null;
    _expiracao = null;
    _versaoSessao++;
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

  static Future<Map<String, dynamic>> _executar({
    required String funcao,
    required Map<String, dynamic> corpo,
    bool autenticado = true,
  }) async {
    final versaoAtual = _versaoSessao;

    final headers = <String, String>{
      'Content-Type': 'application/json',
    };

    // O SDK do Supabase mantém a autorização padrão
    // configurada durante a inicialização do aplicativo.
    //
    // O token exclusivo do SIGA utiliza outro cabeçalho.

    if (autenticado) {
      if (!possuiSessao) {
        logout();

        throw const ApiException(
          'Sua sessão expirou. Realize o login novamente.',
          statusCode: 401,
        );
      }

      headers['x-siga-token'] = _token!;
    }

    try {
      final resposta = await supabase.functions
          .invoke(
            funcao,
            method: HttpMethod.post,
            headers: headers,
            body: corpo,
          )
          .timeout(_timeout);

      if (versaoAtual != _versaoSessao) {
        throw const ApiException(
          'A sessão foi encerrada ou substituída.',
          statusCode: 401,
        );
      }

      final resultado = _converterMapa(resposta.data);

      if (resultado['sucesso'] != true) {
        if (autenticado && resposta.status == 401) {
          logout();
        }

        throw ApiException(
          _mensagemErro(
            resultado,
            resposta.status,
          ),
          statusCode: resposta.status,
        );
      }

      return resultado;
    } on FunctionException catch (erro) {
      if (autenticado && erro.status == 401 && versaoAtual == _versaoSessao) {
        logout();
      }

      throw ApiException(
        _mensagemErro(
          erro.details,
          erro.status,
        ),
        statusCode: erro.status,
      );
    } on TimeoutException {
      throw const ApiException(
        'O servidor demorou para responder. '
        'Verifique sua conexão e o estado da operação.',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'Não foi possível comunicar com o servidor. '
        'Verifique sua conexão.',
      );
    }
  }

  // ==========================================================
  // AUTENTICAÇÃO
  // ==========================================================

  static Future<Map<String, dynamic>> login({
    required String email,
    required String senha,
  }) async {
    final emailLimpo = email.trim();

    if (emailLimpo.isEmpty || senha.isEmpty) {
      throw const ApiException(
        'Preencha todos os campos.',
        statusCode: 400,
      );
    }

    logout();

    final inicio = DateTime.now();

    final resultado = await _executar(
      funcao: _funcaoLogin,
      autenticado: false,
      corpo: {
        'email': emailLimpo,
        'senha': senha,
      },
    );

    final tokenRecebido = resultado['token'];
    final validade = resultado['expira_em'];

    if (tokenRecebido is! String ||
        tokenRecebido.isEmpty ||
        validade is! int ||
        validade <= 0 ||
        validade > 1800) {
      throw const ApiException(
        'O servidor não retornou uma sessão válida.',
      );
    }

    final usuario = _converterMapa(
      resultado['usuario'],
    );

    final cliente = _converterMapa(
      resultado['cliente'],
    );

    // Margem de segurança para evitar utilizar
    // um token muito próximo de sua expiração.

    final vencimento = inicio.add(
      Duration(
        seconds: validade > 15 ? validade - 15 : validade,
      ),
    );

    if (!DateTime.now().isBefore(vencimento)) {
      throw const ApiException(
        'A sessão recebida já expirou.',
        statusCode: 401,
      );
    }

    _token = tokenRecebido;
    _expiracao = vencimento;
    _versaoSessao++;

    // O token permanece dentro do ApiService.
    // Não é necessário disponibilizá-lo ao SistemaState.

    return {
      'sucesso': true,
      'mensagem': resultado['mensagem'],
      'usuario': usuario,
      'cliente': cliente,
      'expira_em': validade,
    };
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
    logout();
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
