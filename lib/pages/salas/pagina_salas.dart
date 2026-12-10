import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/sistema_state.dart';
import '../../widgets/app_modal.dart';
import '../../widgets/card_painel.dart';
import '../../widgets/shell_layout.dart';

class PaginaSalas extends StatefulWidget {
  final Function(String) onNavegar;
  const PaginaSalas({super.key, required this.onNavegar});
  @override
  State<PaginaSalas> createState() => _PaginaSalasState();
}

class _PaginaSalasState extends State<PaginaSalas> {
  void _novaSala() {
    final numCtrl = TextEditingController();
    final tipoCtrl = TextEditingController(text: 'Sala Aula');
    final capCtrl = TextEditingController(text: '30');
    final andarCtrl = TextEditingController(text: '1');
    showDialog(
      context: context,
      builder: (ctx) => AppModal(
        title: 'Cadastrar Sala',
        icon: Icons.add_circle_outline,
        maxWidth: 520,
        onClose: () => Navigator.pop(ctx),
        secondaryAction: AppModalButton.secondary(
          label: 'Cancelar',
          onPressed: () => Navigator.pop(ctx),
        ),
        primaryAction: AppModalButton.primary(
          label: 'Cadastrar Sala',
          icon: Icons.save_outlined,
          onPressed: () async {
            final num = int.tryParse(numCtrl.text);
            final cap = int.tryParse(capCtrl.text);
            final andar = int.tryParse(andarCtrl.text) ?? 1;
            if (num == null || cap == null) return;
            final ok = await state.criarSala(
              numero: num,
              tipo: tipoCtrl.text.trim().isEmpty ? 'Sala Aula' : tipoCtrl.text.trim(),
              capacidade: cap,
              andar: andar,
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (ok && mounted) setState(() {});
          },
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(children: [
              Icon(Icons.meeting_room_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Dados da sala', style: TextStyle(fontSize: 14,
                fontWeight: FontWeight.w700, color: AppColors.textDark)),
            ]),
            const SizedBox(height: 10),
            AppModalPanel(
              child: Column(children: [
                TextField(controller: numCtrl, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Número da sala',
                    prefixIcon: Icon(Icons.numbers))),
                const SizedBox(height: 12),
                TextField(controller: tipoCtrl,
                  decoration: const InputDecoration(labelText: 'Tipo',
                    prefixIcon: Icon(Icons.category_outlined))),
                const SizedBox(height: 12),
                TextField(controller: capCtrl, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Capacidade',
                    prefixIcon: Icon(Icons.people_outline))),
                const SizedBox(height: 12),
                TextField(controller: andarCtrl, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Andar',
                    prefixIcon: Icon(Icons.layers_outlined))),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final salasUnidade = state.idUnidadeAtiva == null ? state.salas : state.salas.where((s) => s['id_unidade'] == state.idUnidadeAtiva).toList();

    return ShellLayout(
      rotaAtiva: '/salas', titulo: 'Salas e Ambientes',
      subtitulo: 'Ambientes cadastrados na ${state.nomeUnidadeAtiva}',
      icone: Icons.door_front_door, onNavegar: widget.onNavegar,
      acoesHeader: [
        ElevatedButton.icon(onPressed: _novaSala, icon: const Icon(Icons.add, size: 16), label: const Text('Nova Sala'), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white)),
      ],
      child: CardPainel(
        child: salasUnidade.isEmpty
            ? const Padding(padding: EdgeInsets.all(24), child: Text('Nenhuma sala cadastrada nesta unidade.'))
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [DataColumn(label: Text('SALA')), DataColumn(label: Text('TIPO')), DataColumn(label: Text('CAPACIDADE')), DataColumn(label: Text('STATUS')), DataColumn(label: Text('EXCLUIR'))],
                  rows: salasUnidade.map((s) {
                    return DataRow(cells: [
                      DataCell(Text('Sala ${s['numero_sala']} (Andar ${s['andar_sala']})', style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text((s['tipo_sala'] ?? '').toString())),
                      DataCell(Text('${s['capacidade_sala']} lugares')),
                      DataCell(Text((s['status_sala'] ?? '').toString().toUpperCase())),
                      DataCell(IconButton(
                        icon: const Icon(Icons.delete, color: AppColors.danger, size: 18),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AppModal(
                              title: 'Excluir Sala',
                              icon: Icons.delete_outline,
                              maxWidth: 440,
                              onClose: () => Navigator.pop(ctx, false),
                              secondaryAction: AppModalButton.secondary(
                                label: 'Cancelar',
                                onPressed: () => Navigator.pop(ctx, false),
                              ),
                              primaryAction: AppModalButton.primary(
                                label: 'Excluir Sala',
                                icon: Icons.delete_outline,
                                color: AppColors.danger,
                                onPressed: () => Navigator.pop(ctx, true),
                              ),
                              child: Column(children: [
                                const CircleAvatar(radius: 30,
                                  backgroundColor: AppColors.dangerBg,
                                  child: Icon(Icons.delete_outline, size: 32,
                                    color: AppColors.danger)),
                                const SizedBox(height: 14),
                                const Text('Excluir esta sala?', textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                                    color: AppColors.textDark)),
                                const SizedBox(height: 12),
                                AppModalNotice(
                                  text: 'A sala ${s['numero_sala']} será removida do sistema.',
                                  color: AppColors.danger,
                                ),
                              ]),
                            ),
                          );
                          if (confirm == true) { await state.deletarSala(s['id_sala'] as int); if (mounted) setState(() {}); }
                        },
                      )),
                    ]);
                  }).toList(),
                ),
              ),
      ),
    );
  }
}
