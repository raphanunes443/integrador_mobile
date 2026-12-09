import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/sistema_state.dart';
import '../../core/supabase_config.dart';
import '../../widgets/banner_alerta.dart';
import '../../widgets/card_painel.dart';
import '../../widgets/shell_layout.dart';

class PaginaResetarSenha extends StatefulWidget {
  final Function(String) onNavegar;
  const PaginaResetarSenha({super.key, required this.onNavegar});
  @override
  State<PaginaResetarSenha> createState() => _PaginaResetarSenhaState();
}

class _PaginaResetarSenhaState extends State<PaginaResetarSenha> {
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _conf = TextEditingController();

  bool _verAtual = false;
  bool _verNova = false;
  bool _verConf = false;

  String? _erro;
  String? _sucesso;
  bool _salvando = false;
  String _ultimoAcesso = '';

  // Requisitos da nova senha (mesmas regras usadas ao salvar).
  bool get _tem6 => _nova.text.length >= 6;
  bool get _temMin => RegExp(r'[a-z]').hasMatch(_nova.text);
  bool get _temMai => RegExp(r'[A-Z]').hasMatch(_nova.text);
  bool get _temEsp => RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(_nova.text);
  bool get _confere => _conf.text.isNotEmpty && _conf.text == _nova.text;

  @override
  void initState() {
    super.initState();
    _carregarUltimoAcesso();
  }

  @override
  void dispose() {
    _atual.dispose();
    _nova.dispose();
    _conf.dispose();
    super.dispose();
  }

  Future<void> _carregarUltimoAcesso() async {
    try {
      final r = await supabase
          .from('usuarios_sistema')
          .select('data_ultimo_acesso')
          .eq('id_usuario', state.idUsuario!)
          .maybeSingle();
      final v = r?['data_ultimo_acesso'];
      if (v == null || !mounted) return;
      // O banco guarda em UTC; mostra no horário de Brasília (UTC-3).
      final bruto = DateTime.parse(v.toString());
      final utc = bruto.isUtc
          ? bruto
          : DateTime.utc(bruto.year, bruto.month, bruto.day, bruto.hour, bruto.minute, bruto.second);
      final d = utc.subtract(const Duration(hours: 3));
      String dois(int n) => n.toString().padLeft(2, '0');
      setState(() => _ultimoAcesso =
          '${dois(d.day)}/${dois(d.month)}/${d.year} ${dois(d.hour)}:${dois(d.minute)}');
    } catch (_) {}
  }

  Future<void> _salvar() async {
    setState(() { _erro = null; _sucesso = null; });
    if (_atual.text.isEmpty || _nova.text.isEmpty || _conf.text.isEmpty) {
      setState(() => _erro = 'Preencha todos os campos.');
      return;
    }
    if (!(_tem6 && _temMin && _temMai && _temEsp)) {
      setState(() => _erro = 'A nova senha não atende aos requisitos.');
      return;
    }
    if (_nova.text != _conf.text) {
      setState(() => _erro = 'A confirmação da senha não coincide.');
      return;
    }
    setState(() => _salvando = true);
    final res = await state.alterarSenha(_atual.text, _nova.text);
    if (!mounted) return;
    setState(() {
      _salvando = false;
      if (res != null) {
        _erro = res;
      } else {
        _sucesso = 'Senha alterada com sucesso!';
        _atual.clear();
        _nova.clear();
        _conf.clear();
        _verAtual = false;
        _verNova = false;
        _verConf = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ShellLayout(
      rotaAtiva: '/resetar-senha', titulo: 'Alterar Senha',
      subtitulo: 'Mantenha sua senha segura',
      icone: Icons.key, onNavegar: widget.onNavegar,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _barraUsuario(),
              const SizedBox(height: 16),
              CardPainel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.key, size: 18, color: AppColors.primary),
                        SizedBox(width: 8),
                        Text('Preencha os campos abaixo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (_erro != null) BannerAlerta(texto: _erro!),
                    if (_sucesso != null) BannerAlerta(texto: _sucesso!, sucesso: true),

                    _rotulo(Icons.lock, 'Senha Atual'),
                    _campo(_atual, 'Digite sua senha atual', _verAtual, () => setState(() => _verAtual = !_verAtual)),
                    const SizedBox(height: 18),

                    _rotulo(Icons.key, 'Nova Senha'),
                    _campo(_nova, 'Crie uma senha forte', _verNova, () => setState(() => _verNova = !_verNova)),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _req('6+ caracteres', _tem6),
                            const SizedBox(height: 8),
                            _req('Letra minúscula', _temMin),
                          ],
                        )),
                        const SizedBox(width: 8),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _req('Letra maiúscula', _temMai),
                            const SizedBox(height: 8),
                            _req('Caractere especial', _temEsp),
                          ],
                        )),
                      ],
                    ),
                    const SizedBox(height: 18),

                    _rotulo(Icons.done_all, 'Confirmar Nova Senha'),
                    _campo(_conf, 'Digite novamente a nova senha', _verConf, () => setState(() => _verConf = !_verConf)),
                    const SizedBox(height: 10),
                    _req('As senhas devem coincidir', _confere),
                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(child: ElevatedButton.icon(
                          onPressed: _salvando ? null : _salvar,
                          icon: _salvando
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.save, size: 16),
                          label: Text(_salvando ? 'Salvando...' : 'Alterar Senha'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary, foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
                          ),
                        )),
                        const SizedBox(width: 12),
                        Expanded(child: OutlinedButton.icon(
                          onPressed: () => widget.onNavegar('/dashboard'),
                          icon: const Icon(Icons.arrow_back, size: 16),
                          label: const Text('Cancelar'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textBody,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
                          ),
                        )),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Faixa com nome, e-mail, perfil e último acesso do usuário.
  Widget _barraUsuario() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFEBF0F8)),
    ),
    child: Wrap(
      spacing: 20, runSpacing: 10,
      children: [
        _info(Icons.person, state.nomeUsuario, negrito: true),
        _info(Icons.email, state.emailUsuario),
        _info(Icons.manage_accounts, state.tipoUsuarioFormatado),
        if (_ultimoAcesso.isNotEmpty) _info(Icons.schedule, 'Último acesso: $_ultimoAcesso'),
      ],
    ),
  );

  Widget _info(IconData icone, String texto, {bool negrito = false}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icone, size: 16, color: AppColors.primary),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          texto,
          style: TextStyle(fontSize: 13, fontWeight: negrito ? FontWeight.w600 : FontWeight.w400, color: AppColors.textBody),
        ),
      ),
    ],
  );

  Widget _rotulo(IconData icone, String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Icon(icone, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(texto, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark)),
      ],
    ),
  );

  Widget _campo(TextEditingController c, String dica, bool visivel, VoidCallback alternar) => TextField(
    controller: c,
    obscureText: !visivel,
    onChanged: (_) => setState(() {}),
    decoration: InputDecoration(
      hintText: dica,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      filled: true,
      fillColor: AppColors.inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      suffixIcon: IconButton(
        icon: Icon(visivel ? Icons.visibility_off : Icons.visibility, size: 20, color: AppColors.textMuted),
        onPressed: alternar,
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
    ),
  );
/// Quando esta certo confirma com verde
  Widget _req(String texto, bool ok) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10, height: 10,
        decoration: BoxDecoration(color: ok ? AppColors.success : AppColors.danger, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(texto, style: TextStyle(fontSize: 13, color: ok ? AppColors.successText : AppColors.textMuted)),
      ),
    ],
  );
}
