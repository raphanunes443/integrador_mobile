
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
  State<PaginaUnidades> createState() => _PaginaUnidadesState();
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

  @override
  void initState() {
    super.initState();
    state.addListener(_estadoAlterado);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !state.carregando) _carregarUnidades();
    });
  }

  void _estadoAlterado() {
    if (mounted) setState(() {});
  }

  Future<void> _carregarUnidades() async {
    if (_ocupado || state.carregando || state.carregandoUnidades) return;
    setState(() => _ocupado = true);
    try {
      await state.carregarUnidades();
    } finally {
      if (mounted) setState(() => _ocupado = false);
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
      final confirmar = await _confirmarStatusUnidade(unidade, ativo);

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
  // INDICADOR DE STATUS
  // ==========================================================

  Widget _status(bool ativo) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      decoration: BoxDecoration(
        color: ativo ? AppColors.successBg : const Color(0xFFFFF3CD),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        ativo ? 'Ativo' : 'Inativo',
        textAlign: TextAlign.center,
        softWrap: true,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: ativo ? AppColors.successText : const Color(0xFF856404),
        ),
      ),
    );
  }

  // ==========================================================
  // BOTÕES DE AÇÃO
  // ==========================================================

  // ==========================================================
  // BOTÃO NOVA UNIDADE
  // ==========================================================

  Widget _buildNovaUnidade() {
    return ElevatedButton.icon(
      onPressed: _ocupado ? null : () => _editar(),
      icon: const Icon(Icons.add_circle_outline, size: 18),
      label: const Text(
        'Nova Unidade',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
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
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: sucesso
            ? AppColors.successBg
            : AppColors.dangerBg,

        borderRadius: BorderRadius.circular(10),

        border: Border.all(
          color: sucesso
              ? AppColors.success.withOpacity(0.3)
              : AppColors.danger.withOpacity(0.3),
        ),
      ),

      child: Row(
        children: [
          Icon(
            sucesso
                ? Icons.check_circle_outline
                : Icons.error_outline,

            color: sucesso
                ? AppColors.successText
                : AppColors.dangerText,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              state.flashMsg ?? '',

              style: TextStyle(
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
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // CAMPO DE BUSCA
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
            !_ocupado &&
            !state.carregando && !state.carregandoUnidades;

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
                ? _carregarUnidades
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
  // TABELA DE UNIDADES
  // ==========================================================

  Widget _buildTabela(
    List<Map<String, dynamic>> registros,
  ) {
    if (state.carregando || state.carregandoUnidades) {
      return const Padding(
        padding: EdgeInsets.all(32),

        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (state.erroUnidades != null && state.unidades.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(child: Text(state.erroUnidades!,
          style: const TextStyle(color: AppColors.dangerText))),
      );
    }

    if (registros.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 30),

        child: Column(
          children: [
            Icon(
              Icons.business_outlined,
              size: 38,
              color: AppColors.textMuted,
            ),

            SizedBox(height: 12),

            Text(
              'Nenhuma unidade encontrada.',

              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < 850;
        final estreito = constraints.maxWidth < 420;
        final colunas = <String>[
          'Unidade',
          if (!mobile) ...['Cidade', 'UF', 'Telefone'],
          if (mobile && !estreito) 'Cidade / UF',
          'Status',
          if (_admin) 'Ações',
        ];
        return _containerTabela(
          Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: {
              0: FlexColumnWidth(estreito ? 2.6 : 2),
              for (int i = 1; i < colunas.length; i++)
                i: colunas[i] == 'Ações'
                    ? FixedColumnWidth(mobile ? 48 : 76)
                    : colunas[i] == 'UF'
                        ? const FixedColumnWidth(44)
                        : const FlexColumnWidth(1.2),
            },
            border: const TableBorder(horizontalInside:
                BorderSide(color: AppColors.border, width: 0.7)),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AppColors.bgMain),
                children: [
                  for (final titulo in colunas)
                    if (mobile && titulo == 'Ações')
                      const SizedBox(
                        height: 40,
                        child: Icon(Icons.more_horiz,
                          size: 18, color: AppColors.textMuted),
                      )
                    else
                      _celulaTabela(titulo, cabecalho: true,
                        compacto: estreito,
                        alinhamento: titulo == 'Status' || titulo == 'Ações'
                            ? TextAlign.center : TextAlign.start),
                ],
              ),
              ...registros.asMap().entries.map((item) {
                final unidade = item.value;
                final ativo = unidade['status_unidade'] == 'ativo';
                final cidade = (unidade['cidade_unidade'] ?? '').toString();
                final uf = (unidade['estado_unidade'] ?? '').toString();
                final telefone = (unidade['telefone_unidade'] ?? '').toString();
                final local = [cidade, uf].where((s) => s.isNotEmpty).join(' / ');
                return TableRow(
                  decoration: BoxDecoration(color: item.key.isEven
                      ? Colors.white : AppColors.bgMain),
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: estreito ? 7 : 10, vertical: 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((unidade['nome_unidade'] ?? '—').toString(),
                            style: const TextStyle(fontSize: 13,
                              fontWeight: FontWeight.w700, color: AppColors.textDark)),
                          if (mobile && estreito && local.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(local, style: const TextStyle(
                                fontSize: 11, color: AppColors.textMuted)),
                            ),
                          if (mobile && telefone.isNotEmpty)
                            Text(telefone, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    if (!mobile) ...[
                      _celulaTabela(cidade),
                      _celulaTabela(uf),
                      _celulaTabela(telefone),
                    ],
                    if (mobile && !estreito) _celulaTabela(local),
                    Padding(
                      padding: const EdgeInsets.all(3),
                      child: Center(child: _status(ativo)),
                    ),
                    if (_admin) Center(
                      child: PopupMenuButton<String>(
                        enabled: !_ocupado,
                        tooltip: 'Gerenciar unidade',
                        position: PopupMenuPosition.under,
                        offset: const Offset(0, 6),
                        padding: EdgeInsets.zero,
                        color: Colors.white,
                        surfaceTintColor: Colors.transparent,
                        elevation: 10,
                        shadowColor: const Color(0x22000000),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: Color(0xFFE6EBF2)),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 210,
                          maxWidth: 230,
                        ),
                        icon: const Icon(
                          Icons.settings_outlined,
                          size: 21,
                          color: AppColors.primary,
                        ),
                        onSelected: (acao) async {
                          if (!mounted || !_admin || _ocupado) return;
                          if (acao == 'detalhes') {
                            await _verDetalhesUnidade(unidade);
                          } else if (acao == 'editar') {
                            await _editar(unidade);
                          } else if (acao == 'alternar') {
                            await _alternar(unidade);
                          }
                        },
                        itemBuilder: (_) => [
                          _itemMenuUnidade(
                            'detalhes', 'Ver detalhes',
                            Icons.info_outline, AppColors.primary,
                          ),
                          const PopupMenuDivider(height: 1),
                          _itemMenuUnidade(
                            'editar', 'Editar',
                            Icons.edit_outlined, AppColors.primary,
                          ),
                          const PopupMenuDivider(height: 1),
                          _itemMenuUnidade(
                            'alternar', ativo ? 'Inativar' : 'Ativar',
                            ativo ? Icons.block : Icons.check_circle_outline,
                            ativo ? AppColors.danger : AppColors.success,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        );
      },
    );
  }

  PopupMenuItem<String> _itemMenuUnidade(
    String valor, String titulo, IconData icone, Color cor,
  ) {
    return PopupMenuItem<String>(
      value: valor,
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: cor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cor.withOpacity(0.18)),
            ),
            child: Icon(icone, color: cor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titulo,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Componentes visuais dos modais, no padrão da página de usuários.
  Widget _cabecalhoModalUnidade(BuildContext ctx, String titulo,
      IconData icone, VoidCallback fechar) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      child: Row(children: [
        Icon(icone, color: Colors.white, size: 21),
        const SizedBox(width: 10),
        Expanded(child: Text(titulo, style: const TextStyle(
          color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700))),
        IconButton(tooltip: 'Fechar', color: Colors.white,
          onPressed: fechar, icon: const Icon(Icons.close)),
      ]),
    );
  }

  Widget _botaoModalUnidade(String texto, VoidCallback acao,
      {Color? cor, IconData? icone}) {
    final conteudo = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icone != null) ...[Icon(icone, size: 18), const SizedBox(width: 8)],
        Flexible(child: Text(texto, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
      ],
    );
    if (cor == null) {
      return OutlinedButton(onPressed: acao,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white, foregroundColor: AppColors.textBody,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ), child: conteudo);
    }
    return ElevatedButton(onPressed: acao,
      style: ElevatedButton.styleFrom(
        backgroundColor: cor, foregroundColor: Colors.white, elevation: 0,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ), child: conteudo);
  }

  Widget _rodapeModalUnidade(Widget secundario, {Widget? principal}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(color: AppColors.bgMain,
        border: Border(top: BorderSide(color: AppColors.border))),
      child: LayoutBuilder(builder: (context, constraints) {
        if (principal == null) {
          return Align(alignment: Alignment.centerRight, child: secundario);
        }
        if (constraints.maxWidth < 380 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.2) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [principal, const SizedBox(height: 8), secundario]);
        }
        return Row(children: [Expanded(flex: 2, child: secundario),
          const SizedBox(width: 12), Expanded(flex: 3, child: principal)]);
      }),
    );
  }

  Future<bool?> _confirmarStatusUnidade(
      Map<String, dynamic> unidade, bool ativo) {
    final acao = ativo ? 'Inativar' : 'Ativar';
    final cor = ativo ? AppColors.danger : AppColors.success;
    final icone = ativo ? Icons.block : Icons.check_circle_outline;
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _cabecalhoModalUnidade(ctx, 'Confirmar operação',
                Icons.shield_outlined, () => Navigator.pop(ctx, false)),
              Padding(padding: const EdgeInsets.all(20), child: Column(children: [
                CircleAvatar(radius: 30, backgroundColor: cor.withValues(alpha: 0.10),
                  child: Icon(icone, size: 32, color: cor)),
                const SizedBox(height: 14),
                Text('$acao unidade?', textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                    color: AppColors.textDark)),
                const SizedBox(height: 8),
                Text((unidade['nome_unidade'] ?? 'Unidade').toString(),
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 14,
                    fontWeight: FontWeight.w600, color: AppColors.textDark)),
                const SizedBox(height: 12),
                Container(width: double.infinity, padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: cor.withValues(alpha: 0.08),
                    border: Border.all(color: cor.withValues(alpha: 0.25)),
                    borderRadius: BorderRadius.circular(8)),
                  child: Text(ativo
                    ? 'Confirme para alterar o status desta unidade para Inativo.'
                    : 'Confirme para alterar o status desta unidade para Ativo.',
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 13,
                      height: 1.45, color: AppColors.textBody))),
              ])),
              _rodapeModalUnidade(
                _botaoModalUnidade('Cancelar', () => Navigator.pop(ctx, false)),
                principal: _botaoModalUnidade(ativo ? 'Confirmar inativação' : 'Confirmar ativação',
                  () => Navigator.pop(ctx, true), cor: cor, icone: icone),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Future<void> _verDetalhesUnidade(Map<String, dynamic> unidade) async {
    if (!mounted || !_admin || _ocupado) return;
    final ativo = unidade['status_unidade'] == 'ativo';

    String valor(String chave) {
      final texto = (unidade[chave] ?? '').toString().trim();
      return texto.isEmpty ? 'Não informado' : texto;
    }

    Widget detalhe(String titulo, String chave, IconData icone) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 3),
          child: Icon(icone, size: 18, color: AppColors.textMuted)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: const TextStyle(fontSize: 11,
              fontWeight: FontWeight.w600, color: AppColors.textMuted)),
            const SizedBox(height: 4),
            SelectableText(valor(chave), style: const TextStyle(fontSize: 13,
              height: 1.35, color: AppColors.textDark)),
          ])),
      ],
    );

    Widget secao(String titulo, IconData icone, List<Widget> campos) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [Icon(icone, size: 18, color: AppColors.primary),
          const SizedBox(width: 8), Expanded(child: Text(titulo,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
              color: AppColors.textDark)))]),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(
          color: Colors.white, border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (int i = 0; i < campos.length; i++) ...[
              if (i > 0) const Divider(height: 22, color: AppColors.border),
              campos[i],
            ]]),
        ),
      ],
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _cabecalhoModalUnidade(ctx, 'Detalhes da Unidade',
                Icons.info_outline, () => Navigator.pop(ctx)),
              Padding(padding: const EdgeInsets.all(16), child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    CircleAvatar(radius: 30,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                      child: const Icon(Icons.business_outlined,
                        size: 30, color: AppColors.primary)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Text(valor('nome_unidade'), style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                        const SizedBox(height: 6), _status(ativo)])),
                  ]),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 16),
                  secao('Dados da unidade', Icons.business_outlined, [
                    detalhe('Nome da unidade', 'nome_unidade', Icons.business_outlined),
                    detalhe('Cidade', 'cidade_unidade', Icons.location_city),
                    detalhe('UF', 'estado_unidade', Icons.map_outlined),
                    detalhe('Endereço', 'endereco_unidade', Icons.location_on_outlined),
                  ]),
                  const SizedBox(height: 16),
                  secao('Contato', Icons.contacts_outlined, [
                    detalhe('Telefone', 'telefone_unidade', Icons.phone_outlined),
                    detalhe('E-mail', 'email_unidade', Icons.email_outlined),
                  ]),
                  const SizedBox(height: 16),
                  secao('Configurações', Icons.settings_outlined, [
                    detalhe('Fuso horário', 'fuso', Icons.access_time),
                  ]),
                ],
              )),
              _rodapeModalUnidade(_botaoModalUnidade('Fechar', () => Navigator.pop(ctx))),
            ]),
          ),
        ),
      ),
    );
  }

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
  // PAGINAÇÃO
  // ==========================================================

  Future<void> _irParaPagina(int paginaAtual, int totalPaginas) async {
    final form = GlobalKey<FormState>();
    String valor = '${paginaAtual + 1}';
    final destino = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ir para página'),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: valor,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: 'Número da página',
              helperText: '1 a $totalPaginas'),
            onChanged: (v) => valor = v,
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              return n == null || n < 1 || n > totalPaginas
                  ? 'Informe uma página válida.' : null;
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              if (form.currentState?.validate() == true) {
                Navigator.pop(ctx, int.parse(valor.trim()) - 1);
              }
            },
            child: const Text('Ir para página'),
          ),
        ],
      ),
    );
    if (mounted && destino != null) setState(() => _pagina = destino);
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
    final habilitado = !_ocupado && !state.carregando && !state.carregandoUnidades;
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
            'Exibindo $primeiro–$ultimo de $totalRegistros unidades',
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

        ],
      ),
    );
  }

  // ==========================================================
  // CONSTRUÇÃO DA PÁGINA
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    // Filtra os registros.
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

    // Calcula a quantidade de páginas.
    final totalPaginas =
        (unidades.length / _registrosPorPagina)
            .ceil();

    final paginaAtual = totalPaginas == 0
        ? 0
        : _pagina
            .clamp(0, totalPaginas - 1)
            .toInt();

    // Seleciona os registros da página atual.
    final registros = unidades
        .skip(paginaAtual * _registrosPorPagina)
        .take(_registrosPorPagina)
        .toList();

    return ShellLayout(
      rotaAtiva: '/unidades',

      titulo: 'Unidades',

      subtitulo:
          'Gerencie as unidades cadastradas no sistema',

      icone: Icons.business,

      onNavegar: widget.onNavegar,
      acoesAoLadoDaUnidade: _admin,
      acoesHeader: _admin ? [_buildNovaUnidade()] : null,

      child: Column(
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
                const Row(
                  children: [
                    Icon(
                      Icons.list_alt,
                      color: AppColors.primary,
                      size: 20,
                    ),

                    SizedBox(width: 8),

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

                const SizedBox(height: 14),

                _buildTabela(registros),

                _buildPaginacao(
                  paginaAtual,
                  totalPaginas,
                  unidades.length,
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
    'AC', 'AL', 'AP', 'AM',
    'BA', 'CE', 'DF', 'ES',
    'GO', 'MA', 'MT', 'MS',
    'MG', 'PA', 'PB', 'PR',
    'PE', 'PI', 'RJ', 'RN',
    'RS', 'RO', 'RR', 'SC',
    'SP', 'SE', 'TO',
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

    _uf = _ufs.contains(estado) ? estado : null;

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
        fontSize: 13,
        color: AppColors.textMuted,
      ),

      prefixIcon: icone == null
          ? null
          : Icon(
              icone,
              size: 19,
              color: AppColors.primary,
            ),

      filled: true,
      fillColor: AppColors.inputBg,

      counterText: '',

      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),

        borderSide: const BorderSide(
          color: AppColors.border,
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),

        borderSide: const BorderSide(
          color: AppColors.primary,
          width: 2,
        ),
      ),

      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),

        borderSide: const BorderSide(
          color: AppColors.danger,
        ),
      ),

      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),

        borderSide: const BorderSide(
          color: AppColors.danger,
          width: 2,
        ),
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
      padding: const EdgeInsets.only(bottom: 8),

      child: Text(
        '$texto${obrigatorio ? ' *' : ''}',

        style: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w600,
          fontSize: 14,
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
      padding: const EdgeInsets.only(bottom: 16),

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
                    ![10, 11].contains(numeros.length)) {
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
      padding: const EdgeInsets.only(bottom: 16),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          _rotulo(
            'UF',
            obrigatorio: true,
          ),

          DropdownButtonFormField<String>(
            value: _uf,
            isExpanded: true,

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
  // SELEÇÃO DE STATUS
  // ==========================================================

  Widget _campoStatus() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          _rotulo(
            'Status',
            obrigatorio: true,
          ),

          DropdownButtonFormField<String>(
            value: _status,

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
          value: _fuso,

          isExpanded: true,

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

        const SizedBox(height: 8),

        const Text(
          'Selecione o fuso horário correspondente '
          'à localização da unidade.',

          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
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
          borderRadius: BorderRadius.circular(18),
        ),

        insetPadding: const EdgeInsets.all(16),

        title: Row(
          children: [
            Icon(
              _editando
                  ? Icons.edit_outlined
                  : Icons.add_circle_outline,

              color: AppColors.primary,
              size: 25,
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Text(
                _editando
                    ? 'Editar Unidade'
                    : 'Cadastrar Unidade',

                style: const TextStyle(
                  fontSize: 21,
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
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Divider(
                    color: AppColors.border,
                  ),

                  const SizedBox(height: 12),

                  if (_erro != null)
                    Container(
                      margin: const EdgeInsets.only(
                        bottom: 16,
                      ),

                      padding: const EdgeInsets.all(12),

                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,

                        borderRadius:
                            BorderRadius.circular(8),
                      ),

                      child: Text(
                        _erro!,

                        style: const TextStyle(
                          color: AppColors.dangerText,
                        ),
                      ),
                    ),

                  _campo(
                    chave: 'nome',
                    rotulo: 'Nome da unidade',
                    dica: 'Ex: Unidade Centro',
                    icone: Icons.business_outlined,
                  ),

                  // UF e cidade lado a lado em telas maiores.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cidade = _campo(
                        chave: 'cidade',
                        rotulo: 'Cidade',
                        dica: 'Ex: Belo Horizonte',
                        icone: Icons.location_city,
                      );

                      if (constraints.maxWidth < 420) {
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
                            width: 150,
                            child: _campoUf(),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: cidade,
                          ),
                        ],
                      );
                    },
                  ),

                  _campo(
                    chave: 'endereco',
                    rotulo: 'Endereço',
                    dica: 'Ex: Rua Augusta, 1000',
                    icone: Icons.location_on_outlined,
                  ),

                  _campo(
                    chave: 'telefone',
                    rotulo: 'Telefone',
                    dica: '(31) 33333-3333',
                    icone: Icons.phone_outlined,
                    obrigatorio: false,
                    teclado: TextInputType.phone,
                  ),

                  _campo(
                    chave: 'email',
                    rotulo: 'E-mail',
                    dica: 'unidade@exemplo.com',
                    icone: Icons.email_outlined,
                    obrigatorio: false,
                    teclado:
                        TextInputType.emailAddress,
                  ),

                  _campoStatus(),

                  _campoFuso(),

                  const SizedBox(height: 16),

                  const Text(
                    '* Campos obrigatórios',

                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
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
              backgroundColor: Colors.white,
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),

              side: const BorderSide(
                color: AppColors.border,
              ),
            ),

            child: const Text('Cancelar'),
          ),

          ElevatedButton(
            onPressed: _salvando
                ? null
                : _salvar,

            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 48),
              elevation: 0,

              disabledBackgroundColor:
                  AppColors.primary.withOpacity(0.65),

              disabledForegroundColor: Colors.white,

              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(8),
              ),
            ),

            child: _salvando
                ? const SizedBox(
                    width: 20,
                    height: 20,

                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    _editando
                        ? 'Salvar Alterações'
                        : 'Cadastrar Unidade',
                  ),
          ),
        ],
      ),
    );
  }
}