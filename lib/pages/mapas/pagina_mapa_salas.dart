import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/sistema_state.dart';
import '../../widgets/shell_layout.dart';

/// visual de cada turno 
class _Turno {
  final String nome, faixa;
  final IconData icone;
  final Color corIcone, corTitulo, gradIni, gradFim;
  const _Turno(this.nome, this.faixa, this.icone, this.corIcone, this.corTitulo, this.gradIni, this.gradFim);
}

/// Situação de uma sala em um turno.
class _Estado {
  final String chave, texto;
  final Color cor;
  const _Estado(this.chave, this.texto, this.cor);
}

class PaginaMapaSalas extends StatefulWidget {
  final Function(String) onNavegar;
  const PaginaMapaSalas({super.key, required this.onNavegar});
  @override
  State<PaginaMapaSalas> createState() => _PaginaMapaSalasState();
}

class _PaginaMapaSalasState extends State<PaginaMapaSalas> {
  static const _turnos = [
    _Turno('Manhã', '07:00 - 12:00', Icons.wb_sunny, Color(0xFFFFB300), Color(0xFF0B5A8A), Color(0xFFCDEBFA), Color(0xFFAEDCF3)),
    _Turno('Tarde', '13:00 - 18:00', Icons.wb_twilight, Color(0xFFF59E0B), Color(0xFFB5502A), Color(0xFFFAD9CC), Color(0xFFF6C2AE)),
    _Turno('Noite', '19:00 - 22:00', Icons.nightlight_round, Color(0xFFF5B301), Color(0xFF4A3FA0), Color(0xFFD9D4F0), Color(0xFFC3BAE6)),
  ];
  static const _cinza = Color(0xFF8A94A6);

  DateTime _data = DateTime.now();
  bool _todas = false; 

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

  /// Aulas do dia 
  List<Map<String, dynamic>> _aulasDoDia() {
    final dia = _chaveData(_data);
    return state.aulas.where((a) {
      if (!(a['data_aula'] ?? '').toString().startsWith(dia)) return false;
      if ((a['status_aula'] ?? '').toString() == 'cancelada') return false;
      final un = a['id_unidade'];
      if (un != null && state.idUnidadeAtiva != null && un.toString() != state.idUnidadeAtiva.toString()) return false;
      return true;
    }).toList();
  }

  Map<String, dynamic>? _aulaDoTurno(Map<String, dynamic> sala, String turno, List<Map<String, dynamic>> aulas) {
    for (final a in aulas) {
      if (a['id_sala']?.toString() != sala['id_sala']?.toString()) continue;
      if (_normTurno(a['turno']) != turno) continue;
      return a;
    }
    return null;
  }

  _Estado _estadoNoTurno(Map<String, dynamic> s, String turno, List<Map<String, dynamic>> aulas) {
    final status = (s['status_sala'] ?? '').toString();
    if (status == 'manutencao') return const _Estado('manutencao', 'Manutenção', AppColors.warning);
    if (status == 'inativa') return const _Estado('inativa', 'Inativa', _cinza);
    final aula = _aulaDoTurno(s, turno, aulas);
    if (aula != null) {
      final ini = _hm(aula['horario_inicio']);
      final fim = _hm(aula['horario_fim']);
      return _Estado('ocupada', ini.isEmpty ? 'Ocupada' : 'Ocupada • $ini–$fim', AppColors.danger);
    }
    return const _Estado('disponivel', 'Disponível', AppColors.success);
  }

  String _nomeCurso(Map<String, dynamic> a) {
    for (final c in state.cursos) {
      if (c['id_curso']?.toString() == a['id_curso']?.toString()) {
        final n = (c['nome_curso'] ?? '').toString();
        if (n.isNotEmpty) return n;
      }
    }
    return 'Curso #${a['id_curso']}';
  }

  String _numeroSala(Map<String, dynamic> a) {
    for (final s in state.salas) {
      if (s['id_sala']?.toString() == a['id_sala']?.toString()) return 'Sala ${s['numero_sala']}';
    }
    return 'Sala não informada';
  }

