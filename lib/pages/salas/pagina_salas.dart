import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/sistema_state.dart';
import '../../widgets/shell_layout.dart';

class PaginaSalas extends StatefulWidget {
  final Function(String) onNavegar;
  const PaginaSalas({super.key, required this.onNavegar});
  @override
  State<PaginaSalas> createState() => _PaginaSalasState();
}

class _PaginaSalasState extends State<PaginaSalas> {
  static const _turnos = ['Manhã', 'Tarde', 'Noite'];
  static const _statusOpcoes = {
    'Todos': 'Todos',
    'disponivel': 'Disponível',
    'ocupada': 'Ocupada',
    'manutencao': 'Manutenção',
    'inativa': 'Inativa',
  };
  static const _diasSemana = [
    'Segunda-feira', 'Terça-feira', 'Quarta-feira', 'Quinta-feira',
    'Sexta-feira', 'Sábado', 'Domingo',
  ];

  // Campos de filtro
  final _numeroCtrl = TextEditingController();
  final _capCtrl = TextEditingController();
  String _tipo = 'Todos';
  String _status = 'Todos';
  String _turno = 'Todos';

  // só muda quando apertar em filtrar
  String _fNumero = '';
  int? _fCap;
  String _fTipo = 'Todos';
  String _fStatus = 'Todos';
  String _fTurno = 'Todos';

  DateTime _data = DateTime.now();

  @override
  void dispose() {
    _numeroCtrl.dispose();
    _capCtrl.dispose();
    super.dispose();
  }

