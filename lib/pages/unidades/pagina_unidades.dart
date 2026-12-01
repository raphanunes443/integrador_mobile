
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/sistema_state.dart';
import '../../widgets/card_painel.dart';
import '../../widgets/shell_layout.dart';

class PaginaUnidades extends StatefulWidget {
  final Function(String) onNavegar;

  const PaginaUnidades({
    super.key,
    required this.onNavegar,
  });

  @override
  State<PaginaUnidades> createState() =>
      _PaginaUnidadesState();
}

class _PaginaUnidadesState extends State<PaginaUnidades> {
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

  bool get _carregando =>
      state.carregando || state.carregandoUnidades;

  // ==========================================================
  // INICIALIZAÇÃO
  // ==========================================================

  @override
  void initState() {
    super.initState();

    state.addListener(_estadoAlterado);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !state.carregando) {
        _carregarUnidades();
      }
    });
  }

  void _estadoAlterado() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _carregarUnidades() async {
    if (_ocupado || _carregando) return;

    setState(() => _ocupado = true);

    try {
      await state.carregarUnidades();
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  @override
  void dispose() {
    state.removeListener(_estadoAlterado);
    _busca.dispose();
    super.dispose();
  }

  // ==========================================================
  // BUSCAR UNIDADES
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
  // CADASTRAR OU EDITAR UNIDADE
  // ==========================================================

  Future<void> _editar([
    Map<String, dynamic>? unidade,
  ]) async {
    if (!_admin || _ocupado) return;

    setState(() => _ocupado = true);

    try {
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _FormularioUnidade(
          unidade: unidade,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  // ==========================================================
  // ATIVAR OU INATIVAR UNIDADE
  // ==========================================================

  Future<void> _alternar(
    Map<String, dynamic> unidade,
  ) async {
    if (!_admin || _ocupado) return;

    final ativo =
        unidade['status_unidade'] == 'ativo';

    setState(() => _ocupado = true);

    try {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,

          insetPadding: const EdgeInsets.all(16),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),

          title: Text(
            ativo
                ? 'Inativar Unidade'
                : 'Ativar Unidade',

            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),

          content: Text(
            'Tem certeza que deseja '
            '${ativo ? 'inativar' : 'ativar'} '
            'a unidade "${unidade['nome_unidade']}"?',

            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.textBody,
            ),
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(ctx, false),

              child: const Text(
                'Cancelar',
                style: TextStyle(fontSize: 13),
              ),
            ),

            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(ctx, true),

              style: ElevatedButton.styleFrom(
                backgroundColor: ativo
                    ? AppColors.danger
                    : AppColors.success,

                foregroundColor: Colors.white,

                minimumSize: const Size(0, 48),
              ),

              child: Text(
                ativo ? 'Inativar' : 'Ativar',

                style: const TextStyle(
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );

      if (confirmar == true && mounted) {
        await state.toggleUnidade(unidade);
      }
    } catch (_) {
      if (mounted) {
        state.setFlash(
          'Não foi possível alterar a unidade.',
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
  // INDICADOR DE STATUS COMPACTO
  // ==========================================================

  Widget _status(
    bool ativo, {
    bool compacto = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 6 : 10,
        vertical: compacto ? 5 : 6,
      ),

      decoration: BoxDecoration(
        color: ativo
            ? AppColors.successBg
            : AppColors.dangerBg,

        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        ativo ? 'Ativo' : 'Inativo',

        textAlign: TextAlign.center,

        style: TextStyle(
          fontSize: compacto ? 11 : 12,

          fontWeight: FontWeight.w600,

          color: ativo
              ? AppColors.successText
              : AppColors.dangerText,
        ),
      ),
    );
  }

  // ==========================================================
  // MENU DE AÇÕES
  // ==========================================================

  Widget _menuAcoes(
    Map<String, dynamic> unidade,
  ) {
    final ativo =
        unidade['status_unidade'] == 'ativo';

    return PopupMenuButton<String>(
      tooltip: 'Opções da unidade',

      enabled: !_ocupado,

      icon: const Icon(
        Icons.more_vert,
        size: 20,
        color: AppColors.primary,
      ),

      onSelected: (opcao) {
        switch (opcao) {
          case 'detalhes':
            _verDetalhes(unidade);
            break;

          case 'editar':
            _editar(unidade);
            break;

          case 'status':
            _alternar(unidade);
            break;
        }
      },

      itemBuilder: (_) => [
        const PopupMenuItem<String>(
          value: 'detalhes',

          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 18,
                color: AppColors.primary,
              ),

              SizedBox(width: 10),

              Text(
                'Ver detalhes',
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),

        if (_admin)
          const PopupMenuItem<String>(
            value: 'editar',

            child: Row(
              children: [
                Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),

                SizedBox(width: 10),

                Text(
                  'Editar',
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),

        if (_admin)
          PopupMenuItem<String>(
            value: 'status',

            child: Row(
              children: [
                Icon(
                  ativo
                      ? Icons.block
                      : Icons.check_circle_outline,

                  size: 18,

                  color: ativo
                      ? AppColors.danger
                      : AppColors.success,
                ),

                const SizedBox(width: 10),

                Text(
                  ativo ? 'Inativar' : 'Ativar',

                  style: const TextStyle(
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ==========================================================
  // VISUALIZAR DETALHES DA UNIDADE
  // ==========================================================

  void _verDetalhes(
    Map<String, dynamic> unidade,
  ) {
    final campos = <String, dynamic>{
      'Nome': unidade['nome_unidade'],
      'Cidade': unidade['cidade_unidade'],
      'UF': unidade['estado_unidade'],
      'Endereço': unidade['endereco_unidade'],
      'Telefone': unidade['telefone_unidade'],
      'E-mail': unidade['email_unidade'],
      'Fuso horário': unidade['fuso'],

      'Status':
          unidade['status_unidade'] == 'ativo'
              ? 'Ativo'
              : 'Inativo',
    };

    showDialog<void>(
      context: context,

      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,

        insetPadding: const EdgeInsets.all(16),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),

        title: const Row(
          children: [
            Icon(
              Icons.business_outlined,
              size: 22,
              color: AppColors.primary,
            ),

            SizedBox(width: 8),

            Expanded(
              child: Text(
                'Detalhes da Unidade',

                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),

        content: SizedBox(
          width: 400,

          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,

              crossAxisAlignment:
                  CrossAxisAlignment.stretch,

              children: campos.entries.map((campo) {
                final valor =
                    (campo.value ?? '').toString();

                return Padding(
                  padding: const EdgeInsets.only(
                    bottom: 12,
                  ),

                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        campo.key,

                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),

                      const SizedBox(height: 4),

                      SelectableText(
                        valor.isEmpty ? '—' : valor,

                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),

            child: const Text(
              'Fechar',

              style: TextStyle(
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BOTÃO NOVA UNIDADE
  // ==========================================================

  Widget _buildNovaUnidade() {
    return Align(
      alignment: Alignment.centerRight,

      child: ElevatedButton.icon(
        onPressed:
            _ocupado ? null : () => _editar(),

        icon: const Icon(
          Icons.add_circle_outline,
          size: 18,
        ),

        label: const Text(
          'Nova Unidade',

          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,

          minimumSize: const Size(0, 48),

          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 10,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          elevation: 1,
        ),
      ),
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
        final mobile = constraints.maxWidth < 600;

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
            hintText: 'Buscar unidade...',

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

            suffixIcon: _busca.text.isNotEmpty ||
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
            !_ocupado && !_carregando;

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
                borderRadius: BorderRadius.circular(8),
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
            onPressed:
                podeAtualizar ? _carregarUnidades : null,

            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,

              foregroundColor: AppColors.primary,

              side: const BorderSide(
                color: AppColors.border,
              ),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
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

        // Telas muito estreitas.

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

        // Celulares.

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

        // Computadores e tablets maiores.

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
                  ? _carregarUnidades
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
    if (_carregando) {
      return const Padding(
        padding: EdgeInsets.all(24),

        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (state.erroUnidades != null &&
        state.unidades.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),

        child: Center(
          child: Text(
            state.erroUnidades!,

            textAlign: TextAlign.center,

            style: const TextStyle(
              fontSize: 13,
              color: AppColors.dangerText,
            ),
          ),
        ),
      );
    }

    if (registros.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(
          vertical: 30,
        ),

        child: Column(
          children: [
            Icon(
              Icons.business_outlined,
              size: 38,
              color: AppColors.textMuted,
            ),

            SizedBox(height: 10),

            Text(
              'Nenhuma unidade encontrada.',

              textAlign: TextAlign.center,

              style: TextStyle(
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
  // TABELA TRADICIONAL RESPONSIVA PARA CELULARES
  // ==========================================================

  Widget _buildTabelaMobile(
    List<Map<String, dynamic>> registros,
    double largura,
  ) {
    final estreito = largura < 340;

    return _containerTabela(
      Table(
        defaultVerticalAlignment:
            TableCellVerticalAlignment.middle,

        columnWidths: estreito
            ? const {
                0: FlexColumnWidth(1.8),
                1: FlexColumnWidth(1),
                2: FixedColumnWidth(48),
              }
            : const {
                0: FlexColumnWidth(1.5),
                1: FlexColumnWidth(1.25),
                2: FlexColumnWidth(0.85),
                3: FixedColumnWidth(48),
              },

        border: const TableBorder(
          horizontalInside: BorderSide(
            color: AppColors.border,
            width: 0.7,
          ),
        ),

        children: [
          // Cabeçalho.

          TableRow(
            decoration: const BoxDecoration(
              color: AppColors.bgMain,
            ),

            children: [
              _celulaTabela(
                'Unidade',

                cabecalho: true,
                compacto: estreito,
              ),

              if (!estreito)
                _celulaTabela(
                  'Cidade/UF',
                  cabecalho: true,
                ),

              _celulaTabela(
                'Status',

                cabecalho: true,
                compacto: estreito,

                alinhamento: TextAlign.center,
              ),

              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 11,
                  ),

                  child: Icon(
                    Icons.more_horiz,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),

          // Registros da tabela.

          ...registros.asMap().entries.map((item) {
            final unidade = item.value;

            final ativo =
                unidade['status_unidade'] == 'ativo';

            final nome =
                (unidade['nome_unidade'] ?? '—')
                    .toString();

            final cidade =
                (unidade['cidade_unidade'] ?? '')
                    .toString();

            final uf =
                (unidade['estado_unidade'] ?? '')
                    .toString();

            final localizacao = [
              cidade,
              uf,
            ].where((valor) {
              return valor.isNotEmpty;
            }).join(' / ');

            return TableRow(
              decoration: BoxDecoration(
                color: item.key.isEven
                    ? Colors.white
                    : AppColors.bgMain,
              ),

              children: [
                if (estreito)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 12,
                    ),

                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      mainAxisSize: MainAxisSize.min,

                      children: [
                        Text(
                          nome,

                          softWrap: true,

                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.35,

                            fontWeight:
                                FontWeight.w600,

                            color: AppColors.textDark,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          localizacao.isEmpty
                              ? '—'
                              : localizacao,

                          softWrap: true,

                          style: const TextStyle(
                            fontSize: 11,
                            height: 1.3,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  _celulaTabela(
                    nome,
                    destaque: true,
                  ),

                if (!estreito)
                  _celulaTabela(localizacao),

                Padding(
                  padding: const EdgeInsets.all(3),

                  child: Center(
                    child: _status(
                      ativo,
                      compacto: true,
                    ),
                  ),
                ),

                Center(
                  child: _menuAcoes(unidade),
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
          0: FlexColumnWidth(1.6),
          1: FlexColumnWidth(1.4),
          2: FixedColumnWidth(50),
          3: FlexColumnWidth(1.3),
          4: FlexColumnWidth(0.8),
          5: FixedColumnWidth(60),
        },

        border: const TableBorder(
          horizontalInside: BorderSide(
            color: AppColors.border,
            width: 0.7,
          ),
        ),

        children: [
          TableRow(
            decoration: const BoxDecoration(
              color: AppColors.bgMain,
            ),

            children: [
              _celulaTabela(
                'Nome',
                cabecalho: true,
              ),

              _celulaTabela(
                'Cidade',
                cabecalho: true,
              ),

              _celulaTabela(
                'UF',
                cabecalho: true,
              ),

              _celulaTabela(
                'Telefone',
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

          ...registros.asMap().entries.map((item) {
            final unidade = item.value;

            final ativo =
                unidade['status_unidade'] == 'ativo';

            return TableRow(
              decoration: BoxDecoration(
                color: item.key.isEven
                    ? Colors.white
                    : AppColors.bgMain,
              ),

              children: [
                _celulaTabela(
                  (unidade['nome_unidade'] ?? '')
                      .toString(),

                  destaque: true,
                ),

                _celulaTabela(
                  (unidade['cidade_unidade'] ?? '')
                      .toString(),
                ),

                _celulaTabela(
                  (unidade['estado_unidade'] ?? '')
                      .toString(),
                ),

                _celulaTabela(
                  (unidade['telefone_unidade'] ?? '')
                      .toString(),
                ),

                Padding(
                  padding: const EdgeInsets.all(4),

                  child: Center(
                    child: _status(ativo),
                  ),
                ),

                Center(
                  child: _menuAcoes(unidade),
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

  Widget _buildPaginacao(
    int paginaAtual,
    int totalPaginas,
  ) {
    if (totalPaginas <= 1) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),

      child: Wrap(
        alignment: WrapAlignment.center,

        crossAxisAlignment:
            WrapCrossAlignment.center,

        spacing: 4,
        runSpacing: 4,

        children: [
          IconButton(
            tooltip: 'Página anterior',

            onPressed: paginaAtual > 0
                ? () {
                    setState(() {
                      _pagina = paginaAtual - 1;
                    });
                  }
                : null,

            icon: const Icon(
              Icons.chevron_left,
              size: 20,
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),

            decoration: BoxDecoration(
              color: AppColors.primary,

              borderRadius:
                  BorderRadius.circular(6),
            ),

            child: Text(
              '${paginaAtual + 1} de $totalPaginas',

              style: const TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          IconButton(
            tooltip: 'Próxima página',

            onPressed:
                paginaAtual + 1 < totalPaginas
                    ? () {
                        setState(() {
                          _pagina = paginaAtual + 1;
                        });
                      }
                    : null,

            icon: const Icon(
              Icons.chevron_right,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // CONSTRUÇÃO DA PÁGINA
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    // Filtrar os registros.

    final unidades = state.unidades.where((unidade) {
      return [
        'nome_unidade',
        'cidade_unidade',
        'estado_unidade',
      ].any(
        (campo) => (unidade[campo] ?? '')
            .toString()
            .toLowerCase()
            .contains(_filtro),
      );
    }).toList();

    // Ordenação alfabética.

    unidades.sort(
      (a, b) => (a['nome_unidade'] ?? '')
          .toString()
          .toLowerCase()
          .compareTo(
            (b['nome_unidade'] ?? '')
                .toString()
                .toLowerCase(),
          ),
    );

    // Calcular a quantidade de páginas.

    final totalPaginas =
        (unidades.length / _registrosPorPagina)
            .ceil();

    final paginaAtual = totalPaginas == 0
        ? 0
        : _pagina
            .clamp(0, totalPaginas - 1)
            .toInt();

    final registros = unidades
        .skip(paginaAtual * _registrosPorPagina)
        .take(_registrosPorPagina)
        .toList();

    // Layout principal.

    return ShellLayout(
      rotaAtiva: '/unidades',

      titulo: 'Unidades',

      subtitulo: 'Gerencie as unidades cadastradas',

      icone: Icons.business,

      onNavegar: widget.onNavegar,

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,

        children: [
          if (_admin) ...[
            _buildNovaUnidade(),

            const SizedBox(height: 12),
          ],

          if (state.flashMsg != null)
            _buildMensagem(),

          CardPainel(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,

              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.list_alt,
                      color: AppColors.primary,
                      size: 20,
                    ),

                    SizedBox(width: 7),

                    Expanded(
                      child: Text(
                        'Lista de Unidades',

                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                const Divider(
                  color: AppColors.border,
                  height: 1,
                ),

                const SizedBox(height: 10),

                _buildBusca(unidades.length),

                const SizedBox(height: 12),

                _buildTabela(registros),

                _buildPaginacao(
                  paginaAtual,
                  totalPaginas,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FORMULÁRIO DE CADASTRO E EDIÇÃO DE UNIDADES
// ============================================================

class _FormularioUnidade extends StatefulWidget {
  final Map<String, dynamic>? unidade;

  const _FormularioUnidade({
    this.unidade,
  });

  @override
  State<_FormularioUnidade> createState() =>
      _FormularioUnidadeState();
}

class _FormularioUnidadeState
    extends State<_FormularioUnidade> {
  // ==========================================================
  // CONTROLADORES
  // ==========================================================

  final _form = GlobalKey<FormState>();

  late final Map<String, TextEditingController> _ctrl;

  late String _status;
  late String _fuso;
  late String? _uf;

  bool _salvando = false;

  String? _erro;

  // ==========================================================
  // ESTADOS BRASILEIROS
  // ==========================================================

  static const _ufs = [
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
  // FUSOS HORÁRIOS
  // ==========================================================

  static const _fusos = {
    'America/Noronha':
        'Fernando de Noronha (UTC-2)',

    'America/Belem':
        'Belém (UTC-3)',

    'America/Fortaleza':
        'Fortaleza (UTC-3)',

    'America/Recife':
        'Recife (UTC-3)',

    'America/Araguaina':
        'Araguaína (UTC-3)',

    'America/Maceio':
        'Maceió (UTC-3)',

    'America/Bahia':
        'Salvador (UTC-3)',

    'America/Sao_Paulo':
        'São Paulo (UTC-3)',

    'America/Campo_Grande':
        'Campo Grande (UTC-4)',

    'America/Cuiaba':
        'Cuiabá (UTC-4)',

    'America/Santarem':
        'Santarém (UTC-3)',

    'America/Porto_Velho':
        'Porto Velho (UTC-4)',

    'America/Boa_Vista':
        'Boa Vista (UTC-4)',

    'America/Manaus':
        'Manaus (UTC-4)',

    'America/Eirunepe':
        'Eirunepé (UTC-5)',

    'America/Rio_Branco':
        'Rio Branco (UTC-5)',
  };

  bool get _editando => widget.unidade != null;

  // ==========================================================
  // INICIALIZAÇÃO
  // ==========================================================

  @override
  void initState() {
    super.initState();

    _ctrl = {
      for (final campo in [
        'nome',
        'cidade',
        'endereco',
        'telefone',
        'email',
      ])
        campo: TextEditingController(
          text: (
            widget.unidade?['${campo}_unidade'] ??
                ''
          ).toString(),
        ),
    };

    final estado =
        (widget.unidade?['estado_unidade'] ?? '')
            .toString()
            .trim()
            .toUpperCase();

    _uf = _ufs.contains(estado)
        ? estado
        : null;

    _status =
        widget.unidade?['status_unidade'] ==
                'inativo'
            ? 'inativo'
            : 'ativo';

    final fuso = widget.unidade?['fuso'];

    _fuso = _fusos.containsKey(fuso)
        ? fuso as String
        : 'America/Sao_Paulo';
  }

  @override
  void dispose() {
    for (final controlador in _ctrl.values) {
      controlador.dispose();
    }

    super.dispose();
  }

  // ==========================================================
  // DECORAÇÃO DOS CAMPOS
  // ==========================================================

  InputDecoration _decoracao({
    required String dica,
    IconData? icone,
  }) {
    return InputDecoration(
      hintText: dica,

      hintStyle: const TextStyle(
        fontSize: 12,
        color: AppColors.textMuted,
      ),

      prefixIcon: icone == null
          ? null
          : Icon(
              icone,
              size: 18,
              color: AppColors.primary,
            ),

      filled: true,

      fillColor: AppColors.inputBg,

      counterText: '',

      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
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

      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),

        borderSide: const BorderSide(
          color: AppColors.danger,
        ),
      ),

      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),

        borderSide: const BorderSide(
          color: AppColors.danger,
          width: 1.5,
        ),
      ),

      errorStyle: const TextStyle(
        fontSize: 11,
      ),
    );
  }

  // ==========================================================
  // RÓTULO DOS CAMPOS
  // ==========================================================

  Widget _rotulo(
    String texto, {
    bool obrigatorio = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),

      child: Text(
        '$texto${obrigatorio ? ' *' : ''}',

        style: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  // ==========================================================
  // CAMPO DE TEXTO
  // ==========================================================

  Widget _campo({
    required String chave,
    required String rotulo,
    required String dica,
    required IconData icone,

    bool obrigatorio = true,

    TextInputType? teclado,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          _rotulo(
            rotulo,
            obrigatorio: obrigatorio,
          ),

          TextFormField(
            controller: _ctrl[chave],

            enabled: !_salvando,

            keyboardType: teclado,

            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textDark,
            ),

            maxLength: const {
              'nome': 100,
              'cidade': 80,
              'endereco': 200,
              'telefone': 15,
              'email': 100,
            }[chave],

            decoration: _decoracao(
              dica: dica,
              icone: icone,
            ),

            validator: (valor) {
              final texto = valor?.trim() ?? '';

              if (obrigatorio && texto.isEmpty) {
                return 'Campo obrigatório.';
              }

              if (chave == 'email' &&
                  texto.isNotEmpty &&
                  !RegExp(
                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                  ).hasMatch(texto)) {
                return 'Informe um e-mail válido.';
              }

              if (chave == 'telefone' &&
                  texto.isNotEmpty) {
                final numeros = texto.replaceAll(
                  RegExp(r'\D'),
                  '',
                );

                if (!RegExp(
                      r'^[0-9()+\s-]+$',
                    ).hasMatch(texto) ||
                    ![10, 11].contains(
                      numeros.length,
                    )) {
                  return 'Informe um telefone válido com DDD.';
                }
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SELEÇÃO DA UF
  // ==========================================================

  Widget _campoUf() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          _rotulo(
            'UF',
            obrigatorio: true,
          ),

          DropdownButtonFormField<String>(
            initialValue: _uf,

            isExpanded: true,

            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textDark,
            ),

            decoration: _decoracao(
              dica: 'Selecione o estado',
              icone: Icons.map_outlined,
            ),

            items: _ufs.map((uf) {
              return DropdownMenuItem(
                value: uf,
                child: Text(uf),
              );
            }).toList(),

            validator: (valor) =>
                valor == null
                    ? 'Selecione uma UF.'
                    : null,

            onChanged: _salvando
                ? null
                : (valor) {
                    setState(() {
                      _uf = valor;
                    });
                  },
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SELEÇÃO DO STATUS
  // ==========================================================

  Widget _campoStatus() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          _rotulo(
            'Status',
            obrigatorio: true,
          ),

          DropdownButtonFormField<String>(
            initialValue: _status,

            isExpanded: true,

            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textDark,
            ),

            decoration: _decoracao(
              dica: 'Selecione o status',
              icone: Icons.check_circle_outline,
            ),

            items: const [
              DropdownMenuItem(
                value: 'ativo',
                child: Text('Ativo'),
              ),

              DropdownMenuItem(
                value: 'inativo',
                child: Text('Inativo'),
              ),
            ],

            onChanged: _salvando
                ? null
                : (valor) {
                    if (valor == null) return;

                    setState(() {
                      _status = valor;
                    });
                  },
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SELEÇÃO DO FUSO HORÁRIO
  // ==========================================================

  Widget _campoFuso() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        _rotulo(
          'Fuso horário',
          obrigatorio: true,
        ),

        DropdownButtonFormField<String>(
          initialValue: _fuso,

          isExpanded: true,

          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textDark,
          ),

          decoration: _decoracao(
            dica: 'Selecione o fuso horário',
            icone: Icons.access_time,
          ),

          items: _fusos.entries.map((fuso) {
            return DropdownMenuItem(
              value: fuso.key,

              child: Text(
                fuso.value,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),

          onChanged: _salvando
              ? null
              : (valor) {
                  if (valor == null) return;

                  setState(() {
                    _fuso = valor;
                  });
                },
        ),

        const SizedBox(height: 6),

        const Text(
          'Selecione o fuso horário correspondente '
          'à localização da unidade.',

          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // SALVAR UNIDADE
  // ==========================================================

  Future<void> _salvar() async {
    if (_salvando) return;

    if (_form.currentState?.validate() != true) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _salvando = true;
      _erro = null;
    });

    String valor(String campo) {
      return _ctrl[campo]!.text.trim();
    }

    try {
      final sucesso = await state.salvarUnidade(
        id: widget.unidade?['id_unidade'] as int?,

        nome: valor('nome'),

        cidade: valor('cidade'),

        estado: _uf!,

        endereco: valor('endereco'),

        telefone: valor('telefone'),

        email: valor('email'),

        status: _status,

        fuso: _fuso,
      );

      if (!mounted) return;

      if (sucesso) {
        setState(() => _salvando = false);

        Navigator.pop(context, true);

        return;
      }

      setState(() {
        _erro = state.flashMsg ??
            'Não foi possível salvar a unidade.';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro =
              'Ocorreu um erro ao salvar a unidade.';
        });
      }
    } finally {
      if (mounted && _salvando) {
        setState(() => _salvando = false);
      }
    }
  }

  // ==========================================================
  // CONSTRUÇÃO DO FORMULÁRIO
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_salvando,

      child: AlertDialog(
        backgroundColor: Colors.white,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),

        insetPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 16,
        ),

        titlePadding: const EdgeInsets.fromLTRB(
          16,
          18,
          16,
          8,
        ),

        contentPadding: const EdgeInsets.fromLTRB(
          16,
          10,
          16,
          10,
        ),

        actionsPadding: const EdgeInsets.fromLTRB(
          12,
          4,
          12,
          12,
        ),

        title: Row(
          children: [
            Icon(
              _editando
                  ? Icons.edit_outlined
                  : Icons.add_circle_outline,

              color: AppColors.primary,

              size: 22,
            ),

            const SizedBox(width: 8),

            Expanded(
              child: Text(
                _editando
                    ? 'Editar Unidade'
                    : 'Cadastrar Unidade',

                style: const TextStyle(
                  fontSize: 18,

                  fontWeight: FontWeight.w700,

                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),

        content: SizedBox(
          width: 580,

          child: SingleChildScrollView(
            child: Form(
              key: _form,

              child: Column(
                mainAxisSize: MainAxisSize.min,

                crossAxisAlignment:
                    CrossAxisAlignment.stretch,

                children: [
                  const Text(
                    'Preencha os dados da unidade.',

                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Divider(
                    color: AppColors.border,
                    height: 1,
                  ),

                  const SizedBox(height: 12),

                  // Mensagem de erro.

                  if (_erro != null)
                    Container(
                      margin: const EdgeInsets.only(
                        bottom: 12,
                      ),

                      padding:
                          const EdgeInsets.all(10),

                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,

                        borderRadius:
                            BorderRadius.circular(8),
                      ),

                      child: Text(
                        _erro!,

                        style: const TextStyle(
                          fontSize: 12,

                          color:
                              AppColors.dangerText,
                        ),
                      ),
                    ),

                  // Nome da unidade.

                  _campo(
                    chave: 'nome',

                    rotulo: 'Nome da unidade',

                    dica: 'Ex: Unidade Centro',

                    icone:
                        Icons.business_outlined,
                  ),

                  // UF e cidade responsivas.

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cidade = _campo(
                        chave: 'cidade',

                        rotulo: 'Cidade',

                        dica: 'Ex: Belo Horizonte',

                        icone: Icons.location_city,
                      );

                      if (constraints.maxWidth < 380) {
                        return Column(
                          children: [
                            _campoUf(),
                            cidade,
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          SizedBox(
                            width: 130,

                            child: _campoUf(),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: cidade,
                          ),
                        ],
                      );
                    },
                  ),

                  // Endereço.

                  _campo(
                    chave: 'endereco',

                    rotulo: 'Endereço',

                    dica: 'Ex: Rua Augusta, 1000',

                    icone:
                        Icons.location_on_outlined,
                  ),

                  // Telefone.

                  _campo(
                    chave: 'telefone',

                    rotulo: 'Telefone',

                    dica: '(31) 33333-3333',

                    icone: Icons.phone_outlined,

                    obrigatorio: false,

                    teclado: TextInputType.phone,
                  ),

                  // E-mail.

                  _campo(
                    chave: 'email',

                    rotulo: 'E-mail',

                    dica: 'unidade@exemplo.com',

                    icone: Icons.email_outlined,

                    obrigatorio: false,

                    teclado:
                        TextInputType.emailAddress,
                  ),

                  // Status.

                  _campoStatus(),

                  // Fuso horário.

                  _campoFuso(),

                  const SizedBox(height: 12),

                  const Text(
                    '* Campos obrigatórios',

                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        actions: [
          OutlinedButton(
            onPressed: _salvando
                ? null
                : () => Navigator.pop(context),

            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textBody,

              minimumSize: const Size(0, 48),

              side: const BorderSide(
                color: AppColors.border,
              ),

              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),

            child: const Text(
              'Cancelar',

              style: TextStyle(
                fontSize: 12,
              ),
            ),
          ),

          ElevatedButton(
            onPressed:
                _salvando ? null : _salvar,

            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,

              disabledBackgroundColor:
                  AppColors.primary.withValues(
                    alpha: 0.65,
                  ),

              disabledForegroundColor:
                  Colors.white,

              minimumSize: const Size(0, 48),

              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 10,
              ),

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(20),
              ),
            ),

            child: _salvando
                ? const SizedBox(
                    width: 18,
                    height: 18,

                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    _editando
                        ? 'Salvar Alterações'
                        : 'Cadastrar Unidade',

                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