  // ---------- sala e manutenção ----------
  void _abrirSala(Map<String, dynamic> s) {
    final status = (s['status_sala'] ?? '').toString();
    final emManutencao = status == 'manutencao';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: const Color(0xFFE3EEFC), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.door_front_door, size: 20, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Sala ${s['numero_sala']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '${(s['tipo_sala'] ?? '').toString()} • ${s['capacidade_sala']} lugares • Andar ${s['andar_sala']}',
              style: const TextStyle(fontSize: 13.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final novo = emManutencao ? 'disponivel' : 'manutencao';
                  await state.atualizarStatusSala(s['id_sala'] as int, novo);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) setState(() {});
                },
                icon: const Icon(Icons.build, size: 16),
                label: Text(emManutencao ? 'Liberar Sala' : 'Registrar Manutenção'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textBody,
                  side: const BorderSide(color: Color(0xFFDDE6F3), width: 1.4),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- tela ----------
  @override
  Widget build(BuildContext context) {
    final salas = state.idUnidadeAtiva == null
        ? state.salas
        : state.salas.where((s) => s['id_unidade'] == state.idUnidadeAtiva).toList();
    final aulas = _aulasDoDia();

    // Contagem da legenda (por sala, no dia escolhido).
    int disp = 0, ocup = 0, manut = 0, inat = 0;
    for (final s in salas) {
      final st = (s['status_sala'] ?? '').toString();
      if (st == 'manutencao') {
        manut++;
      } else if (st == 'inativa') {
        inat++;
      } else if (_turnos.any((t) => _aulaDoTurno(s, t.nome, aulas) != null)) {
        ocup++;
      } else {
        disp++;
      }
    }

    return ShellLayout(
      rotaAtiva: '/mapa', titulo: 'Mapa de Salas',
      subtitulo: 'Ocupação por turno • ${state.nomeUnidadeAtiva}',
      icone: Icons.map, onNavegar: widget.onNavegar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _seletorDia(),
          const SizedBox(height: 14),
          _botaoMapa(),
          const SizedBox(height: 14),
          _legenda(disp, ocup, manut, inat),
          const SizedBox(height: 16),
          for (final t in _turnos) _secaoTurno(t, salas, aulas),
          _aulasDia(aulas),
        ],
      ),
    );
  }

  // ----------  dia ----------
  Widget _seletorDia() => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 4, runSpacing: 4,
    children: [
      IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: 'Dia anterior',
        icon: const Icon(Icons.chevron_left, color: AppColors.primary),
        onPressed: () => _mudarDia(-1),
      ),
      GestureDetector(
        onTap: _escolherData,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(60)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.calendar_month, size: 16, color: Colors.white),
              const SizedBox(width: 8),
              Text(_fmtData(_data), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
            ],
          ),
        ),
      ),
      IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: 'Próximo dia',
        icon: const Icon(Icons.chevron_right, color: AppColors.primary),
        onPressed: () => _mudarDia(1),
      ),
      TextButton(
        onPressed: () => setState(() => _data = DateTime.now()),
        child: const Text('Hoje', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    ],
  );
