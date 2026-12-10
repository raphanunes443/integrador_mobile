
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Core
import 'core/app_colors.dart';
import 'core/sistema_state.dart';

// Pages
import 'pages/autenticacao/pagina_cadastro.dart';
import 'pages/dashboard/pagina_coordenador.dart';
import 'pages/cronograma/pagina_cronograma.dart';
import 'pages/cursos/pagina_cursos.dart';
import 'pages/dashboard/pagina_dashboard.dart';
import 'pages/autenticacao/pagina_login.dart';
import 'pages/mapas/pagina_mapa_salas.dart';
import 'pages/recessos/pagina_recessos.dart';
import 'pages/usuarios/pagina_resetar_senha.dart';
import 'pages/salas/pagina_salas.dart';
import 'pages/unidades/pagina_unidades.dart';
import 'pages/usuarios/pagina_usuarios_adm.dart';

// ============================================================
// CONFIGURAÇÕES DO SUPABASE
// ============================================================

const String supabaseUrl =
    'https://zjcgawddxfxbbhtqjkof.supabase.co';

const String supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InpqY2dhd2RkeGZ4YmJodHFqa29mIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU3NzA4NjksImV4cCI6MjExMTM0Njg2OX0.FMeMFm6r8yPgpGc15TMQNRdWybH_Q4WHb6Lruoh9xd0';

// ============================================================
// INICIALIZAÇÃO DO APLICATIVO
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint(
    '[SISTEMA] Inicializando o SIGA Mobile...',
  );

  // Inicializa o cliente Supabase.
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  debugPrint(
    '[SUPABASE] Cliente inicializado.',
  );

  // A restauração da sessão será realizada
  // após a inicialização da interface.
  runApp(const GerenciadorAmbientesApp());
}

// ============================================================
// APLICATIVO PRINCIPAL
// ============================================================

class GerenciadorAmbientesApp extends StatefulWidget {
  const GerenciadorAmbientesApp({
    super.key,
  });

  @override
  State<GerenciadorAmbientesApp> createState() =>
      _GerenciadorAmbientesAppState();
}