  // ---------- utilidades ----------
  String _dois(int n) => n.toString().padLeft(2, '0');
  String _fmtData(DateTime d) => '${_dois(d.day)}/${_dois(d.month)}/${d.year}';
  String _chaveData(DateTime d) => '${d.year}-${_dois(d.month)}-${_dois(d.day)}';
  String _hm(dynamic v) {
    final s = (v ?? '').toString();
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  String _normTurno(dynamic t) {
    final s = (t ?? '').toString().toLowerCase();
    if (s.startsWith('manh')) return 'Manhã';
    if (s.startsWith('tard')) return 'Tarde';
    if (s.startsWith('noit')) return 'Noite';
    return (t ?? '').toString();
  }

  void _filtrar() {
    setState(() {
      _fNumero = _numeroCtrl.text.trim();
      _fCap = int.tryParse(_capCtrl.text.trim());
      _fTipo = _tipo;
      _fStatus = _status;
      _fTurno = _turno;
    });
  }

  void _mudarDia(int dias) => setState(() => _data = _data.add(Duration(days: dias)));

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _data = d);
  }

  /// Aula da sala neste dia e turno
  Map<String, dynamic>? _aulaDoTurno(Map<String, dynamic> sala, String turno) {
    final dia = _chaveData(_data);
    for (final a in state.aulas) {
      if (a['id_sala']?.toString() != sala['id_sala']?.toString()) continue;
      if (!(a['data_aula'] ?? '').toString().startsWith(dia)) continue;
      if ((a['status_aula'] ?? '').toString() == 'cancelada') continue;
      if (_normTurno(a['turno']) != turno) continue;
      return a;
    }
    return null;
  }

  /// Recesso
  String? _recessoDoDia() {
    final dia = _chaveData(_data);
    for (final r in state.recessos) {
      final ini = (r['data_inicio'] ?? '').toString();
      final fim = (r['data_fim'] ?? '').toString();
      if (ini.length < 10 || fim.length < 10) continue;
      final un = r['id_unidade'];
      if (un != null && state.idUnidadeAtiva != null && un.toString() != state.idUnidadeAtiva.toString()) continue;
      if (dia.compareTo(ini.substring(0, 10)) >= 0 && dia.compareTo(fim.substring(0, 10)) <= 0) {
        return (r['nome_recesso'] ?? 'Recesso').toString();
      }
    }
    return null;
  }

  // ---------- nova sala / excluir ----------
  void _novaSala() {
    final numCtrl = TextEditingController();
    final tipoCtrl = TextEditingController(text: 'Sala Aula');
    final capCtrl = TextEditingController(text: '30');
    final andarCtrl = TextEditingController(text: '1');

    const azul = Color(0xFF1A73E8);
    const corBorda = Color(0xFFDDE6F3);

    Widget campo(
      TextEditingController controller,
      String rotulo,
      IconData icone, {
      bool numerico = false,
    }) {
      return TextField(
        controller: controller,
        keyboardType: numerico ? TextInputType.number : null,
        style: const TextStyle(fontSize: 16, color: AppColors.textDark),
        decoration: InputDecoration(
          labelText: rotulo,
          labelStyle: const TextStyle(fontSize: 15, color: AppColors.textBody),
          prefixIcon: Icon(icone, size: 23, color: AppColors.textBody),
          prefixIconConstraints: const BoxConstraints(minWidth: 44),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Color(0xFFADB0B5), width: 1.5),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: azul, width: 2),
          ),
        ),
      );
    }

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: azul,
                  padding: const EdgeInsets.only(left: 16, right: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.add_circle_outline, color: Colors.white, size: 21),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Cadastrar Sala',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.meeting_room_outlined, size: 17, color: azul),
                          SizedBox(width: 8),
                          Text('Dados da sala', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: corBorda),
                        ),
                        child: Column(
                          children: [
                            campo(numCtrl, 'Número da sala', Icons.tag, numerico: true),
                            campo(tipoCtrl, 'Tipo', Icons.category_outlined),
                            campo(capCtrl, 'Capacidade', Icons.people_outline, numerico: true),
                            campo(andarCtrl, 'Andar', Icons.layers_outlined, numerico: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0F4FB),
                    border: Border(top: BorderSide(color: corBorda)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.textDark,
                            side: const BorderSide(color: corBorda),
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Cancelar', textAlign: TextAlign.center),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: ElevatedButton(
                          onPressed: () async {
                            final num = int.tryParse(numCtrl.text);
                            final cap = int.tryParse(capCtrl.text);
                            final andar = int.tryParse(andarCtrl.text) ?? 1;
                            if (num == null || cap == null) return;
                            final ok = await state.criarSala(numero: num, tipo: tipoCtrl.text.trim().isEmpty ? 'Sala Aula' : tipoCtrl.text.trim(), capacidade: cap, andar: andar);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (ok && mounted) setState(() {});
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: azul,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.save_outlined, size: 16),
                              SizedBox(width: 8),
                              Flexible(child: Text('Cadastrar Sala', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700))),
                            ],
                          ),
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

  Future<void> _excluir(Map<String, dynamic> s) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Excluir sala?'),
        content: Text('Deseja excluir a sala ${s['numero_sala']}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (confirm == true) {
      await state.deletarSala(s['id_sala'] as int);
      if (mounted) setState(() {});
    }
  }

  // ---------- tela ----------
  @override
  Widget build(BuildContext context) {
    final salasUnidade = state.idUnidadeAtiva == null
        ? state.salas
        : state.salas.where((s) => s['id_unidade'] == state.idUnidadeAtiva).toList();

    final tipos = <String>{
      for (final s in salasUnidade)
        if ((s['tipo_sala'] ?? '').toString().isNotEmpty) s['tipo_sala'].toString(),
    }.toList()..sort();

    final salas = salasUnidade.where((s) {
      if (_fNumero.isNotEmpty && !s['numero_sala'].toString().contains(_fNumero)) return false;
      if (_fCap != null && ((s['capacidade_sala'] as num?) ?? 0) < _fCap!) return false;
      if (_fTipo != 'Todos' && (s['tipo_sala'] ?? '').toString() != _fTipo) return false;
      if (_fStatus != 'Todos' && (s['status_sala'] ?? '').toString() != _fStatus) return false;
      return true;
    }).toList();

    final recesso = _recessoDoDia();

    return ShellLayout(
      rotaAtiva: '/salas', titulo: 'Salas',
      subtitulo: 'Disponibilidade por turno • ${state.nomeUnidadeAtiva}',
      icone: Icons.door_front_door, onNavegar: widget.onNavegar,
      acoesHeader: [
        ElevatedButton.icon(
          onPressed: _novaSala,
          icon: const Icon(Icons.add_circle, size: 16),
          label: const Text('Nova Sala'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary, foregroundColor: Colors.white, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
          ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFEEF4FD), borderRadius: BorderRadius.circular(60)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_month, size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${_diasSemana[_data.weekday - 1]}, ${_fmtData(_data)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primaryDark),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _filtros(tipos, salas.length),
          const SizedBox(height: 16),
          _navegacaoDia(),
          if (recesso != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.event_busy, size: 18, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Recesso neste dia: $recesso', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textBody))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (salas.isEmpty) _vazio() else _grade(salas),
        ],
      ),
    );
  }

  // ---------- filtros ----------
  BoxDecoration _cartao() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: const Color(0xFFE6ECF5)),
    boxShadow: [
      BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 14, offset: const Offset(0, 5)),
    ],
  );

  InputDecoration _decoracao({String? dica, Widget? sufixo}) => InputDecoration(
    hintText: dica,
    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
    isDense: true,
    filled: true,
    fillColor: const Color(0xFFF5F8FD),
    suffixIcon: sufixo,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: _borda(const Color(0xFFDDE6F3)),
    enabledBorder: _borda(const Color(0xFFDDE6F3)),
    focusedBorder: _borda(AppColors.primary, 1.6),
  );

  OutlineInputBorder _borda(Color cor, [double largura = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: cor, width: largura),
  );

  Widget _campoComRotulo(String rotulo, Widget campo, {IconData? icone}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          if (icone != null) ...[Icon(icone, size: 13, color: AppColors.primary), const SizedBox(width: 4)],
          Text(rotulo, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textBody)),
        ],
      ),
      const SizedBox(height: 6),
      campo,
    ],
  );

  Widget _dropdown(String valor, Map<String, String> opcoes, ValueChanged<String> aoMudar) {
    final atual = opcoes.containsKey(valor) ? valor : opcoes.keys.first;
    return DropdownButtonFormField<String>(
      value: atual,
      isExpanded: true,
      decoration: _decoracao(),
      icon: const Icon(Icons.keyboard_arrow_down, size: 20, color: AppColors.textMuted),
      style: const TextStyle(fontSize: 14, color: AppColors.textDark),
      items: opcoes.entries
          .map((e) => DropdownMenuItem<String>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) { if (v != null) setState(() => aoMudar(v)); },
    );
  }

  Widget _filtros(List<String> tipos, int total) {
    final opcoesTipo = {'Todos': 'Todos', for (final t in tipos) t: t};
    final opcoesTurno = {'Todos': 'Todos', for (final t in _turnos) t: t};

    final campos = <Widget>[
      _campoComRotulo(
        'Número',
        TextField(
          controller: _numeroCtrl,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _filtrar(),
          decoration: _decoracao(dica: 'Número da sala...'),
        ),
        icone: Icons.search,
      ),
      _campoComRotulo(
        'Capacidade ≥',
        TextField(
          controller: _capCtrl,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _filtrar(),
          decoration: _decoracao(dica: 'Mínimo'),
        ),
      ),
      _campoComRotulo('Tipo', _dropdown(_tipo, opcoesTipo, (v) => _tipo = v)),
      _campoComRotulo('Status', _dropdown(_status, _statusOpcoes, (v) => _status = v)),
      _campoComRotulo('Turno', _dropdown(_turno, opcoesTurno, (v) => _turno = v)),
      _campoComRotulo(
        'Data',
        InkWell(
          onTap: _escolherData,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: _decoracao(sufixo: const Icon(Icons.calendar_today, size: 16, color: AppColors.textMuted)),
            child: Text(_fmtData(_data), style: const TextStyle(fontSize: 14, color: AppColors.textDark)),
          ),
        ),
        icone: Icons.calendar_month,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cartao(),
      child: LayoutBuilder(
        builder: (context, c) {
          const espaco = 12.0;
          final colunas = c.maxWidth >= 900 ? 6 : (c.maxWidth >= 520 ? 3 : 2);
          final larg = (c.maxWidth - espaco * (colunas - 1)) / colunas;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: espaco, runSpacing: 14,
                children: [for (final f in campos) SizedBox(width: larg, child: f)],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _filtrar,
                    icon: const Icon(Icons.filter_alt, size: 16),
                    label: const Text('Filtrar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary, foregroundColor: Colors.white, elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
                    ),
                  ),
                  const Spacer(),
                  Text('Total: $total ${total == 1 ? 'sala' : 'salas'}', style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------- navegação de dia ----------
  Widget _navegacaoDia() => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8, runSpacing: 8,
    children: [
      OutlinedButton.icon(
        onPressed: () => _mudarDia(-1),
        icon: const Icon(Icons.chevron_left, size: 18),
        label: const Text('Dia Anterior'),
        style: _estiloNav(),
      ),
      ElevatedButton.icon(
        onPressed: () => setState(() => _data = DateTime.now()),
        icon: const Icon(Icons.today, size: 16),
        label: const Text('Hoje'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary, foregroundColor: Colors.white, elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
        ),
      ),
      OutlinedButton(
        onPressed: () => _mudarDia(1),
        style: _estiloNav(),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text('Próximo Dia'), SizedBox(width: 2), Icon(Icons.chevron_right, size: 18)],
        ),
      ),
    ],
  );

  ButtonStyle _estiloNav() => OutlinedButton.styleFrom(
    foregroundColor: AppColors.textBody,
    side: const BorderSide(color: Color(0xFFDDE6F3), width: 1.4),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
  );

  // ---------- lista de salas ----------
  Widget _vazio() => Container(
    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
    child: Column(
      children: [
        Icon(Icons.door_front_door, size: 56, color: AppColors.primary.withValues(alpha: 0.18)),
        const SizedBox(height: 12),
        const Text(
          'Nenhuma sala encontrada com os filtros aplicados.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
      ],
    ),
  );

  Widget _grade(List<Map<String, dynamic>> salas) => LayoutBuilder(
    builder: (context, c) {
      const espaco = 16.0;
      final colunas = c.maxWidth >= 900 ? 3 : (c.maxWidth >= 600 ? 2 : 1);
      final larg = (c.maxWidth - espaco * (colunas - 1)) / colunas;
      return Wrap(
        spacing: espaco, runSpacing: espaco,
        children: [for (final s in salas) SizedBox(width: larg, child: _cartaoSala(s))],
      );
    },
  );

  Widget _cartaoSala(Map<String, dynamic> s) {
    final status = (s['status_sala'] ?? '').toString();
    final cor = status == 'disponivel'
        ? AppColors.success
        : (status == 'ocupada' ? AppColors.primary : (status == 'manutencao' ? AppColors.warning : AppColors.danger));
    final rotuloStatus = _statusOpcoes[status] ?? status;
    final indisponivel = status == 'manutencao' || status == 'inativa';
    final turnosMostrados = _fTurno == 'Todos' ? _turnos : [_fTurno];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cartao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(color: const Color(0xFFE3EEFC), borderRadius: BorderRadius.circular(11)),
                child: const Icon(Icons.door_front_door, size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sala ${s['numero_sala']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                    Text('Andar ${s['andar_sala']}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: cor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(60)),
                child: Text(rotuloStatus, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cor)),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Excluir sala',
                icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
                onPressed: () => _excluir(s),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8, runSpacing: 6,
            children: [
              _etiqueta(Icons.meeting_room_outlined, (s['tipo_sala'] ?? '').toString()),
              _etiqueta(Icons.people_outline, '${s['capacidade_sala']} lugares'),
            ],
          ),
          const Divider(height: 24, color: Color(0xFFEDF2F9)),
          for (final t in turnosMostrados) _linhaTurno(s, t, indisponivel),
        ],
      ),
    );
  }

  Widget _etiqueta(IconData icone, String texto) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icone, size: 15, color: AppColors.textMuted),
      const SizedBox(width: 4),
      Flexible(child: Text(texto, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted))),
    ],
  );

  Widget _linhaTurno(Map<String, dynamic> s, String turno, bool indisponivel) {
    final aula = indisponivel ? null : _aulaDoTurno(s, turno);
    final icone = turno == 'Manhã' ? Icons.wb_sunny_outlined : (turno == 'Tarde' ? Icons.wb_twilight : Icons.nightlight_outlined);

    late final String texto;
    late final Color cor;
    if (indisponivel) {
      texto = 'Indisponível';
      cor = AppColors.warning;
    } else if (aula != null) {
      final ini = _hm(aula['horario_inicio']);
      final fim = _hm(aula['horario_fim']);
      texto = ini.isEmpty ? 'Ocupada' : 'Ocupada • $ini–$fim';
      cor = AppColors.primary;
    } else {
      texto = 'Livre';
      cor = AppColors.success;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icone, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 10),
          Text(turno, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark)),
          const Spacer(),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: cor.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(60)),
              child: Text(
                texto,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: cor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}