/// Salas disponiveis e todas as salas
  Widget _botaoMapa() => Align(
    alignment: Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: GestureDetector(
        onTap: () => setState(() => _todas = !_todas),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1A73E8), Color(0xFF0D5BD0)]),
            borderRadius: BorderRadius.circular(60),
            boxShadow: [
              BoxShadow(color: AppColors.primary.withValues(alpha: 0.30), blurRadius: 14, offset: const Offset(0, 6)),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.map, size: 22, color: Colors.white),
              const SizedBox(width: 10),
              const Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Ver todo o mapa de salas', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(60)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.place, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(_todas ? 'Todas as salas' : 'Só disponíveis', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  // ---------- legenda ----------
  Widget _legenda(int disp, int ocup, int manut, int inat) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    decoration: _cartao(raio: 14),
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: 18, runSpacing: 10,
      children: [
        _itemLegenda('Disponível', disp, AppColors.success),
        _itemLegenda('Ocupada', ocup, AppColors.danger),
        _itemLegenda('Manutenção', manut, AppColors.warning),
        _itemLegenda('Inativa', inat, _cinza),
      ],
    ),
  );

  Widget _itemLegenda(String texto, int n, Color cor) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: cor, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(texto, style: const TextStyle(fontSize: 13, color: AppColors.textBody)),
      const SizedBox(width: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: cor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(60)),
        child: Text('$n', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cor)),
      ),
    ],
  );

  BoxDecoration _cartao({double raio = 18}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(raio),
    border: Border.all(color: const Color(0xFFE6ECF5)),
    boxShadow: [
      BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 14, offset: const Offset(0, 5)),
    ],
  );

  // ---------- selção de turno ----------
  Widget _secaoTurno(_Turno t, List<Map<String, dynamic>> salas, List<Map<String, dynamic>> aulas) {
    final itens = <MapEntry<Map<String, dynamic>, _Estado>>[];
    for (final s in salas) {
      final e = _estadoNoTurno(s, t.nome, aulas);
      if (_todas || e.chave == 'disponivel') itens.add(MapEntry(s, e));
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: _cartao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(gradient: LinearGradient(colors: [t.gradIni, t.gradFim])),
            child: Row(
              children: [
                Icon(t.icone, size: 20, color: t.corIcone),
                const SizedBox(width: 10),
                Text(t.nome, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: t.corTitulo)),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(60)),
                  child: Text(t.faixa, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.corTitulo)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: itens.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: Text('Nenhuma sala disponível neste turno.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: AppColors.textMuted)),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, c) {
                      const espaco = 10.0;
                      final colunas = c.maxWidth >= 700 ? 4 : 2;
                      final larg = (c.maxWidth - espaco * (colunas - 1)) / colunas;
                      return Wrap(
                        spacing: espaco, runSpacing: espaco,
                        children: [for (final i in itens) SizedBox(width: larg, child: _azulejoSala(i.key, i.value))],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _azulejoSala(Map<String, dynamic> s, _Estado e) => InkWell(
    onTap: () => _abrirSala(s),
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: e.cor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: e.cor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 9, height: 9, decoration: BoxDecoration(color: e.cor, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Sala ${s['numero_sala']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.textDark)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${s['capacidade_sala']} lugares', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          if (_todas) ...[
            const SizedBox(height: 4),
            Text(e.texto, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: e.cor)),
          ],
        ],
      ),
    ),
  );

  // ---------- aulas do dia ----------
  Widget _aulasDia(List<Map<String, dynamic>> aulas) {
    if (aulas.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        decoration: _cartao(),
        child: Column(
          children: [
            Icon(Icons.event_available, size: 52, color: AppColors.primary.withValues(alpha: 0.2)),
            const SizedBox(height: 10),
            Text(
              'Nenhuma aula agendada para ${_fmtData(_data)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textBody),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10, left: 2),
          child: Text('Aulas de ${_fmtData(_data)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textDark)),
        ),
        for (final a in aulas) _cartaoAula(a),
      ],
    );
  }

  Widget _cartaoAula(Map<String, dynamic> a) {
    final status = (a['status_aula'] ?? '').toString();
    final realizada = status == 'realizada';
    final cor = realizada ? AppColors.success : AppColors.warning;
    final ini = _hm(a['horario_inicio']);
    final fim = _hm(a['horario_fim']);
    final horario = ini.isEmpty ? '' : ' • $ini–$fim';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: _cartao(raio: 14),
      child: Row(
        children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: const Color(0xFFE3EEFC), borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.menu_book, size: 19, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_nomeCurso(a), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                const SizedBox(height: 2),
                Text('${_numeroSala(a)} • ${_normTurno(a['turno'])}$horario', style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: cor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(60)),
            child: Text(realizada ? 'Concluída' : 'Pendente', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cor)),
          ),
        ],
      ),
    );
  }
}