class _GerenciadorAmbientesAppState
    extends State<GerenciadorAmbientesApp> {

  // Rota inicial do sistema.
  String _rota = '/login';

  // ==========================================================
  // CONTROLE DA INICIALIZAÇÃO
  // ==========================================================

  bool _restaurandoSessao = true;

  bool _operacaoInicializacao = false;

  String? _erroRestauracao;

  bool _estavaLogado = false;

  // ==========================================================
  // INICIALIZAÇÃO DO ESTADO
  // ==========================================================

  @override
  void initState() {
    super.initState();

    _estavaLogado = state.logado;

    state.addListener(_onStateChange);

    // Aguarda a construção inicial da interface
    // antes de tentar recuperar a sessão.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _restaurarSessao();
    });
  }

  // ==========================================================
  // RESTAURAR SESSÃO
  // ==========================================================

  Future<void> _restaurarSessao() async {
    if (!mounted || _operacaoInicializacao) {
      return;
    }

    setState(() {
      _operacaoInicializacao = true;
      _restaurandoSessao = true;
      _erroRestauracao = null;
    });

    try {
      final erro = await state.restaurarSessao();

      if (!mounted) return;

      setState(() {
        if (erro != null) {
          // Uma falha temporária não deve provocar
          // a exclusão automática da sessão.
          _erroRestauracao = erro;
        } else if (state.logado) {
          _rota = '/dashboard';
        } else {
          _rota = '/login';
        }
      });

    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erroRestauracao =
            'Não foi possível restaurar sua sessão. '
            'Verifique sua conexão e tente novamente.';
      });

    } finally {
      if (mounted) {
        setState(() {
          _restaurandoSessao = false;
          _operacaoInicializacao = false;
          _estavaLogado = state.logado;
        });
      }
    }
  }

  // ==========================================================
  // ENCERRAR SESSÃO DURANTE A INICIALIZAÇÃO
  // ==========================================================

  Future<void> _sairDaSessaoArmazenada() async {
    if (!mounted || _operacaoInicializacao) {
      return;
    }

    setState(() {
      _operacaoInicializacao = true;
      _restaurandoSessao = true;
    });

    try {
      await state.logout();

      if (!mounted) return;

      final erro = state.erroEncerramentoSessao;

      setState(() {
        if (erro != null) {
          // A exclusão falhou: mantém a tela de recuperação.
          _erroRestauracao = erro;
        } else {
          _erroRestauracao = null;
          _rota = '/login';
        }
      });

    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erroRestauracao =
            'Não foi possível encerrar a sessão armazenada. '
            'Tente novamente.';
      });

    } finally {
      if (mounted) {
        setState(() {
          _restaurandoSessao = false;
          _operacaoInicializacao = false;
          _estavaLogado = state.logado;
        });
      }
    }
  }

  // ==========================================================
  // LIBERAÇÃO DOS RECURSOS
  // ==========================================================

  @override
  void dispose() {
    state.removeListener(_onStateChange);

    super.dispose();
  }

  // ==========================================================
  // ATUALIZAÇÃO DO ESTADO
  // ==========================================================

  void _onStateChange() {
    if (!mounted) return;

    setState(() {
      // Durante a restauração, a navegação é controlada
      // pelo próprio método _restaurarSessao().
      if (!_operacaoInicializacao) {

        // O usuário acabou de realizar login.
        if (!_estavaLogado && state.logado) {
          _rota = '/dashboard';
        }

        // O usuário encerrou a sessão.
        if (_estavaLogado && !state.logado) {
          _rota = '/login';
          _erroRestauracao = null;
        }
      }

      _estavaLogado = state.logado;
    });
  }

  // ==========================================================
  // NAVEGAÇÃO ENTRE PÁGINAS
  // ==========================================================

  void _irPara(String rota) {
    if (!mounted) return;

    if (_restaurandoSessao ||
        _erroRestauracao != null ||
        _operacaoInicializacao) {
      return;
    }

    setState(() {
      _rota = rota;
    });
  }

  // ==========================================================
  // TELA DE INICIALIZAÇÃO
  // ==========================================================

  Future<void> _confirmarSaidaArmazenada(BuildContext dialogContext) async {
    if (_operacaoInicializacao) return;

    final confirmou = await showDialog<bool>(
      context: dialogContext,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 16),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        actionsPadding: const EdgeInsets.all(16),
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.logout, color: AppColors.danger),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sair do sistema', style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  )),
                  Text('Encerramento de sessão', style: TextStyle(
                    fontSize: 12, color: AppColors.textMuted,
                  )),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Fechar',
              onPressed: () => Navigator.of(ctx).pop(false),
              icon: const Icon(Icons.close, color: AppColors.textMuted),
            ),
          ],
        ),
        content: const SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Divider(color: AppColors.border, height: 1),
              SizedBox(height: 20),
              Text('Deseja realmente sair da sua conta?', style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              )),
              SizedBox(height: 8),
              Text(
                'Você precisará informar seu e-mail e senha novamente para acessar o sistema.',
                style: TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
              SizedBox(height: 20),
              Divider(color: AppColors.border, height: 1),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textMuted,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Cancelar'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Sair'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
        scrollable: true,
      ),
    );

    if (!mounted || confirmou != true) return;
    await _sairDaSessaoArmazenada();
  }

  Widget _buildTelaInicializacao() {
    final possuiErro =
        !_restaurandoSessao && _erroRestauracao != null;
    final erroSaida = state.erroEncerramentoSessao != null;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        child: Builder(
          builder: (context) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppColors.primary, AppColors.primaryDark],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.meeting_room,
                                color: Colors.white, size: 28),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Siga', style: TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  )),
                                  Text('Gerenciamento de Ambientes',
                                    style: TextStyle(fontSize: 12,
                                      color: AppColors.textMuted)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!possuiErro) ...[
                              const Text('Verificando sua sessão', style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              )),
                              const SizedBox(height: 8),
                              const Text(
                                'Aguarde enquanto o sistema verifica seu acesso.',
                                style: TextStyle(fontSize: 14, color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 20),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: const LinearProgressIndicator(
                                  color: AppColors.primary, minHeight: 4,
                                ),
                              ),
                            ] else ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withOpacity(0.10),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.info_outline,
                                      color: AppColors.primary),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      erroSaida
                                          ? 'Não foi possível encerrar a sessão'
                                          : 'Não foi possível restaurar a sessão',
                                      style: const TextStyle(
                                        fontSize: 16, fontWeight: FontWeight.w700,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(_erroRestauracao!, style: const TextStyle(
                                fontSize: 14, color: AppColors.textMuted,
                              )),
                            ],
                          ],
                        ),
                      ),
                      if (possuiErro) ...[
                        const Divider(height: 1, color: AppColors.border),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _operacaoInicializacao
                                    ? null
                                    : () => _confirmarSaidaArmazenada(context),
                                icon: const Icon(Icons.logout, size: 18),
                                label: const Text('Sair da conta'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                  side: const BorderSide(color: AppColors.border),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: _operacaoInicializacao
                                    ? null
                                    : (erroSaida
                                        ? _sairDaSessaoArmazenada
                                        : _restaurarSessao),
                                icon: const Icon(Icons.refresh, size: 18),
                                label: const Text('Tentar novamente'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // CONSTRUÇÃO DO APLICATIVO
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    Widget pagina;

    // ========================================================
    // RESTAURAÇÃO DA SESSÃO
    // ========================================================

    if (_restaurandoSessao ||
        _erroRestauracao != null ||
        _operacaoInicializacao) {

      pagina = _buildTelaInicializacao();

    // ========================================================
    // USUÁRIO NÃO AUTENTICADO
    // ========================================================

    } else if (!state.logado && _rota != '/cadastro') {

      pagina = PaginaLogin(
        onNavegar: _irPara,
      );

    } else {

      switch (_rota) {

        // ====================================================
        // CADASTRO
        // ====================================================

        case '/cadastro':
          pagina = PaginaCadastro(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // COORDENADOR
        // ====================================================

        case '/coordenador':
          pagina = PaginaCoordenador(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // UNIDADES
        // ====================================================

        case '/unidades':
          pagina = PaginaUnidades(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // SALAS
        // ====================================================

        case '/salas':
          pagina = PaginaSalas(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // CURSOS
        // ====================================================

        case '/cursos':
          pagina = PaginaCursos(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // CRONOGRAMA
        // ====================================================

        case '/cronograma':
          pagina = PaginaCronograma(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // MAPA DE SALAS
        // ====================================================

        case '/mapa':
          pagina = PaginaMapaSalas(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // RECESSOS
        // ====================================================

        case '/recessos':
          pagina = PaginaRecessos(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // ADMINISTRAÇÃO DE USUÁRIOS
        // ====================================================

        case '/usuarios':
          pagina = PaginaUsuariosAdm(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // ALTERAÇÃO DE SENHA
        // ====================================================

        case '/resetar-senha':
          pagina = PaginaResetarSenha(
            onNavegar: _irPara,
          );
          break;

        // ====================================================
        // DASHBOARD
        // ====================================================

        case '/dashboard':
        default:
          pagina = PaginaDashboard(
            onNavegar: _irPara,
          );
          break;
      }
    }

    // ========================================================
    // CONFIGURAÇÃO VISUAL DO APLICATIVO
    // ========================================================

    return MaterialApp(
      title: 'Siga',

      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.bgMain,

        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
        ),

        useMaterial3: true,
      ),

      home: pagina,
    );
  }
}
